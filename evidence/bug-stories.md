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

## Bug 4: two false alarms at start-up on a team member's WSL laptop

- **What we saw:** the first run on a member's own machine (WSL Ubuntu, `saif@DESKTOP-1539U3I`,
  2026-12-13 12:40 local time) printed `new listening port tcp:8080` and then
  `unknown process 'ps' (pid 3427) uses 100% CPU`, and the pet was scared for 4 minutes.
  Proof: `bugs/bug4-wsl-startup-false-alarms.png` (screenshot from the member).
- **What we thought:** the loopback fix from bug 2 was not working on WSL.
- **What it really was:** two different things, both about SysPet watching itself.
  (1) Port 8080 is our own web page. The guard saves its port baseline the first time it runs,
  and the web container started listening a few seconds later, so 8080 looked new.
  (2) `ps` reports %CPU as CPU time divided by the process's whole life. The `ps` command
  had only lived a few milliseconds, all of them busy, so it showed 100 %.
- **The fix:** `IGNORE_PORTS=tcp:8080` (our own ports) and `PROC_MIN_AGE=5`: a process must be
  at least 5 seconds old (`ps -o etimes`) before its CPU % counts. A real `yes` that is 8 s
  old is still reported (tested), and a server on port 9999 is still reported.

## Bug 5: "worried" never showed on a member's WSL laptop

- **What we saw (member, WSL Ubuntu, 4 cores, 2026-12-14):** with `yes` running the brain
  predicted trouble, but the pet stayed tired. After `killall yes` it STAYED tired, because the
  1-minute load (5.38 on 4 cores) was still above `LOAD_TIRED`, and when the load finally fell
  the brain had calmed down too. Worried was never on screen.
- **What we thought:** the brain was broken.
- **What it really was:** three things. (1) Worried has a lower priority than tired, so it is
  hidden while the CPU works. (2) The load average is a slow 1-minute average: it kept the pet
  "tired" for about a minute after the work stopped. (3) The brain's warning only lasted until
  its next prediction, so there was no moment where worried could win.
  While testing the fix we found a fourth (Claude, cloud sandbox, 16:07): on an idle machine a
  single 7 % blip made the brain predict "1 % rising to 94 % in 30 min", a false worry.
- **The fix:** tired now needs the CPU to be busy (load only counts while the CPU is at least
  half of `CPU_TIRED`); the collector stays worried `WORRIED_HOLD_MINUTES=3` after the brain's
  last warning; the brain only worries when the last minute's CPU average is at least half of
  `CPU_TIRED`. Also: fever now uses zombies on every machine (WSL has no sensor that works the
  same everywhere), and a port that closes and opens again is reported again.
- **Proof:** `stress-diary/run3-moods-native/mood-every-5s.log`: tired at 16:09:21 (`yes` on
  all cores), the brain worried at 16:10:08, `killall yes` at 16:10:58, worried on screen at
  16:11:03 until 16:12:49; feverish at 16:12:49 (zombie); scared at 16:13:39; the same port
  9999 reported again at 16:14:53.

## Also found (smaller)

- **`temperature NAC`:** the first fever message printed `${temp}C` even when there is
  no sensor (`temp` = `NA`). Fixed before the first commit: the message now names the
  zombie count when there is no sensor.
- **`LOAD_TIRED=1.5` could never fire:** at 100 % CPU on all 4 cores the load per core
  peaked at 0.92 (`run1-cloud-sandbox/analysis.txt`). Lowered to 0.8 (DESIGN.md B).
- **`SLEEP_CPU=5` meant the pet could never sleep:** idle readings had p95 8 %.
  Raised to 10.
