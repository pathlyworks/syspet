#!/usr/bin/env bash
# Runs the three stress-diary experiments from the project sheet and writes the
# exact start/stop times to evidence/stress-diary/<user>-<host>.md.
# Take a screenshot of the pet (and your terminal, with username and hostname)
# while each experiment runs, and save it next to the diary file.
# Usage: bash tools/stress.sh        (from the syspet folder, with the pet running)
#        MEM_MB=4000 bash tools/stress.sh   (memory step without asking: hold 4000 MB)
set -u
OUT="evidence/stress-diary/$(whoami)-$(hostname).md"
mkdir -p "$(dirname "$OUT")"
cores=$(nproc)
note() { echo "- $(date '+%F %T') $*" | tee -a "$OUT"; }

echo "# Stress diary: $(whoami)@$(hostname), $(date '+%F')" >> "$OUT"
echo "Machine: $(uname -sr), $cores cores, $(free -m | awk '/Mem:/ {print $2}') MB RAM" >> "$OUT"

echo -e "\n## Experiment 1: CPU" >> "$OUT"
note "start: $cores x 'yes > /dev/null &' (one per core) for 2 minutes"
pids=(); for _ in $(seq "$cores"); do yes > /dev/null & pids+=($!); done
sleep 120; kill "${pids[@]}"
note "stop: killed ${pids[*]}"

echo "Waiting 2 minutes so the pet calms down..."; sleep 120

echo -e "\n## Experiment 2: Disk" >> "$OUT"
note "start: fallocate -l 1G big.tmp"
fallocate -l 1G big.tmp; df -h . | tail -1 | tee -a "$OUT"
sleep 60; rm -f big.tmp
note "stop: deleted big.tmp"

echo -e "\n## Experiment 3: Memory" >> "$OUT"
if [ -n "${MEM_MB:-}" ]; then
    # Non-interactive: hold MEM_MB megabytes of RAM for 60 s with python3.
    note "start: python3 holds ${MEM_MB} MB of RAM for 60 s"
    python3 -c "import time; b = bytearray(${MEM_MB} * 1024 * 1024); time.sleep(60)"
    note "stop: python3 exited, RAM released"
else
    note "start: open many browser tabs / programs now (press Enter when done, then wait 1 minute)"
    read -r; sleep 60
    note "stop: closed them"
fi

echo -e "\nNow copy the matching lines from history.csv into this file:" >> "$OUT"
echo "  docker compose exec collector awk -F, '\$1 >= START_EPOCH && \$1 <= END_EPOCH' /data/history.csv" >> "$OUT"
echo "Diary written to $OUT"
