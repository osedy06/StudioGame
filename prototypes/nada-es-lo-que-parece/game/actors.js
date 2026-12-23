// PROTOTYPE - NOT FOR PRODUCTION
// The hero, the creatures (several lie about their strength), materials and drops.
'use strict';
let S = null; // play state for this session (not saved): hero body, timers, open panels

function newHero(x, y) { return { x, y, dir: 0, walkT: 0, moving: false, atk: 0, atkCd: 0, dodge: 0, dodgeCd: 0, dodgeDir: [0, 1], inv: 0, kx: 0, ky: 0, kt: 0, still: 0 }; }
const DIRV = [[0, 1], [-1, 0], [1, 0], [0, -1]];

// ---- Collision ------------------------------------------------------------------------------------
function blocked(x, y) {
  const z = Z;
  if (z.bounds) { if (x < z.bounds.x0 || x > z.bounds.x1 || y < z.bounds.y0 || y > z.bounds.y1) return true; }
  else if (x < 2 || y < 4 || x > z.w - 2 || y > z.h - 2) return true;
  if (z.grid) { const tx = Math.floor(x / T), ty = Math.floor(y / T); if (z.grid[ty] && z.grid[ty][tx]) return true; }
  for (const s of z.solids) if (x > s.x && x < s.x + s.w && y > s.y && y < s.y + s.h) return true;
  if (z.boss && z.boss.blocks && z.boss.blocks(x, y)) return true;
  return false;
}
function moveBy(e, dx, dy) { if (!blocked(e.x + dx, e.y)) e.x += dx; if (!blocked(e.x, e.y + dy)) e.y += dy; }
function walkTo(e, tx, ty, speed, dt) {
  const dx = tx - e.x, dy = ty - e.y, d = Math.hypot(dx, dy); if (d < 1.5) return true;
  const ox = e.x, oy = e.y; moveBy(e, dx / d * speed * dt, dy / d * speed * dt);
  if (Math.abs(dx) > 0.5) e.flip = dx < 0; e.walkT += dt;
  return Math.hypot(e.x - ox, e.y - oy) < 0.01;
}

// ---- The hero -------------------------------------------------------------------------------------
function updateHero(dt, locked) {
  const h = S.hero;
  h.inv = Math.max(0, h.inv - dt); h.dodgeCd -= dt; h.atkCd -= dt; h.atk = Math.max(0, h.atk - dt);
  let ix = 0, iy = 0;
  if (!locked) { if (held('ArrowLeft') || held('KeyA')) ix -= 1; if (held('ArrowRight') || held('KeyD')) ix += 1; if (held('ArrowUp') || held('KeyW')) iy -= 1; if (held('ArrowDown') || held('KeyS')) iy += 1; }
  if (!locked && anyPressed('ShiftLeft', 'ShiftRight', 'KeyK') && h.dodgeCd <= 0) {
    h.dodge = tune.dodgeTime; h.dodgeCd = dodgeCd(); h.dodgeDir = (ix || iy) ? [ix, iy] : DIRV[h.dir]; tone(300, 0.08, 'triangle', 0.15); makeNoise(h.x, h.y, tune.beastHearLoud * 0.6);
  }
  h.moving = false; let vx = 0, vy = 0;
  if (h.kt > 0) { h.kt -= dt; vx = h.kx; vy = h.ky; }
  else if (h.dodge > 0) { h.dodge -= dt; const [dx, dy] = h.dodgeDir, l = Math.hypot(dx, dy) || 1; vx = dx / l * tune.walkSpeed * tune.dodgeSpeed; vy = dy / l * tune.walkSpeed * tune.dodgeSpeed; h.moving = true; }
  else if (ix || iy) { const l = Math.hypot(ix, iy); vx = ix / l * tune.walkSpeed; vy = iy / l * tune.walkSpeed; h.dir = ix < 0 ? 1 : ix > 0 ? 2 : iy < 0 ? 3 : 0; h.moving = true; }
  if (h.atk > 0.08 && h.dodge <= 0) { vx *= 0.3; vy *= 0.3; }
  moveBy(h, vx * dt, vy * dt);
  if (h.moving) { h.walkT += dt; h.still = 0; } else h.still += dt;
  if (!locked && pressed('Space') && h.atkCd <= 0) swing();
}
function swing() {
  const h = S.hero; h.atk = 0.2; h.atkCd = tune.attackCooldown; tone(520, 0.05, 'square', 0.1); makeNoise(h.x, h.y, tune.beastHearLoud);
  const [fx, fy] = DIRV[h.dir], hx = h.x + fx * 14, hy = h.y - 10 + fy * 10, reach = swordReach();
  S.slash = { x: hx, y: hy, dir: h.dir, t: 0 }; fxSlash(h, reach);
  if (Z.boss && Z.boss.onSwing && Z.boss.onSwing(hx, hy, reach)) return;
  let hitAny = false;
  for (const e of Z.enemies) {
    if (e.gone || e.state === 'dead') continue;
    const big = e.size || 8;
    if (Math.hypot(e.x - hx, e.y - 10 - hy) > reach + big) continue;
    let g = guardOf(e, h);
    if (g === 'hit' && noteBlow(e, h) >= tune.mashRead) g = readBlow(e, h);   // the same blow once too often
    if (g === 'block') { blockBlow(e, h); hitAny = true; }
    else if (g === 'evade') evadeBlow(e);
    else { hitEnemy(e, swordDamage(), h.x, h.y); hitAny = true; }
  }
  if (hitAny) wearSword(1);
  if (P.gear.dur <= 0 && hitAny) notice('Con la espada rota apenas haces daño.');
}
/** The hero takes n hearts of damage. */
function hurt(n, fx, fy) {
  const h = S.hero; if (h.inv > 0 || h.dodge > 0 || S.fallen) return false;
  P.hp = Math.max(0, P.hp - n); h.inv = tune.iframes; S.shake = 0.25; tone(120, 0.2, 'sawtooth', 0.25);
  if (fx !== undefined) { const dx = h.x - fx, dy = h.y - fy, l = Math.hypot(dx, dy) || 1; h.kx = dx / l * tune.knockback; h.ky = dy / l * tune.knockback; h.kt = 0.12; }
  events.push({ type: 'hurt', n });
  if (P.hp <= 0) fall();
  return true;
}
function heroFrame(h) {
  // Edu's attack sheet: sword up, wind-up, strike, recovery (h.atk counts down from 0.2)
  if (h.atk > 0) return `atk_${h.dir}_${h.atk > 0.17 ? 0 : h.atk > 0.13 ? 1 : h.atk > 0.06 ? 2 : 3}`;
  const cyc = h.dir === 3 ? [0, 1, 2, 1] : [0, 1, 2, 3];
  return `hero_${h.dir}_${h.moving ? cyc[Math.floor(h.walkT * 7) % 4] : 0}`;
}
function drawHero() {
  const h = S.hero; if (S.fallen) return drawHeroFallen();
  shadow(h.x, h.y - 1, 7);
  if (h.inv > 0 && Math.floor(h.inv * 16) % 2) return;
  const k = heroFrame(h), [fx, fy] = DIRV[h.dir], lunge = h.atk > 0.06 && h.atk < 0.13 ? 2 : 0;
  if (h.dodge > 0) { for (let i = 1; i <= 2; i++) img(k, h.x - h.dodgeDir[0] * i * 6, h.y - h.dodgeDir[1] * i * 4, false, 0.25); }
  img(k, h.x + fx * lunge, h.y + fy * lunge);
}
function drawHeroFallen() {
  const h = S.hero, im = IMG.hero_1_0; if (!im) return; shadow(h.x, h.y - 1, 10);
  ctx.save(); ctx.translate(Math.round(h.x), Math.round(h.y - 4)); ctx.rotate(-Math.PI / 2); ctx.drawImage(im, -im.width / ART / 2, -im.height / ART / 2, im.width / ART, im.height / ART); ctx.restore();
}

