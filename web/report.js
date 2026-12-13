// SysPet - the last-hour report. Reads history.csv and alerts.log directly,
// keeps the last 3600 seconds, and draws a chart, a summary table and the
// time spent in each mood.

const $ = (id) => document.getElementById(id);
const escapeHTML = (s) => String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

async function getText(name) {
  const res = await fetch(`data/${name}?t=${Date.now()}`);
  return res.ok ? res.text() : "";
}

// CSV -> array of objects, using the header line for the field names.
function parseCSV(text) {
  const lines = text.trim().split("\n");
  const head = lines.shift().split(",");
  return lines.map((l) => {
    const v = l.split(",");
    const row = {};
    head.forEach((h, i) => { row[h] = isNaN(v[i]) ? v[i] : Number(v[i]); });
    return row;
  });
}

function drawChart(rows) {
  const cv = $("chart");
  const ctx = cv.getContext("2d");
  const W = cv.width, H = cv.height, pad = 36;
  const css = getComputedStyle(document.body);
  ctx.clearRect(0, 0, W, H);
  ctx.font = "12px system-ui";
  ctx.fillStyle = css.getPropertyValue("--muted");
  ctx.strokeStyle = css.getPropertyValue("--line");

  // grid lines at 0, 25, 50, 75, 100 %
  for (let p = 0; p <= 100; p += 25) {
    const y = H - pad - (p / 100) * (H - 2 * pad);
    ctx.beginPath(); ctx.moveTo(pad, y); ctx.lineTo(W - 10, y); ctx.stroke();
    ctx.fillText(`${p}%`, 2, y + 4);
  }
  if (rows.length < 2) return;
  const t0 = rows[0].epoch, t1 = rows[rows.length - 1].epoch;
  const x = (t) => pad + ((t - t0) / (t1 - t0 || 1)) * (W - pad - 10);
  const y = (v) => H - pad - (v / 100) * (H - 2 * pad);

  ctx.fillText(rows[0].time.slice(11, 16), pad, H - 10);
  ctx.fillText(rows[rows.length - 1].time.slice(11, 16), W - 50, H - 10);

  for (const [key, color] of [["cpu", "#f85149"], ["mem", "#58a6ff"], ["disk_used", "#d29922"]]) {
    ctx.strokeStyle = color; ctx.lineWidth = 2;
    ctx.beginPath();
    rows.forEach((r, i) => (i ? ctx.lineTo(x(r.epoch), y(r[key])) : ctx.moveTo(x(r.epoch), y(r[key]))));
    ctx.stroke();
  }
}

function stats(rows) {
  const metrics = [["CPU %", "cpu"], ["Memory %", "mem"], ["Disk used %", "disk_used"], ["Load (1 min)", "load1"],
                   ["Network down KB/s", "rx_kbs"], ["Network up KB/s", "tx_kbs"], ["Zombies", "zombies"]];
  if (rows.some((r) => typeof r.temp === "number")) metrics.push(["Temperature °C", "temp"]);
  $("stats").innerHTML = metrics.map(([label, k]) => {
    const v = rows.map((r) => r[k]).filter((n) => typeof n === "number");
    if (!v.length) return "";
    const avg = v.reduce((a, b) => a + b, 0) / v.length;
    return `<tr><td>${label}</td><td>${Math.min(...v)}</td><td>${avg.toFixed(1)}</td><td>${Math.max(...v)}</td></tr>`;
  }).join("");
}

function moods(rows) {
  const count = {};
  rows.forEach((r) => { count[r.mood] = (count[r.mood] || 0) + 1; });
  $("moods").innerHTML = Object.entries(count).sort((a, b) => b[1] - a[1]).map(([m, n]) => {
    const pct = (100 * n) / rows.length;
    const info = CREATURE.moods[m] || { face: "?", color: "#888" };
    return `<tr><td><code>${info.face}</code> ${m}</td><td style="width:50%"><span class="bar" style="width:${pct}%;background:${info.color}"></span></td><td>${pct.toFixed(0)}%</td></tr>`;
  }).join("");

  const worst = rows.reduce((a, b) => (b.cpu > a.cpu ? b : a));
  $("worst").textContent = `${worst.time}: CPU ${worst.cpu}%, memory ${worst.mem}%, the pet was ${worst.mood}.`;
}

// "since" is a time string like "2026-12-13 09:00:00". Both files use the same
// clock and format, so comparing the strings is enough.
function alerts(text, since) {
  const rows = text.trim().split("\n").filter(Boolean).map((l) => l.split("|"))
    .filter((a) => a[0] >= since).reverse();
  if (!rows.length) return;
  $("alerts").innerHTML = rows.map((a) =>
    `<tr><td>${escapeHTML(a[0])}</td><td class="${escapeHTML(a[1])}">${escapeHTML(a[1])}</td><td>${escapeHTML(a[2])}</td><td>${escapeHTML(a[3])}</td></tr>`).join("");
}

async function main() {
  document.body.classList.toggle("day", new Date().getHours() >= 7 && new Date().getHours() < 19);
  const all = parseCSV(await getText("history.csv"));
  if (!all.length) { $("range").textContent = "no history yet"; return; }
  const end = all[all.length - 1].epoch;
  const rows = all.filter((r) => r.epoch >= end - 3600);
  $("range").textContent = `${rows[0].time} to ${rows[rows.length - 1].time} (${rows.length} readings)`;
  drawChart(rows);
  stats(rows);
  moods(rows);
  alerts(await getText("alerts.log"), rows[0].time);
}

main();
