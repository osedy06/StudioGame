// PROTOTYPE - NOT FOR PRODUCTION
// The bone guard (reads the hero, blocks, dodges and answers) and the bats.
const BC = CFG.bones, over = (a, b) => a && b && a[0] < b[2] && a[2] > b[0] && a[1] < b[3] && a[3] > b[1];
// Postures. hand and shield are measured from his waist; sw is the blade angle (0 = forward, -90 = up).
const POSE = {
  idle: { hy: 0, lean: 2, head: 0, hand: [33, 2], sw: -62, sh: [10, 4], ff: 0, fb: 0 },
  guard: { hy: 5, lean: 8, head: -4, hand: [4, -8], sw: -112, sh: [30, -17], ff: 5, fb: -3 },
  hold: { hy: 6, lean: 12, head: -4, hand: [28, -2], sw: -38, sh: [-20, 8], ff: 7, fb: -6 },
  slashW: { hy: 4, lean: -16, head: 10, hand: [-12, -46], sw: -165, sh: [16, 2], ff: -3, fb: -6 },
  slashH: { hy: 9, lean: 26, head: -8, hand: [42, 12], sw: 34, sh: [-16, 0], ff: 20, fb: -8 },
  slash2W: { hy: 8, lean: 8, head: 0, hand: [-8, 16], sw: 150, sh: [18, -4], ff: 6, fb: -8 },
  slash2H: { hy: 3, lean: 14, head: -8, hand: [32, -36], sw: -58, sh: [-18, 4], ff: 18, fb: -10 },
  thrustW: { hy: 13, lean: -10, head: 6, hand: [-10, -8], sw: -4, sh: [22, -8], ff: 4, fb: -12 },
  thrustH: { hy: 13, lean: 30, head: -14, hand: [46, -8], sw: 0, sh: [-22, 2], ff: 24, fb: -14 },
  bashW: { hy: 8, lean: -8, head: 0, hand: [-6, 0], sw: -130, sh: [6, -16], ff: -2, fb: -6 },
  bashH: { hy: 5, lean: 22, head: -10, hand: [-10, 4], sw: -140, sh: [44, -20], ff: 18, fb: -6 },
  upperW: { hy: 14, lean: -4, head: -16, hand: [14, 6], sw: -80, sh: [16, 4], ff: 2, fb: -4 },
  upperH: { hy: -3, lean: -4, head: -24, hand: [14, -52], sw: -88, sh: [-12, 6], ff: 2, fb: -2 },
  air: { hy: -6, lean: -8, head: 12, hand: [0, -50], sw: -120, sh: [8, -4], ff: 6, fb: 4 },
  smashH: { hy: 17, lean: 34, head: -16, hand: [36, 22], sw: 62, sh: [-14, 6], ff: 16, fb: -12 },
  stun: { hy: 11, lean: 30, head: 26, hand: [12, 30], sw: 88, sh: [-16, 26], ff: 8, fb: -8 },
  hurt: { hy: 3, lean: -20, head: -18, hand: [22, 12], sw: -10, sh: [-14, 10], ff: -4, fb: -8 },
  hop: { hy: 6, lean: -10, head: 4, hand: [22, 0], sw: -70, sh: [22, -8], ff: 6, fb: 4 },
  break_: { hy: 7, lean: -28, head: -30, hand: [-14, -18], sw: -150, sh: [30, -20], ff: 4, fb: -10 },
};
const PARTS = ['footB', 'shinB', 'thighB', 'footF', 'shinF', 'thighF', 'pelvis', 'upF', 'torso', 'skull', 'sword', 'foreF', 'upB', 'foreB'];
class Bones {
  constructor() { this.reset(); }
  /** Back to a heap of bones on the floor. */
  reset() { Object.assign(this, { x: LEVEL.bones[0], y: LEVEL.bones[1], vx: 0, vy: 0, face: -1, st: 'heap', t: 0, hp: BC.hpShield + BC.hpNoShield, shield: true, cur: JSON.parse(JSON.stringify(POSE.idle)), pose: 'idle', rate: 10, walk: 0, think: 0.5, behind: 0, blocks: 0, blockT: 0, flash: 0, streak: 0, dodgeCd: 0, move: null, struck: false, react: null, eye: 0, dead: false, ground: true, last: '' }); const R = seeded(8); this.pile = PARTS.map((n, i) => ({ x: (R() - 0.5) * 64, y: -4 - R() * 12, rot: (R() - 0.5) * 5, d: R() * 0.45 })); }
  get box() { return [this.x - BC.halfW, this.y - BC.h, this.x + BC.halfW, this.y]; }
  get second() { return !this.shield; }
  get active() { return !['heap', 'rise', 'dead'].includes(this.st); }
  go(st, pose, rate = 12) { this.st = st; this.t = 0; if (pose) { this.pose = pose; this.rate = rate; } }
  /** Starts a blow: always a warning first, then the blow, then an opening. */
  attack(n) { this.move = n; this.struck = false; this.last = n; this.warned = false; this.go('wind', { slash: 'slashW', slash2: 'slash2W', thrust: 'thrustW', bash: 'bashW', upper: 'upperW', smash: 'thrustW' }[n], n === 'bash' ? 26 : 13); if (n === 'smash') { this.st = 'crouch'; } }
  /** The hero swings: he sees it a moment later and decides. */
  seesSwing() { const h = G.hero, dx = (h.x - this.x) * this.face; if (!this.active || dx < -10 || dx > 118 || h.y < this.y - 150) return; this.react = BC.dodgeReact; }
  think_() { const [a, b] = this.second ? BC.think2 : BC.think; return rr(a, b); }
  stance() { this.go('stance'); this.think = this.think_(); }
  hop(dir) { this.go('hop', 'hop', 16); this.vx = dir * BC.hopV; this.vy = -BC.hopUp; this.ground = false; this.dodgeCd = BC.dodgeCd; dust(this.x, this.y, 8, -dir * 80); SFX.jump(); }
  update(dt) {
    const s = this, h = G.hero, spd = s.second ? BC.speed2 : 1; s.t += dt; s.flash -= dt; s.dodgeCd -= dt; s.blockT -= dt; if (s.blockT <= 0) s.blocks = 0;
    const dx = h.x - s.x, ad = Math.abs(dx), ahead = dx * s.face; s.eye = lerp(s.eye, s.red ? 1 : 0, 1 - Math.exp(-18 * dt));
    if (s.st === 'heap') { if (h.x > LEVEL.arena[0] + 150 && !h.dead) { s.go('rise'); G.closeGates(true); SFX.bones(); } return; }
    if (s.st === 'rise') { if (s.t > 0.25 && rnd() < 0.2) chips(s.x + rr(-30, 30), s.y - rr(0, 40), 1, ['#cfc4a0', '#8f866a']); if (s.t > 1.5) { s.go('roar', 'break_', 14); SFX.heavy(); SFX.bones(); impact(0, 5); ring(s.x, s.y - 70, 120, '#f3e2b8', 0.5); } return; }
    if (s.st === 'dead') return;
    // reaction to a swing
    if (s.react !== null && (s.react -= dt) <= 0) { s.react = null; const free = ['stance', 'walk'].includes(s.st) || (s.st === 'rest' && s.t > BC.moves[s.move].rest * 0.75);
      if (free && ahead > 0 && s.dodgeCd <= 0 && s.ground && (s.second ? rnd() < BC.dodgeChance : rnd() < 0.22)) { s.hop(-Math.sign(dx) || 1); s.counter = s.second ? 'thrust' : null; } }
    const M = s.move && BC.moves[s.move];
    if (['stance', 'walk'].includes(s.st)) {
      if (ahead < -4) { s.behind += dt; if (s.behind > (s.second ? BC.turnDelay2 : BC.turnDelay)) { s.face = Math.sign(dx) || 1; s.behind = 0; } } else s.behind = 0;
      s.guarding = s.shield && ad < BC.guardDist; s.pose = s.guarding ? 'guard' : s.second ? 'hold' : 'idle'; s.rate = 13; s.think -= dt;
      const want = s.second ? 74 : 82, go = ad > want + 14 ? (ad > 170 ? BC.run : BC.walk) : ad < want - 26 ? -BC.walk * 0.8 : 0; s.vx = approach(s.vx, ahead < 0 ? 0 : s.face * go, 600 * dt);
      if (s.think <= 0 && ahead > -10 && !h.dead) { const above = h.y < s.y - 58 && ad < 62;
        if (above) s.attack('upper'); else if (ad > 190) { if (rnd() < 0.55) s.attack('smash'); else s.think = 0.3; } else if (ad > 92) s.attack(rnd() < (s.last === 'thrust' ? 0.3 : 0.72) ? 'thrust' : 'smash'); else { const r = rnd(); if (r < 0.5) s.attack('slash'); else if (r < 0.7 && s.shield) s.attack('bash'); else if (r < 0.82) s.hop(-s.face); else s.attack('thrust'); } }
    } else if (s.st === 'wind') {
      s.guarding = false; s.vx = approach(s.vx, 0, 900 * dt); const w = M.wind * spd; s.red = !M.clash; if (s.t < w * 0.35 && ahead < -4 && s.move !== 'slash2') s.face = Math.sign(dx) || 1;
      if (!s.warned && s.t > w - 0.26) { s.warned = true; SFX.glint(); s.glint = 0.26; }
      if (s.t >= w) { s.go('on', s.move + 'H', 38); s.vx = s.face * M.step; SFX.heavy(); if (s.move.startsWith('slash')) slash(SC.slashBones, 12, -50, s.face, 0.1, s, s.move === 'slash2' ? -1 : 1, 0.2); if (s.move === 'thrust' || s.move === 'upper') for (let i = 0; i < 10; i++) part({ x: s.x + s.face * rr(20, 60), y: s.y - rr(36, 60), vx: s.face * rr(100, 360), vy: rr(-12, 12), drag: 4, life: 0.25, col: '#ffe9c4', k: 'line' }); if (s.move === 'thrust') dust(s.x, s.y, 10, -s.face * 120); }
    } else if (s.st === 'on') {
      s.vx = approach(s.vx, 0, (s.move === 'thrust' ? 1500 : 900) * dt); if (!s.struck) s.strike(M);
      if (s.t > M.on) { s.red = false; if (s.move === 'slash' && (s.second ? rnd() < 0.65 : rnd() < 0.3) && !s.struck) { s.attack('slash2'); } else s.go('rest'); }
    } else if (s.st === 'rest') { s.vx = approach(s.vx, 0, 900 * dt); if (s.t > M.rest * 0.55) { s.pose = 'idle'; s.rate = 6; } if (s.t > M.rest * (s.second ? 0.9 : 1)) s.stance(); }
    else if (s.st === 'crouch') { s.red = true; s.vx = 0; if (!s.warned) { s.warned = true; SFX.glint(); s.glint = 0.3; } if (s.t > M.wind * spd) { s.go('leap', 'air', 18); s.ground = false; s.vy = -520; s.face = Math.sign(dx) || 1; s.vx = clamp(dx + h.vx * 0.25, -330, 330) / 0.7; SFX.jump(); dust(s.x, s.y, 14); } }
    else if (s.st === 'leap') { if (s.ground) { s.go('rest', 'smashH', 40); s.vx = 0; s.red = false; SFX.smash(); impact(0.05, CFG.feel.shakeSmash); for (const d of [-1, 1]) { dust(s.x + d * 26, s.y, 16, d * 240); } chips(s.x + s.face * 30, s.y, 18, ['#8b8a78', '#5c5e57', '#b3b199'], -Math.PI / 2, 1.2); ring(s.x, s.y - 2, 90, '#e8dcb8', 0.3, 0.16); s.strike(M); } }
    else if (s.st === 'hop') { if (s.ground) { s.vx *= 0.3; dust(s.x, s.y, 5); if (s.counter) { const c = s.counter; s.counter = null; s.face = Math.sign(dx) || 1; s.attack(c); } else s.stance(); } }
    else if (s.st === 'stun') { s.vx = approach(s.vx, 0, 500 * dt); if (rnd() < dt * 14) part({ x: s.x + s.face * 14 + rr(-14, 14), y: s.y - 104 + rr(-6, 6), vy: -14, life: 0.5, s: 2, col: '#ffe98a' }); if (s.t > BC.stun) s.stance(); }
    else if (s.st === 'flinch') { s.vx = approach(s.vx, 0, 700 * dt); if (s.t > 0.2) { if (s.streak >= BC.flinchHits) { s.streak = 0; s.hop(-Math.sign(dx) || 1); s.counter = rnd() < 0.5 ? 'thrust' : null; } else { s.streak = 0; s.stance(); s.think = Math.min(s.think, 0.3); } } }
    else if (s.st === 'roar') { s.vx = 0; if (s.t > 0.65) { s.streak = 0; s.stance(); } }
    if (!['stance', 'walk'].includes(s.st)) s.guarding = false;
    // body
    if (!s.ground) { s.vy += BC.gravity * dt; } s.x = clamp(s.x + s.vx * dt, LEVEL.arena[0] + 24, LEVEL.arena[1] - 24); s.y += s.vy * dt; if (s.y >= LEVEL.floor) { s.y = LEVEL.floor; s.vy = 0; s.ground = true; }
    s.walk += s.vx * s.face * dt * 0.085; if (s.ground && ad < 26 && h.ground && h.dashT <= 0 && !h.dead) h.push = approach(h.push, (dx < 0 ? -1 : 1) * 110, 1600 * dt); s.glint = (s.glint || 0) - dt;
  }
  hurtBox(M) { const [a, b, c, d] = M.box; return this.face > 0 ? [this.x + a, this.y + b, this.x + c, this.y + d] : [this.x - c, this.y + b, this.x - a, this.y + d]; }
  strike(M) {
    const s = this, h = G.hero, b = s.hurtBox(M); if (s.move === 'slash2' && s.t < 0.02) return;
    if (M.clash && h.blade && h.calm && G.time - h.swingAt < CFG.hero.clashWindow && over(h.blade, b) && (h.x - s.x) * s.face > 0) { // blades meet
      s.struck = true; const X = (h.x + s.x) / 2, Y = h.y - 34; SFX.clash(); impact(CFG.feel.heavyStop, 6); sparks(X, Y, -Math.PI / 2, 34, ['#ffffff', '#fff2b0', '#ffc860'], 1.5); ring(X, Y, 70, '#fff6d0', 0.35); FX.flash = 0.16; FX.flashCol = '#fff4d0'; h.struck.add(s); h.bounce('clash'); h.inv = Math.max(h.inv, 0.35); G.stats.clash++; s.red = false; s.go('stun', 'stun', 16); s.vx = -s.face * 150; s.streak = 0; return; }
    if (over(h.box, b) && h.damage(1, Math.sign(h.x - s.x) || s.face)) { s.struck = true; G.stats.by = (G.stats.by || '') + s.move + ' '; }
  }
  /** The hero's blade reached him. */
  takeHit(h) {
    const s = this; if (!s.active || h.struck.has(s)) return; h.struck.add(s); const front = (h.x - s.x) * s.face > 0, X = clamp(h.x + h.face * 34, s.x - 16, s.x + 16), Y = h.swingKind === 'down' ? s.y - 98 : h.y - 32;
    // from the front he only opens up after his own blow, when stunned, or while he staggers
    const open = ['rest', 'stun', 'flinch', 'hop'].includes(s.st);
    if (!open && front && h.swingKind !== 'down') { // shield, or his blade once the shield is gone
      s.blocks++; s.blockT = BC.blockMemory; SFX.clang(); sparks(s.x + s.face * 34, Y, s.face > 0 ? 0 : Math.PI, 16); impact(0.05, 2); h.bounce('block'); s.vx = -s.face * 60; G.stats.blocked++; if (s.blocks >= (s.shield ? BC.blocksToBash : 1) && ['stance', 'walk'].includes(s.st)) { s.blocks = 0; s.attack(s.shield ? 'bash' : 'slash2'); } return; }
    s.hp--; s.flash = 0.09; s.streak++; SFX.hit(); SFX.bones(); impact(CFG.feel.hitStop, CFG.feel.shakeHit); const d = h.swingKind === 'down' ? -Math.PI / 2 : h.face > 0 ? -0.3 : Math.PI + 0.3; sparks(X, Y, d, 14, ['#ffffff', '#cfefff', '#ffe6a8']); chips(X, Y, 9, ['#efe6c8', '#cfc4a0', '#8f866a'], d); ring(X, Y, 26, '#ffffff', 0.16); h.bounce('hit'); G.stats.hits++;
    if (s.hp <= 0) { s.die(); return; }
    if (s.shield && s.hp <= BC.hpNoShield) { s.breakShield(); return; }
    if (s.st === 'stun') { s.vx = h.face * 40; if (s.streak >= 4) { s.streak = 0; s.hop(-Math.sign(h.x - s.x) || 1); } return; }
    if (['stance', 'walk', 'rest', 'flinch'].includes(s.st)) { s.go('flinch', 'hurt', 30); s.vx = h.face * 90; if (s.streak >= BC.flinchHits) { s.streak = 0; s.hop(-Math.sign(h.x - s.x) || 1); s.counter = rnd() < 0.5 ? 'thrust' : null; } }
  }
  breakShield() {
    const s = this; s.shield = false; s.red = false; SFX.shatter(); impact(0.16, 8); FX.flash = 0.2; FX.flashCol = '#ffe2b0'; const m = META.shield, x = s.x + s.face * 28, y = s.y - 58;
    for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) part({ x: x + i * 13 - 20, y: y + j * 13 - 20, vx: (i - 1.5) * 90 + rr(-40, 40), vy: -rr(80, 320), g: 760, life: rr(1.4, 2.4), k: 'sprite', vr: rr(-0.1, 0.1), src: [m[0] + i * 14, m[1] + j * 14, 14, 14] }); ring(x, y, 80, '#ffd9a0', 0.4); s.go('roar', 'break_', 20); s.vx = 0; G.drop(s.x, s.y - 60);
  }
  die() {
    const s = this; s.st = 'dead'; s.dead = true; SFX.shatter(); SFX.bones(); impact(0.22, 10); FX.slow = 1.1; FX.flash = 0.35; FX.flashCol = '#ffffff'; ring(s.x, s.y - 50, 150, '#fff6d8', 0.7);
    for (const p of s.layout()) { const m = META['sk_' + p.n]; part({ x: p.x, y: p.y, vx: rr(-190, 190), vy: -rr(120, 430), g: 720, life: rr(4, 6), k: 'sprite', vr: rr(-0.09, 0.09), rot: p.r, src: m }); } G.won();
  }
  /** Where every bone is right now, in the world. */
  layout() {
    const s = this, c = s.cur, J = JOINT, W = J.waist, rel = k => [J[k][0] - W[0], J[k][1] - W[1]], rot = ([x, y], a) => [x * Math.cos(a) - y * Math.sin(a), x * Math.sin(a) + y * Math.cos(a)], dst = (a, b) => Math.hypot(J[a][0] - J[b][0], J[a][1] - J[b][1]), ang = (a, b) => Math.atan2(J[b][1] - J[a][1], J[b][0] - J[a][0]);
    const lean = c.lean * D2R, out = [], wy = s.y - 42 + c.hy + (s.ground ? Math.sin(G.time * 3.2) * 0.8 : 0), put = (n, p, r) => { r = Number.isFinite(r) ? r : 0; out.push({ n, x: s.x + p[0] * s.face, y: wy + p[1], r: r * s.face }); };
    const ik = (a, t, l1, l2, side) => { let dx = t[0] - a[0], dy = t[1] - a[1], d = Math.hypot(dx, dy) || 0.01; const D = clamp(d, Math.abs(l1 - l2) + 0.5, l1 + l2 - 0.2), ux = dx / d, uy = dy / d, k = (l1 * l1 - l2 * l2 + D * D) / (2 * D), q = Math.sqrt(Math.max(0, l1 * l1 - k * k)) * side; return [[a[0] + ux * k - uy * q, a[1] + uy * k + ux * q], [a[0] + ux * D, a[1] + uy * D]]; };
    const legs = [['B', c.fb, Math.PI], ['F', c.ff, 0]], moving = Math.abs(s.vx) > 12 && ['stance', 'walk'].includes(s.st);
    for (const [L, off, ph] of legs) { const an = rel('an' + L), w = s.walk + ph, f = [an[0] + off + (moving ? Math.cos(w) * 11 : 0), an[1] - c.hy - (moving ? Math.max(0, -Math.sin(w)) * 8 : 0) - (s.ground ? 0 : 6)], hip = rel('hi' + L), [kn, ft] = ik(hip, f, dst('hi' + L, 'kn' + L), dst('kn' + L, 'an' + L), -1);
      put('foot' + L, ft, s.ground ? 0 : 0.4); put('shin' + L, kn, Math.atan2(ft[1] - kn[1], ft[0] - kn[0]) - ang('kn' + L, 'an' + L)); put('thigh' + L, hip, Math.atan2(kn[1] - hip[1], kn[0] - hip[0]) - ang('hi' + L, 'kn' + L)); }
    const shF = rot(rel('shF'), lean), shB = rot(rel('shB'), lean), neck = rot(rel('neck'), lean), [eF, hF] = ik(shF, c.hand, dst('shF', 'elF'), dst('elF', 'haF'), 1), [eB, hB] = ik(shB, c.sh, dst('shB', 'elB'), dst('elB', 'haB'), 1);
    put('pelvis', [0, 0], lean * 0.3); put('upF', shF, Math.atan2(eF[1] - shF[1], eF[0] - shF[0]) - ang('shF', 'elF')); put('torso', [0, 0], lean); put('skull', neck, lean * 0.5 + c.head * D2R + Math.sin(G.time * 2.3) * 0.03); put('sword', hF, c.sw * D2R - ang('haF', 'tip')); put('foreF', eF, Math.atan2(hF[1] - eF[1], hF[0] - eF[0]) - ang('elF', 'haF')); put('upB', shB, Math.atan2(eB[1] - shB[1], eB[0] - shB[0]) - ang('shB', 'elB')); put('foreB', eB, Math.atan2(hB[1] - eB[1], hB[0] - eB[0]) - ang('elB', 'haB')); this.hB = hB; this.wy = wy; this.tipP = [hF[0] + Math.cos(c.sw * D2R) * 54, hF[1] + Math.sin(c.sw * D2R) * 54]; return out;
  }
  ease(dt) { const c = this.cur, T = POSE[this.pose], k = 1 - Math.exp(-this.rate * dt); for (const n in T) if (Array.isArray(T[n])) { c[n][0] = lerp(c[n][0], T[n][0], k); c[n][1] = lerp(c[n][1], T[n][1], k); } else if (n === 'sw') { let d = (T.sw - c.sw) % 360; if (d > 200) d -= 360; if (d < -200) d += 360; c.sw += d * k; } else c[n] = lerp(c[n], T[n], k); }
  draw(c) {
    const s = this; if (s.st === 'dead') return; const img = s.flash > 0 ? tinted('#ffffff', 0.9) : ATLAS; let L = s.layout(); const asm = s.st === 'heap' ? 0 : s.st === 'rise' ? s.t : 9;
    if (asm < 2) L = L.map((p, i) => { const q = s.pile[i], k = clamp((asm - 0.2 - q.d) / 0.6, 0, 1), e = k * k * (3 - 2 * k), sh = asm > 0 && k === 0 ? Math.sin(asm * 70 + i) * 1.3 : 0; return { n: p.n, x: lerp(s.x + q.x + sh, p.x, e), y: lerp(s.y + q.y, p.y, e) - Math.sin(e * Math.PI) * 26, r: lerp(q.rot, p.r, e) }; });
    for (const p of L) spr(c, 'sk_' + p.n, p.x, p.y, p.r, s.face, 1, img);
    const sk = L.find(p => p.n === 'skull'); if (asm > 0.9) { c.save(); c.translate(sk.x, sk.y); c.scale(s.face, 1); c.rotate(sk.r * s.face); const a = s.st === 'stun' ? 0.25 : 1; c.globalAlpha = a; for (const ex of [7, 17.5]) { c.fillStyle = s.eye > 0.5 ? '#ff4a30' : '#69d8ff'; c.fillRect(ex - 1, -16, 3, 3); c.fillStyle = '#ffffff'; c.fillRect(ex, -15, 1, 1); } c.globalAlpha = 1; c.restore(); s.eyeAt = [sk.x + s.face * 12, sk.y - 15]; }
    if (asm < 1.3 && s.shield) spr(c, 'shield', s.x + 34, s.y + 1 - Math.max(0, asm) * 16, 0, 0.8, 1, img); else if (s.shield) { const w = lerp(0.86, 0.6, clamp((s.hB[0] - 10) / 30, 0, 1)); c.save(); c.translate(s.x + s.hB[0] * s.face, s.wy + s.hB[1]); c.scale(s.face * w, 0.94); const m = META.shield; c.drawImage(img, m[0], m[1], m[2], m[3], -m[2] / 2, -m[3] / 2, m[2], m[3]); c.restore(); }
    if (s.glint > 0) { const k = Math.sin(clamp(s.glint / 0.26, 0, 1) * Math.PI), red = s.red, bash = s.move === 'bash', X = s.x + (bash ? s.hB[0] : s.tipP[0]) * s.face, Y = s.wy + (bash ? s.hB[1] : s.tipP[1]), n = 6 + 20 * k; c.fillStyle = red ? '#ff5a40' : '#ffffff'; c.save(); c.translate(X, Y); c.rotate(s.t * 3); for (let i = 0; i < 4; i++) { c.rotate(Math.PI / 2); c.beginPath(); c.moveTo(0, -2); c.lineTo(n, 0); c.lineTo(0, 2); c.fill(); } c.restore(); s.glintAt = [X, Y, red, k]; } else s.glintAt = null;
  }
}
class Bat {
  constructor(x, y) { this.home = [x, y]; this.reset(); }
  reset() { Object.assign(this, { x: this.home[0], y: this.home[1], vx: 0, vy: 0, hp: CFG.bat.hp, st: 'hang', t: rr(0, 2), flash: 0, dead: false, face: 1, flap: rr(0, 6) }); }
  get box() { return [this.x - 14, this.y - 14, this.x + 14, this.y + 12]; }
  seesSwing() { const h = G.hero; if (this.dead || this.st === 'dodge' || Math.hypot(h.x - this.x, h.y - 28 - this.y) > 105) return; if (this.st !== 'swoop' && this.st !== 'dazed' && rnd() < CFG.bat.dodge) { this.st = 'dodge'; this.t = 0; this.vx = Math.sign(this.x - h.x || 1) * 210; this.vy = -150; SFX.bat(); } }
  update(dt) {
    const s = this, h = G.hero, B = CFG.bat; if (s.dead) return; s.t += dt; s.flash -= dt; s.flap += dt * (s.st === 'swoop' ? 6 : 15); const dx = h.x - s.x, dy = h.y - 30 - s.y, d = Math.hypot(dx, dy); if (Math.abs(dx) > 6 && s.st !== 'swoop') s.face = Math.sign(dx);
    if (s.st === 'hang') { s.vx = lerp(s.vx, (s.home[0] + Math.sin(s.t * 0.8) * 26 - s.x) * 1.6, dt * 3); s.vy = lerp(s.vy, (s.home[1] + Math.sin(s.t * 2.3) * 8 - s.y) * 3, dt * 4); if (d < B.see && s.t > 0.8 && !h.dead) { s.st = 'aim'; s.t = 0; SFX.bat(); } }
    else if (s.st === 'aim') { s.vx = lerp(s.vx, -Math.sign(dx) * 30, dt * 6); s.vy = lerp(s.vy, -60, dt * 6); if (s.t > B.wind) { s.st = 'swoop'; s.t = 0; s.vx = dx / (d || 1) * B.swoopV; s.vy = dy / (d || 1) * B.swoopV; } }
    else if (s.st === 'swoop') { if (over(h.box, [s.x - 9, s.y - 9, s.x + 9, s.y + 9])) h.damage(1, Math.sign(s.vx) || 1); if (s.t > 0.75) { s.st = 'hang'; s.t = 0.8 - B.rest; } }
    else if (s.st === 'dodge') { s.vx *= 1 - 3 * dt; s.vy *= 1 - 3 * dt; if (s.t > 0.4) { s.st = 'aim'; s.t = 0.1; } }
    else if (s.st === 'dazed') { s.vx *= 1 - 4 * dt; s.vy += 160 * dt; if (s.t > 0.35) { s.st = 'hang'; s.t = 0; } }
    s.x += s.vx * dt; s.y = Math.min(s.y + s.vy * dt, 448);
  }
  takeHit(h) { const s = this; if (s.dead || h.struck.has(s)) return; h.struck.add(s); s.hp--; s.flash = 0.09; SFX.hit(); impact(CFG.feel.hitStop, 2); sparks(s.x, s.y, h.face > 0 ? 0 : Math.PI, 12); h.bounce('hit'); s.st = 'dazed'; s.t = 0; s.vx = h.swingKind === 'side' ? h.face * 230 : 0; s.vy = h.swingKind === 'down' ? 120 : -60; if (s.hp <= 0) { s.dead = true; SFX.bat(); chips(s.x, s.y, 22, ['#5a4560', '#3a2c42', '#7d5f86', '#c0392b']); ring(s.x, s.y, 40, '#cdb4d8', 0.3); } }
  draw(c) { const s = this; if (s.dead) return; const m = META.bat, img = s.flash > 0 ? tinted('#ffffff', 0.9) : ATLAS, w = Math.sin(s.flap), a = 38, b = 70; c.save(); c.translate(s.x, s.y); c.scale(s.face * 0.62, 0.62); c.rotate(clamp(s.vx * s.face * 0.0014, -0.4, 0.5)); const Y = -m[3] / 2 - w * 3;
    c.save(); c.transform(1, w * 0.55, 0, 1, a - m[2] / 2, 0); c.drawImage(img, m[0], m[1], a, m[3], -a, Y, a, m[3]); c.restore(); c.save(); c.transform(1, -w * 0.55, 0, 1, b - m[2] / 2, 0); c.drawImage(img, m[0] + b, m[1], m[2] - b, m[3], 0, Y, m[2] - b, m[3]); c.restore(); c.drawImage(img, m[0] + a, m[1], b - a, m[3], a - m[2] / 2, Y, b - a, m[3]); c.restore(); }
}
