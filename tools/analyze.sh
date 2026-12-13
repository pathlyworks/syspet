#!/usr/bin/env bash
# Turns a stress-diary run into numbers: for each phase (idle, cpu, disk, memory)
# it prints the mean, 95th percentile and max of CPU %, load per core, memory %
# and disk free %, then suggests thresholds with the formulas from DESIGN.md.
#
# Usage: bash tools/analyze.sh history.csv phases.txt CORES
#   phases.txt has one phase per line:  name start_epoch end_epoch
#   (take the start/stop times from your stress diary: date -d '2026-12-13 10:22:00' +%s)

set -u
HIST=$1; PHASES=$2; CORES=${3:-$(nproc)}

stats() {   # stats START END  -> one line per metric: name mean p95 max
    awk -F, -v s="$1" -v e="$2" -v c="$CORES" 'NR > 1 && $1 >= s && $1 <= e {
        n++; cpu[n] = $3; load[n] = $4 / c; mem[n] = $5; free[n] = $7
    }
    function report(name, a,   i, j, t, sum, mx, k) {
        # sort a copy (insertion sort is fine for a few hundred lines)
        for (i = 1; i <= n; i++) { b[i] = a[i] }
        for (i = 2; i <= n; i++) { t = b[i]; j = i - 1; while (j > 0 && b[j] > t) { b[j + 1] = b[j]; j-- } b[j + 1] = t }
        for (i = 1; i <= n; i++) sum += b[i]
        k = int(0.95 * n); if (k < 1) k = 1
        printf "  %-14s mean %6.2f   p95 %6.2f   max %6.2f\n", name, sum / n, b[k], b[n]
    }
    END {
        if (n == 0) { print "  (no lines in this phase)"; exit }
        printf "  readings: %d\n", n
        report("cpu %", cpu); report("load/core", load); report("mem %", mem); report("disk free %", free)
    }' "$HIST"
}

while read -r name start end; do
    [ -z "$name" ] && continue
    echo "== $name  ($(date -d "@$start" '+%F %T') to $(date -d "@$end" '+%T'))"
    stats "$start" "$end"
done < "$PHASES"
