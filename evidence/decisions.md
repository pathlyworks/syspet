# Decision log

For each main component: the options, our choice, and why, in our own words.

## Senses: how to measure CPU
- Options: `top -bn1`, `/proc/stat` difference between two readings, `mpstat`
- Our choice:
- Why:

## Senses: log format
- Options: pipe-separated, CSV with header, JSON lines
- Our choice:
- Why:

## Brain: prediction method
- Options: moving average only, linear trend, moving average + trend
- Our choice:
- Why it fits our data (point at our stress-diary numbers):

## Guard dog: which checks
- Options: failed logins, new listening ports, unknown high-CPU processes, changed files (sha256sum), USB devices
- Our choice:
- Why:

## Face: how the page gets the data
- Options: page reads JSON files every 2 s, a small API server, WebSocket
- Our choice:
- Why:

## Docker: how the containers see the host
- Options: mount /proc and /sys, `network_mode: host` + `pid: host`, run on the host without Docker
- Our choice:
- Why:
