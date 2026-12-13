# Bug stories

These are real problems met on 2026-12-13 while Claude (AI) built and ran SysPet in
its cloud sandbox (host `vm`). Each one links to the real output that showed it.
The project sheet asks for 3 bug stories per team: members should add their own
as they hit problems on their machines.

## Bug 1: the pet kept getting a "fever" for 5 seconds at a time

- **What we saw:** in stress-diary run 1 the alerts table filled with pairs like
  `the pet has a fever: 8 zombie processes` followed 5 s later by
  `back to normal: feverish is over`: 20+ alerts in 14 minutes, while nothing was wrong.
  Proof: `stress-diary/run1-cloud-sandbox/alerts.log`, screenshots `01-idle-happy.png`
  (alert table) and `07-last-hour-report.png`.
- **What we thought:** a broken zombie counter in `count_zombies` (the `sed 's/.*) //'` part).
- **What it really was:** the count was right. The headless browser taking screenshots
  every 12-15 s started short-lived child processes; for a moment each one is a
  zombie until its parent reaps it. `awk` over `history.csv` showed the longest run of
  readings with zombies > 0 was **1 reading**. A single reading is not a fever.
- **The fix:** `ZOMBIE_SUSTAIN`: zombies must stay for 3 readings in a row
  (commit "Senses: zombies must stay for ZOMBIE_SUSTAIN readings..."). Checked in
  run 2: a zombie that lived 45 s made the pet feverish, and no short ones did.

## Bug 2: the pet was scared 57 % of the time

- **What we saw:** the guard dog reported `new listening port tcp:37759`, `tcp:39539`,
  `tcp:43899`... every 15 s. The pet was `scared` in 96 of 167 readings, so during the
  CPU test it showed scared instead of tired. Proof: `run1-cloud-sandbox/events.log`,
  screenshot `02-cpu-stress-scared-instead-of-tired.png`.
- **What we thought:** something was really scanning or opening ports on the machine.
- **What it really was:** the same headless browser. Every screenshot starts Chrome
  with a DevTools port on a random high port bound to `127.0.0.1`. Those ports can't be
  reached from outside the machine and change every time.
- **The fix:** `check_ports` skips sockets bound only to loopback (`127.x`, `::1`)
  (commit "Guard dog: ignore listening ports bound only to loopback"). A server on
  `0.0.0.0:9999` is still reported, checked in run 2.

## Bug 3: the Docker images would not build

- **What we saw:** `apk add` failed with `DNS lookup error`, then `Permission denied`,
  `unable to select packages`, exit code 4. Full text: `bugs/bug3-alpine-apk-error.txt`.
- **What we thought:** a wrong package name in the Dockerfile (Alpine renamed
  `procps` to `procps-ng`).
- **What it really was:** the sandbox's network only allows some hosts, and the Alpine
  package mirror `dl-cdn.alpinelinux.org` is not one of them (the proxy answered 403).
  The Dockerfile was fine; the machine just could not download Alpine packages.
- **The fix:** the images now start `FROM ubuntu:24.04` and install with `apt-get`,
  whose mirror is reachable. Ubuntu is also what the labs use, so the commands inside
  the containers are the same as in Labs 01-05. Images are bigger (about 120 MB).
  On a normal home network the Alpine version would probably have worked.

## Also found (smaller)

- **`temperature NAC`:** the first fever message printed `${temp}C` even when there is
  no sensor (`temp` = `NA`). Fixed before the first commit: the message now names the
  zombie count when there is no sensor.
- **`LOAD_TIRED=1.5` could never fire:** at 100 % CPU on all 4 cores the load per core
  peaked at 0.92 (`run1-cloud-sandbox/analysis.txt`). Lowered to 0.8 (DESIGN.md B).
- **`SLEEP_CPU=5` meant the pet could never sleep:** idle readings had p95 8 %.
  Raised to 10.
