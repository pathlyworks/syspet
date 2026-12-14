#!/bin/bash
cd /home/user/syspet
OUT=/tmp/test2.log; : > $OUT
m() { echo "$(date +%T) $1 mood=$(grep -o '"mood": *"[a-z]*"' web/data/current.json | cut -d'"' -f4) cpu=$(grep -o '"cpu": *[0-9]*' web/data/current.json | grep -o '[0-9]*$') disk_free=$(grep -o '"disk_free": *[0-9]*' web/data/current.json | grep -o '[0-9]*$')" >> $OUT; }
./syspet.sh reset >/dev/null 2>&1
sed -i 's/^DISK_HUNGRY=15 /DISK_HUNGRY=100 /' syspet.conf
./syspet.sh start >/dev/null
sleep 15; m "hungry-test(DISK_HUNGRY=100)"
./syspet.sh stop >/dev/null
sed -i 's/^DISK_HUNGRY=100 /DISK_HUNGRY=15 /' syspet.conf
grep '^DISK_HUNGRY' syspet.conf >> $OUT
cp run/collector.log /tmp/hungry-collector.log
./syspet.sh start >/dev/null
for i in $(seq 1 36); do sleep 10; m "idle-test"; done
cp run/collector.log /tmp/idle-collector.log
./syspet.sh stop >/dev/null
echo DONE >> $OUT