// ---- Noise: the forest beast hunts by ear -----------------------------------------------------------------
function makeNoise(x, y, r) { if (Z && Z.boss && Z.boss.hear) Z.boss.hear(x, y, r); }

// ---- Creatures ------------------------------------------------------------------------------------
// None of them stands still to be hit. Each one shows a gesture before it dodges, blocks or strikes,
// and each one has an opening you can learn by watching. The same blow over and over gets read.
const ENEMY = {
  slime: { hp: 2, size: 7, dmg: 1 }, bat: { hp: 1, size: 7, dmg: 1 }, skeleton: { hp: 3.5, size: 9, dmg: 1 },
  wolf: { hp: 2, size: 12, dmg: 1 }, bunny: { hp: 1, size: 6, dmg: 0 }, stump: { hp: 5, size: 9, dmg: 1 }, critter: { hp: 99, size: 12, dmg: 0 },
};
function makeEnemy(kind, x, y, o) {
  const e = Object.assign({ kind, x, y, home: [x, y], t: rng() * 2, state: 'idle', flip: false, flash: 0, wait: rng() * 2, walkT: 0, vx: 0, vy: 0, gone: false, lies: false, z: 0, face: 1, mash: 0, trail: [] }, ENEMY[kind], o || {});
  if (kind === 'wolf' && !e.lies) e.hp = 6;        // looks meek, is not
  e.maxhp = e.hp; return e;
}
/** The same blow again (same side, no pause): creatures notice. Returns how many in a row. */
function noteBlow(e, h) {
  const same = S.t - (e.lastBlow === undefined ? -9 : e.lastBlow) < tune.mashGap && e.lastDir === h.dir;
  e.mash = same ? e.mash + 1 : 1; e.lastBlow = S.t; e.lastDir = h.dir; return e.mash;
}
/** Has it read you? Shown a blow before it acts, as a glint in its eye (see drawWary). */
function wary(e) { return e.mash >= tune.mashRead - 1 && S.t - e.lastBlow < tune.mashGap; }
/** Can a blow land right now? 'hit', 'block' (shield, bark) or 'evade' (in the air, out of reach). */
function guardOf(e, h) {
  if (e.z > 3 || (e.kind === 'wolf' && !e.lies && (e.crouch || e.state === 'charge'))) return 'evade';
  if (e.kind === 'bat') return e.state === 'daze' || e.state === 'dive' ? 'hit' : 'evade';
  if (e.kind === 'skeleton' && (e.state === 'walk' || e.state === 'wind' || e.state === 'bash') && (h.x - e.x) * e.face > -3) return 'block';
  if (e.kind === 'stump' && (e.state === 'hunker' || e.state === 'spinwarn')) return 'block';
  return 'hit';
}
/** For the play-test bots and the notebook: is this creature open to a blow right now? */
function foeOpen(e) {
  if (e.kind === 'skeleton') return e.state === 'open' || e.state === 'cut' || e.state === 'idle';
  if (e.kind === 'wolf' && !e.lies) return e.state === 'skid' || (e.state === 'stalk' && !e.hopT && !e.crouch && e.backCd > 0.3);
  if (e.kind === 'bat') return e.state === 'daze';
  if (e.kind === 'slime') return !e.hop && !e.crouch;
  if (e.kind === 'stump') return e.state === 'awake' || e.state === 'dizzy' || e.state === 'idle';
  if (e.kind === 'bunny' && e.state === 'beast') return !!e.stuck || (!e.slam && e.z < 1);
  return true;
}
function blockBlow(e, h) {
  const fx = e.x + (h.x < e.x ? -5 : 5), fy = e.y - 14;
  fxSpawn('hitspark', fx, fy, { px: 2, flip: h.x > e.x }); S.freeze = Math.max(S.freeze || 0, tune.hitStop * 0.7); S.shake = Math.max(S.shake, 0.08);
  tone(1400, 0.05, 'square', 0.14); tone(900, 0.08, 'triangle', 0.1, 0.03); e.guardT = 0.2;
  const dx = h.x - e.x, dy = h.y - e.y, l = Math.hypot(dx, dy) || 1; h.kx = dx / l * tune.knockback * 0.6; h.ky = dy / l * tune.knockback * 0.6; h.kt = 0.1;
  if (!e.toldBlock) { e.toldBlock = true; Z.fx.push({ type: 'txt', x: e.x, y: e.y - 40, t: 0, s: e.kind === 'stump' ? 'La corteza para el golpe' : 'Para el golpe con el escudo' }); }
  e.blocks = (e.blocks || 0) + 1;
  if (e.kind === 'skeleton' && (e.blocks >= 2 || e.mash >= tune.mashRead) && e.state === 'walk') { e.state = 'bash'; e.t = 0; e.blocks = 0; tone(260, 0.1, 'square', 0.12); }
}
function evadeBlow(e) {
  if (!e.toldEvade) { e.toldEvade = true; Z.fx.push({ type: 'txt', x: e.x, y: e.y - 36, t: 0, s: e.kind === 'bat' ? 'Vuela fuera de tu alcance' : 'Lo esquiva' }); }
  tone(240, 0.05, 'triangle', 0.08);
}
/** It read you: each kind answers the same blow its own way. */
function readBlow(e, h) {
  e.mash = 0; const dx = e.x - h.x, dy = e.y - h.y, l = Math.hypot(dx, dy) || 1;
  if (e.kind === 'slime') { e.crouch = 0; e.hop = { t: 0, vx: dx / l * 90, vy: dy / l * 90, back: true }; e.wait = 0.5; return 'evade'; }
  if (e.kind === 'wolf' && !e.lies && (e.state === 'stalk' || e.state === 'skid')) { e.state = 'stalk'; e.t = 0; e.hopT = 0.01; e.hv = [dx / l * 120, dy / l * 120]; return 'evade'; }
  if (e.kind === 'stump' && (e.state === 'awake' || e.state === 'dizzy')) { e.state = 'hunker'; e.t = 0; tone(150, 0.15, 'square', 0.12); return 'block'; }
  if (e.kind === 'skeleton' && e.state !== 'idle') { if (e.state === 'open' || e.state === 'cut') { e.face = h.x < e.x ? -1 : 1; e.flip = e.face < 0; } e.state = 'bash'; e.t = 0; tone(260, 0.1, 'square', 0.12); return 'block'; }
  if (e.kind === 'bunny' && e.state === 'beast') { e.slamT = Math.min(e.slamT, 0.15); e.stuck = 0; return 'hit'; }
  return 'hit';
}
function hitEnemy(e, dmg, fx, fy) {
  e.flash = 0.12; e.recoil = 0.18; tone(700, 0.06, 'square', 0.14); fxHit(e.x, e.y - 10 - e.z, fx, fy);
  const away = (s) => { const dx = e.x - fx, dy = e.y - fy, l = Math.hypot(dx, dy) || 1; e.pv = [dx / l * s * 10, dy / l * s * 10]; e.rx = dx / l; };
  if (e.kind === 'critter') return revealCritter(e);
  if (e.kind === 'bunny' && e.state !== 'beast') { if (e.lies) return wakeBeast(e); e.gone = true; corpse(e); notice('Solo era un conejo. Pobre.'); events.push({ type: 'kill', kind: 'bunny' }); return; }
  if (e.kind === 'stump' && e.state === 'idle') { e.state = 'awake'; e.t = 0; notice('¡El tocón tenía ojos!'); }
  e.hp -= dmg; away(6);
  if (e.kind === 'stump') { e.recent = (e.recent || []).filter(t => S.t - t < 1.5).concat(S.t); if (e.recent.length >= 2 && e.hp > 0) { e.recent = []; e.state = 'hunker'; e.t = 0; tone(150, 0.15, 'square', 0.12); } }
  if (e.kind === 'bat' && e.state === 'dive') { e.state = 'daze'; e.t = 0; }
  if (e.kind === 'wolf' && !e.lies && (e.state === 'roar' || e.state === 'stalk') && e.hp > 0) { e.state = 'roar'; e.feint = false; e.t = 0.65 * warnMult() - 0.12; }   // crowd it while it growls and it lunges at once
  if (e.kind === 'wolf' && e.lies && e.hp <= 0) { if (e.state !== 'flee') { e.state = 'flee'; e.t = 0; e.flip = S.hero.x > e.x; dropItem('esencia', e.x, e.y); gainXp(tune.xpKill * 2); notice('El lobo gimotea y huye. Tanto ruido para nada.'); } return; }
  if (e.hp <= 0) killEnemy(e);
}
/** The body tips over and fades where it fell. */
function corpse(e) { if (e.lastK) Z.fx.push({ type: 'fall', k: e.lastK, flip: e.lastFlip, x: e.x, y: e.y, side: e.rx || (e.flip ? 1 : -1), t: 0 }); }
function killEnemy(e) {
  e.gone = true; corpse(e); events.push({ type: 'kill', kind: e.kind }); gainXp(e.kind === 'bunny' ? tune.xpBoss * 0.5 : tune.xpKill);
  fxSpawn('poof', e.x, e.y, { px: 2 });
  const r = rng();
  if (e.kind === 'bunny') { dropItem('cristal', e.x, e.y); dropItem('cristal', e.x + 8, e.y); notice('La bestia pálida se deshace en polvo de cristal.'); return; }
  if (e.kind === 'wolf') { dropItem('esencia', e.x, e.y); dropItem('esencia', e.x + 8, e.y + 4); notice('El lobo manso no era manso. Pero ya no se levanta.'); return; }
  dropItem(e.kind === 'skeleton' && r < 0.5 ? 'hierro' : 'esencia', e.x, e.y);
}
function dropItem(kind, x, y) { Z.drops.push({ kind, x, y, t: 0 }); }
function wakeBeast(e) { e.state = 'beast'; e.t = 0; e.hp = 10; e.maxhp = 10; e.size = 16; e.dmg = 2; e.slamT = 1.2; e.wake = 0.5; S.shake = 0.3; tone(55, 0.8, 'sawtooth', 0.35); notice('El conejo... no era un conejo.'); }
function revealCritter(e) {
  if (e.state === 'reveal' || e.state === 'flee') return;
  e.state = 'reveal'; e.t = 0; events.push({ type: 'critter' }); firstTime('critter');
  say('Monstruo del prado', 'critter_reveal', ['¡¿Iiiik?! ¡No me hagas daño! ¡El disfraz es para que nadie me moleste!', 'Vale, vale, te cuento algo a cambio. La bestia ciega del claro...', WORLD.bells.clue.critter], 'critter', 0.5);
}
function kickDust(x, y, n) { for (let i = 0; i < (n || 1); i++) Z.fx.push({ type: 'dust', x: x + (rng() - 0.5) * 8, y: y - rng() * 2, t: rng() * 0.15 }); }
function updateEnemies(dt) {
  const h = S.hero;
  for (const e of Z.enemies) {
    if (e.gone) continue;
    e.t += dt; e.flash = Math.max(0, e.flash - dt); e.recoil = Math.max(0, (e.recoil || 0) - dt); e.guardT = Math.max(0, (e.guardT || 0) - dt); e.land = Math.max(0, (e.land || 0) - dt);
    if (e.pv) { moveBy(e, e.pv[0] * dt, e.pv[1] * dt); const k = Math.max(0, 1 - dt * 10); e.pv[0] *= k; e.pv[1] *= k; if (Math.abs(e.pv[0]) + Math.abs(e.pv[1]) < 2) e.pv = null; }
    const d = Math.hypot(h.x - e.x, h.y - e.y), toward = (sp) => { const l = d || 1; moveBy(e, (h.x - e.x) / l * sp * dt, (h.y - e.y) / l * sp * dt); e.flip = h.x < e.x; e.walkT += dt; };
    const touch = (n, r) => { if (d < (r || e.size + 4) && n) hurt(n, e.x, e.y); };
    const trail = (on) => { if (on) { e.trailT = (e.trailT || 0) - dt; if (e.trailT <= 0) { e.trailT = 0.035; e.trail.unshift([e.x, e.y, e.z]); e.trail.length = Math.min(e.trail.length, 4); } } else if (e.trail.length) e.trail.pop(); };
    if (e.kind === 'slime') {
      e.wait -= dt;
      if (e.hop) { e.hop.t += dt; const k = e.hop.t / 0.35; moveBy(e, e.hop.vx * dt, e.hop.vy * dt); e.z = Math.sin(Math.min(1, k) * Math.PI) * (e.hop.back ? 10 : 8); if (k >= 1) { e.hop = null; e.z = 0; e.land = 0.16; kickDust(e.x, e.y, 2); } }
      else if (e.crouch) { e.crouch -= dt; if (e.crouch <= 0) { e.crouch = 0; const tgt = e.tgt, dx = tgt[0] - e.x, dy = tgt[1] - e.y, l = Math.hypot(dx, dy) || 1; e.hop = { t: 0, vx: dx / l * 70, vy: dy / l * 70 }; tone(330, 0.05, 'sine', 0.06); } }
      else if (e.wait <= 0) { e.wait = tune.slimeHop + rng() * 0.6; e.tgt = d < 100 ? [h.x, h.y] : [e.home[0] + (rng() - 0.5) * 60, e.home[1] + (rng() - 0.5) * 40]; e.crouch = 0.22; }
      if (e.z < 4) touch(e.dmg, 10);
    } else if (e.kind === 'bat') {
      // circles out of reach; hovers still and rises (the gesture), dives, then sits dazed and low: that is your moment
      e.cd = Math.max(0, (e.cd || 0) - dt);
      if (e.state === 'idle' || e.state === 'rise') {
        const near = d < 110, tx = near ? h.x + Math.sin(e.t * 2.2) * 28 : e.home[0] + Math.sin(e.t) * 30, ty = near ? h.y + Math.cos(e.t * 2.9) * 14 : e.home[1] + Math.cos(e.t * 1.3) * 20;
        const dx = tx - e.x, dy = ty - e.y, l = Math.hypot(dx, dy) || 1; e.x += dx / l * 50 * dt; e.y += dy / l * 50 * dt; e.flip = dx < 0;
        e.z += (16 - e.z) * Math.min(1, dt * 4);
        if (near && d < 70 && e.cd <= 0) { e.state = 'aim'; e.t = 0; tone(1200, 0.05, 'square', 0.05); }
      } else if (e.state === 'aim') { e.z += (24 - e.z) * Math.min(1, dt * 6); e.flip = h.x < e.x; if (e.t > tune.batDiveWarn * warnMult()) { e.state = 'dive'; e.t = 0; const dx = h.x - e.x, dy = h.y - e.y, l = Math.hypot(dx, dy) || 1; e.dv = [dx / l * 150, dy / l * 150]; tone(700, 0.12, 'sawtooth', 0.06); } }
      else if (e.state === 'dive') { e.x += e.dv[0] * dt; e.y += e.dv[1] * dt; e.z = Math.max(0, e.z - 70 * dt); touch(e.dmg, 10); if (e.t > 0.42 || blocked(e.x, e.y)) { e.state = 'daze'; e.t = 0; e.z = 2; kickDust(e.x, e.y, 2); } }
      else if (e.state === 'daze') { e.z = 2 + Math.abs(Math.sin(e.t * 9)) * 1.5; if (e.t > tune.batDaze) { e.state = 'rise'; e.t = 0; e.cd = 1.4; } }
      trail(e.state === 'dive');
    } else if (e.kind === 'skeleton') {
      // shield always to the front, and it turns slowly; after its cut it pants, unguarded
      const want = h.x < e.x ? -1 : 1;
      if (e.state === 'idle') { e.face = want; if (d < 120) e.state = 'walk'; }
      else if (e.state === 'walk') {
        if (want !== e.face) { e.turn = (e.turn || 0) + dt; if (e.turn > tune.skeletonTurn) { e.face = want; e.turn = 0; } } else e.turn = 0;
        const busy = Z.enemies.some(o => o !== e && !o.gone && o.kind === 'skeleton' && (o.state === 'wind' || o.state === 'cut' || o.state === 'bash') && Math.hypot(o.x - e.x, o.y - e.y) < 100);
        if (d > 26) { const l = d || 1; moveBy(e, (h.x - e.x) / l * 24 * dt, (h.y - e.y) / l * 24 * dt); e.walkT += dt; }
        else if (busy) { const l = d || 1; moveBy(e, -(h.y - e.y) / l * 18 * dt * e.face, (h.x - e.x) / l * 18 * dt * e.face); e.walkT += dt; }   // waits its turn, circling
        else { e.state = 'wind'; e.t = 0; tone(200, 0.1, 'square', 0.1); }
        if (d > 200) e.state = 'idle';
      }
      else if (e.state === 'wind') { if (e.t > tune.skeletonWarn * warnMult()) { e.state = 'cut'; e.t = 0; S.shake = Math.max(S.shake, 0.06); if (d < 30) hurt(1, e.x, e.y); } }
      else if (e.state === 'bash') { if (e.t > tune.skeletonBashWarn * warnMult()) { e.state = 'cut'; e.t = 0; e.lunge = 0.12; moveBy(e, e.face * 6, 0); if (d < 30 && (h.x - e.x) * e.face > -6) hurt(1, e.x, e.y); } }
      else if (e.state === 'cut') { if (e.t > 0.3) { e.state = 'open'; e.t = 0; } }
      else if (e.state === 'open') { if (e.t > tune.skeletonOpen) { e.state = 'walk'; e.face = want; } }
      e.flip = e.face < 0;
    } else if (e.kind === 'wolf' && !e.lies) {
      // the meek-looking one: circles you, leaps back if you crowd it, sometimes only pretends to charge
      e.backCd = Math.max(0, (e.backCd || 0) - dt);
      if (e.hopT) { e.hopT += dt; const k = e.hopT / 0.32; moveBy(e, e.hv[0] * dt, e.hv[1] * dt); e.z = Math.sin(Math.min(1, k) * Math.PI) * 9; if (k >= 1) { e.hopT = 0; e.z = 0; e.land = 0.14; kickDust(e.x, e.y, 2); } }
      else if (e.crouch) { e.crouch -= dt; if (e.crouch <= 0) { e.crouch = 0; e.hopT = 0.01; } }
      if (e.state === 'idle' || e.state === 'wander') {
        e.wait -= dt; if (e.wait <= 0) { e.goal = [e.home[0] + (rng() - 0.5) * 80, e.home[1] + (rng() - 0.5) * 30]; e.wait = 2 + rng() * 2; }
        if (e.goal && walkTo(e, e.goal[0], e.goal[1], 22, dt)) e.goal = null;
        if (d < tune.wolfSight * 0.5) { e.state = 'stalk'; e.t = 0; e.orb = Math.atan2(e.y - h.y, e.x - h.x); e.spin = (e.cycle || 0) % 2 ? -1 : 1; }
      } else if (e.state === 'stalk') {
        if (!e.hopT && !e.crouch) {
          e.orb += e.spin * 1.1 * dt; const tx = h.x + Math.cos(e.orb) * 44, ty = h.y + Math.sin(e.orb) * 26; if (walkTo(e, tx, ty, 62, dt) && Math.hypot(tx - e.x, ty - e.y) > 3) { e.spin = -e.spin; e.orb += e.spin * 0.6; }   // a wall in the way: circle the other way
          if (d < 24 && e.t > 0.2 && !(e.backCd > 0)) { e.backCd = 0.9; const l = d || 1; e.crouch = 0.18; e.hv = [-(h.x - e.x) / l * 120, -(h.y - e.y) / l * 120]; }
        }
        e.flip = h.x < e.x;
        if (e.t > tune.wolfStalk && !e.hopT && !e.crouch) { e.state = 'roar'; e.t = 0; e.cycle = (e.cycle || 0) + 1; e.feint = e.cycle % 3 === 2; }
      } else if (e.state === 'roar') {
        e.flip = h.x < e.x;
        if (e.t > 0.65 * warnMult()) {
          if (e.feint) { e.state = 'stalk'; e.t = 0; const l = d || 1; e.hv = [-(h.y - e.y) / l * 110, (h.x - e.x) / l * 110]; e.hopT = 0.01; e.spin = -e.spin; }
          else { e.state = 'charge'; e.t = 0; const l = d || 1; e.cv = [(h.x - e.x) / l, (h.y - e.y) / l]; tone(90, 0.3, 'sawtooth', 0.3); }
        }
      } else if (e.state === 'charge') {
        moveBy(e, e.cv[0] * tune.wolfCharge * 1.25 * dt, e.cv[1] * tune.wolfCharge * 1.25 * dt); touch(2, 12); if (rng() < dt * 30) kickDust(e.x, e.y);
        if (e.t > 0.45) { e.state = 'skid'; e.t = 0; S.shake = Math.max(S.shake, 0.06); }
      } else if (e.state === 'skid') {
        const k = Math.max(0, 1 - e.t / 0.3); moveBy(e, e.cv[0] * 90 * k * dt, e.cv[1] * 90 * k * dt); if (k > 0 && rng() < dt * 40) kickDust(e.x, e.y);
        if (e.t > tune.wolfSkid) { e.state = 'stalk'; e.t = 0; e.orb = Math.atan2(e.y - h.y, e.x - h.x); }
      }
      trail(e.state === 'charge');
      if (e.state !== 'wander' && e.state !== 'idle' && d > tune.wolfSight * 2.2) { e.state = 'wander'; e.z = 0; e.hopT = 0; e.crouch = 0; }
    } else if (e.kind === 'wolf') {
      // the bluffer: all noise
      if (e.state === 'idle' || e.state === 'wander') {
        e.wait -= dt; if (e.wait <= 0) { e.goal = [e.home[0] + (rng() - 0.5) * 80, e.home[1] + (rng() - 0.5) * 30]; e.wait = 2 + rng() * 2; }
        if (e.goal && walkTo(e, e.goal[0], e.goal[1], 22, dt)) e.goal = null;
        if (d < tune.wolfSight) { e.state = 'roar'; e.t = 0; tone(80, 0.6, 'sawtooth', 0.3); tone(70, 0.5, 'sawtooth', 0.25, 0.2); }
      } else if (e.state === 'roar') {
        e.flip = h.x < e.x;
        if (e.t > tune.wolfRoar) { e.state = 'charge'; e.t = 0; const l = d || 1; e.cv = [(h.x - e.x) / l, (h.y - e.y) / l]; }
      } else if (e.state === 'charge') {
        moveBy(e, e.cv[0] * tune.wolfCharge * dt, e.cv[1] * tune.wolfCharge * dt); touch(1, 12); if (rng() < dt * 20) kickDust(e.x, e.y);
        if (e.t > 0.45) { e.state = 'roar'; e.t = tune.wolfRoar * 0.3; }
      } else if (e.state === 'flee') { moveBy(e, (e.flip ? -1 : 1) * 90 * dt, 0); if (rng() < dt * 20) kickDust(e.x, e.y); if (e.t > 1.6) e.gone = true; }
      trail(e.state === 'charge');
      if (e.state !== 'flee' && e.state !== 'wander' && e.state !== 'idle' && d > tune.wolfSight * 2.2) e.state = 'wander';
    } else if (e.kind === 'bunny') {
      if (e.state !== 'beast') {
        if (!e.lies) { if (d < 44) { const l = d || 1; moveBy(e, -(h.x - e.x) / l * 50 * dt, -(h.y - e.y) / l * 50 * dt); e.walkT += dt; } }
        else { if (d < 24) { e.near = (e.near || 0) + dt; if (e.near > 1.6) wakeBeast(e); } else e.near = Math.max(0, (e.near || 0) - dt); }
      } else {
        e.wake = Math.max(0, (e.wake || 0) - dt);
        if (Math.hypot(h.x - e.home[0], h.y - e.home[1]) > 170) { e.state = 'idle'; e.hp = 10; e.x = e.home[0]; e.y = e.home[1]; e.slam = null; e.size = 6; e.z = 0; continue; }
        if (e.slam) {
          // crouches, then leaps onto the marked spot: in the air nothing reaches it
          e.slam.t += dt; const k = 1 + Math.min(0, e.slam.t) / e.slam.warn;
          if (e.slam.t < 0 && k > 0.4) { const j = (k - 0.4) / 0.6; e.x = e.slam.x0 + (e.slam.x - e.slam.x0) * j; e.y = e.slam.y0 + (e.slam.y - e.slam.y0) * j; e.z = Math.sin(j * Math.PI) * 26; }
          if (e.slam.t >= 0 && !e.slam.hit) {
            e.slam.hit = true; e.z = 0; e.x = e.slam.x; e.y = e.slam.y; e.stuck = tune.beastStuck; e.land = 0.2; S.shake = 0.25; tone(60, 0.3, 'sawtooth', 0.3);
            fxSpawn('blunt', e.x, e.y - 2, { px: 2 }); Z.fx.push({ type: 'ring', x: e.x, y: e.y, r: 28, t: 0 }); kickDust(e.x, e.y, 5);
            if (Math.hypot(h.x - e.slam.x, (h.y - e.slam.y) * 1.4) < 26) hurt(2, e.slam.x, e.slam.y);
          }
          if (e.slam.t > 0.3) e.slam = null;
        } else if (e.stuck > 0) e.stuck -= dt;
        else { if (d > 22) toward(28); e.slamT -= dt; if (e.slamT <= 0) { e.slamT = 1.8; e.flip = h.x < e.x; e.slam = { x: h.x, y: h.y, x0: e.x, y0: e.y, t: -tune.beastSlamWarn * warnMult(), warn: tune.beastSlamWarn * warnMult() }; tone(140, 0.2, 'square', 0.15); } }
      }
    } else if (e.kind === 'stump') {
      // two quick blows and the bark shuts; it spins out of its shell, then reels
      if (e.state === 'idle') { if (d < 30) { e.state = 'awake'; e.t = 0; notice('¡El tocón tenía ojos!'); tone(110, 0.3, 'sawtooth', 0.2); } }
      else if (e.state === 'awake') { if (d > 14) toward(26); touch(e.dmg, 12); if (d > 220) { e.state = 'idle'; e.x = e.home[0]; e.y = e.home[1]; } }
      else if (e.state === 'hunker') { if (e.t > tune.stumpHunker) { e.state = 'spinwarn'; e.t = 0; tone(180, 0.3, 'sawtooth', 0.1); } }
      else if (e.state === 'spinwarn') { if (e.t > tune.stumpSpinWarn * warnMult()) { e.state = 'spin'; e.t = 0; tone(220, 0.4, 'sawtooth', 0.15); } }
      else if (e.state === 'spin') { if (d > 6) toward(40); if (d < 24) hurt(1, e.x, e.y); if (rng() < dt * 40) kickDust(e.x, e.y); if (e.t > 0.5) { e.state = 'dizzy'; e.t = 0; S.shake = Math.max(S.shake, 0.08); } }
      else if (e.state === 'dizzy') { if (e.t > 0.8) { e.state = 'awake'; e.t = 0; } }
    } else if (e.kind === 'critter') {
      if (e.state === 'idle' && d < 50) { e.state = 'roar'; e.t = 0; S.shake = 0.15; tone(70, 0.5, 'sawtooth', 0.25); }
      if (e.state === 'roar' && d > 80) e.state = 'idle';
      if (e.state === 'reveal' && !S.talk) { e.state = 'flee'; e.t = 0; }
      if (e.state === 'flee') { e.x += 80 * dt; e.y += 10 * dt; e.walkT += dt; if (e.t > 3) e.gone = true; }
    }
  }
  // drops fly to you when close
  for (const dr of Z.drops) { dr.t += dt; const d = Math.hypot(h.x - dr.x, h.y - dr.y); if (d < 40 && dr.t > 0.4) { dr.x += (h.x - dr.x) * dt * 6; dr.y += (h.y - dr.y) * dt * 6; } if (d < 8) { dr.taken = true; P.inv[dr.kind]++; fxSpawn('collect', h.x, h.y - 10, { px: 2 }); tone(988, 0.06, 'square', 0.12); tone(1319, 0.08, 'square', 0.12, 0.06); notice(`+1 ${MAT_NAME[dr.kind]}`); } }
  Z.drops = Z.drops.filter(dr => !dr.taken);
}

