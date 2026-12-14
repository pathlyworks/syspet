# SysPet: your computer has feelings

SysPet turns the health of your machine into a creature on a web page. It is
happy when the machine is healthy, tired when the CPU works hard, hungry when the
disk fills up, feverish when it gets hot, scared after a security event, worried
when the brain predicts trouble, and asleep when nothing is happening.

OS Lab, Project 12th (AASTMT, College of Computing and IT).

## Team and owners

| Part | Folder | Branch | Owner | Faces drawn |
|---|---|---|---|---|
| The senses (collect and log) | `collector/` | `senses` | TODO | TODO |
| The face and skeleton (web, compose, README) | `web/`, `docker-compose.yml` | `face` | TODO | TODO |
| The brain (prediction) | `brain/` | `brain` | TODO | TODO |
| The guard dog (security checks) | `guard/` | `guard-dog` | TODO | TODO |

Creature: **Dubdub**, a little bear cub (not registered with the TA yet). The
current drawings of all seven faces were made by Claude (AI) as a first proposal, see
`AI_LOG.md`. The sheet requires every member to draw at least one face: replace the
`face`, `ears`, `arms` or `extra` of your mood in `web/creature.js` (or improve the SVG in `draw()`) and put your name in the "Faces drawn" column.
See all seven at http://localhost:8080/faces.html.

## Run it

Run every command in an **Ubuntu (WSL) terminal**, not in Windows Command Prompt.

### Option A: with Docker (what the project sheet asks for in the demo)

```bash
docker compose up --build        # start; leave this terminal open
```

Then open http://localhost:8080. The last-hour report is at http://localhost:8080/report.html.
Stop with Ctrl+C, then `docker compose down` (add `-v` to delete the history too).
Watch the screen alerts: `docker compose logs -f`.

### Option B: without Docker

Needs only bash, awk, ps, ss and python3 (`sudo apt install -y gawk procps iproute2 python3`).

```bash
./syspet.sh start     # starts collector, brain, guard dog and the web page on :8080
./syspet.sh logs      # the screen alerts (Ctrl+C leaves the logs, SysPet keeps running)
./syspet.sh status    # what is running
./syspet.sh stop      # stop everything
./syspet.sh reset     # stop and delete the history, alerts and baselines
```

The same scripts and `syspet.conf` are used. Data goes to `web/data/`.
The project sheet still requires `docker compose up` to work for the demo, so keep Option A ready.

### Make the pet change mood (demo)

Open a **second** Ubuntu terminal. Wait 1 minute after starting so the brain has learned.

| Mood | Do this | Seen after | Back to happy |
|---|---|---|---|
| tired | `for i in $(seq $(nproc)); do yes > /dev/null & done` | ~10 s | `killall yes` |
| worried | keep the `yes` load for 1-2 min, then `killall yes` | right after the kill | by itself after 3 min (`WORRIED_HOLD_MINUTES`) |
| feverish | `bash -c 'sleep 1 & exec sleep 60' &` (makes a zombie for 60 s) | ~15 s | by itself after 60 s |
| scared | `python3 -m http.server 9999` | up to 15 s | Ctrl+C, then by itself after 3 min (`SCARED_MINUTES`) |
| hungry | `sed -i 's/^DISK_HUNGRY=.*/DISK_HUNGRY=100/' syspet.conf`, then restart (A: `docker compose up -d --force-recreate collector`, B: `./syspet.sh stop; ./syspet.sh start`) | ~5 s | set it back to 15 and restart the same way |
| sleeping | do nothing for 5 minutes | 5 min | any work |

Priority when two moods are true: scared > feverish > hungry > tired > worried > sleeping > happy.
That is why worried only shows once the CPU calms down: while `yes` runs, tired wins.

## How it fits together

```
 your computer                     pet-data volume                  browser
 /proc /sys df  --> collector -->  history.csv, current.json  -->  web (nginx :8080)
                                   alerts.log, alerts.json          index.html  (live pet)
 history.csv    --> brain     -->  prediction.json                  report.html (last hour)
 auth.log, ss,
 ps, /etc       --> guard     -->  guard.json, events.log
```

