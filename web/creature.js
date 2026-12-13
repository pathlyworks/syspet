// SysPet - your creature.
// TODO (team): replace the name, faces and sentences with YOUR creature, the one
// you registered with the TA. Every member draws at least one face; write who
// drew which in the README. The faces below are only placeholders.
const CREATURE = {
  name: "SysPet",          // TODO: your registered creature name
  habit: "*hic!*",         // TODO: your creature's habit (shown when the network is busy)
  moods: {
    happy:    { face: "(^_^)",   color: "#3fb950", say: "I feel great! Nothing is burning." },
    tired:    { face: "(-_-)z",  color: "#d29922", say: "So much work... my CPU legs are heavy." },
    hungry:   { face: "(o_o)~",  color: "#db6d28", say: "The disk is almost full. Feed me space!" },
    feverish: { face: "(>_<)",   color: "#f85149", say: "I'm burning up! Something is too hot." },
    scared:   { face: "(O_O)!",  color: "#a371f7", say: "Someone is poking around. I'm scared!" },
    worried:  { face: "(._.)?",  color: "#58a6ff", say: "I have a bad feeling about the next 30 minutes..." },
    sleeping: { face: "(u_u)",   color: "#6e7681", say: "Zzz... nothing to do, wake me up later." },
  },
};
