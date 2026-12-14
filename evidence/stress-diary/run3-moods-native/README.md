# Run 3: every mood, without Docker (2026-12-14, Claude's cloud sandbox "vm", 4 cores)

Real run of `./syspet.sh start` after the bug 5 fixes. `test-script.sh` is the exact script
that ran. `mood-every-5s.log` was written by it every 5 s.

Note: the `phase=` column says `start` on every line. That is a mistake in the test script
(the watcher runs in a sub-shell and never sees the new phase). The real times of each step
come from the script's sleeps and from the alerts in `collector.log` and `guard.log`:

| Time | Step | Mood seen |
|---|---|---|
| 16:08:07 | `./syspet.sh start` | happy |
| 16:09:17 | `yes` on all 4 cores | tired at 16:09:21 |
| 16:10:08 | (brain warns while `yes` runs) | still tired: tired has a higher priority |
| 16:10:58 | `killall yes` | worried at 16:11:03, held 3 min |
| 16:12:38 | zombie: `bash -c 'sleep 1 & exec sleep 45' &` | feverish at 16:12:49 |
| 16:13:28 | `python3 -m http.server 9999` | scared at 16:13:39 |
| 16:14:08 | server stopped | still scared (3 min) |
| 16:14:43 | port 9999 opened again | reported again at 16:14:53 |

Hungry and sleeping were tested in a second run (`test-script-2.sh`, log `hungry-and-sleeping.log`): hungry at 16:16:30 with `DISK_HUNGRY=100` (then set back to 15), sleeping at 16:21:45 after 5 idle minutes.