// ---- Drawing creatures: the art stays as Edu drew it; life comes from squash, stretch and timing -------------
/** Sprite k anchored at its feet, squashed/stretched about the feet, lifted by z, tipped by rot. */
function body(k, x, y, o) {
  const im = IMG[k]; if (!im) return; o = o || {};
  ctx.save(); ctx.translate(snap(x), snap(y - (o.z || 0))); if (o.rot) ctx.rotate(o.rot); ctx.scale(o.sx || 1, o.sy || 1);
  if (o.alpha !== undefined) ctx.globalAlpha = o.alpha;
  if (o.white) imgFlash(k, 0, 0, o.flip); else img(k, 0, 0, o.flip, o.alpha);
  ctx.restore(); ctx.globalAlpha = 1;
}
/** Afterimages along a charge or a dive. */
function ghosts(e, k, flip, o) { e.trail.forEach(([x, y, z], i) => body(k, x, y, Object.assign({}, o, { z, flip, alpha: 0.32 - i * 0.07 }))); }
/** The glint that says "it has read you": shown before it answers the same blow. */
function drawWary(e, hy) {
  if (!wary(e)) return; const a = 0.6 + Math.sin(S.t * 30) * 0.4, x = e.x + (e.flip ? -3 : 3), y = e.y - hy - e.z;
  ctx.fillStyle = `rgba(255,255,255,${a})`; px(x - F, y - 4 * F, 3, 9); px(x - 4 * F, y - F, 9, 3);
  glow(x, y, 6, '255,250,220', 0.5 * a);
}
function shadowZ(x, y, w, z) { const k = Math.max(0.45, 1 - z / 40); shadow(x, y, w * k); }
function drawEnemy(e) {
  if (e.gone) return;
  const fl = e.flash > 0, breath = Math.sin(e.t * 2.6 + e.home[0]) * 0.035;
  // being hit: flattened against the blow for a moment
  const rc = e.recoil > 0 ? e.recoil / 0.18 : 0, rsx = 1 + rc * 0.16, rsy = 1 - rc * 0.13, rdx = rc * 2 * (e.rx || 0);
  const put = (k, o) => { e.lastK = k; e.lastFlip = o.flip; body(k, e.x + rdx + (o.dx || 0), e.y + (o.dy || 0), Object.assign({}, o, { sx: (o.sx || 1) * rsx, sy: (o.sy || 1) * rsy, white: fl })); };
  if (e.kind === 'slime') {
    shadowZ(e.x, e.y - 1, 7, e.z);
    // gathers itself (the gesture), stretches up into the hop, splats on landing
    let sx = 1 - breath * 1.5, sy = 1 + breath * 1.5;
    if (e.crouch) { const k = 1 - e.crouch / 0.22; sx = 1 + k * 0.28; sy = 1 - k * 0.3; }
    else if (e.hop) { const k = e.hop.t / 0.35; sx = k < 0.5 ? 0.8 : 0.92; sy = k < 0.5 ? 1.25 : 1.08; }
    else if (e.land) { const k = e.land / 0.16; sx = 1 + k * 0.35; sy = 1 - k * 0.3; }
    put('slime', { sx, sy, z: e.z });
    drawWary(e, 10);
  } else if (e.kind === 'bat') {
    const air = e.state !== 'daze'; shadowZ(e.x, e.y, 5, e.z);
    if (e.state === 'dive') ghosts(e, 'bat', e.flip, { sx: 0.9, sy: 1.1 });
    const flapRate = e.state === 'aim' ? 26 : e.state === 'daze' ? 6 : 12, up = Math.floor(e.t * flapRate) % 2;
    put('bat', { flip: e.flip, z: e.z, sy: air ? (up ? 0.68 : 1.05) : 0.85, sx: e.state === 'dive' ? 0.9 : 1, rot: e.state === 'daze' ? Math.sin(e.t * 8) * 0.35 : e.state === 'dive' ? (e.dv[0] > 0 ? 0.5 : -0.5) : 0 });
    if (e.state === 'daze') for (let i = 0; i < 2; i++) { const a = e.t * 6 + i * 3.1; ctx.fillStyle = '#ffe94a'; px(e.x + Math.cos(a) * 7, e.y - 14 - e.z + Math.sin(a) * 2, 2, 2); }
  } else if (e.kind === 'skeleton') {
    shadow(e.x, e.y - 1, 7);
    const f = e.face; let sx = 1, sy = 1 + breath * 0.6, dx = 0, rot = 0, dy = 0;
    if (e.state === 'walk') { dy = -(Math.floor(e.walkT * 6) % 2) * 0.7; rot = Math.sin(e.walkT * 6) * 0.04; }
    else if (e.state === 'wind' || e.state === 'bash') { const warn = (e.state === 'wind' ? tune.skeletonWarn : tune.skeletonBashWarn) * warnMult(), k = Math.min(1, e.t / warn); dx = -f * 3 * k; rot = -f * 0.16 * k; sx = 1 + 0.08 * k; sy = 1 - 0.1 * k; if (e.state === 'wind' && k > 0.7) dx += (Math.floor(e.t * 40) % 2) * 0.6; }
    else if (e.state === 'cut') { const k = Math.max(0, 1 - e.t / 0.3); dx = f * 4 * k; rot = f * 0.22 * k; sx = 1 + 0.12 * k; sy = 1 - 0.08 * k; }
    else if (e.state === 'open') { const pant = Math.sin(e.t * 14) * 0.04; rot = f * 0.14; sy = 0.92 + pant; dy = 1; }
    put('skeleton', { flip: f > 0, sx, sy, dx, dy, rot });
    // its shield: a bright edge on the guarded side, flaring when it parries
    if (e.state === 'walk' || e.state === 'wind' || e.state === 'bash') { const gx = e.x + f * 7 + dx, a = e.guardT > 0 ? 1 : 0.45 + Math.sin(e.t * 4) * 0.15; ctx.fillStyle = `rgba(220,235,255,${a})`; px(gx - F, e.y - 20, 2, 33); if (e.guardT > 0) glow(gx, e.y - 14, 12, '200,225,255', 0.6); }
    if (e.state === 'wind' || e.state === 'bash') { ctx.fillStyle = e.state === 'bash' ? '#ffffff' : '#ffdf6a'; ctx.fillRect(Math.round(e.x) - 1, Math.round(e.y) - 36, 2, 5); ctx.fillRect(Math.round(e.x) - 1, Math.round(e.y) - 29, 2, 2); }
    if (e.state === 'open' && Math.floor(e.t * 4) % 2) { ctx.fillStyle = 'rgba(220,230,255,.8)'; px(e.x - f * 6, e.y - 30, 3, 3); px(e.x - f * 8, e.y - 33, 2, 2); }
    drawWary(e, 28);
  } else if (e.kind === 'wolf') {
    const fierce = e.lies || e.state !== 'idle' && e.state !== 'wander';
    // the tell is the shadow: a bluffer's is small, a meek-looking killer's is huge
    const zk = Math.max(0.5, 1 - e.z / 30); ctx.fillStyle = 'rgba(16,10,24,.4)'; ctx.beginPath(); ctx.ellipse(Math.round(e.x), Math.round(e.y - 1), (e.lies ? 7 : 18) * zk, (e.lies ? 2 : 5) * zk, 0, 0, 6.29); ctx.fill();
    const k = e.state === 'flee' ? 'wolf_sad' : e.lies ? 'wolf_roar' : (fierce ? 'wolf_roar' : 'wolf_sad'), flip = e.state === 'flee' ? e.flip : !e.flip, dir = e.flip ? -1 : 1;
    let sx = 1 - breath * 0.5, sy = 1 + breath, dx = 0, rot = 0;
    const shake = e.lies && (e.state === 'roar' || e.state === 'charge') && Math.floor(e.t * 30) % 2 ? 1 : 0;
    if (e.state === 'roar') { const k2 = Math.min(1, e.t / Math.max(0.2, e.lies ? tune.wolfRoar : 0.65 * warnMult())); sx = 1 + 0.1 * k2; sy = 1 - 0.14 * k2; dx = -dir * 2 * k2 + (!e.lies && k2 > 0.6 ? (Math.floor(e.t * 40) % 2) * 0.6 : 0); }
    else if (e.state === 'charge') { sx = 1.2; sy = 0.86; rot = dir * 0.08; ghosts(e, k, flip, { sx: 1.2, sy: 0.86 }); }
    else if (e.state === 'skid') { const k2 = Math.max(0, 1 - e.t / 0.3); sx = 1 - 0.1 * k2; sy = 1 + 0.06 * k2; rot = -dir * 0.12 * k2; }
    else if (e.state === 'stalk' || e.state === 'wander' || e.state === 'flee') { rot = Math.sin(e.walkT * 9) * 0.03; }
    if (e.crouch) { sx = 1.12; sy = 0.84; }
    if (e.land) { const k2 = e.land / 0.14; sx += 0.15 * k2; sy -= 0.15 * k2; }
    if (e.hopT) { sx = 0.94; sy = 1.08; rot = -dir * 0.1; }
    put(k, { flip, sx, sy, dx: dx + shake, rot, z: e.z });
    if (!e.lies && !fierce && Math.floor(e.t * 1.5) % 5 === 0) { ctx.fillStyle = '#ff3a3a'; px(e.x + (e.flip ? -10 : 9), e.y - 19, 3, 3); ctx.fillStyle = '#ffc0c0'; px(e.x + (e.flip ? -10 : 9), e.y - 19, 1, 1); }
    if (e.state === 'roar' && e.lies) text('¡GRRRAAAH!', e.x - S.cam.x, e.y - 44 - S.cam.y, 7, '#ff9a7a');
    drawWary(e, 18);
  } else if (e.kind === 'bunny') {
    if (e.state === 'beast') {
      if (e.slam && e.slam.t < 0) { const k = 1 + e.slam.t / e.slam.warn; ctx.strokeStyle = `rgba(255,80,80,${0.4 + k * 0.5})`; ctx.beginPath(); ctx.ellipse(e.slam.x, e.slam.y, 26, 18, 0, 0, 6.29); ctx.stroke(); ctx.fillStyle = `rgba(255,60,60,${k * 0.25})`; ctx.fill(); }
      shadowZ(e.x, e.y - 1, 14, e.z);
      let sx = 1 - breath, sy = 1 + breath * 1.4, rot = 0;
      if (e.wake) { const k = e.wake / 0.5; sx = 1 - 0.3 * k; sy = 1 + 0.4 * k; }
      if (e.slam && e.slam.t < 0) { const k = 1 + e.slam.t / e.slam.warn; if (k <= 0.4) { const c = k / 0.4; sx = 1 + 0.22 * c; sy = 1 - 0.26 * c; } else { sx = 0.86; sy = 1.18; rot = (e.flip ? -1 : 1) * 0.12; } }
      if (e.land) { const k = e.land / 0.2; sx = 1 + 0.4 * k; sy = 1 - 0.35 * k; }
      else if (e.stuck > 0) { sy = 0.94 + Math.sin(e.t * 16) * 0.03; rot = Math.sin(e.t * 5) * 0.06; }
      put('bunny_evil', { flip: e.flip, sx, sy, rot, z: e.z });
      if (e.stuck > 0) for (let i = 0; i < 3; i++) { const a = e.t * 5 + i * 2.1; ctx.fillStyle = '#ffe94a'; px(e.x + Math.cos(a) * 10, e.y - 40 + Math.sin(a) * 3, 2, 2); }
    } else {
      if (e.lies) for (let a = 0; a < 6.28; a += 0.35) { ctx.fillStyle = '#6b6a52'; px(e.x + Math.cos(a) * 14, e.y - 2 + Math.sin(a) * 6, 5, 2); }
      shadow(e.x, e.y - 1, 5);
      const hopz = e.walkT ? Math.abs(Math.sin(e.walkT * 12)) * 3 : 0, twitch = Math.floor(e.t * 2) % 3 === 0;
      put('bunny', { sx: 1 - breath, sy: 1 + breath + (twitch ? 0.04 : 0), z: hopz });
      if (e.lies && e.near > 0.6) { const k = Math.min(1, (e.near - 0.6) / 1); ctx.fillStyle = `rgba(255,40,40,${k})`; px(e.x + 1, e.y - 17, 3, 3); }
      if (e.lies && Math.floor(e.t * 2) % 7 === 0) { ctx.fillStyle = '#ff2a2a'; px(e.x + 1, e.y - 17, 3, 3); ctx.fillStyle = '#ffc0c0'; px(e.x + 1, e.y - 17, 1, 1); }
    }
  } else if (e.kind === 'stump') {
    if (e.state === 'idle') { put('stump', { sy: 1 + breath * 0.3 }); if (Math.floor(e.t * 0.7) % 6 === 0 && (e.t % 1.43) < 0.25) { ctx.fillStyle = '#ffe14a'; px(e.x - 3, e.y - 8, 3, 3); px(e.x + 2, e.y - 8, 3, 3); } }
    else {
      shadow(e.x, e.y - 1, 8);
      let sx = 1, sy = 1 + breath, rot = 0, dx = 0, k = 'stump_alive', flip = e.flip;
      if (e.state === 'awake') { rot = Math.sin(e.walkT * 8) * 0.07; sy += Math.abs(Math.sin(e.walkT * 8)) * 0.05; }
      else if (e.state === 'hunker') { k = 'stump'; const c = Math.min(1, e.t / 0.12); sx = 1 + 0.1 * c; sy = 1 - 0.12 * c; }
      else if (e.state === 'spinwarn') { k = 'stump'; sx = 1.1; sy = 0.88; dx = (Math.floor(e.t * 30) % 2 ? 1 : -1) * (0.5 + e.t * 2); }
      else if (e.state === 'spin') { flip = Math.floor(e.t * 16) % 2 === 0; sx = 0.85 + Math.abs(Math.sin(e.t * 25)) * 0.25; rot = Math.sin(e.t * 30) * 0.1; }
      else if (e.state === 'dizzy') { rot = Math.sin(e.t * 6) * 0.2; sy = 0.95; }
      put(k, { flip, sx, sy, rot, dx });
      if (e.state === 'hunker' && e.guardT > 0) glow(e.x, e.y - 8, 10, '255,220,160', 0.5);
      if (e.state === 'spin') { ctx.strokeStyle = 'rgba(230,210,170,.55)'; ctx.beginPath(); ctx.ellipse(e.x, e.y - 6, 22, 9, 0, e.t * 20, e.t * 20 + 4); ctx.stroke(); }
      if (e.state === 'dizzy') for (let i = 0; i < 2; i++) { const a = e.t * 6 + i * 3.1; ctx.fillStyle = '#ffe94a'; px(e.x + Math.cos(a) * 8, e.y - 22 + Math.sin(a) * 2, 2, 2); }
      if (e.state === 'spinwarn') { ctx.fillStyle = '#ffdf6a'; ctx.fillRect(Math.round(e.x) - 1, Math.round(e.y) - 28, 2, 5); ctx.fillRect(Math.round(e.x) - 1, Math.round(e.y) - 21, 2, 2); }
      drawWary(e, 14);
    }
  } else if (e.kind === 'critter') {
    shadow(e.x, e.y - 1, 10);
    if (e.state === 'reveal' || e.state === 'flee') body('critter_reveal', e.x, e.y, { z: e.state === 'flee' ? Math.abs(Math.sin(e.t * 14)) * 3 : 0, sy: e.state === 'reveal' ? 1 + Math.sin(e.t * 20) * 0.04 : 1 });
    else { const sx = e.state === 'roar' && e.t < 0.6 ? (Math.floor(e.t * 40) % 2 ? 1 : -1) : 0, puff = e.state === 'roar' ? 1.06 + Math.sin(e.t * 6) * 0.04 : 1 + breath * 0.6; body('critter', e.x + sx, e.y, { sx: puff, sy: puff + (e.state === 'roar' ? 0 : breath * 0.4) }); }
    if (e.state === 'roar' && Math.floor(e.t * 2) % 2 === 0) text('¡GRRRAAAH!', e.x - S.cam.x, e.y - 48 - S.cam.y, 7, '#ffb08a');
  }
}

