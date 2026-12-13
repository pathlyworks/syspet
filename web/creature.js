// SysPet - our creature: FUULY, a little fava bean with a sprout on its head.
//
// Every mood has:
//   face  - a one-line ASCII face (used in the tab title, the report and alerts)
//   art   - the full ASCII drawing shown on the page (one string per line)
//   color - the mood colour used by the page
//   say   - what Fuuly says in that mood
// The sprout on its head is the "mood antenna": it stands up when Fuuly is happy,
// droops when tired, wilts when hungry, smokes when feverish, bristles when scared.
//
// Drawn by: Claude (AI) as a first proposal on 2026-12-13. The project sheet asks that
// EVERY team member draws at least one of the seven faces: redraw them, and write who
// drew which in the README table.
const CREATURE = {
  name: "Fuuly",
  // Habit: Fuuly hiccups when the network is busy (shown as a bubble on the page).
  habit: "*hic!*",
  moods: {
    happy: {
      face: "(^_^)", color: "#3fb950",
      say: "Fuuly is fresh and green. Nothing is burning!",
      art: [
        "     \\ | /     ",
        "      \\|/      ",
        "   .-''|''-.   ",
        "  /  ^   ^  \\  ",
        " |    \\_/    | ",
        "  \\  '   '  /  ",
        "   '-.___.-'   ",
      ],
    },
    tired: {
      face: "(-_-)z", color: "#d29922",
      say: "So many processes... my sprout can't stand up anymore.",
      art: [
        "        __   z ",
        "       /  \\_  z",
        "   .-''|''-.   ",
        "  /  -   -  \\  ",
        " |    ___    | ",
        "  \\         /  ",
        "   '-.___.-'   ",
      ],
    },
    hungry: {
      face: "(o_o)~", color: "#db6d28",
      say: "The disk is almost full and my plate is empty. Feed me space!",
      art: [
        "       .       ",
        "      _|_      ",
        "   .-''|''-.   ",
        "  /  o   o  \\  ",
        " |    ~~~    | ",
        "  \\ grumble /  ",
        "   '-.___.-'   ",
      ],
    },
    feverish: {
      face: "(>_<)", color: "#f85149",
      say: "I'm being cooked! Something in here is way too hot.",
      art: [
        "    ) ( ) (    ",
        "     ( )|(     ",
        "   .-''|''-.   ",
        "  /  >   <  \\  ",
        " |    ~~~    |=",
        "  \\  ;   ;  /  ",
        "   '-.___.-'   ",
      ],
    },
    scared: {
      face: "(O_O)!", color: "#a371f7",
      say: "Someone is knocking on my ports! I'm hiding in my pod!",
      art: [
        "    \\  !  /    ",
        "   --\\ | /--   ",
        "   .-''|''-.   ",
        "  /  O   O  \\  ",
        " |    [_]    | ",
        "  \\  ' ! '  /  ",
        "   '-.___.-'   ",
      ],
    },
    worried: {
      face: "(._.)?", color: "#58a6ff",
      say: "My brain says the next 30 minutes look heavy... I'm not sure about this.",
      art: [
        "         ?     ",
        "       \\|      ",
        "   .-''|''-.   ",
        "  /  .   .  \\  ",
        " |    ---    | ",
        "  \\    ~    /  ",
        "   '-.___.-'   ",
      ],
    },
    sleeping: {
      face: "(u_u)", color: "#6e7681",
      say: "Zzz... nothing to do. Fuuly is soaking overnight.",
      art: [
        "          z Z  ",
        "       _|_     ",
        "   .-''|''-.   ",
        "  /  u   u  \\  ",
        " |    ___    | ",
        "  \\         /  ",
        "   '-.___.-'   ",
      ],
    },
  },
};
