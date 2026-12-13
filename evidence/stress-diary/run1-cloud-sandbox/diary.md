# Stress diary: root@vm, 2026-12-13
Machine: Linux 6.18.44-fc-v1607, 4 cores, 16087 MB RAM

## Experiment 1: CPU
- 2026-12-13 10:21:48 start: 4 x 'yes > /dev/null &' (one per core) for 2 minutes
- 2026-12-13 10:23:48 stop: killed 8678 8679 8680 8681

## Experiment 2: Disk
- 2026-12-13 10:25:48 start: fallocate -l 1G big.tmp
/dev/vda        252G   11G   59G  15% /
- 2026-12-13 10:26:48 stop: deleted big.tmp

## Experiment 3: Memory
- 2026-12-13 10:26:48 start: python3 holds 8000 MB of RAM for 60 s
- 2026-12-13 10:27:52 stop: python3 exited, RAM released

Now copy the matching lines from history.csv into this file:
  docker compose exec collector awk -F, '$1 >= START_EPOCH && $1 <= END_EPOCH' /data/history.csv
