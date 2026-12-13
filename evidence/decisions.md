# Decision log

For each main component: the options, the choice and why.

**Honesty note:** every choice below was made by Claude (AI) while building the first
version on 2026-12-13, and the "why" is Claude's reasoning. The project sheet asks for
this log "in your own words": each owner should read their part, keep or change the
choice, and rewrite the reason in their own words before submitting.

## Senses: how to measure CPU
- Options: `top -bn1`; the difference between two readings of `/proc/stat`; `mpstat`.
- Choice: `/proc/stat`, read every `INTERVAL` seconds, usage = 1 - idle delta / total delta.
- Why: `top -bn1` starts a whole program each time and its first sample is unreliable;
  `mpstat` needs the `sysstat` package. `/proc/stat` is just a file read and was covered in the labs.

## Senses: log format
- Options: pipe-separated; CSV with a header; JSON lines.
- Choice: CSV with a header for `history.csv`; pipe-separated for `alerts.log`.
- Why: `awk -F,` and the browser can both read CSV in a few lines, and the header
  documents the columns. Alert messages contain commas, so alerts use `|`.

## Senses: when to alert
- Options: alert on every reading above a threshold; alert only when a rule switches on or off.
- Choice: only on a change (the `WAS` array in `collect.sh`).
- Why: one alert every 5 s during a stress test would push every useful alert out of the "last 5".

## Brain: prediction method
- Options: moving average only; linear trend only; moving average + trend.
- Choice: moving average of the last 10 minutes + least-squares slope x 30 minutes.
- Why: in run 1 the CPU jumped from ~3 % to ~100 % in one reading. A moving average
  alone reacts slowly; a trend alone overreacts to one spike. Together, the brain became
  `worried` 30 s after the CPU test started and calmed down about 3.5 min after it ended
  (`run1-cloud-sandbox/alerts.log`, 10:22:20 and 10:27:18). For the disk, a trend is the
  natural model: disks fill steadily.

## Guard dog: which checks
- Options: failed logins; new listening ports; unknown high-CPU processes; changed
  files (sha256sum); USB devices.
- Choice: the first four.
- Why: all four use commands from the labs (`grep`, `ss`, `ps`, `sha256sum`) and each was
  triggered for real: new ports and `python3` at 97.9 % CPU in run 1, a 0.0.0.0 port in run 2,
  and a changed file and failed login in the first local test. USB does not exist in a container or VM.

## Face: how the page gets the data
- Options: the page reads JSON files every 2 s; a small API server; WebSocket.
- Choice: JSON files written by the scripts, served by nginx, fetched every 2 s.
- Why: no extra program to write or secure, and bash can write JSON with a heredoc.
  Files are written to a `.tmp` file and renamed so the page never reads half a file.

## Docker: how the containers see the host
- Options: mount `/proc` and `/sys`; `network_mode: host` + `pid: host`; run without Docker.
- Choice: `network_mode: host` + `pid: host` for collector and guard, host `/` mounted read-only.
- Why: `/proc/stat` and `/proc/meminfo` already show the host inside a container, but
  `/proc/net/dev`, `ss` and `ps` only show the container's own network and processes
  unless the container shares the host's. The brain gets no network at all.

## Docker: base image
- Options: Alpine (small); Ubuntu (like the labs).
- Choice: Ubuntu 24.04 (see bug story 3).
- Why: Alpine packages could not be downloaded in the sandbox; Ubuntu works and
  behaves like the lab machines (GNU `ps`, `awk`, `date`).
