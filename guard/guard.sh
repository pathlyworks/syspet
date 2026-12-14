#!/usr/bin/env bash
# SysPet - the guard dog.
# Defensive checks on OUR OWN machine, every GUARD_INTERVAL seconds:
#   1. failed logins        (new "Failed password" / "authentication failure" lines in auth.log)
#   2. new listening ports  (ss -tuln compared with the ports we saw at start)
#   3. unknown high-CPU processes (ps, compared with ALLOWED_PROCS)
#   4. changed files        (sha256sum of WATCH_FILES compared with a baseline)
# Every finding is a security event: it goes to events.log and alerts.log, and
# guard.json says "scared": true for SCARED_MINUTES so the pet looks scared.

set -u
DATA_DIR=${DATA_DIR:-/data}
GUARD_INTERVAL=${GUARD_INTERVAL:-15}
SCARED_MINUTES=${SCARED_MINUTES:-3}
PROC_CPU_LIMIT=${PROC_CPU_LIMIT:-80}
ALLOWED_PROCS=${ALLOWED_PROCS:-yes}
IGNORE_PORTS=${IGNORE_PORTS:-tcp:8080}   # our own ports, e.g. the SysPet web page
PROC_MIN_AGE=${PROC_MIN_AGE:-5}           # seconds a process must be alive before its CPU % counts
WATCH_FILES=${WATCH_FILES:-/etc/passwd /etc/group /etc/hosts}
AUTH_LOG=${AUTH_LOG:-/var/log/auth.log}
ONCE=${1:-}

STATE="$DATA_DIR/guard"
EVENTS_LOG="$DATA_DIR/events.log"
mkdir -p "$STATE"; touch "$EVENTS_LOG"
LAST_EVENT=0
[ -s "$STATE/last_event" ] && LAST_EVENT=$(cat "$STATE/last_event")

event() {   # event CHECK MESSAGE
    local stamp line
    stamp=$(date '+%F %T')
    line="$stamp|ALERT|guard:$1|$2"
    echo "SECURITY EVENT: $line"
    echo "$line" >> "$EVENTS_LOG"
    echo "$line" >> "$DATA_DIR/alerts.log"
    LAST_EVENT=$(date +%s)
    echo "$LAST_EVENT" > "$STATE/last_event"
}

# ---- check 1: failed logins ----
check_logins() {
    if [ ! -r "$AUTH_LOG" ]; then
        STATUS_LOGINS="auth log not readable ($AUTH_LOG)"
        return
    fi
    local now before new
    now=$(grep -cE 'Failed password|authentication failure|Invalid user' "$AUTH_LOG")
    before=$(cat "$STATE/failed_count" 2>/dev/null || echo "$now")
    # If the log was rotated the count goes down: start again from the new count.
    [ "$now" -lt "$before" ] && before=$now
    new=$(( now - before ))
    if [ "$new" -gt 0 ]; then
        event logins "$new new failed login attempt(s): $(grep -E 'Failed password|authentication failure|Invalid user' "$AUTH_LOG" | tail -n 1 | cut -c1-120)"
    fi
    echo "$now" > "$STATE/failed_count"
    STATUS_LOGINS="$now failed logins in the log"
}

# ---- check 2: new listening ports ----
check_ports() {
    local current port
    # proto:port for every listening socket, e.g. tcp:22
    # Ports bound only to loopback (127.x, ::1) cannot be reached from outside, and
    # programs open and close them all the time (bug story 2), so we skip them.
    # IGNORE_PORTS: SysPet's own ports. The web container may start listening after the
    # guard has saved its baseline, so tcp:8080 looked "new" (bug story 4).
    current=$(ss -Htuln 2>/dev/null | awk -v ign=",$IGNORE_PORTS," '$5 !~ /^(127\.|\[::1\]|::1)/ {
        n = split($5, a, ":"); p = $1 ":" a[n]; if (index(ign, "," p ",") == 0) print p }' | sort -u)
    if [ ! -f "$STATE/ports.baseline" ]; then
        echo "$current" > "$STATE/ports.baseline"
        echo "guard: learned $(echo "$current" | grep -c .) listening ports as the baseline"
    fi
    # New = not in the baseline AND not already open at the last check. So a port that
    # closes and opens again is reported again (the scared demo works every time).
    touch "$STATE/ports.last"
    for port in $(comm -13 "$STATE/ports.baseline" <(echo "$current") | comm -13 "$STATE/ports.last" -); do
        event ports "new listening port $port"
    done
    echo "$current" > "$STATE/ports.last"
    STATUS_PORTS="$(echo "$current" | grep -c .) listening ports"
}

