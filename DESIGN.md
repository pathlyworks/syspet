# SysPet design choices

These are the five team decisions from section 4 of the project sheet. The values
below are the STARTING point the code uses today. Change them after your stress
tests, and let Git show the history of the change.

## A. Log format

CSV with a header line, one line every `INTERVAL` seconds (5 s), in `history.csv`:

```
epoch,time,cpu,load1,mem,disk_used,disk_free,rx_kbs,tx_kbs,temp,zombies,mood
1797155953,2026-12-13 09:59:13,3,0.53,41,63,37,2,0,NA,0,happy
```

- `epoch` first, so the brain can do maths on time without parsing dates; `time` for humans.
- Comma separator: `awk -F,` reads it, and the browser report parses it in a few lines.
- `temp` is `NA` when there is no sensor (VM, WSL).
- `alerts.log` uses a pipe: `time|level|source|message` (messages can contain commas).

## B. Thresholds (from our stress diary)

| Rule | Setting | Start value | Our measurement (TODO) |
|---|---|---|---|
| Tired | `CPU_TIRED` CPU % | 70 | idle CPU = ?%, `yes` x cores = ?% |
| Tired | `LOAD_TIRED` load per core | 1.5 | |
| Hungry | `DISK_HUNGRY` free % | 15 | free disk = ?%, after 1 GB file = ?% |
| Feverish | `TEMP_FEVER` °C | 80 | idle temp = ?, under stress = ? |
| Feverish (VM) | `ZOMBIE_FEVER` zombies | 3 | |
| Sleeping | `SLEEP_CPU` % for `SLEEP_MINUTES` | 5 % for 5 min | |
| Scared | `SCARED_MINUTES` after an event | 3 | |

Write one sentence per row, e.g. "our CPU idles at 8%, so tired starts at 70%".

## C. Personality

TODO: name, the way it talks (sentences in `web/creature.js`), and one habit.
The code already shows a habit bubble when the network is above `NET_BUSY_KBS`.

## D. Extra metric

Number of zombie processes (state `Z` in `/proc/<pid>/stat`). In a VM without a
temperature sensor, `ZOMBIE_FEVER` or more zombies makes the pet feverish instead.

## E. Report style

`report.html`: a line chart (CPU, memory, disk over the last hour, drawn on a
`<canvas>`), a min / average / max table, a bar per mood showing how much of the
hour the pet spent in it, the worst moment, and the alerts of the hour.
