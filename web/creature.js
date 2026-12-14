// SysPet - our creature: DUBDUB, a little bear cub (dubdub = small bear).
//
// Every mood has:
//   face  - the ASCII face (shown on Dubdub's muzzle, in the tab title, the report and alerts)
//   color - the mood colour used by the page and the drawing
//   say   - what Dubdub says in that mood
//   ears  - "up" (alert), "down" (droopy) or "back" (flat, frightened)
//   arms  - "down", "up" (hands in the air), "belly" (holding the tummy), "head" (scratching)
//   extra - a small sign next to Dubdub (sweat, grumble, steam, !, ?, z Z) or "" for none
//
// The body is drawn in SVG by draw() below: round ears, a big head with a light
// muzzle that carries the ASCII face, a round body with a belly patch, arms and feet.
// Change a mood's face/ears/arms/extra here and the page follows.
//
// Drawn by: Claude (AI). Bean 13-14 December 2026, redrawn as a bear 14 December 2026.
// The project sheet asks that EVERY team member draws at least one of the seven
// faces: redraw them, and write who drew which in the README table.
const CREATURE = {
  name: "Dubdub",
  // Habit: Dubdub hiccups when the network is busy (shown as a bubble on the page).
  habit: "*hic!*",
  moods: {
    happy:    { face: "(^_^)",  color: "#3fb950", ears: "up",   arms: "down",  extra: "",
                say: "Dubdub is warm, full of honey and nothing is burning!" },
    tired:    { face: "(-_-)",  color: "#d29922", ears: "down", arms: "down",  extra: "sweat",
                say: "So many processes... my paws are heavy. I need a nap." },
    hungry:   { face: "(o_o)~", color: "#db6d28", ears: "down", arms: "belly", extra: "grumble",
                say: "The disk is almost full and my honey pot is empty. Feed me space!" },
    feverish: { face: "(>_<)",  color: "#f85149", ears: "down", arms: "down",  extra: "steam",
                say: "I'm burning up! Something in my cave is too hot, or a zombie got in." },
    scared:   { face: "(O_O)!", color: "#a371f7", ears: "back", arms: "up",    extra: "alarm",
                say: "Someone is knocking on my ports! Hands up, I'm hiding in my cave!" },
    worried:  { face: "(._.)?", color: "#58a6ff", ears: "up",   arms: "head",  extra: "question",
                say: "My brain says the next 30 minutes look heavy... I'm not sure about this." },
    sleeping: { face: "(u_u)",  color: "#6e7681", ears: "down", arms: "belly", extra: "zzz",
                say: "Zzz... nothing to do. Dubdub is hibernating." },
  },

  // Returns an SVG drawing of Dubdub in the given mood (a string of SVG markup).
  draw(moodName) {
    const m = this.moods[moodName] || this.moods.happy;
    const c = m.color;
    const fur = `fill="${c}" fill-opacity="0.22" stroke="${c}" stroke-width="5"`;
    // Ears: an outer circle and an inner circle, placed by mood.
    const ear = (x, y) => `<circle cx="${x}" cy="${y}" r="20" ${fur}/>
      <circle cx="${x}" cy="${y}" r="9" fill="${c}" opacity="0.55"/>`;
    const ears = {
      up:   ear(58, 50) + ear(162, 50),   // round ears on top: alert, fine
      down: ear(48, 66) + ear(172, 66),   // ears lowered to the sides: tired, sick, sleepy
      back: ear(66, 46) + ear(154, 46),   // ears pulled in close: frightened
    };
    // Arms: rounded strokes from the shoulders (78,160) and (142,160).
    const arm = (d) => `<path d="${d}" stroke="${c}" stroke-width="16" stroke-linecap="round" fill="none" opacity="0.8"/>`;
    const arms = {
      down:  arm("M76 162 q-16 14 -14 34") + arm("M144 162 q16 14 14 34"),
      up:    arm("M74 160 q-26 -10 -34 -40") + arm("M146 160 q26 -10 34 -40"),
      belly: arm("M76 164 q10 22 26 20") + arm("M144 164 q-10 22 -26 20"),
      head:  arm("M76 162 q-16 14 -14 34") + arm("M146 160 q30 -20 22 -66"),
    };
    const extras = {
      sweat:    `<path d="M186 82 q7 11 0 15 q-7 -4 0 -15z" fill="#58a6ff"/>`,
      grumble:  `<text x="150" y="206" font-size="15" fill="${c}" font-style="italic">grrr...</text>`,
      steam:    `<path d="M40 44 q-8 -9 0 -18 q8 -9 0 -18 M180 44 q-8 -9 0 -18 q8 -9 0 -18"
                   stroke="${c}" stroke-width="3" fill="none" stroke-linecap="round"/>`,
      alarm:    `<text x="14" y="66" font-size="30" font-weight="bold" fill="${c}">!</text>
                 <text x="196" y="66" font-size="30" font-weight="bold" fill="${c}">!</text>`,
      question: `<text x="184" y="40" font-size="32" font-weight="bold" fill="${c}">?</text>`,
      zzz:      `<text x="168" y="40" font-size="16" font-weight="bold" fill="${c}">z</text>
                 <text x="184" y="24" font-size="22" font-weight="bold" fill="${c}">Z</text>`,
    };
    return `<svg viewBox="0 0 220 225" width="240" height="245" role="img" aria-label="Dubdub the bear is ${moodName}">
      ${ears[m.ears] || ears.up}
      <ellipse cx="80" cy="214" rx="20" ry="9" fill="${c}" opacity="0.7"/>
      <ellipse cx="140" cy="214" rx="20" ry="9" fill="${c}" opacity="0.7"/>
      <ellipse cx="110" cy="178" rx="50" ry="36" ${fur}/>
      <ellipse cx="110" cy="184" rx="28" ry="22" fill="#ffffff" opacity="0.12"/>
      <ellipse cx="110" cy="100" rx="72" ry="60" ${fur}/>
      <ellipse cx="110" cy="114" rx="50" ry="26" fill="#ffffff" fill-opacity="0.14" stroke="${c}" stroke-width="2"/>
      <ellipse cx="110" cy="94" rx="8" ry="5" fill="${c}"/>
      ${moodName === "happy" ? `<circle cx="56" cy="118" r="9" fill="#ff7b9c" opacity="0.45"/>
                                <circle cx="164" cy="118" r="9" fill="#ff7b9c" opacity="0.45"/>` : ""}
      <text x="110" y="124" text-anchor="middle" font-family="'Courier New', monospace"
            font-size="24" font-weight="bold" fill="${c}">${m.face}</text>
      ${arms[m.arms] || arms.down}
      ${extras[m.extra] || ""}
    </svg>`;
  },
};