# ---- check 3: unknown processes using a lot of CPU ----
check_procs() {
    local pid age pcpu comm
    STATUS_PROCS="no unknown busy process"
    while read -r pid age pcpu comm; do
        # ps measures %CPU over the process's whole life. A process that started a moment
        # ago (like the ps command itself) can show 100 %, so skip very young ones (bug story 4).
        [ "$age" -lt "$PROC_MIN_AGE" ] && continue
        # pcpu is a decimal; compare with awk
        awk -v p="$pcpu" -v l="$PROC_CPU_LIMIT" 'BEGIN { exit !(p >= l) }' || continue
        case ",$ALLOWED_PROCS," in *",$comm,"*) continue ;; esac
        # report each pid once
        grep -qx "$pid" "$STATE/procs.reported" 2>/dev/null && continue
        echo "$pid" >> "$STATE/procs.reported"
        event procs "unknown process '$comm' (pid $pid) uses ${pcpu}% CPU"
        STATUS_PROCS="unknown busy process: $comm"
    done < <(ps -eo pid=,etimes=,pcpu=,comm= --sort=-pcpu 2>/dev/null | head -n 5)
}

# ---- check 4: changed files ----
check_files() {
    local f
    # shellcheck disable=SC2086
    sha256sum $WATCH_FILES 2>/dev/null > "$STATE/files.now"
    if [ ! -s "$STATE/files.baseline" ]; then
        cp "$STATE/files.now" "$STATE/files.baseline"
        echo "guard: baseline hashes saved for $(wc -l < "$STATE/files.baseline") files"
    fi
    for f in $(diff "$STATE/files.baseline" "$STATE/files.now" | awk '/^>/ { print $3 }'); do
        event files "file changed: $f"
    done
    cp "$STATE/files.now" "$STATE/files.baseline"     # alert once per change
    STATUS_FILES="$(wc -l < "$STATE/files.now") files watched"
}

write_status() {
    local now scared=false
    now=$(date +%s)
    [ $(( now - LAST_EVENT )) -lt $(( SCARED_MINUTES * 60 )) ] && scared=true
    {
        printf '{"time": "%s", "scared": %s, "last_event_epoch": %s,\n' "$(date '+%F %T')" "$scared" "$LAST_EVENT"
        printf ' "checks": {"logins": "%s", "ports": "%s", "procs": "%s", "files": "%s"},\n' \
            "$STATUS_LOGINS" "$STATUS_PORTS" "$STATUS_PROCS" "$STATUS_FILES"
        printf ' "events": ['
        tail -n 5 "$EVENTS_LOG" | tac | awk -F'|' '{ gsub(/"/, "\\\"", $4); printf "%s{\"time\":\"%s\",\"check\":\"%s\",\"message\":\"%s\"}", (NR > 1 ? "," : ""), $1, $3, $4 }'
        printf ']}\n'
    } > "$DATA_DIR/guard.json.tmp"
    mv "$DATA_DIR/guard.json.tmp" "$DATA_DIR/guard.json"
}

echo "SysPet guard dog started: checking every ${GUARD_INTERVAL}s"
while true; do
    check_logins; check_ports; check_procs; check_files
    write_status
    [ "$ONCE" = "--once" ] && break
    sleep "$GUARD_INTERVAL"
done
