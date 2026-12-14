#!/usr/bin/env bash
# SysPet - the senses.
# Every INTERVAL seconds: read the machine's metrics, append one line to
# history.csv, decide the pet's mood, raise alerts when a threshold is crossed,
# and write current.json + alerts.json for the web page.

set -u

DATA_DIR=${DATA_DIR:-/data}            # shared folder (a Docker volume)
HOST_ROOT=${HOST_ROOT:-/}              # the disk we measure (host / is mounted at /host)
INTERVAL=${INTERVAL:-5}
CPU_TIRED=${CPU_TIRED:-70}
LOAD_TIRED=${LOAD_TIRED:-1.5}
DISK_HUNGRY=${DISK_HUNGRY:-15}
TEMP_FEVER=${TEMP_FEVER:-80}
ZOMBIE_FEVER=${ZOMBIE_FEVER:-3}
ZOMBIE_SUSTAIN=${ZOMBIE_SUSTAIN:-3}   # readings in a row before zombies count (bug story 1)
SLEEP_CPU=${SLEEP_CPU:-5}
WORRIED_HOLD_MINUTES=${WORRIED_HOLD_MINUTES:-3}   # stay worried this long after the brain warns
SLEEP_MINUTES=${SLEEP_MINUTES:-5}
NET_BUSY_KBS=${NET_BUSY_KBS:-500}

HISTORY="$DATA_DIR/history.csv"
ALERTS_LOG="$DATA_DIR/alerts.log"
mkdir -p "$DATA_DIR"

# Log format (see DESIGN.md, choice A): CSV with a header line.
if [ ! -s "$HISTORY" ]; then
    echo "epoch,time,cpu,load1,mem,disk_used,disk_free,rx_kbs,tx_kbs,temp,zombies,mood" > "$HISTORY"
fi
touch "$ALERTS_LOG"

# ---------- reading the metrics ----------

# CPU: /proc/stat gives time counters since boot. Usage = 1 - (idle delta / total delta).
read_cpu_counters() {
    local _cpu user nice system idle iowait irq softirq steal _rest
    read -r _cpu user nice system idle iowait irq softirq steal _rest < /proc/stat
    CPU_TOTAL=$((user + nice + system + idle + iowait + irq + softirq + steal))
    CPU_IDLE=$((idle + iowait))
}

# Network: add up received / sent bytes of every interface except lo.
read_net_counters() {
    read -r NET_RX NET_TX < <(awk -F'[: ]+' 'NR > 2 && $2 != "lo" { rx += $3; tx += $11 } END { print rx + 0, tx + 0 }' /proc/net/dev)
}

# Temperature: the hottest thermal zone in /sys, in whole degrees. "NA" if there is none (VMs, WSL).
read_temp() {
    local best="" t f
    for f in /sys/class/thermal/thermal_zone*/temp; do
        [ -r "$f" ] || continue
        t=$(( $(cat "$f" 2>/dev/null || echo 0) / 1000 ))
        if [ -z "$best" ] || [ "$t" -gt "$best" ]; then best=$t; fi
    done
    echo "${best:-NA}"
}

# Extra metric (DESIGN.md, choice D): number of zombie processes (state Z).
# The state is the first field after the ") " that closes the process name.
count_zombies() {
    cat /proc/[0-9]*/stat 2>/dev/null | sed 's/.*) //' | awk '$1 == "Z"' | wc -l
}

# Write a file in one step (write to a temp file, then rename) so the web page
# never reads a half-written file.
write_atomic() {   # $1 = target file, content on stdin
    cat > "$1.tmp" && mv "$1.tmp" "$1"
}

# Turn the last 5 lines of alerts.log into a JSON array for the web page.
# alerts.log format: time|level|source|message
write_alerts_json() {
    tail -n 5 "$ALERTS_LOG" | tac | awk -F'|' '
        BEGIN { printf "[" }
        {
            gsub(/"/, "\\\"", $4)
            printf "%s{\"time\":\"%s\",\"level\":\"%s\",\"source\":\"%s\",\"message\":\"%s\"}", (NR > 1 ? "," : ""), $1, $2, $3, $4
        }
        END { print "]" }' | write_atomic "$DATA_DIR/alerts.json"
}

