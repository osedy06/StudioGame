// PROTOTYPE - NOT FOR PRODUCTION
// Question: ¿El pueblo en pixel art visto desde arriba tiene el aspecto y el ambiente que Edu quiere para su RPG?
// Date: 2026-12-23
// Every tuning value lives here, each with value, min, max and step. The game reads them live
// through tune.<name> (index.html).
window.CONFIG = {
  seed: 1,
  volume: { value: 0.4, min: 0, max: 1, step: 0.05 },
  walkSpeed: { value: 62, min: 20, max: 160, step: 2 },      // px per second
  talkRange: { value: 22, min: 8, max: 60, step: 1 },        // px from a neighbour to talk
  typeSpeed: { value: 45, min: 5, max: 200, step: 5 },       // letters per second in a dialogue
  dusk: { value: 0.5, min: 0, max: 0.85, step: 0.01 },      // how dark the evening is (0 = day)
  lampRadius: { value: 46, min: 10, max: 120, step: 2 },     // px of warm light around a lamp
  npcWander: { value: 10, min: 0, max: 40, step: 1 },        // px a neighbour strolls from home
  catSpeed: { value: 26, min: 0, max: 80, step: 2 },         // px per second
};
// --- La Reina Sin Vida (the first boss: a riddle, not a health bar) ---
Object.assign(window.CONFIG, {
  hearts: { value: 5, min: 1, max: 12, step: 1 },            // hits you can take in the crypt
  iframes: { value: 1.0, min: 0.2, max: 3, step: 0.1 },      // seconds safe after a hit
  dodgeTime: { value: 0.24, min: 0.1, max: 0.6, step: 0.02 },// seconds a dodge lasts (safe the whole time)
  dodgeSpeed: { value: 2.8, min: 1, max: 5, step: 0.1 },     // × walk speed while dodging
  dodgeCooldown: { value: 0.55, min: 0.1, max: 2, step: 0.05 },
  attackCooldown: { value: 0.35, min: 0.1, max: 1.5, step: 0.05 },
  attackRange: { value: 20, min: 8, max: 50, step: 1 },      // px of the sword swing
  channelTime: { value: 0.8, min: 0.2, max: 3, step: 0.1 },  // seconds holding E to put out a flame
  queenGap: { value: 2.2, min: 0.6, max: 5, step: 0.1 },     // seconds between her attacks at the start
  queenGapPerFlame: { value: 0.3, min: 0, max: 1, step: 0.05 }, // each flame out makes her this much faster
  handsWarn: { value: 0.9, min: 0.3, max: 2, step: 0.05 },   // seconds the floor glows before the hands rise
  handsRadius: { value: 15, min: 6, max: 30, step: 1 },
  wailWarn: { value: 1.0, min: 0.3, max: 2, step: 0.05 },    // seconds the band glows before the wail
  wailWidth: { value: 26, min: 10, max: 60, step: 1 },
  slashWarn: { value: 0.7, min: 0.3, max: 2, step: 0.05 },   // seconds she raises her arm before the slash
  slashRadius: { value: 34, min: 15, max: 60, step: 1 },
  wispSpeed: { value: 28, min: 5, max: 80, step: 1 },        // px per second
  wispsPerMistake: { value: 2, min: 0, max: 6, step: 1 },    // souls she calls when a wrong flame is put out
  rageTime: { value: 6, min: 0, max: 20, step: 0.5 },        // seconds she attacks twice as often after a mistake
});
// --- Desgaste, materiales y forja (basic) ---
Object.assign(window.CONFIG, {
  swordDur: { value: 12, min: 3, max: 60, step: 1 },          // uses before the starting sword breaks
  temperedDur: { value: 30, min: 5, max: 100, step: 1 },      // uses for the tempered sword
  wearPerHit: { value: 1, min: 0, max: 5, step: 1 },          // durability lost when she hits you
  temperedReach: { value: 8, min: 0, max: 30, step: 1 },      // extra px of swing for the tempered sword
  snufferFactor: { value: 0.5, min: 0.1, max: 1, step: 0.05 },// the snuffer multiplies the hold time
  nodeRespawn: { value: 40, min: 5, max: 300, step: 5 },      // seconds before a vein or crystal grows back
});
// --- Experiencia y puntos de estado (basic) ---
Object.assign(window.CONFIG, {
  xpNew: { value: 2, min: 0, max: 30, step: 1 },        // XP for each new thing heard or read
  xpGather: { value: 2, min: 0, max: 30, step: 1 },     // XP per material gathered
  xpSoul: { value: 3, min: 0, max: 30, step: 1 },       // XP per soul cut
  xpFlame: { value: 10, min: 0, max: 60, step: 1 },     // XP per right flame put out
  xpBoss: { value: 60, min: 0, max: 300, step: 5 },     // XP for laying the Queen to rest
  xpBase: { value: 25, min: 5, max: 200, step: 1 },     // XP needed for level 2
  xpGrowth: { value: 1.45, min: 1, max: 3, step: 0.05 },// each level needs this × the last
  pointsPerLevel: { value: 1, min: 1, max: 5, step: 1 },
  maxLevel: { value: 20, min: 2, max: 99, step: 1 },
  statCap: { value: 10, min: 1, max: 50, step: 1 },
  heartsPerResist: { value: 0.5, min: 0, max: 2, step: 0.5 }, // hearts per Resistencia point (10 points: double the start)
  reachStep: { value: 1, min: 0, max: 5, step: 0.5 },          // px of swing per Fuerza point
  perceptionStep: { value: 0.04, min: 0, max: 0.2, step: 0.01 },// warnings last this much longer per Percepción point
  agilityStep: { value: 0.08, min: 0, max: 0.2, step: 0.01 }, // dodge cooldown −this per Agilidad point
});
// --- Criaturas engañosas: el aspecto no siempre es lo que parece ---
Object.assign(window.CONFIG, {
  wolfSight: { value: 70, min: 20, max: 200, step: 5 },     // px: the wolf starts its show
  wolfRoar: { value: 1.1, min: 0.3, max: 3, step: 0.1 },    // seconds of roaring before it charges
  wolfCharge: { value: 150, min: 40, max: 300, step: 5 },   // px per second
  wolfHits: { value: 2, min: 1, max: 10, step: 1 },         // cuts before it runs away
  bunnyWake: { value: 1.6, min: 0.3, max: 5, step: 0.1 },   // seconds next to it before it wakes
  beastHits: { value: 12, min: 2, max: 40, step: 1 },       // cuts to beat the pale beast
  beastSlamWarn: { value: 0.85, min: 0.3, max: 2, step: 0.05 },
  beastSlamRadius: { value: 26, min: 10, max: 60, step: 1 },
  beastSlamHurt: { value: 2, min: 1, max: 5, step: 1 },     // hearts a slam takes
  beastSpeed: { value: 26, min: 5, max: 100, step: 1 },
  beastLeash: { value: 150, min: 50, max: 400, step: 10 },  // px: farther than this and it turns back into a bunny
});
