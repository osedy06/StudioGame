// PROTOTYPE - NOT FOR PRODUCTION
// Every number worth tuning in the 2.5D plaza test.
window.CFG = {
  hero: { speed: 5.2, height: 1.8, radius: 0.34, hearts: 5, stepUp: 0.5, gravity: 26,
    dodge: { speed: 13.5, time: 0.3, invulnerable: 0.27, cooldown: 0.5 },
    swing: { time: 0.3, hitAt: 0.1, range: 2.1, arcDot: 0.1, chainWindow: 0.35, lunge: 3.2 },
    hurtInvulnerable: 1.0, staggerTime: 0.35 },
  beast: { size: 1.18, life: 22, walk: 2.6, trot: 4.6, turn: 3.4, keepAway: 5.4,
    thinkMin: 0.7, thinkMax: 1.5, defendRange: 4.6, blockChance: 0.55, blockTime: 0.75, maxHitsInARow: 3,
    swipe: { windup: 0.55, counterWindup: 0.4, strike: 0.2, recover: 0.95, reach: 3.7 },
    slam: { windup: 0.85, recover: 1.25, waveSpeed: 9, waveReach: 7.5 },
    charge: { windup: 0.85, speed: 13.5, distance: 17, recover: 0.8, stun: 2.8 },
    leap: { windup: 0.6, air: 0.62, recover: 0.95, reach: 2.6 },
    dodge: { air: 0.36, distance: 4.4 }, angryAt: 0.5, angrySpeed: 1.25,
    step: { trigger: 0.62, time: 0.2, lift: 0.5 } },
  camera: { fov: 30, tilt: 0.61, near: 15, far: 21.5, yaw: 0.12, yawMax: 0.7 },
  volume: 0.35,
};
