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

### Where the numbers come from

Only **one** machine has been measured so far: stress-diary run 1 in Claude's cloud
sandbox, host `vm`, 4 cores, 16 GB RAM, 252 GB disk, no temperature sensor
(`evidence/stress-diary/run1-cloud-sandbox/`). The idle baseline includes the load of
the headless browser that took screenshots every 12-15 s, so it is a little busier
than a truly idle machine. **No team member's own computer has been measured yet.**
Each member should run `bash tools/stress.sh`, then `bash tools/analyze.sh` on the
result, and the team should check these thresholds still hold on every machine.

Measured (from `analysis.txt`, 5-second readings):

| Phase | Readings | CPU % mean / p95 / max | Load per core mean / p95 / max | Mem % max | Disk free % mean |
|---|---|---|---|---|---|
| Idle (6 min) | 63 | 2.7 / 8 / 9 | 0.07 / 0.23 / 0.27 | 4 | 86.0 |
| CPU, 4 x `yes` (2 min) | 24 | 96.8 / 100 / 100 | 0.60 / 0.91 / 0.92 | 3 | 86.0 |
| Cool-down after CPU (2 min) | 23 | 4.0 / 9 / 29 | 0.42 / 0.71 / 0.84 | 3 | 86.0 |
| Disk, 1 GB file (1 min) | 13 | 2.8 / 8 / 8 | 0.17 / 0.23 / 0.24 | 4 | 85.2 |
| Memory, 8000 MB (1 min) | 13 | 4.3 / 7 / 28 | 0.11 / 0.15 / 0.17 | 53 | 86.0 |

### How each threshold was calculated

| Setting | Value | Calculation | Why it fits |
|---|---|---|---|
| `CPU_TIRED` | **50** | halfway between idle p95 (8) and CPU-stress mean (96.8) = 52.4, rounded down to 5 | Idle never passed 9 %, the cool-down never passed 29 %, so no false "tired"; full load is far above it |
| `LOAD_TIRED` | **0.8** per core | cool-down p95 (0.71) rounded up to 0.1 | Load is a 1-minute average that keeps rising after the stress stops. 0.8 is above where the cool-down sat 95 % of the time, but sustained full load reaches it (p95 0.91). Since 14 Dec the load only counts while the CPU is also at least `CPU_TIRED`/2 busy: on a member's WSL laptop the load (5.38 on 4 cores) kept the pet tired after `killall yes` (bug story 5) |
| `SLEEP_CPU` | **10** | idle p95 (8) + 2 | 95 % of idle readings are under it; the longest idle run under 10 % was 63 readings (5 min 15 s) |
| `SLEEP_MINUTES` | **5** | longest measured idle run is 5 min 15 s | 5 minutes is reachable on an idle machine; shorter would make the pet sleep during short pauses |
| `ZOMBIE_FEVER` | **1** | sustained zombies seen while idle: 0 | 152 of 167 readings had 0 zombies; any zombie that STAYS is abnormal |
| `ZOMBIE_SUSTAIN` | **3** readings (15 s) | longest run of readings with zombies > 0 was 1 | 5-8 short-lived zombies appeared and were gone by the next reading. 3 readings is 3 times the longest normal run |
| `DISK_HUNGRY` | 15 % free | **not measured** | The 1 GB file moved free space by about 1 point on a 252 GB disk (86 to 85 %), so this test cannot show where trouble starts. 15 % is a policy value until a member with a smaller disk measures it |
| `TEMP_FEVER` | 80 °C | **not measured** | The sandbox has no temperature sensor (`temp` = NA). A member on real hardware must record idle and stress temperatures |
| `PROC_CPU_LIMIT` | 80 % | partly measured | The stress processes measured 98-100 % CPU (`yes`, and `python3` at 97.9 % while allocating), so 80 % catches a single busy process. `yes` is allowed because it is our own test tool |
| `NET_BUSY_KBS` | 500 KB/s | **not measured** | The sandbox network stayed at 0-27 KB/s; no network test was run |
| `WORRIED_HOLD_MINUTES` | 3 | design choice, same as `SCARED_MINUTES` | Worried has a lower priority than tired, so while the load runs it is hidden. Holding it 3 min after the brain's last warning makes it visible once the load stops (bug story 5) |
| `SCARED_MINUTES` | 3 | design choice | Long enough to see on the page and in a screenshot after one event |

Memory has no mood rule, so the memory test is shown in the numbers and report only
(it went from 3 % to 53 %).

## C. Personality

**Dubdub**, a little bear cub. Its ears and arms are its body language: ears up and
paws down when happy, ears drooping and sweating when tired, paws on its grumbling
tummy when hungry, steaming when feverish, ears flat and hands in the air when
scared, scratching its head when worried and hugging its tummy while hibernating.
It talks about honey, its cave and hibernation ("my honey pot is empty"). Habit: it
hiccups (`*hic!*`) when the network is busy. All drawings and sentences are in
`web/creature.js`; all seven moods are visible at once on `faces.html`.

The drawings are an AI first proposal (see AI_LOG.md). The project sheet requires
every member to draw at least one face, and the name must be registered with the TA.

## D. Extra metric

Number of zombie processes (state `Z` in `/proc/<pid>/stat`). `ZOMBIE_FEVER` or more
zombies for `ZOMBIE_SUSTAIN` readings in a row make the pet feverish, with or without a
temperature sensor (see bug story 1 for why it must last). A temperature at or above
`TEMP_FEVER` also makes it feverish where a sensor exists.

## E. Report style

`report.html`: a line chart (CPU, memory, disk over the last hour, drawn on a
`<canvas>`), a min / average / max table, a bar per mood showing how much of the
hour the pet spent in it, the worst moment, and the alerts of the hour.
