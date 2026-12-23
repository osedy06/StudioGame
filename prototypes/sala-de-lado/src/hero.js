// PROTOTYPE - NOT FOR PRODUCTION
// The hero: movement, sword, dodge and the way he is drawn (joints cut from Edu's attack sheet).
const HC = CFG.hero;
class Hero {
  constructor() { this.cape = Array.from({ length: 8 }, () => ({ x: 0, y: 0, px: 0, py: 0 })); this.canDouble = false; this.spawn(...LEVEL.start); }
  /** Puts the hero on his feet at a point, healthy. */
  spawn(x, y) { Object.assign(this, { x, y, vx: 0, vy: 0, face: 1, ground: true, hp: HC.hp, coy: 0, buf: 0, dashT: 0, dashCd: 0, airDash: true, airJump: true, swing: -1, swingKind: 'side', swingN: 0, swingBuf: 0, struck: new Set(), inv: 0, hurt: 0, dead: 0, run: 0, sq: 0, safe: [x, y], landT: 9, alertT: 0, push: 0, drop: 0, lastStep: 0, blinkT: 0, safeT: 0, swingAt: -9, calm: true }); for (const c of this.cape) { c.x = c.px = x; c.y = c.py = y - 30; } }
  get box() { return [this.x - HC.halfW, this.y - HC.h, this.x + HC.halfW, this.y]; }
  /** Area the blade covers right now, or null. */
  get blade() { if (this.swing < HC.swingOn || this.swing > HC.swingOff) return null; const [a, b, c, d] = HC.reach[this.swingKind]; return this.face > 0 ? [this.x + a, this.y + b, this.x + c, this.y + d] : [this.x - c, this.y + b, this.x - a, this.y + d]; }
  update(dt) {
    const s = this; s.landT += dt; s.inv = Math.max(0, s.inv - dt); s.dashCd -= dt; s.alertT -= dt; s.safeT -= dt; s.drop -= dt; s.sq = lerp(s.sq, 0, 1 - Math.exp(-14 * dt)); s.blinkT += dt;
    if (s.dead) { s.dead += dt; s.vy = Math.min(s.vy + HC.gravDown * dt, HC.maxFall); s.vx = approach(s.vx, 0, 300 * dt); s.move(dt); s.moveCape(dt); return; }
    s.buf = hit('jump') ? HC.buffer : s.buf - dt; s.swingBuf = hit('hit') ? HC.swingBuffer : s.swingBuf - dt; s.coy = s.ground ? HC.coyote : s.coy - dt;
    const dir = (down('right') ? 1 : 0) - (down('left') ? 1 : 0), stunned = s.hurt > 0; s.hurt -= dt; s.push = approach(s.push, 0, 900 * dt);
    if (!stunned && hit('dash') && s.dashCd <= 0 && s.dashT <= 0 && (s.ground || s.airDash)) {
      s.dashT = HC.dashT; s.dashCd = HC.dashT + HC.dashCd; if (!s.ground) s.airDash = false; if (dir) s.face = dir; s.swing = -1; s.vy = 0; s.ghostT = 0; SFX.dash(); dust(s.x, s.y - (s.ground ? 0 : 16), 9, -s.face * 130); s.sq = 0.22;
    }
    if (s.dashT > 0) { s.dashT -= dt; s.vx = s.face * HC.dashV; s.vy = 0; s.ghostT -= dt; if (s.ghostT <= 0) { s.ghostT = 0.032; FX.ghosts.push({ t: 0, life: 0.24, d: s.snapshot() }); } if (s.dashT <= 0) { s.vx = s.face * HC.run * 1.05; s.safeT = HC.dashSafe; } }
    else if (!stunned) {
      const free = s.swing < 0 || !s.ground; if (dir && s.swing < 0) s.face = dir;
      const top = dir * HC.run * (free ? 1 : 0.45); s.vx = approach(s.vx, top, (dir ? (s.ground ? HC.accel : HC.airAccel) : HC.brake * (s.ground ? 1 : 0.5)) * dt);
      if (s.buf > 0) {
        if (s.coy > 0 && down('down') && s.onLedge) { s.drop = 0.16; s.buf = 0; s.y += 2; s.ground = false; s.coy = 0; }
        else if (s.coy > 0) { s.vy = -HC.jumpV; s.buf = s.coy = 0; s.ground = false; s.rising = true; s.sq = -0.2; SFX.jump(); dust(s.x, s.y, 6); }
        else if (s.canDouble && s.airJump) { s.vy = -HC.doubleV; s.buf = 0; s.airJump = false; s.rising = true; s.sq = -0.22; SFX.air(); ring(s.x, s.y - 4, 24, '#bfefff', 0.3, 0.35); for (let i = 0; i < 16; i++) part({ x: s.x + rr(-9, 9), y: s.y - rr(0, 8), vx: rr(-60, 60), vy: rr(20, 90), drag: 2, life: rr(0.25, 0.55), col: ['#d9f6ff', '#7fd4f5'][rnd() * 2 | 0], s: 2, k: 'puff' }); }
      }
      if (s.rising && !down('jump') && s.vy < 0) { s.vy *= HC.cutJump; s.rising = false; }
      if (s.swingBuf > 0 && (s.swing < 0 || s.swing > HC.swingT - 0.05)) s.startSwing();
    }
    if (s.dashT <= 0) { const near = Math.abs(s.vy) < HC.apexV && down('jump') && !s.ground; s.vy = Math.min(HC.maxFall, s.vy + (near ? HC.gravApex : s.vy < 0 ? HC.gravUp : HC.gravDown) * dt); }
    if (s.vy > 0) s.rising = false;
    if (s.swing >= 0) { s.swing += dt; if (s.swing > HC.swingT) { s.swing = -1; s.alertT = 1.4; } }
    s.move(dt); s.moveCape(dt);
    if (s.ground && Math.abs(s.vx) > 30) { s.run += Math.abs(s.vx) * dt * 0.062; const k = Math.floor(s.run / Math.PI); if (k !== s.lastStep) { s.lastStep = k; SFX.step(); dust(s.x - s.face * 3, s.y, 1, -s.vx * 0.2); } }
    if (s.y > LEVEL.spikes[2] + 14 && s.x > LEVEL.spikes[0] - 6 && s.x < LEVEL.spikes[1] + 6) { s.damage(1, s.face, true); if (!s.dead) G.fade = { t: 0, mid: () => { [s.x, s.y] = s.safe; s.vx = s.vy = 0; s.hurt = 0; for (const c of s.cape) { c.x = c.px = s.x; c.y = c.py = s.y - 30; } } }; }
  }
  startSwing() {
    const s = this; s.swingBuf = 0; s.swing = 0; s.struck.clear(); s.calm = G.time - (s.swingAt ?? -9) > HC.clashCalm; s.swingAt = G.time; s.swingN++;
    s.swingKind = down('up') ? 'up' : down('down') && !s.ground ? 'down' : 'side'; SFX.swing();
    const dir = (down('right') ? 1 : 0) - (down('left') ? 1 : 0); if (dir) s.face = dir;
    const k = s.swingKind, alt = s.swingN % 2 ? 1 : -1;
    if (k === 'side') { slash(SC.slashHero, 10 * s.face, -28, s.face, 0.08 * alt, s, alt); if (s.ground) s.push = s.face * 85; } else if (k === 'up') slash(SC.slashHero, 0, -44, s.face, -1.35, s, alt); else slash(SC.slashHero, 0, -14, s.face, 1.65, s, alt);
    if (G.bones) G.bones.seesSwing(); for (const b of G.bats) b.seesSwing();
  }
  /** What happens to the hero when his blade meets something. kind: hit, block, clash. */
  bounce(kind) {
    const s = this; if (s.swingKind === 'down' && kind !== 'block') { s.vy = -HC.pogoV; s.airDash = s.airJump = true; s.rising = false; s.sq = -0.15; return; }
    if (s.swingKind === 'down') { s.vy = -HC.pogoV * 0.8; return; } if (s.swingKind === 'side') s.push = -s.face * (kind === 'hit' ? HC.recoil : HC.blockedRecoil) * (kind === 'clash' ? 0.8 : 1);
  }
  /** Takes damage unless he is dodging or just got hurt. */
  damage(n, dir, sure = false) {
    const s = this; if (s.dead || G.god || (!sure && (s.inv > 0 || s.dashT > 0 || s.safeT > 0))) return false;
    s.hp -= n; s.inv = HC.invuln; s.hurt = HC.hurtT; s.swing = -1; s.dashT = 0; s.vx = dir * HC.hurtVX; s.vy = -HC.hurtVY; s.ground = false; s.push = 0; SFX.hurt(); impact(CFG.feel.hurtStop, CFG.feel.shakeHurt); FX.flash = 0.22; FX.flashCol = '#ff3a2a'; sparks(s.x, s.y - 28, dir > 0 ? 0 : Math.PI, 16, ['#ff6a4a', '#ffd0b0', '#c22a20']); ring(s.x, s.y - 26, 40, '#ff8a6a', 0.3); G.stats.hurt++;
    if (s.hp <= 0) { s.dead = 0.001; G.stats.falls++; FX.slow = 0.7; } return true;
  }
  move(dt) {
    const s = this, sol = G.solids; let nx = s.x + (s.vx + s.push) * dt; const w = HC.halfW, h = HC.h;
    for (const [a, b, c, d] of sol) if (s.y > b + 0.01 && s.y - h < b + d && nx + w > a && nx - w < a + c) { if (s.x <= a + c / 2 && s.x + w <= a + 6) nx = a - w; else if (s.x - w >= a + c - 6) nx = a + c + w; else continue; s.vx = 0; s.push = 0; }
    s.x = nx; const was = s.ground, py = s.y; let ny = s.y + s.vy * dt; s.ground = false; s.onLedge = false;
    for (const [a, b, c, d] of sol) if (s.x + w > a && s.x - w < a + c) {
      if (s.vy >= 0 && py <= b + 4 && ny >= b) { ny = b; s.ground = true; }
      else if (s.vy < 0 && py - h >= b + d - 4 && ny - h < b + d) { // bumped his head on a corner: slide round it
        if (s.x - (a + c) > -7 && s.x > a + c - 7) { s.x = a + c + w; continue; } if (a - s.x > -7 && s.x < a + 7) { s.x = a - w; continue; } ny = b + d + h; s.vy = 0; }
    }
    if (s.vy >= 0 && s.drop <= 0) for (const [a, b, c] of LEVEL.ledges) if (s.x + w * 0.6 > a && s.x - w * 0.6 < a + c && py <= b + 1 && ny >= b) { ny = b; s.ground = s.onLedge = true; }
    if (s.ground) { if (!was) { if (s.vy > 180) { s.sq = clamp(s.vy / 1700, 0.08, 0.3); SFX.land(); dust(s.x, ny, s.vy > 400 ? 9 : 4); s.landT = 0; } } s.vy = 0; s.airDash = s.airJump = true; if (s.x < LEVEL.spikes[0] - 26 || s.x > LEVEL.spikes[1] + 26 || s.onLedge) s.safe = [s.x, ny]; }
    s.y = ny;
  }
  moveCape(dt) {
    const s = this, lean = s.pose().lean * D2R, ax = s.x + s.face * (-5 * Math.cos(lean) + 22 * Math.sin(lean)), ay = s.y - 17 - 21 * Math.cos(lean) + (s.hipDrop || 0), C = s.cape; C[0].x = ax; C[0].y = ay;
    const wind = Math.sin(G.time * 2.1) * 26 + Math.sin(G.time * 5.3) * 14;
    for (let i = 1; i < C.length; i++) { const c = C[i], vx = (c.x - c.px) * 0.965, vy = (c.y - c.py) * 0.965; c.px = c.x; c.py = c.y; c.x += vx + (wind * 0.6 * (i / 8) - s.face * 10 + Math.sin(G.time * 11 - i * 0.9) * clamp(Math.abs(s.vx) + Math.abs(s.vy), 0, 400) * 0.9) * dt * dt * 9; c.y += vy + 620 * dt * dt + Math.cos(G.time * 9 - i) * Math.abs(s.vx) * dt * dt * 0.8; }
    for (let it = 0; it < 4; it++) for (let i = 1; i < C.length; i++) { const a = C[i - 1], b = C[i], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 1, L = 4.1; b.x = a.x + dx / d * L; b.y = a.y + dy / d * L; const lim = s.x - s.face * (3 + i * 0.75); if (s.face > 0 ? b.x > lim : b.x < lim) b.x = lerp(b.x, lim, 0.5); if (s.ground && b.y > s.y - 3) b.y = s.y - 3; }
  }
  /** Joint angles for this instant. */
  pose() {
    const s = this, t = s.blinkT; let up = 'he_up1', lean = 0, a = [9, 5, -34, -25], hx = [6, -5], bob = 0, upRot = 0;
    const moving = Math.abs(s.vx) > 25;
    if (s.dead) { up = 'he_up3'; lean = -Math.min(80, s.dead * 260); a = [40, 10, 10, -30]; }
    else if (s.hurt > 0) { up = 'he_up1'; lean = -24; a = [46, 12, 6, -34]; }
    else if (s.dashT > 0) { up = 'he_up1'; lean = 30; a = [18, -46, -46, -78]; upRot = 0; }
    else if (!s.ground) { const k = clamp((s.vy + 260) / 560, 0, 1); a = [lerp(66, 30, k), lerp(-18, 4, k), lerp(-22, -40, k), lerp(-66, -20, k)]; lean = lerp(9, -4, k); if (!s.airJump && s.vy < 0) { lean += 8; a = [70, -30, 30, -60]; } }
    else if (moving) { const p = s.run, v = clamp(Math.abs(s.vx) / HC.run, 0.4, 1), leg = q => { const th = 8 + 48 * v * Math.sin(q); return [th, th - 12 - 66 * v * Math.max(0, Math.cos(q))]; }; a = [...leg(p), ...leg(p + Math.PI)]; hx = [2, -2]; lean = 11 * v; bob = -Math.abs(Math.sin(p)) * 2.5; }
    else { up = 'he_up3'; bob = Math.sin(t * 3) * 0.6; if (s.landT < 0.14) { a = [38, -8, -30, -52]; lean = 8; } }
    if (s.swing >= 0) { const q = s.swing, odd = s.swingN % 2; up = q < 0.045 ? (odd ? 'he_up0' : 'he_up3') : q < 0.19 ? 'he_up2' : 'he_up1';
      if (s.swingKind === 'side') { lean = q < 0.045 ? -8 : q < 0.19 ? 13 : 5; if (s.ground && !moving) a = [30, -4, -38, -34]; } else if (s.swingKind === 'up') { if (q >= 0.045 && q < 0.19) lean = -62; else lean = -14; } else { lean = q < 0.045 ? 10 : q < 0.22 ? 72 : 20; a = [-14, -60, -40, -80]; } }
    return { up, lean, a, hx, bob };
  }
  snapshot() { const p = this.pose(); return { p, x: this.x, y: this.y, face: this.face, sq: this.sq, air: !this.ground }; }
  drawBody(c, o, img) {
    const { p, x, y, face } = o, A = p.a, F = [6, 10], B = [9, 11.3], cs = d => Math.cos(d * D2R), sn = d => Math.sin(d * D2R), hipH = Math.max(F[0] * cs(A[0]) + F[1] * cs(A[1]), B[0] * cs(A[2]) + B[1] * cs(A[3]), 8), hip = o.air ? -17 : -hipH - 0.5;
    this.hipDrop = 17 + hip; c.save(); c.translate(x, y); c.scale(face * (1 + o.sq), 1 - o.sq);
    const leg = (n, hx, L, a1, a2, r1, r2) => { const kx = hx + L[0] * sn(a1), ky = hip + L[0] * cs(a1); spr(c, 'he_boot' + n, kx, ky, -(a2 - r2) * D2R, 1, 1, img); spr(c, 'he_thigh' + n, hx, hip, -(a1 - r1) * D2R, 1, 1, img); };
    leg('B', p.hx[1], B, A[2], A[3], -34, -25); leg('F', p.hx[0], F, A[0], A[1], 9, 5); spr(c, p.up, 0, hip + p.bob, p.lean * D2R, 1, 1, img); c.restore();
  }
  drawCape(c) {
    const o = Hero.cv || (Hero.cv = mk(120, 120)), k = o.x, C = this.cape, ox = Math.round(this.x) - 60, oy = Math.round(this.y) - 80, W = [2.4, 3.8, 4.8, 5.4, 5.4, 4.8, 3.6, 1.6]; k.clearRect(0, 0, 120, 120);
    const discs = (grow, col, dx, dy, f) => { k.fillStyle = col; for (let i = 0; i < C.length - 1; i++) for (let j = 0; j < 4; j++) { const t = j / 4, x = lerp(C[i].x, C[i + 1].x, t) - ox + dx, y = lerp(C[i].y, C[i + 1].y, t) - oy + dy, r = (lerp(W[i], W[i + 1], t) + grow) * f; for (let yy = Math.ceil(-r); yy <= r; yy++) { const w = Math.sqrt(r * r - yy * yy); k.fillRect(Math.round(x - w), Math.round(y + yy), Math.max(1, Math.round(w * 2)), 1); } } };
    discs(1, '#2b0b14', 0, 0, 1); discs(0, '#8a2429', 0, 0, 1); discs(0, '#4f1420', this.face * 1.6, 2, 0.72); discs(0, '#b03a38', -this.face * 2, -1.6, 0.3); c.drawImage(o, ox, oy);
  }
  draw(c) {
    if (this.inv > 0 && !this.dead && this.hurt <= 0 && Math.floor(this.inv * 14) % 2) return; const o = this.snapshot(); this.drawCape(c); this.drawBody(c, o, this.hurt > HC.hurtT - 0.08 ? tinted('#ffffff', 0.85) : ATLAS);
  }
}
