# AI-use log

The project sheet says: "Record each use in AI_LOG.md: what you asked, what you kept,
what you changed. Honest use that you can explain is not penalized. Code that you
cannot explain in the discussion gets zero, whoever wrote it."

## Summary, as of 2026-12-14

- **Tool:** Claude, model Claude Opus 5.5 (`claude-opus-5-5`, Anthropic), used through a
  Claude project with a cloud sandbox (Linux, Docker) and a browser.
- **Who used it:** ahmed.
- **How much is AI-written:** right now **all** code, documents, drawings and evidence in
  this repository were produced by Claude. **No team member has modified anything yet.**
  The "What we changed" column below must be filled in by the team as you edit.
- **How to tell AI work from human work:** every AI commit has the author
  `Claude (AI assistant, for ahmed)` and a `Co-Authored-By: Claude` line. Commits made by
  team members under their own names are human work. `git log --format='%an %s'` shows it.

## Log

### 1. Reading the class materials (2026-12-13, 09:46)

- **Asked (ahmed):** shared the OS Lab Fall 26/27 Google Classroom link: "this class room
  link have what i take in the lap"; then "just read it dont summerize it".
- **What Claude did:** opened the Classroom in the browser and read the stream and the
  classwork list: Labs 1-6 (Linux CLI, Bash scripting, Git), WSL installation,
  Assignment 1 and Project 12th (due 24 December). It could not open the attached files.
- **Kept / changed:** nothing in the repository; context only.

### 2. First full version (2026-12-13, 09:51-10:01)

- **Asked (ahmed):** uploaded `Project12_SysPet.pdf`: "now read the requirement and then do all the project".
- **What Claude produced:** `collector/collect.sh`, `brain/brain.sh`, `guard/guard.sh`,
  the web page (`index.html`, `app.js`, `style.css`, `report.html`, `report.js`,
  `creature.js` with placeholder faces), four Dockerfiles, `docker-compose.yml`,
  `syspet.conf`, `tools/stress.sh`, README, DESIGN and evidence templates.
- **How Claude tested it:** ran each script alone, built the images and ran
  `docker compose up` in its sandbox; a CPU stress made the pet tired and a new port made it scared.
- **Decisions Claude made:** see `evidence/decisions.md` (Alpine replaced by Ubuntu after the
  build failed, bug story 3).
- **What we kept:** TODO (team)
- **What we changed:** TODO (team)

### 3. Finishing the remaining items (2026-12-13, 10:13-10:50)

- **Asked (ahmed):** finish (1) the creature drawings in `web/creature.js`, (2) thresholds from
  real stress tests, (3) the evidence pack and a real Git history, (4) this AI log, with no
  fabricated data, history or evidence, and say what only team members can provide.
- **What Claude produced:**
  - Put the existing files in Git (there was no repository before), one branch per part,
    merged with `--no-ff`. All commits carry the real date and Claude as author.
  - `web/creature.js`: Fuuly the fava bean, a 7-line ASCII drawing, a face and a sentence for
    each of the 7 moods; `faces.html` shows them side by side. The design is Claude's.
  - Ran the stress diary twice in its sandbox with real Docker containers and saved the raw
    data, logs and screenshots (`evidence/stress-diary/`). Wrote `tools/analyze.sh` to compute
    mean / p95 / max per phase.
  - Changed the thresholds from those numbers (DESIGN.md section B shows each calculation) and
    marked the ones it could not measure.
  - Fixed two bugs that run 1 exposed (zombie flapping, loopback ports) and wrote the bug
    stories and decision log.
- **Limits Claude stated:** the measurements come from Claude's cloud sandbox, not from a
  member's computer; no temperature sensor there; the disk test could not reach the hungry
  level; screenshots show the page with the hostname `vm`, not a member's terminal.
- **What we kept:** TODO (team)
- **What we changed:** TODO (team)

### 4. Fixing false alarms found on a member's laptop (2026-12-13, 10:50)

- **Asked (ahmed):** sent a screenshot of the first run on a member's WSL laptop with two
  false alarms at start-up (port 8080, `ps` at 100 % CPU).
- **What Claude produced:** `IGNORE_PORTS` and `PROC_MIN_AGE` in `guard/guard.sh` and
  `syspet.conf`, bug story 4; tested with a real `yes` and a clean `docker compose up`.
- **Human part:** the member ran SysPet on their own machine and found the bug.
- **What we kept / changed:** TODO (team)

### 5. A better shape for Fuuly (2026-12-14, 15:37)

- **Asked (ahmed):** "make me a better shape", with a screenshot of the scared face.
- **What Claude produced:** Fuuly is now drawn in SVG by `CREATURE.draw()` in `web/creature.js`:
  a kidney-bean body with feet, a shine, a sprout whose leaves change with the mood, and a
  sign per mood (sweat, steam, !, ?, z Z). The ASCII face (`(^_^)` etc.) stays, written on
  its belly, as the sheet asks. `app.js` and `faces.html` call `draw()`; `style.css` sizes it.
  Checked with screenshots of `faces.html` and `index.html`: no JS errors.
- **What we kept / changed:** TODO (team)

### 6. A bigger, responsive layout (2026-12-14, 15:41)

- **Asked (ahmed):** "much better scale for the whole interface".
- **What Claude produced:** a two-column dashboard in `web/style.css` and `index.html` that
  scales with the screen (checked at 1600, 1000 and 400 px wide, no JS errors).
- **What we kept / changed:** TODO (team)

### 7. Every mood reachable, Dubdub the bear, running without Docker (2026-12-14, 16:02)

- **Asked (ahmed):** "this one is not working well do all the nessery change to make it fully
  work and change the interface shape to like a bear", and "do the project with out doucer".
  The member had seen on WSL that worried never showed (bug story 5).
- **What Claude produced:**
  - `collector/collect.sh`: tired needs a busy CPU, worried is held 3 min
    (`WORRIED_HOLD_MINUTES`), fever from zombies on every machine.
  - `brain/brain.sh`: no worry while the last minute's CPU is under `CPU_TIRED`/2. Claude
    found this false worry itself while testing (a 7 % blip at idle).
  - `guard/guard.sh`: a port that closes and opens again is reported again.
  - `web/creature.js`: Dubdub the bear replaces Fuuly the bean (ears, arms, same ASCII faces).
  - `syspet.sh`: start / stop / status / logs / reset without Docker.
  - Real tests: `evidence/stress-diary/run3-moods-native` (all seven moods without Docker);
    bug story 5; README, DESIGN and the Word doc. ahmed asked to skip a Docker re-test, so
    these changes were NOT re-tested in Docker (the scripts are the same in both ways).
- **Claude's note to the team:** the sheet's minimum version requires `docker compose up`
  with at least 3 services, so the no-Docker way is an extra; keep Docker for the demo.
- **What we kept / changed:** TODO (team)

## Add your own uses below

| Date | Who | Tool | What we asked | What we kept | What we changed |
|---|---|---|---|---|---|
| | | | | | |
