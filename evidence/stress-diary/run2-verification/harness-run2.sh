#!/usr/bin/env bash
# Harness used by Claude for verification run 2 (cloud sandbox). Not part of the app.
set -u
cd /home/user/syspet
(sudo -n dockerd > /tmp/dockerd3.log 2>&1 &)
for i in $(seq 30); do docker info >/dev/null 2>&1 && break; sleep 1; done
P="--network host --build-arg HTTP_PROXY=$HTTPS_PROXY --build-arg http_proxy=$HTTPS_PROXY --build-arg HTTPS_PROXY=$HTTPS_PROXY --build-arg https_proxy=$HTTPS_PROXY"
for d in collector brain guard web; do docker build -q $P -t syspet-$d $d >/dev/null; done
docker compose down -v >/dev/null 2>&1
docker compose up -d 2>&1 | tail -1
O=/tmp/run2; rm -rf $O; mkdir -p $O
log(){ echo "- $(date '+%F %T') $*" | tee -a $O/diary.md; }
shot(){ node /tmp/shot/shoot.js "http://localhost:8080/${2:-}" "$O/$1.png" 2500 1280 ${3:-1000} >> $O/browser-console-check.log 2>&1; mood=$(curl -s localhost:8080/data/current.json | python3 -c 'import json,sys; print(json.load(sys.stdin)["mood"])'); log "screenshot $1.png, mood in current.json: $mood"; }
{ echo "\$ whoami; hostname; nproc"; whoami; hostname; nproc; } > $O/terminal.txt
log "stack up with the new thresholds; idle for 6 minutes, no screenshots"
sleep 370
shot 01-idle-6min-expect-sleeping
log "CPU: $(nproc) x yes for 90 s"
pids=(); for _ in $(seq $(nproc)); do yes > /dev/null & pids+=($!); done
sleep 60; shot 02-cpu-60s-expect-tired
sleep 30; kill "${pids[@]}"; log "CPU: killed yes"
sleep 120; shot 03-cool-down-2min
log "zombie: 'bash -c \"sleep 1 & exec sleep 45\"' leaves 1 zombie for ~45 s"
bash -c 'sleep 1 & exec sleep 45' &
sleep 25; shot 04-zombie-25s-expect-feverish
sleep 25; log "zombie gone"
log "port: python3 -m http.server 9999 (listens on 0.0.0.0) for 30 s"
timeout 30 python3 -m http.server 9999 >/dev/null 2>&1 &
sleep 22; shot 05-new-port-expect-scared
sleep 15
shot 06-report report.html 1400
shot 07-faces faces.html 1300
docker compose exec -T collector cat /data/history.csv > $O/history.csv
docker compose exec -T collector cat /data/alerts.log > $O/alerts.log
docker compose exec -T collector cat /data/events.log > $O/events.log
docker compose logs --no-color > $O/docker-compose-logs.txt 2>&1
log "hungry rule check (collector script alone, DISK_HUNGRY=90 so 86% free counts as hungry)"
rm -rf /tmp/hg; (DATA_DIR=/tmp/hg INTERVAL=1 DISK_HUNGRY=90 timeout 4 bash collector/collect.sh > $O/hungry-rule-check.txt 2>&1); cat /tmp/hg/history.csv >> $O/hungry-rule-check.txt
log "ALL DONE"
