// SysPet - the face. Reads the JSON files that the senses, brain and guard dog
// write into data/ and shows the pet live. No framework, just fetch + DOM.

const REFRESH_MS = 2000;
let lastMood = null;
let soundOn = false;

const $ = (id) => document.getElementById(id);

// Fetch a JSON file; "?t=" stops the browser from caching it.
async function getJSON(name) {
  const res = await fetch(`data/${name}?t=${Date.now()}`);
  if (!res.ok) throw new Error(`${name}: ${res.status}`);
  return res.json();
}

function escapeHTML(s) {
  return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

// Bonus: a short beep when the mood changes (browsers only allow sound after a click).
function beep(mood) {
  if (!soundOn) return;
  const ctx = new AudioContext();
  const osc = ctx.createOscillator();
  osc.frequency.value = mood === "happy" ? 880 : mood === "sleeping" ? 220 : 440;
  osc.connect(ctx.destination);
  osc.start();
  osc.stop(ctx.currentTime + 0.2);
}

// Bonus: the page reacts to the time of day.
function timeOfDay() {
  const h = new Date().getHours();
  document.body.classList.toggle("day", h >= 7 && h < 19);
}

function showPet(cur) {
  const mood = CREATURE.moods[cur.mood] || CREATURE.moods.happy;
  document.documentElement.style.setProperty("--mood", mood.color);
  $("pet").className = `pet card ${cur.mood}`;
  // Draw Fuuly (SVG from creature.js) in the current mood; unknown mood -> happy.
  $("face").innerHTML = CREATURE.draw(CREATURE.moods[cur.mood] ? cur.mood : "happy");
  $("mood").textContent = `${cur.mood} ${mood.face}`;
  $("say").textContent = mood.say;
  $("updated").textContent = `last reading ${cur.time}`;
  $("host").textContent = cur.host;
  document.title = `${mood.face} ${CREATURE.name}`;

  $("habit").hidden = !cur.habit;
  $("habit").textContent = CREATURE.habit;

  if (lastMood !== null && lastMood !== cur.mood) beep(cur.mood);
  lastMood = cur.mood;

  // Live numbers
  $("m-cpu").textContent = `${cur.cpu}%`;           $("g-cpu").value = cur.cpu;
  $("m-mem").textContent = `${cur.mem}%`;           $("g-mem").value = cur.mem;
  $("m-disk").textContent = `${cur.disk_used}% (${cur.disk_free}% free)`; $("g-disk").value = cur.disk_used;
  $("m-load").textContent = `${cur.load1} (${cur.cores} cores)`;
  $("m-net").textContent = `down ${cur.rx_kbs} / up ${cur.tx_kbs} KB/s`;
  $("m-temp").textContent = cur.temp === "NA" ? "no sensor" : `${cur.temp} °C`;
  $("m-zomb").textContent = cur.zombies;

  // If the senses stopped writing, say so instead of showing old data as live.
  const age = Date.now() / 1000 - cur.epoch;
  if (age > cur.interval * 4) $("updated").textContent += ` (stale: ${Math.round(age)} s old)`;
}

function showAlerts(alerts) {
  if (!alerts.length) return;
  $("alerts").innerHTML = alerts.map((a) =>
    `<tr><td>${escapeHTML(a.time)}</td><td class="${escapeHTML(a.level)}">${escapeHTML(a.level)}</td>` +
    `<td>${escapeHTML(a.source)}</td><td>${escapeHTML(a.message)}</td></tr>`).join("");
}

function showPrediction(p) {
  const icon = p.worried ? "(._.)? " : "";
  $("prediction").textContent = icon + p.reason;
}

function showGuard(g) {
  const items = [
    `<li class="${g.scared ? "scared-yes" : ""}">${g.scared ? "On alert: recent security event!" : "All quiet"}</li>`,
    ...Object.entries(g.checks).map(([k, v]) => `<li><b>${escapeHTML(k)}</b>: ${escapeHTML(v)}</li>`),
  ];
  $("guard").innerHTML = items.join("");
}

async function refresh() {
  timeOfDay();
  // Each file is optional: one missing service must not break the whole page.
  try { showPet(await getJSON("current.json")); } catch (e) { $("mood").textContent = "waiting for the senses..."; }
  try { showAlerts(await getJSON("alerts.json")); } catch (e) { /* no alerts yet */ }
  try { showPrediction(await getJSON("prediction.json")); } catch (e) { /* brain not ready */ }
  try { showGuard(await getJSON("guard.json")); } catch (e) { /* guard not ready */ }
}

$("pet-name").textContent = CREATURE.name;
$("sound").addEventListener("click", () => {
  soundOn = !soundOn;
  $("sound").textContent = `Sound: ${soundOn ? "on" : "off"}`;
});
refresh();
setInterval(refresh, REFRESH_MS);
