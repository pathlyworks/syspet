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

Creature: **TODO name** (registered with the TA on TODO date). Faces and sentences live in `web/creature.js`.

## Run it

You need Docker with Compose, on Ubuntu, Kali, WSL or a VM.

```bash
docker compose up --build
```

Then open http://localhost:8080. The last-hour report is at http://localhost:8080/report.html.

Make the pet change mood (demo):

```bash
for i in $(seq $(nproc)); do yes > /dev/null & done   # pet gets tired within ~10 s
killall yes                                          # back to happy
python3 -m http.server 9999                          # new listening port: the pet gets scared
```

Stop with `docker compose down` (add `-v` to delete the history too).

Watch the screen alerts: `docker compose logs -f`. Read the files directly:
`docker compose exec collector tail /data/history.csv /data/alerts.log`.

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

## Still to do by the team

- [ ] Register the creature, then replace the name, faces and sentences in `web/creature.js` with your own drawings
- [ ] Fill in the owners above
- [ ] Run `tools/stress.sh` on every member's machine and set the thresholds in `syspet.conf` from your numbers (DESIGN.md)
- [ ] Evidence pack: stress diary with screenshots, 3 bug stories, decision log (`evidence/`)
- [ ] Git: one branch per part, pull requests reviewed by another member, 15+ commits over 3+ weeks
- [ ] Keep `AI_LOG.md` honest and up to date
