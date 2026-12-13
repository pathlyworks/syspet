# Run 1: stress diary in Claude's cloud sandbox (2026-12-13, 10:15-10:30)

**Machine:** host `vm`, user `root`, Linux 6.18, 4 cores, 16 GB RAM, 252 GB disk, no
temperature sensor. This is the sandbox Claude (AI) runs in, **not a team member's computer**.
**Settings:** the first-version thresholds (CPU_TIRED 70, LOAD_TIRED 1.5, ZOMBIE_FEVER 3, SLEEP_CPU 5).

| Time | Step | Command |
|---|---|---|
| 10:15:48-10:21:47 | idle baseline | nothing (headless browser screenshots every ~15 s) |
| 10:21:48-10:23:48 | CPU | 4 x `yes > /dev/null &`, then `kill` |
| 10:23:49-10:25:47 | cool-down | nothing |
| 10:25:48-10:26:48 | disk | `fallocate -l 1G big.tmp`, then `rm` |
| 10:26:48-10:27:52 | memory | `python3` holds 8000 MB (MEM_MB=8000) |

Files:
- `stress-terminal.txt`: the terminal output of `tools/stress.sh`, with `whoami`/`hostname`
- `diary.md`: the diary file the script wrote
- `history.csv`, `alerts.log`, `events.log`, `docker-compose-logs.txt`: copied out of the containers after the run
- `phases.txt` + `analysis.txt`: `bash tools/analyze.sh history.csv phases.txt 4`
- `screenshots/`: the live page during each step (hostname `vm` at the top right). 56 were
  taken; 7 are kept. `browser-console-check.log` lists every screenshot and its JS errors
  (only the first one, before any data existed, had 404s).
- `harness-run_stress.sh`: the script Claude used to drive the run and the screenshots

**Results:** CPU went to 96.8 % mean (tired fired at 10:21:55, the brain became worried at
10:22:20); disk free went from 86 % to 85 %; memory went from 3 % to 53 %.
**Problems this run found:** the pet was *scared* in 96 of 167 readings and had a 5-second
fever 20+ times. Both came from the screenshot browser (bug stories 1 and 2), so the
screenshots after 10:20 show *scared* instead of the expected mood. The thresholds were
then recalculated from `analysis.txt` (DESIGN.md section B).
