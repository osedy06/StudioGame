// PROTOTYPE - NOT FOR PRODUCTION
// Every number that changes how the room feels. Units: art pixels, seconds.
const CFG = {
  view: { h: 360, minW: 480, maxW: 860, maxScale: 4 },
  step: 1 / 120,
  hero: {
    halfW: 8, h: 46, hp: 5,
    run: 168, accel: 1700, brake: 2300, airAccel: 1250,
    jumpV: 590, gravUp: 2060, gravDown: 2350, gravApex: 1150, apexV: 70, maxFall: 560, cutJump: 0.42,
    coyote: 0.1, buffer: 0.13, doubleV: 520,
    dashV: 520, dashT: 0.19, dashCd: 0.42, dashSafe: 0.07,
    swingT: 0.3, swingOn: 0.05, swingOff: 0.15, swingBuffer: 0.16, pogoV: 430, recoil: 95, blockedRecoil: 210,
    invuln: 1.0, hurtT: 0.26, hurtVX: 210, hurtVY: 250, clashWindow: 0.17, clashCalm: 0.5, // blades only meet with a single, well-timed swing
   
    reach: { side: [2, -54, 60, -4], up: [-27, -104, 27, -40], down: [-21, -16, 21, 36] },
  },
  bones: {
    halfW: 17, h: 100, hpShield: 8, hpNoShield: 10,
    walk: 64, run: 118, turnDelay: 0.34, turnDelay2: 0.24,
    guardDist: 135, blockMemory: 2.6, blocksToBash: 2,
    dodgeChance: 0.72, dodgeReact: 0.05, dodgeCd: 1.15, hopV: 275, hopUp: 235, gravity: 1500,
    stun: 1.25, flinchHits: 2, speed2: 0.82,
    think: [0.35, 0.8], think2: [0.15, 0.5],
    // wind = warning before the blow, on = blow, rest = opening after it; box = [x0, y0, x1, y1] in front of him
    moves: {
      slash: { wind: 0.52, on: 0.12, rest: 0.62, box: [-6, -100, 98, 0], step: 150, clash: true },
      slash2: { wind: 0.3, on: 0.12, rest: 0.72, box: [-6, -90, 100, 0], step: 170, clash: true },
      thrust: { wind: 0.56, on: 0.16, rest: 0.66, box: [8, -46, 116, -24], step: 420, clash: true },
      bash: { wind: 0.2, on: 0.12, rest: 0.42, box: [0, -72, 62, -6], step: 240, clash: false },
      upper: { wind: 0.36, on: 0.16, rest: 0.55, box: [-26, -196, 40, -84], step: 0, clash: false },
      smash: { wind: 0.42, on: 0.1, rest: 0.8, box: [-84, -22, 84, 2], step: 0, clash: false },
    },
  },
  bat: { hp: 2, see: 170, hover: 46, swoopV: 235, wind: 0.42, rest: 1.5, dodge: 0.55 },
  feel: { hitStop: 0.065, heavyStop: 0.13, hurtStop: 0.12, shakeHit: 3, shakeHurt: 7, shakeSmash: 8 },
};
const LEVEL = {
  w: 2400, h: 560, floor: 460, camLow: 172,
  solids: [
    [0, 0, 40, 560], [40, 0, 2360, 40], [40, 460, 500, 100], [40, 245, 150, 26],
    [540, 520, 260, 40], [800, 460, 240, 100], [905, 400, 135, 60], [1040, 270, 80, 290],
    [1120, 460, 1180, 100], [1240, 40, 44, 300], [2000, 40, 44, 300], [2300, 40, 100, 520],
  ],
  ledges: [[262, 385, 84], [596, 420, 62], [702, 384, 56], [952, 335, 64], [1120, 395, 52], [1172, 333, 68], [1392, 385, 108], [1786, 385, 108]],
  spikes: [540, 800, 502],
  start: [178, 460], lantern: [1212, 460], arena: [1284, 2000], gates: [1262, 2022],
  bones: [1664, 460], relic: [2170, 404], chest: [96, 245], bats: [[668, 300], [985, 250]],
};
