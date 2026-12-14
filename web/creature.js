// SysPet - our creature: FUULY, a little fava bean with a sprout on its head.
//
// Every mood has:
//   face   - the ASCII face (shown on Fuuly's belly, in the tab title, the report and alerts)
//   color  - the mood colour used by the page and the drawing
//   say    - what Fuuly says in that mood
//   sprout - how the sprout on its head looks: its "mood antenna"
//   extra  - a small sign next to Fuuly (sweat, steam, z Z, ?, !) or "" for none
//
// The body is drawn in SVG by draw() below: a bean shape, two feet, the sprout and
// the ASCII face. Change a mood's face/sprout/extra here and the page follows.
//
// Drawn by: Claude (AI), first proposal 13 December 2026, redrawn 14 December 2026.
// The project sheet asks that EVERY team member draws at least one of the seven
// faces: redraw them, and write who drew which in the README table.
const CREATURE = {
  name: "Fuuly",
  // Habit: Fuuly hiccups when the network is busy (shown as a bubble on the page).
  habit: "*hic!*",
  moods: {
    happy:    { face: "(^_^)",  color: "#3fb950", sprout: "up",     extra: "",
                say: "Fuuly is fresh and green. Nothing is burning!" },
    tired:    { face: "(-_-)",  color: "#d29922", sprout: "droop",  extra: "sweat",
                say: "So many processes... my sprout can't stand up anymore." },
    hungry:   { face: "(o_o)~", color: "#db6d28", sprout: "wilted", extra: "grumble",
                say: "The disk is almost full and my plate is empty. Feed me space!" },
    feverish: { face: "(>_<)",  color: "#f85149", sprout: "up",     extra: "steam",
                say: "I'm being cooked! Something in here is way too hot." },
    scared:   { face: "(O_O)!", color: "#a371f7", sprout: "stiff",  extra: "alarm",
                say: "Someone is knocking on my ports! I'm hiding in my pod!" },
    worried:  { face: "(._.)?", color: "#58a6ff", sprout: "one",    extra: "question",
                say: "My brain says the next 30 minutes look heavy... I'm not sure about this." },
    sleeping: { face: "(u_u)",  color: "#6e7681", sprout: "closed", extra: "zzz",
                say: "Zzz... nothing to do. Fuuly is soaking overnight." },
  },

  // Returns an SVG drawing of Fuuly in the given mood (a string of SVG markup).
  draw(moodName) {
    const m = this.moods[moodName] || this.moods.happy;
    const c = m.color;
    // A leaf: an ellipse that grows up from the top of the stem (110, 46),
    // turned by "angle" degrees (0 = straight up, 90 = right, -90 = left).
    const leaf = (angle, len = 24) =>
      `<ellipse cx="110" cy="${46 - len / 2}" rx="7" ry="${len / 2}" fill="${c}" opacity="0.85"
         transform="rotate(${angle} 110 46)"/>`;
    const sprouts = {
      up:     leaf(-45) + leaf(45),             // two leaves up: healthy
      droop:  leaf(-125, 28) + leaf(125, 28),           // leaves hanging down: tired
      wilted: leaf(-140, 14) + leaf(150, 12),   // small, fallen leaves: hungry
      stiff:  leaf(-12, 28) + leaf(12, 28),     // leaves standing straight up: scared
      one:    leaf(-50),                        // one leaf left: worried
      closed: leaf(-8, 18) + leaf(8, 18),       // folded leaves: sleeping
    };
    const extras = {
      sweat:    `<path d="M184 84 q7 11 0 15 q-7 -4 0 -15z" fill="#58a6ff"/>`,
      grumble:  `<text x="146" y="58" font-size="15" fill="${c}" font-style="italic">grrr...</text>`,
      steam:    `<path d="M62 50 q-8 -9 0 -18 q8 -9 0 -18 M160 50 q-8 -9 0 -18 q8 -9 0 -18"
                   stroke="${c}" stroke-width="3" fill="none" stroke-linecap="round"/>`,
      alarm:    `<text x="38" y="62" font-size="28" font-weight="bold" fill="${c}">!</text>
                 <text x="172" y="62" font-size="28" font-weight="bold" fill="${c}">!</text>`,
      question: `<text x="164" y="56" font-size="32" font-weight="bold" fill="${c}">?</text>`,
      zzz:      `<text x="150" y="52" font-size="16" font-weight="bold" fill="${c}">z</text>
                 <text x="166" y="36" font-size="22" font-weight="bold" fill="${c}">Z</text>`,
    };
    return `<svg viewBox="0 0 220 200" width="240" height="218" role="img" aria-label="Fuuly is ${moodName}">
      <path d="M110 46 q-3 10 0 24" stroke="${c}" stroke-width="4" fill="none" stroke-linecap="round"/>
      ${sprouts[m.sprout] || ""}
      <ellipse cx="64" cy="181" rx="16" ry="7" fill="${c}" opacity="0.7"/>
      <ellipse cx="160" cy="179" rx="16" ry="7" fill="${c}" opacity="0.7"/>
      <path d="M110 72 C 150 60, 198 76, 194 120 C 191 158, 162 176, 136 168
               C 124 164, 100 163, 88 169 C 60 182, 24 160, 26 120 C 28 78, 70 62, 110 72 Z"
            fill="${c}" fill-opacity="0.16" stroke="${c}" stroke-width="5"/>
      <path d="M52 96 q-10 10 -12 26" stroke="#ffffff" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.7"/>
      ${moodName === "happy" ? `<circle cx="58" cy="138" r="9" fill="#ff7b9c" opacity="0.45"/>
                                <circle cx="164" cy="138" r="9" fill="#ff7b9c" opacity="0.45"/>` : ""}
      <text x="111" y="128" text-anchor="middle" font-family="'Courier New', monospace"
            font-size="24" font-weight="bold" fill="${c}">${m.face}</text>
      ${extras[m.extra] || ""}
    </svg>`;
  },
};