# alert SOURCE MESSAGE : print on screen (docker compose logs) and append to alerts.log
alert() {
    local line
    line="$(date '+%F %T')|WARN|$1|$2"
    echo "ALERT: $line"
    echo "$line" >> "$ALERTS_LOG"
}

# Remember the previous state of every rule, so we alert only when it CHANGES
# (crossing the threshold), not on every line.
declare -A WAS=([tired]=0 [hungry]=0 [feverish]=0 [worried]=0)

# check_rule NAME IS_ON MESSAGE
check_rule() {
    if [ "$2" = 1 ] && [ "${WAS[$1]}" = 0 ]; then
        alert "$1" "$3"
    elif [ "$2" = 0 ] && [ "${WAS[$1]}" = 1 ]; then
        alert "$1" "back to normal: $1 is over"
    fi
    WAS[$1]=$2
}

# Compare two decimals with awk, because bash only does whole numbers.
ge() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a >= b) }'; }

CORES=$(grep -c '^processor' /proc/cpuinfo)
[ "$CORES" -gt 0 ] || CORES=1
IDLE_SAMPLES=0
ZOMBIE_RUN=0
WORRIED_UNTIL=0
SLEEP_SAMPLES=$(( SLEEP_MINUTES * 60 / INTERVAL ))
LAST_MOOD=""

read_cpu_counters; read_net_counters
PREV_TOTAL=$CPU_TOTAL; PREV_IDLE=$CPU_IDLE; PREV_RX=$NET_RX; PREV_TX=$NET_TX
echo "SysPet senses started: one line every ${INTERVAL}s into $HISTORY"