All settings and thresholds are in `syspet.conf`. Compose loads that file into every service.

| Service | What it does | Main file |
|---|---|---|
| collector | Every `INTERVAL` s reads CPU (`/proc/stat`), load (`/proc/loadavg`), memory (`/proc/meminfo`), disk (`df`), network (`/proc/net/dev`), temperature (`/sys/class/thermal`) and zombie processes; appends a line to `history.csv`; picks the mood; writes an alert to the screen and `alerts.log` when a rule switches on or off | `collector/collect.sh` |
| brain | Every 30 s: moving average + least-squares trend over the last 10 minutes, projected 30 minutes ahead. Sets `worried` and gives the reason | `brain/brain.sh` |
| guard | Every 15 s: new failed logins in `auth.log`, new listening ports (`ss -tuln`), unknown processes above `PROC_CPU_LIMIT`% CPU (`ps`), changed files (`sha256sum`). Any event makes the pet scared for `SCARED_MINUTES` | `guard/guard.sh` |
| web | nginx serving the page; JavaScript reads the JSON files every 2 s | `web/app.js`, `web/report.js` |

Mood priority when several rules are on: scared > feverish > hungry > tired > worried > sleeping > happy.

### Security of the containers

- Every container runs as a normal user (uid 1000 `ubuntu`, or 101 for nginx), never root.
- `read_only: true`: the container's own file system cannot be changed; only `/data` and `/tmp` are writable.
- `cap_drop: [ALL]` and `no-new-privileges`.
- The host's `/`, `/etc` and `/var/log` are mounted read-only. The brain has no network at all.
- `collector` and `guard` use `network_mode: host` and `pid: host` because they must see the host's network counters, ports and processes, not the container's own.

## Testing one script without Docker

```bash
DATA_DIR=/tmp/pet bash collector/collect.sh          # Ctrl+C to stop
DATA_DIR=/tmp/pet bash brain/brain.sh --once
DATA_DIR=/tmp/pet WATCH_FILES=/etc/hosts AUTH_LOG=/var/log/auth.log bash guard/guard.sh --once
```

## Minimum version checklist

- [x] 1. a collector writes one log line every N seconds
- [x] 2. a web page in HTML, CSS and JS shows the face, live numbers and the last 5 alerts
- [x] 3. an alert when a threshold is crossed (screen + `alerts.log`)
- [x] 4. the brain prints a prediction with a reason
- [x] 5. at least 2 guard-dog checks (there are 4)
- [x] 6. `docker compose up` works on a clean machine
- [x] 7. an HTML report of the last hour, styled with CSS (`report.html`: chart, summary table, mood time, alerts)

Bonus done: sound on mood change, the page changes with the time of day, a "habit" bubble when the network is busy, a "worst moment" in the report.

## Evidence

- `evidence/stress-diary/run1-cloud-sandbox/`: first real run (idle, CPU, disk, memory), raw `history.csv`, alerts, logs, screenshots, `analysis.txt`
- `evidence/stress-diary/run2-verification/`: second run with the new thresholds, every mood checked live
- `evidence/bug-stories.md`, `evidence/decisions.md`, `evidence/screenshots/`
- `evidence/STATUS.md`: what is done, what was tested, and what only the team can still do

Both runs were made by Claude in a cloud sandbox (host `vm`), not on a member's computer.

## Still to do by the team

See `evidence/STATUS.md` for the full list. In short:

- [ ] Register the creature with the TA; every member redraws at least one face
- [ ] Fill in the owners above
- [ ] Every member runs `tools/stress.sh` on their OWN machine, with screenshots showing username and hostname, then `tools/analyze.sh`; check the thresholds still hold
- [ ] Measure the three thresholds marked "not measured" in DESIGN.md (disk, temperature, network)
- [ ] Rewrite `evidence/decisions.md` in your own words; add your own bug stories
- [ ] Git: push to GitHub/GitLab, share with the TA, keep working in branches with reviewed pull requests; the sheet wants 15+ commits over 3+ weeks
- [ ] Fill in "What we kept / changed" in `AI_LOG.md`
