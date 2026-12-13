#!/usr/bin/env bash
# Harness used by Claude to run the stress diary in the cloud sandbox (not part of the repo).
set -u
cd /home/user/syspet
(sudo -n dockerd > /tmp/dockerd2.log 2>&1 &)
for i in $(seq 30); do docker info >/dev/null 2>&1 && break; sleep 1; done
P="--network host --build-arg HTTP_PROXY=$HTTPS_PROXY --build-arg http_proxy=$HTTPS_PROXY --build-arg HTTPS_PROXY=$HTTPS_PROXY --build-arg https_proxy=$HTTPS_PROXY"
for d in collector brain guard web; do docker build -q $P -t syspet-$d $d >/dev/null; done
docker compose down -v >/dev/null 2>&1
docker compose up -d
mkdir -p /tmp/shots
# screenshot loop
( while true; do t=$(date +%H%M%S); node /tmp/shot/shoot.js http://localhost:8080/ /tmp/shots/pet-$t.png 2500 1280 1000 >> /tmp/shots/shots.log 2>&1; sleep 12; done ) &
SHOTS=$!
echo "$(date '+%F %T') idle baseline: 6 minutes, nothing running" | tee /tmp/run.log
sleep 360
echo "$(date '+%F %T') starting tools/stress.sh" | tee -a /tmp/run.log
{ echo "\$ whoami; hostname; uname -a"; whoami; hostname; uname -a; echo "\$ MEM_MB=8000 bash tools/stress.sh"; } > /tmp/stress-terminal.txt
MEM_MB=8000 bash tools/stress.sh >> /tmp/stress-terminal.txt 2>&1
echo "$(date '+%F %T') stress done, 2 more minutes to calm down" | tee -a /tmp/run.log
sleep 120
kill $SHOTS
node /tmp/shot/shoot.js http://localhost:8080/report.html /tmp/shots/report-final.png 2500 1280 1400 >> /tmp/shots/shots.log 2>&1
docker compose logs --no-color > /tmp/compose-logs.txt 2>&1
docker compose exec -T collector cat /data/history.csv > /tmp/history.csv
docker compose exec -T collector cat /data/alerts.log > /tmp/alerts.log
docker compose exec -T collector sh -c 'cat /data/events.log' > /tmp/events.log
echo "$(date '+%F %T') ALL DONE" | tee -a /tmp/run.log
