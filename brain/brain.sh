#!/usr/bin/env bash
# SysPet - the brain.
# Learns what "normal" looks like from the recorded history and predicts the
# pet's mood 30 minutes ahead. Writes prediction.json and prints the reason.
#
# Method (explain this in the discussion):
#   1. Take the last BRAIN_WINDOW lines of history.csv (10 minutes by default).
#   2. Moving average  = the mean of CPU (and disk free) over that window.
#      It smooths out one-second spikes, so a single busy moment does not worry the pet.
#   3. Trend (slope)   = least-squares line through the points: how many % per second
#      the value is going up or down.
#   4. Prediction      = moving average + slope * 1800 seconds, kept between 0 and 100.
#   5. Worried         = the predicted CPU reaches CPU_TIRED, or the predicted disk free
#      falls to DISK_HUNGRY.
#   "Normal" for comparison = mean and standard deviation of CPU over the WHOLE history.

set -u
DATA_DIR=${DATA_DIR:-/data}
BRAIN_INTERVAL=${BRAIN_INTERVAL:-30}
BRAIN_WINDOW=${BRAIN_WINDOW:-120}
BRAIN_MIN_POINTS=${BRAIN_MIN_POINTS:-12}
PREDICT_SECONDS=${PREDICT_SECONDS:-1800}
CPU_TIRED=${CPU_TIRED:-70}
DISK_HUNGRY=${DISK_HUNGRY:-15}
HISTORY="$DATA_DIR/history.csv"
ONCE=${1:-}    # "brain.sh --once" makes one prediction and exits (handy for testing)

predict() {
    [ -s "$HISTORY" ] || { echo "brain: no history yet"; return; }

    # Whole-history CPU mean and standard deviation = what is "normal" on this machine.
    read -r normal_mean normal_sd < <(awk -F, 'NR > 1 { n++; s += $3; q += $3 * $3 }
        END { if (n == 0) { print 0, 0; exit } m = s / n; v = q / n - m * m; printf "%.1f %.1f\n", m, (v > 0 ? sqrt(v) : 0) }' "$HISTORY")

    # Columns: 1 epoch, 3 cpu, 7 disk_free
    tail -n "$BRAIN_WINDOW" "$HISTORY" | grep -v '^epoch' | awk -F, \
        -v ahead="$PREDICT_SECONDS" -v min="$BRAIN_MIN_POINTS" \
        -v cpu_tired="$CPU_TIRED" -v disk_hungry="$DISK_HUNGRY" \
        -v nmean="$normal_mean" -v nsd="$normal_sd" '
    function clamp(x) { return x < 0 ? 0 : (x > 100 ? 100 : x) }
    {
        n++
        x[n] = $1; c[n] = $3; d[n] = $7
    }
    END {
        if (n < min) {
            printf "{\"worried\": false, \"ready\": false, \"points\": %d, \"reason\": \"learning: %d of %d points collected\"}\n", n, n, min
            exit
        }
        # Use time relative to the first point to keep the numbers small.
        for (i = 1; i <= n; i++) { tx = x[i] - x[1]; st += tx; sc += c[i]; sd += d[i] }
        mt = st / n; mc = sc / n; md = sd / n           # the moving averages
        for (i = 1; i <= n; i++) {
            tx = x[i] - x[1] - mt
            vt += tx * tx
            cc += tx * (c[i] - mc)
            cd += tx * (d[i] - md)
        }
        slope_c = (vt > 0) ? cc / vt : 0               # % per second
        slope_d = (vt > 0) ? cd / vt : 0
        pc = clamp(mc + slope_c * ahead)
        pd = clamp(md + slope_d * ahead)

        # Average of the most recent minute (BRAIN_MIN_POINTS readings). A trend from a near
        # idle machine is noise: one 7% blip made a 1% average "rise to 94%" (bug story 5).
        # So the CPU must already be at least half way to tired before the brain worries.
        for (i = n - min + 1; i <= n; i++) rc += c[i]
        recent = rc / min
        worried = "false"; reason = ""
        if (pc >= cpu_tired && recent >= cpu_tired / 2) {
            worried = "true"
            reason = sprintf("CPU average %.0f%% (last minute %.0f%%) is rising %.2f%%/min, in 30 min it would reach %.0f%% (tired at %d%%)", mc, recent, slope_c * 60, pc, cpu_tired)
        }
        if (pd <= disk_hungry) {
            worried = "true"
            reason = reason (reason == "" ? "" : "; ") sprintf("disk free %.0f%% is dropping %.3f%%/min, in 30 min only %.0f%% would be left (hungry at %d%%)", md, -slope_d * 60, pd, disk_hungry)
        }
        if (reason == "") {
            reason = sprintf("all good: CPU average %.0f%% (normal here is %.0f +/- %.0f%%), predicted %.0f%%; disk free predicted %.0f%%", mc, nmean, nsd, pc, pd)
        }
        printf "{\"worried\": %s, \"ready\": true, \"points\": %d, \"cpu_avg\": %.1f, \"cpu_slope_per_min\": %.3f, \"predicted_cpu\": %.1f, \"disk_free_avg\": %.1f, \"predicted_disk_free\": %.1f, \"normal_cpu_mean\": %s, \"normal_cpu_sd\": %s, \"reason\": \"%s\"}\n", worried, n, mc, slope_c * 60, pc, md, pd, nmean, nsd, reason
    }' > "$DATA_DIR/prediction.json.tmp"

    # Add the time and publish in one step.
    sed -i "s/^{/{\"time\": \"$(date '+%F %T')\", /" "$DATA_DIR/prediction.json.tmp"
    mv "$DATA_DIR/prediction.json.tmp" "$DATA_DIR/prediction.json"
    echo "brain $(date '+%T'): $(sed 's/.*"reason": "\(.*\)".*/\1/' "$DATA_DIR/prediction.json")"
}

echo "SysPet brain started: predicting ${PREDICT_SECONDS}s ahead every ${BRAIN_INTERVAL}s"
while true; do
    predict
    [ "$ONCE" = "--once" ] && break
    sleep "$BRAIN_INTERVAL"
done