// ---- Materials --------------------------------------------------------------------------------------
const MAT_NAME = { hierro: 'hierro', cristal: 'cristal', esencia: 'esencia de alma', llave: 'llave' };
const MAT_ICON = { hierro: 'i_iron', cristal: 'i_crystal', esencia: 'i_essence', llave: 'i_key' };
function makeNode(kind, x, y) { return { kind, x, y, back: 0 }; }
function gather(nd) {
  if (nd.back > 0) return; P.inv[nd.kind]++; nd.back = tune.nodeRespawn; gainXp(tune.xpGather);
  notice(`+1 ${MAT_NAME[nd.kind]}`); tone(988, 0.07, 'square', 0.12); tone(1319, 0.08, 'square', 0.12, 0.06); events.push({ type: 'gather', kind: nd.kind });
}
function drawNode(nd) {
  const live = nd.back <= 0; shadow(nd.x, nd.y - 1, 9); img('rocks', nd.x, nd.y);
  if (live) { img(MAT_ICON[nd.kind], nd.x + 2, nd.y - 8); if (Math.floor(S.t * 3 + nd.x) % 5 === 0) { ctx.fillStyle = '#ffffff'; px(nd.x + 4, nd.y - 20, 2, 9); px(nd.x + 4 - 3 * F, nd.y - 20 + 3 * F, 8, 2); ctx.fillRect(Math.round(nd.x) + 3, Math.round(nd.y) - 19, 3, 1); } }
}
function drawDrop(dr) { const bob = Math.sin(dr.t * 5) * 2; shadow(dr.x, dr.y, 4); img(MAT_ICON[dr.kind], dr.x, dr.y - 2 + bob); }