while true; do
    sleep "$INTERVAL"

    read_cpu_counters
    dt=$(( CPU_TOTAL - PREV_TOTAL )); di=$(( CPU_IDLE - PREV_IDLE ))
    [ "$dt" -gt 0 ] || dt=1
    cpu=$(( (100 * (dt - di)) / dt ))
    PREV_TOTAL=$CPU_TOTAL; PREV_IDLE=$CPU_IDLE

    read_net_counters
    rx_kbs=$(( (NET_RX - PREV_RX) / 1024 / INTERVAL ))
    tx_kbs=$(( (NET_TX - PREV_TX) / 1024 / INTERVAL ))
    PREV_RX=$NET_RX; PREV_TX=$NET_TX

    load1=$(cut -d' ' -f1 /proc/loadavg)
    load_per_core=$(awk -v l="$load1" -v c="$CORES" 'BEGIN { printf "%.2f", l / c }')

    mem=$(awk '/^MemTotal:/ { t = $2 } /^MemAvailable:/ { a = $2 } END { printf "%d", 100 * (t - a) / t }' /proc/meminfo)

    disk_used=$(df -P "$HOST_ROOT" | awk 'NR == 2 { sub("%", "", $5); print $5 }')
    disk_free=$(( 100 - disk_used ))

    temp=$(read_temp)
    zombies=$(count_zombies)

    # ---------- the rules ----------
    tired=0; hungry=0; feverish=0; scared=0; worried=0; sleeping=0
    # Tired = the CPU is busy now. A high load only counts while the CPU is also at least
    # half busy: the 1-minute load stays high for a minute after the work stops, and that
    # kept the pet tired long after `killall yes` (found on a member's WSL laptop).
    if [ "$cpu" -ge "$CPU_TIRED" ]; then tired=1
    elif ge "$load_per_core" "$LOAD_TIRED" && [ "$cpu" -ge $(( CPU_TIRED / 2 )) ]; then tired=1; fi
    if [ "$disk_free" -le "$DISK_HUNGRY" ]; then hungry=1; fi
    # Fever = too hot, OR zombies piling up (our extra metric, works with or without a sensor).
    # A process is a zombie for a moment before its parent reaps it, so only zombies
    # that stay ZOMBIE_SUSTAIN readings in a row count (bug story 1).
    if [ "$temp" != NA ] && [ "$temp" -ge "$TEMP_FEVER" ]; then feverish=1; fi
    if [ "$zombies" -ge "$ZOMBIE_FEVER" ]; then ZOMBIE_RUN=$((ZOMBIE_RUN + 1)); else ZOMBIE_RUN=0; fi
    [ "$ZOMBIE_RUN" -ge "$ZOMBIE_SUSTAIN" ] && feverish=1
    # The guard dog and the brain write their verdicts into the shared folder.
    grep -q '"scared": *true' "$DATA_DIR/guard.json" 2>/dev/null && scared=1
    # Worried: the brain warned. Keep worrying WORRIED_HOLD_MINUTES after its last warning,
    # so the mood can be seen when the load stops (while the CPU is busy, tired wins).
    grep -q '"worried": *true' "$DATA_DIR/prediction.json" 2>/dev/null && WORRIED_UNTIL=$(( $(date +%s) + WORRIED_HOLD_MINUTES * 60 ))
    [ "$(date +%s)" -lt "$WORRIED_UNTIL" ] && worried=1
    # Sleeping: CPU below SLEEP_CPU for SLEEP_MINUTES in a row.
    if [ "$cpu" -lt "$SLEEP_CPU" ]; then IDLE_SAMPLES=$((IDLE_SAMPLES + 1)); else IDLE_SAMPLES=0; fi
    [ "$IDLE_SAMPLES" -ge "$SLEEP_SAMPLES" ] && sleeping=1

    check_rule tired    "$tired"    "the pet is tired: CPU ${cpu}% (limit ${CPU_TIRED}%), load per core ${load_per_core} (limit ${LOAD_TIRED})"
    check_rule hungry   "$hungry"   "the pet is hungry: only ${disk_free}% disk free (limit ${DISK_HUNGRY}%)"
    if [ "$temp" = NA ]; then t_msg="no temperature sensor"; else t_msg="temperature ${temp}C (limit ${TEMP_FEVER}C)"; fi; fever_msg="$t_msg, ${zombies} zombie processes (limit ${ZOMBIE_FEVER} for ${ZOMBIE_SUSTAIN} readings)"
    check_rule feverish "$feverish" "the pet has a fever: $fever_msg"
    check_rule worried  "$worried"  "the brain predicts trouble in the next 30 minutes"

    # One mood wins. Order = how serious it is.
    if   [ "$scared"   = 1 ]; then mood=scared
    elif [ "$feverish" = 1 ]; then mood=feverish
    elif [ "$hungry"   = 1 ]; then mood=hungry
    elif [ "$tired"    = 1 ]; then mood=tired
    elif [ "$worried"  = 1 ]; then mood=worried
    elif [ "$sleeping" = 1 ]; then mood=sleeping
    else                           mood=happy
    fi

    habit=false
    [ $(( rx_kbs + tx_kbs )) -ge "$NET_BUSY_KBS" ] && habit=true

    now=$(date +%s); stamp=$(date '+%F %T')
    echo "$now,$stamp,$cpu,$load1,$mem,$disk_used,$disk_free,$rx_kbs,$tx_kbs,$temp,$zombies,$mood" >> "$HISTORY"

    if [ "$mood" != "$LAST_MOOD" ]; then
        echo "$stamp mood: ${LAST_MOOD:-start} -> $mood"
        LAST_MOOD=$mood
    fi

    write_atomic "$DATA_DIR/current.json" <<EOF
{"epoch": $now, "time": "$stamp", "host": "$(cat /etc/hostname 2>/dev/null || hostname)",
 "cpu": $cpu, "load1": $load1, "cores": $CORES, "mem": $mem, "disk_used": $disk_used, "disk_free": $disk_free,
 "rx_kbs": $rx_kbs, "tx_kbs": $tx_kbs, "temp": "$temp", "zombies": $zombies,
 "mood": "$mood", "habit": $habit, "interval": $INTERVAL,
 "thresholds": {"cpu_tired": $CPU_TIRED, "load_tired": $LOAD_TIRED, "disk_hungry": $DISK_HUNGRY, "temp_fever": $TEMP_FEVER, "zombie_fever": $ZOMBIE_FEVER}}
EOF
    write_alerts_json
done
