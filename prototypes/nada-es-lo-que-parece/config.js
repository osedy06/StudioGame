// PROTOTYPE - NOT FOR PRODUCTION
// Nada es lo que parece: every tuning value lives here (value, min, max, step).
window.CONFIG = {
  seed: 7,
  hitStop: { value: 0.06, min: 0, max: 0.2, step: 0.01 },
  // moving and fighting
  walkSpeed: { value: 66, min: 30, max: 120, step: 1 },
  talkRange: { value: 24, min: 10, max: 40, step: 1 },
  hearts: { value: 5, min: 1, max: 12, step: 1 },
  iframes: { value: 1.0, min: 0.2, max: 2, step: 0.05 },
  dodgeTime: { value: 0.24, min: 0.1, max: 0.6, step: 0.01 },
  dodgeSpeed: { value: 2.8, min: 1, max: 5, step: 0.1 },
  dodgeCooldown: { value: 0.55, min: 0.1, max: 2, step: 0.05 },
  attackCooldown: { value: 0.34, min: 0.1, max: 1, step: 0.02 },
  attackRange: { value: 20, min: 8, max: 40, step: 1 },
  knockback: { value: 120, min: 0, max: 300, step: 5 },
  // gear and the forge
  swordDur: { value: 24, min: 4, max: 80, step: 1 },
  temperedDur: { value: 60, min: 10, max: 150, step: 1 },
  temperedReach: { value: 8, min: 0, max: 20, step: 1 },
  temperedDamage: { value: 1.6, min: 1, max: 3, step: 0.1 },
  snufferFactor: { value: 0.5, min: 0.1, max: 1, step: 0.05 },
  nodeRespawn: { value: 60, min: 5, max: 300, step: 5 },
  // hidden growth
  xpNew: { value: 2, min: 0, max: 10, step: 1 },
  xpGather: { value: 1, min: 0, max: 10, step: 1 },
  xpKill: { value: 3, min: 0, max: 20, step: 1 },
  xpFind: { value: 8, min: 0, max: 40, step: 1 },
  xpFlame: { value: 10, min: 0, max: 40, step: 1 },
  xpBoss: { value: 60, min: 0, max: 200, step: 5 },
  xpBase: { value: 25, min: 5, max: 100, step: 1 },
  xpGrowth: { value: 1.42, min: 1, max: 2, step: 0.01 },
  maxLevel: { value: 20, min: 2, max: 40, step: 1 },
  statCap: { value: 10, min: 1, max: 20, step: 1 },
  heartsPerResist: { value: 0.5, min: 0, max: 2, step: 0.1 },
  damagePerStrength: { value: 0.25, min: 0, max: 1, step: 0.05 },
  reachStep: { value: 1, min: 0, max: 4, step: 0.5 },
  perceptionStep: { value: 0.05, min: 0, max: 0.2, step: 0.01 },
  agilityStep: { value: 0.07, min: 0, max: 0.2, step: 0.01 },
  // creatures
  wolfSight: { value: 80, min: 20, max: 200, step: 5 },
  wolfRoar: { value: 1.1, min: 0.2, max: 3, step: 0.1 },
  wolfCharge: { value: 150, min: 50, max: 300, step: 5 },
  beastSlamWarn: { value: 0.85, min: 0.2, max: 2, step: 0.05 },
  slimeHop: { value: 1.2, min: 0.3, max: 3, step: 0.1 },
  skeletonWarn: { value: 0.6, min: 0.2, max: 2, step: 0.05 },
  // how creatures fight back (each one has a gesture first, and an opening you can learn)
  mashGap: { value: 0.6, min: 0.2, max: 1.5, step: 0.05 },        // swings closer than this, same side, count as "the same blow again"
  mashRead: { value: 2, min: 2, max: 8, step: 1 },                 // after this many, the creature has read you
  skeletonTurn: { value: 0.45, min: 0.1, max: 1.5, step: 0.05 },   // how slowly its shield turns to follow you
  skeletonOpen: { value: 0.8, min: 0.2, max: 2, step: 0.05 },      // panting after its cut: unguarded
  skeletonBashWarn: { value: 0.4, min: 0.15, max: 1.5, step: 0.05 },
  wolfStalk: { value: 1.4, min: 0.4, max: 4, step: 0.1 },          // circling before it roars
  wolfSkid: { value: 1.4, min: 0.2, max: 2, step: 0.05 },          // sliding to a stop after a charge: open
  batDiveWarn: { value: 0.45, min: 0.15, max: 1.5, step: 0.05 },
  batDaze: { value: 0.7, min: 0.2, max: 2, step: 0.05 },           // low and dizzy after a dive: the only time you reach it
  stumpHunker: { value: 1.1, min: 0.3, max: 3, step: 0.1 },        // bark shut: blows bounce
  stumpSpinWarn: { value: 0.5, min: 0.15, max: 1.5, step: 0.05 },
  beastStuck: { value: 0.8, min: 0.2, max: 2, step: 0.05 },        // the pale beast after a landing: open
  // the Queen
  channelTime: { value: 0.8, min: 0.2, max: 3, step: 0.1 },
  queenGap: { value: 2.2, min: 0.6, max: 5, step: 0.1 },
  queenGapPerFlame: { value: 0.3, min: 0, max: 1, step: 0.05 },
  handsWarn: { value: 0.9, min: 0.3, max: 2, step: 0.05 },
  wailWarn: { value: 1.0, min: 0.3, max: 2, step: 0.05 },
  slashWarn: { value: 0.7, min: 0.3, max: 2, step: 0.05 },
  wispSpeed: { value: 28, min: 5, max: 80, step: 1 },
  rageTime: { value: 6, min: 0, max: 15, step: 0.5 },
  // the one who listens (forest)
  beastHearWalk: { value: 46, min: 10, max: 120, step: 2 },
  beastHearLoud: { value: 130, min: 40, max: 300, step: 5 },
  beastChargeSpeed: { value: 150, min: 50, max: 300, step: 5 },
  beastTell: { value: 0.7, min: 0.2, max: 2, step: 0.05 },
  beastStun: { value: 3.2, min: 1, max: 8, step: 0.1 },
  beastHits: { value: 9, min: 1, max: 30, step: 1 },
  bellCooldown: { value: 5, min: 0, max: 15, step: 0.5 },
  // the mirror knight (mine)
  knightFalls: { value: 3, min: 1, max: 6, step: 1 },
  knightStill: { value: 2.5, min: 1, max: 8, step: 0.5 },
  // world and light
  dayLength: { value: 480, min: 60, max: 1800, step: 30 },
  startTime: { value: 0.47, min: 0, max: 1, step: 0.01 },
  lampRadius: { value: 56, min: 20, max: 120, step: 1 },
  windowGlow: { value: 22, min: 0, max: 50, step: 1 },
  heroLight: { value: 44, min: 0, max: 100, step: 1 },
  lanternLight: { value: 80, min: 20, max: 160, step: 1 },
  nightDark: { value: 0.6, min: 0.2, max: 0.9, step: 0.02 },
  vignette: { value: 0.35, min: 0, max: 1, step: 0.05 },
  actorPop: { value: 0.6, min: 0, max: 1, step: 0.05 },
  revealRadius: { value: 80, min: 20, max: 200, step: 4 },
  volume: { value: 0.35, min: 0, max: 1, step: 0.05 },
};
