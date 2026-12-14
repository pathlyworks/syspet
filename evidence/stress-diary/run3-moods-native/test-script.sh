#!/bin/bash
# Real mood test, native mode. Logs time, phase and mood every 5 s.
cd /home/user/syspet
./syspet.sh reset >/dev/null 2>&1
./syspet.sh start
OUT=/tmp/moodtest.log; : > $OUT
phase=start
watch() { while true; do echo "$(date +%T) phase=$phase mood=$(grep -o '"mood": *"[a-z]*"' web/data/current.json 2>/dev/null | cut -d'"' -f4) $(grep -o '"worried": *[a-z]*' web/data/prediction.json 2>/dev/null) cpu=$(grep -o "\"cpu\": *[0-9]*" web/data/current.json | grep -o "[0-9]*$")" >> $OUT; sleep 5; done; }
watch & W=$!
sleep 70
phase=yes; for i in $(seq $(nproc)); do yes > /dev/null & done
sleep 100
phase=killall; killall yes
sleep 100
phase=zombie; bash -c 'sleep 1 & exec sleep 45' &
sleep 50
phase=port; python3 -m http.server 9999 >/dev/null 2>&1 & P=$!
sleep 40; kill $P
phase=after-port; sleep 35
phase=port2; python3 -m http.server 9999 >/dev/null 2>&1 & P=$!
sleep 40; kill $P
kill $W
cp run/*.log /tmp/ 
./syspet.sh stop
echo DONE >> $OUT
