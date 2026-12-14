// SysPet DEMO mode (only used by the public demo site, never by docker compose).
// A static website cannot read a computer's /proc, so this file replaces fetch()
// for the data/ files with sample data. The pet visits every mood, 8 seconds each.
// The report page uses the real history.csv recorded in verification run 2.
(() => {
  const STEP_MS = 8000;
  const base = { host: "demo (sample data)", load1: 0.4, cores: 4, mem: 41, disk_used: 63, disk_free: 37,
                 rx_kbs: 2, tx_kbs: 1, temp: "NA", zombies: 0, habit: false, interval: 5, thresholds: {} };
  const steps = [
    { mood: "happy",    cpu: 6,  why: "all good: CPU average 5% (normal here is 4 +/- 3%), predicted 6%; disk free predicted 37%" },
    { mood: "tired",    cpu: 99, load1: 3.6, why: "CPU average 41% (last minute 99%) is rising 9.81%/min, in 30 min it would reach 100% (tired at 50%)",
      alert: ["WARN", "tired", "the pet is tired: CPU 99% (limit 50%), load per core 0.90 (limit 0.8)"] },
    { mood: "worried",  cpu: 4, load1: 2.1, worried: true, why: "CPU average 38% (last minute 60%) is rising 4.01%/min, in 30 min it would reach 100% (tired at 50%)",
      alert: ["WARN", "worried", "the brain predicts trouble in the next 30 minutes"] },
    { mood: "scared",   cpu: 7, scared: true, why: "all good: CPU average 7%, predicted 8%",
      alert: ["ALERT", "guard:ports", "new listening port tcp:9999"] },
    { mood: "feverish", cpu: 5, zombies: 1, why: "all good: CPU average 6%, predicted 6%",
      alert: ["WARN", "feverish", "the pet has a fever: no temperature sensor, 1 zombie processes (limit 1 for 3 readings)"] },
    { mood: "hungry",   cpu: 8, disk_used: 87, disk_free: 13, habit: true, rx_kbs: 820, why: "disk free 14% is dropping 0.050%/min, in 30 min only 12% would be left (hungry at 15%)",
      alert: ["WARN", "hungry", "the pet is hungry: only 13% disk free (limit 15%)"] },
    { mood: "sleeping", cpu: 1, load1: 0.05, why: "all good: CPU average 1% (normal here is 4 +/- 3%), predicted 0%; disk free predicted 37%" },
  ];
  const alerts = [];
  const stamp = () => new Date().toISOString().slice(0, 19).replace("T", " ");
  let i = 0, shown = -1;
  const step = () => {
    const now = Date.now();
    const k = Math.floor(now / STEP_MS) % steps.length;
    if (k !== shown) {
      shown = k; i = k;
      const a = steps[k].alert;
      if (a) { alerts.unshift({ time: stamp(), level: a[0], source: a[1], message: a[2] }); alerts.length = Math.min(alerts.length, 5); }
    }
    return steps[i];
  };
  const json = (o) => new Response(JSON.stringify(o), { headers: { "Content-Type": "application/json" } });
  const realFetch = window.fetch.bind(window);
  window.fetch = (url, opts) => {
    const u = String(url);
    const s = step();
    if (u.includes("data/current.json"))
      return Promise.resolve(json({ ...base, ...s, why: undefined, alert: undefined, worried: undefined, scared: undefined,
        epoch: Math.floor(Date.now() / 1000), time: stamp() }));
    if (u.includes("data/alerts.json")) return Promise.resolve(json(alerts));
    if (u.includes("data/prediction.json")) return Promise.resolve(json({ worried: !!s.worried || s.mood === "tired", reason: s.why }));
    if (u.includes("data/guard.json")) return Promise.resolve(json({ scared: !!s.scared,
      checks: { logins: "0 failed logins in the log", ports: s.scared ? "4 listening ports" : "3 listening ports",
                procs: "no unknown busy process", files: "4 files watched" } }));
    return realFetch(url, opts);   // history.csv and alerts.log are real files from run 2
  };
  // Demo banner on every page
  document.addEventListener("DOMContentLoaded", () => {
    const b = document.createElement("div");
    b.className = "demo-banner";
    b.innerHTML = "<b>Demo with sample data.</b> Dubdub the bear changes mood every 8 seconds. The real SysPet runs on your own Linux machine with <code>docker compose up</code> or <code>./syspet.sh start</code> and reads its live /proc, /sys, ss and ps. The report page shows real data recorded in a test run on 13 Dec 2026.";
    document.body.prepend(b);
  });
})();
