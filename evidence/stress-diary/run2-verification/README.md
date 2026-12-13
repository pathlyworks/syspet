# Run 2: verification with the new thresholds (2026-12-13, 10:33-10:45)

Same sandbox as run 1 (`vm`, 4 cores, not a member's computer), after the two bug fixes
and the new thresholds (CPU_TIRED 50, LOAD_TIRED 0.8, SLEEP_CPU 10, ZOMBIE_FEVER 1 for 3 readings).
Screenshots were only taken at the moments below, not every 15 s.

| Time | Step | Expected | Mood in `current.json` | Screenshot |
|---|---|---|---|---|
| 10:33:17-10:39:31 | idle 6 min | sleeping | **sleeping** | `01-idle-6min-expect-sleeping.png` |
| 10:39:31-10:41:06 | 4 x `yes` for 90 s | tired | **tired** (alert 10:39:35, back to normal 10:41:11) | `02-cpu-60s-expect-tired.png` |
| 10:43:10 | 2 min after the CPU test | | **worried** (the brain still saw the rising trend) | `03-cool-down-2min.png` |
| 10:43:10-10:43:58 | 1 zombie for 45 s (`bash -c 'sleep 1 & exec sleep 45'`) | feverish | **feverish** (alert 10:43:22, after 3 readings) | `04-zombie-25s-expect-feverish.png` |
| 10:44:03-10:44:33 | `python3 -m http.server 9999` on 0.0.0.0 | scared | **scared** (guard event 10:44:04) | `05-new-port-expect-scared.png` |
| 10:44:48 | report page | | | `06-report.png` |
| 10:44:51 | all faces page | | | `07-faces.png` |
| 10:44:52 | hungry rule | hungry | **hungry** | `hungry-rule-check.txt` |

- **Happy** was the mood in 59 of 137 readings (start of the run and between tests).
- **Hungry** could not be reached for real: the disk has 86 % free. The rule was checked by
  running `collector/collect.sh` alone with `DISK_HUNGRY=90` for 4 seconds
  (`hungry-rule-check.txt`). This only proves the rule and the alert work, not the threshold.
- **Only 6 alerts in 12 minutes, all expected** (`alerts.log`), compared with 50+ in run 1. No
  false fevers: short-lived zombies (5 at 10:40:36 and 8 at 10:44:48, both while a
  screenshot was being taken) lasted one reading each and were ignored, while the real
  zombie lasted 9 readings. No loopback-port events.
- No JavaScript errors on any page (`browser-console-check.log`).
- Worried lasted 28 readings (about 2.5 min) after the CPU test: the 10-minute window still
  contained the rising edge. The team may want a shorter `BRAIN_WINDOW`; that is a design choice.

Files: `diary.md` (times written during the run), `terminal.txt`, `history.csv`, `alerts.log`,
`events.log`, `docker-compose-logs.txt`, `harness-run2.sh` (the driver script).
