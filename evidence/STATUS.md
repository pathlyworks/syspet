# Project status report (2026-12-13)

Written by Claude (AI) at the end of the work session. It covers what is done, what was
tested, and what is still missing, checked against `Project12_SysPet.pdf`.

## 1. Done and tested

| Item | Where | How it was checked |
|---|---|---|
| Senses: one CSV line every 5 s, 7 metrics + extra metric (zombies) | `collector/collect.sh` | runs 1 and 2: 167 + 137 real readings |
| Alert when a threshold is crossed, on screen and in `alerts.log` | `collect.sh` (`check_rule`, `alert`) | `docker-compose-logs.txt` and `alerts.log` of both runs |
| Brain: prediction with a reason | `brain/brain.sh` | worried 15 s after the CPU test began (run 2, 10:39:50), with the reason on the page |
| Guard dog: 4 checks | `guard/guard.sh` | new port (runs 1 and 2), unknown busy process (`python3` 97.9 %, run 1), changed file and failed login (local test before run 1). In the sandbox `auth.log` does not exist, so the logins check reports "not readable" |
| Web page: face, live numbers, last 5 alerts | `web/index.html`, `app.js` | screenshots in both runs, no JS errors |
| HTML report of the last hour with a chart and tables | `web/report.html`, `report.js` | `run1.../07-last-hour-report.png`, `run2.../06-report.png` |
| `docker compose up` with 4 services | `docker-compose.yml` | built from scratch and started 3 times in the sandbox (Ubuntu 24.04 images) |
| Non-root, read-only containers | `docker-compose.yml`, Dockerfiles | uid 1000 / 101, `read_only`, `cap_drop: ALL`, `no-new-privileges` |
| Creature with 7 drawn moods | `web/creature.js`, `faces.html` | `screenshots/faces-all-moods.png`, `run2.../07-faces.png`; redrawn as SVG on 14 Dec, all 7 checked by screenshot |
| All 7 moods reached live | | run 2: happy, sleeping, tired, worried, feverish, scared live; hungry by rule check only |
| Thresholds from real measurements | `syspet.conf`, DESIGN.md B | each value has its calculation from `run1.../analysis.txt`; run 2 confirmed them (6 alerts, all expected) |
| Bug stories (5 + 3 smaller, two from a member's own WSL laptop) | `evidence/bug-stories.md` | each links to the real output |
| Decision log | `evidence/decisions.md` | marked as Claude's reasoning |
| AI log | `AI_LOG.md` | lists all 3 AI sessions |
| Git: a branch per change, merged with `--no-ff` | `git log --graph` | 24 commits (plus merges) on 20 branches, each merged into main; nothing committed straight to main except the first skeleton; all dates real |

## 2. Not measured or not possible here (said plainly)

- **No team member's computer has been measured.** Both runs are from Claude's cloud
  sandbox (`vm`, user `root`). The sheet wants every member's stress diary with screenshots
  showing their username and hostname. The page screenshots show the hostname `vm`; there is
  no screenshot of a member's terminal.
- **Disk (`DISK_HUNGRY`)**: the 1 GB test moved free space by only about 1 point on a 252 GB
  disk, so the 15 % value is a policy choice and is not measured.
- **Temperature (`TEMP_FEVER`)**: the sandbox has no sensor. 80 °C is not measured.
- **Network habit (`NET_BUSY_KBS`)**: no network test was run. 500 KB/s is not measured.
- **Failed-logins check**: never triggered inside Docker in the sandbox (no `auth.log`).
  On Ubuntu/Kali it reads `/var/log/auth.log`; WSL may need `rsyslog` installed first.
- **Not tested on WSL or Docker Desktop.** `network_mode: host` and `pid: host` behave
  differently there; test on every member's machine early.

## 3. What only the team can do (graded as your own work)

1. **Creature (creativity mark):** register "Dubdub" with the TA, or pick another name. Every
   member must draw at least one of the 7 faces. The current drawings are AI-made; the README
   table must say who drew which.
2. **Owners:** fill in the README table (who owns senses, face, brain, guard dog).
3. **Stress diary:** every member runs `bash tools/stress.sh` on their own machine, takes
   screenshots of the pet and the terminal (username and hostname visible), then
   `bash tools/analyze.sh`. Check the thresholds hold on all machines and update DESIGN.md.
4. **Git (1 mark):** this repository has today's honest history only. The sheet asks for a
   shared GitHub/GitLab repository, a branch per member, pull requests reviewed by another
   member, and 15+ meaningful commits over at least 3 weeks. That can only come from your own
   work from now on. Do not rewrite the dates.
5. **Decision log and bug stories:** rewrite the reasons in your own words; add bugs you meet.
6. **AI log:** fill in "What we kept / What we changed" and add every new AI use.
7. **Discussion (13 of 20 marks):** each owner must be able to explain every line of their
   part and make a small live change (for example "add a new mood" or "change the log
   interval"). Practise these before the discussion.

## 4. Checklist against the sheet

| Requirement (sheet) | Status |
|---|---|
| Minimum version 1-7 | done, tested in the sandbox |
| Each mood from a rule, own ASCII face and sentence | done (AI drawings) |
| Creature registered, each member draws a face | **team** |
| DESIGN.md: A log format, B thresholds, C personality, D extra metric, E report style | done; B partly measured |
| Evidence: stress diary from every member | **1 sandbox machine only** |
| Evidence: bug stories, decision log | done (AI); own words needed |
| Git: branches, PRs, 15+ commits over 3 weeks | branches yes; PRs and 3 weeks **team** |
| AI_LOG.md | done; team columns to fill |
| Discussion: demo, live change, explain-a-line | **team** |
