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
    hitEnemy(e, swordDamage(), h.x, h.y); hitAny = true;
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
function drawSlash(s) {
  const a0 = [Math.PI / 2, Math.PI, 0, -Math.PI / 2][s.dir], k = s.t / 0.16, r = swordReach() * 0.8;
  glow(s.x + Math.cos(a0) * r * 0.5, s.y + Math.sin(a0) * r * 0.5, r * 0.9, '255,240,200', 0.25 * (1 - k));
  ctx.save(); ctx.strokeStyle = `rgba(255,250,230,${0.9 - k * 0.7})`; ctx.lineWidth = 3; ctx.beginPath(); ctx.arc(s.x - Math.cos(a0) * 6, s.y - Math.sin(a0) * 6, r, a0 - 1.1 + k * 0.6, a0 + 1.1 - k * 0.4); ctx.stroke();
  ctx.strokeStyle = `rgba(200,230,255,${0.6 - k * 0.5})`; ctx.lineWidth = 1; ctx.beginPath(); ctx.arc(s.x - Math.cos(a0) * 6, s.y - Math.sin(a0) * 6, r - 4, a0 - 0.9, a0 + 0.9); ctx.stroke(); ctx.restore();
}

// ---- Noise: the forest beast hunts by ear -----------------------------------------------------------------
function makeNoise(x, y, r) { if (Z && Z.boss && Z.boss.hear) Z.boss.hear(x, y, r); }

// ---- Creatures ------------------------------------------------------------------------------------
const ENEMY = {
  slime: { hp: 2, size: 7, dmg: 1 }, bat: { hp: 1, size: 7, dmg: 1 }, skeleton: { hp: 3.5, size: 9, dmg: 1 },
  wolf: { hp: 2, size: 12, dmg: 1 }, bunny: { hp: 1, size: 6, dmg: 0 }, stump: { hp: 5, size: 9, dmg: 1 }, critter: { hp: 99, size: 12, dmg: 0 },
};
function makeEnemy(kind, x, y, o) {
  const e = Object.assign({ kind, x, y, home: [x, y], t: rng() * 2, state: 'idle', flip: false, flash: 0, wait: rng() * 2, walkT: 0, vx: 0, vy: 0, gone: false, lies: false }, ENEMY[kind], o || {});
  if (kind === 'wolf' && !e.lies) e.hp = 6;        // looks meek, is not
  e.maxhp = e.hp; return e;
}
function hitEnemy(e, dmg, fx, fy) {
  e.flash = 0.12; tone(700, 0.06, 'square', 0.14); fxHit(e.x, e.y - 10, fx, fy);
  const away = (s) => { const dx = e.x - fx, dy = e.y - fy, l = Math.hypot(dx, dy) || 1; e.x += dx / l * s; e.y += dy / l * s; if (blocked(e.x, e.y)) { e.x -= dx / l * s; e.y -= dy / l * s; } };
  if (e.kind === 'critter') return revealCritter(e);
  if (e.kind === 'bunny' && e.state !== 'beast') { if (e.lies) return wakeBeast(e); e.gone = true; notice('Solo era un conejo. Pobre.'); events.push({ type: 'kill', kind: 'bunny' }); return; }
  if (e.kind === 'stump' && e.state === 'idle') { e.state = 'awake'; e.t = 0; notice('¡El tocón tenía ojos!'); }
  e.hp -= dmg; away(6);
  if (e.kind === 'wolf' && e.lies && e.hp <= 0) { if (e.state !== 'flee') { e.state = 'flee'; e.t = 0; e.flip = S.hero.x > e.x; dropItem('esencia', e.x, e.y); gainXp(tune.xpKill * 2); notice('El lobo gimotea y huye. Tanto ruido para nada.'); } return; }
  if (e.hp <= 0) killEnemy(e);
}
function killEnemy(e) {
  e.gone = true; events.push({ type: 'kill', kind: e.kind }); gainXp(e.kind === 'bunny' ? tune.xpBoss * 0.5 : tune.xpKill);
  fxSpawn('poof', e.x, e.y, { px: 2 });
  const r = rng();
  if (e.kind === 'bunny') { dropItem('cristal', e.x, e.y); dropItem('cristal', e.x + 8, e.y); notice('La bestia pálida se deshace en polvo de cristal.'); return; }
  if (e.kind === 'wolf') { dropItem('esencia', e.x, e.y); dropItem('esencia', e.x + 8, e.y + 4); notice('El lobo manso no era manso. Pero ya no se levanta.'); return; }
  dropItem(e.kind === 'skeleton' && r < 0.5 ? 'hierro' : 'esencia', e.x, e.y);
}
function dropItem(kind, x, y) { Z.drops.push({ kind, x, y, t: 0 }); }
function wakeBeast(e) { e.state = 'beast'; e.t = 0; e.hp = 10; e.maxhp = 10; e.size = 16; e.dmg = 2; e.slamT = 1.2; tone(55, 0.8, 'sawtooth', 0.35); notice('El conejo... no era un conejo.'); }
function revealCritter(e) {
  if (e.state === 'reveal' || e.state === 'flee') return;
  e.state = 'reveal'; e.t = 0; events.push({ type: 'critter' }); firstTime('critter');
  say('Monstruo del prado', 'critter_reveal', ['¡¿Iiiik?! ¡No me hagas daño! ¡El disfraz es para que nadie me moleste!', 'Vale, vale, te cuento algo a cambio. La bestia ciega del claro...', WORLD.bells.clue.critter], 'critter', 0.5);
}
function updateEnemies(dt) {
  const h = S.hero;
  for (const e of Z.enemies) {
    if (e.gone) continue;
    e.t += dt; e.flash = Math.max(0, e.flash - dt);
    const d = Math.hypot(h.x - e.x, h.y - e.y), toward = (sp) => { const l = d || 1; moveBy(e, (h.x - e.x) / l * sp * dt, (h.y - e.y) / l * sp * dt); e.flip = h.x < e.x; e.walkT += dt; };
    const touch = (n, r) => { if (d < (r || e.size + 4) && n) hurt(n, e.x, e.y); };
    if (e.kind === 'slime') {
      e.wait -= dt;
      if (e.hop) { e.hop.t += dt; const k = e.hop.t / 0.35; moveBy(e, e.hop.vx * dt, e.hop.vy * dt); e.z = Math.sin(Math.min(1, k) * Math.PI) * 8; if (k >= 1) { e.hop = null; e.z = 0; } }
      else if (e.wait <= 0) { e.wait = tune.slimeHop + rng() * 0.6; const tgt = d < 100 ? [h.x, h.y] : [e.home[0] + (rng() - 0.5) * 60, e.home[1] + (rng() - 0.5) * 40]; const dx = tgt[0] - e.x, dy = tgt[1] - e.y, l = Math.hypot(dx, dy) || 1; e.hop = { t: 0, vx: dx / l * 70, vy: dy / l * 70 }; }
      touch(e.dmg, 10);
    } else if (e.kind === 'bat') {
      const tx = d < 110 ? h.x + Math.sin(e.t * 3) * 20 : e.home[0] + Math.sin(e.t) * 30, ty = d < 110 ? h.y - 14 + Math.cos(e.t * 4) * 12 : e.home[1] + Math.cos(e.t * 1.3) * 20;
      const dx = tx - e.x, dy = ty - e.y, l = Math.hypot(dx, dy) || 1; e.x += dx / l * 50 * dt; e.y += dy / l * 50 * dt; e.flip = dx < 0; touch(e.dmg, 10);
    } else if (e.kind === 'skeleton') {
      if (e.state === 'idle') { if (d < 120) e.state = 'walk'; }
      else if (e.state === 'walk') { if (d > 26) toward(24); else { e.state = 'wind'; e.t = 0; tone(200, 0.1, 'square', 0.1); } if (d > 200) e.state = 'idle'; }
      else if (e.state === 'wind') { if (e.t > tune.skeletonWarn * warnMult()) { e.state = 'cut'; e.t = 0; if (d < 30) hurt(1, e.x, e.y); } }
      else if (e.state === 'cut') { if (e.t > 0.4) e.state = 'walk'; }
    } else if (e.kind === 'wolf') {
      if (e.state === 'idle' || e.state === 'wander') {
        e.wait -= dt; if (e.wait <= 0) { e.goal = [e.home[0] + (rng() - 0.5) * 80, e.home[1] + (rng() - 0.5) * 30]; e.wait = 2 + rng() * 2; }
        if (e.goal && walkTo(e, e.goal[0], e.goal[1], 22, dt)) e.goal = null;
        if (d < (e.lies ? tune.wolfSight : tune.wolfSight * 0.5)) { e.state = 'roar'; e.t = 0; if (e.lies) { tone(80, 0.6, 'sawtooth', 0.3); tone(70, 0.5, 'sawtooth', 0.25, 0.2); } }
      } else if (e.state === 'roar') {
        e.flip = h.x < e.x;
        if (e.t > (e.lies ? tune.wolfRoar : 0.65 * warnMult())) { e.state = 'charge'; e.t = 0; const l = d || 1; e.cv = [(h.x - e.x) / l, (h.y - e.y) / l]; if (!e.lies) tone(90, 0.3, 'sawtooth', 0.3); }
      } else if (e.state === 'charge') {
        moveBy(e, e.cv[0] * tune.wolfCharge * (e.lies ? 1 : 1.25) * dt, e.cv[1] * tune.wolfCharge * (e.lies ? 1 : 1.25) * dt); touch(e.lies ? 1 : 2, 12);
        if (e.t > 0.45) { e.state = 'roar'; e.t = e.lies ? tune.wolfRoar * 0.3 : -0.7; }
      } else if (e.state === 'flee') { moveBy(e, (e.flip ? -1 : 1) * 90 * dt, 0); if (e.t > 1.6) e.gone = true; }
      if (e.state !== 'flee' && e.state !== 'wander' && e.state !== 'idle' && d > tune.wolfSight * 2.2) e.state = 'wander';
    } else if (e.kind === 'bunny') {
      if (e.state !== 'beast') {
        if (!e.lies) { if (d < 44) { const l = d || 1; moveBy(e, -(h.x - e.x) / l * 50 * dt, -(h.y - e.y) / l * 50 * dt); } }
        else { if (d < 24) { e.near = (e.near || 0) + dt; if (e.near > 1.6) wakeBeast(e); } else e.near = Math.max(0, (e.near || 0) - dt); }
      } else {
        if (Math.hypot(h.x - e.home[0], h.y - e.home[1]) > 170) { e.state = 'idle'; e.hp = 10; e.x = e.home[0]; e.y = e.home[1]; e.slam = null; e.size = 6; continue; }
        if (e.slam) { e.slam.t += dt; if (e.slam.t >= 0 && !e.slam.hit) { e.slam.hit = true; S.shake = 0.2; tone(60, 0.3, 'sawtooth', 0.3); if (Math.hypot(h.x - e.slam.x, (h.y - e.slam.y) * 1.4) < 26) hurt(2, e.slam.x, e.slam.y); } if (e.slam.t > 0.3) e.slam = null; }
        else { if (d > 22) toward(28); e.slamT -= dt; if (e.slamT <= 0) { e.slamT = 1.8; e.slam = { x: h.x, y: h.y, t: -tune.beastSlamWarn * warnMult(), warn: tune.beastSlamWarn * warnMult() }; tone(140, 0.2, 'square', 0.15); } }
      }
    } else if (e.kind === 'stump') {
      if (e.state === 'idle') { if (d < 30) { e.state = 'awake'; e.t = 0; notice('¡El tocón tenía ojos!'); tone(110, 0.3, 'sawtooth', 0.2); } }
      else { if (d > 14) toward(26); touch(e.dmg, 12); if (d > 220) { e.state = 'idle'; e.x = e.home[0]; e.y = e.home[1]; } }
    } else if (e.kind === 'critter') {
      if (e.state === 'idle' && d < 50) { e.state = 'roar'; e.t = 0; S.shake = 0.15; tone(70, 0.5, 'sawtooth', 0.25); }
      if (e.state === 'roar' && d > 80) e.state = 'idle';
      if (e.state === 'reveal' && !S.talk) { e.state = 'flee'; e.t = 0; }
      if (e.state === 'flee') { e.x += 80 * dt; e.y += 10 * dt; if (e.t > 3) e.gone = true; }
    }
  }
  // drops fly to you when close
  for (const dr of Z.drops) { dr.t += dt; const d = Math.hypot(h.x - dr.x, h.y - dr.y); if (d < 40 && dr.t > 0.4) { dr.x += (h.x - dr.x) * dt * 6; dr.y += (h.y - dr.y) * dt * 6; } if (d < 8) { dr.taken = true; P.inv[dr.kind]++; fxSpawn('collect', h.x, h.y - 10, { px: 2 }); tone(988, 0.06, 'square', 0.12); tone(1319, 0.08, 'square', 0.12, 0.06); notice(`+1 ${MAT_NAME[dr.kind]}`); } }
  Z.drops = Z.drops.filter(dr => !dr.taken);
}
function drawEnemy(e) {
  if (e.gone) return;
  const fl = e.flash > 0;
  const draw = (k, x, y, flip, extra) => { if (fl) imgFlash(k, x, y, flip); else img(k, x, y, flip, extra); };
  if (e.kind === 'slime') { shadow(e.x, e.y - 1, 7); const sq = e.hop ? 1 : 1 + Math.sin(e.t * 6) * 0.06; ctx.save(); ctx.translate(Math.round(e.x), Math.round(e.y - (e.z || 0))); ctx.scale(1 / sq, sq); fl ? imgFlash('slime', 0, 0) : img('slime', 0, 0); ctx.restore(); }
  else if (e.kind === 'bat') { shadow(e.x, e.y + 10, 5); ctx.save(); ctx.translate(Math.round(e.x), Math.round(e.y)); ctx.scale(1, Math.floor(e.t * 10) % 2 ? 0.7 : 1); fl ? imgFlash('bat', 0, 0, e.flip) : img('bat', 0, 0, e.flip); ctx.restore(); }
  else if (e.kind === 'skeleton') { shadow(e.x, e.y - 1, 7); const lean = e.state === 'wind' ? -2 : e.state === 'cut' ? 3 : 0; draw('skeleton', e.x + (e.flip ? -lean : lean), e.y - (e.state === 'walk' ? Math.floor(e.walkT * 6) % 2 : 0), !e.flip); if (e.state === 'wind') { ctx.fillStyle = '#ffdf6a'; ctx.fillRect(Math.round(e.x) - 1, Math.round(e.y) - 36, 2, 5); ctx.fillRect(Math.round(e.x) - 1, Math.round(e.y) - 29, 2, 2); } }
  else if (e.kind === 'wolf') {
    const fierce = e.lies || e.state === 'roar' || e.state === 'charge';
    // the tell is the shadow: a bluffer's is small, a meek-looking killer's is huge
    ctx.fillStyle = 'rgba(16,10,24,.4)'; ctx.beginPath(); ctx.ellipse(Math.round(e.x), Math.round(e.y - 1), e.lies ? 7 : 18, e.lies ? 2 : 5, 0, 0, 6.29); ctx.fill();
    const shake = e.lies && (e.state === 'roar' || e.state === 'charge') && Math.floor(e.t * 30) % 2 ? 1 : 0;
    if (e.state === 'flee') draw('wolf_sad', e.x, e.y, e.flip);
    else draw(e.lies ? 'wolf_roar' : (fierce ? 'wolf_roar' : 'wolf_sad'), e.x + shake, e.y, e.lies ? !e.flip : !e.flip);
    if (!e.lies && !fierce && Math.floor(e.t * 1.5) % 5 === 0) { ctx.fillStyle = '#ff3a3a'; ctx.fillRect(Math.round(e.x) + (e.flip ? -10 : 9), Math.round(e.y) - 19, 1, 1); }
    if (e.state === 'roar' && e.lies) text('¡GRRRAAAH!', e.x - S.cam.x, e.y - 44 - S.cam.y, 7, '#ff9a7a');
  } else if (e.kind === 'bunny') {
    if (e.state === 'beast') {
      if (e.slam && e.slam.t < 0) { const k = 1 + e.slam.t / e.slam.warn; ctx.strokeStyle = `rgba(255,80,80,${0.4 + k * 0.5})`; ctx.beginPath(); ctx.ellipse(e.slam.x, e.slam.y, 26, 18, 0, 0, 6.29); ctx.stroke(); ctx.fillStyle = `rgba(255,60,60,${k * 0.25})`; ctx.fill(); }
      shadow(e.x, e.y - 1, 14); draw('bunny_evil', e.x, e.y - (e.slam && e.slam.t < 0 ? 4 : 0), e.flip);
    } else {
      if (e.lies) for (let a = 0; a < 6.28; a += 0.35) { ctx.fillStyle = '#6b6a52'; ctx.fillRect(Math.round(e.x + Math.cos(a) * 14), Math.round(e.y - 2 + Math.sin(a) * 6), 2, 1); }
      shadow(e.x, e.y - 1, 5); draw('bunny', e.x, e.y - (Math.floor(e.t * 2) % 3 === 0 ? 1 : 0));
      if (e.lies && Math.floor(e.t * 2) % 7 === 0) { ctx.fillStyle = '#ff2a2a'; ctx.fillRect(Math.round(e.x) + 1, Math.round(e.y) - 17, 1, 1); }
    }
  } else if (e.kind === 'stump') {
    if (e.state === 'idle') { draw('stump', e.x, e.y); if (Math.floor(e.t * 0.7) % 6 === 0 && (e.t % 1.43) < 0.25) { ctx.fillStyle = '#ffe14a'; ctx.fillRect(Math.round(e.x) - 3, Math.round(e.y) - 8, 1, 1); ctx.fillRect(Math.round(e.x) + 2, Math.round(e.y) - 8, 1, 1); } }
    else { shadow(e.x, e.y - 1, 8); draw('stump_alive', e.x, e.y - (Math.floor(e.walkT * 6) % 2), e.flip); }
  } else if (e.kind === 'critter') {
    shadow(e.x, e.y - 1, 10);
    if (e.state === 'reveal' || e.state === 'flee') img('critter_reveal', e.x, e.y - (e.state === 'flee' ? Math.abs(Math.sin(e.t * 14)) * 3 : 0));
    else { const sx = e.state === 'roar' && e.t < 0.6 ? (Math.floor(e.t * 40) % 2 ? 1 : -1) : 0, puff = e.state === 'roar' ? 1 + Math.sin(e.t * 6) * 0.03 : 1, im = IMG.critter; ctx.save(); ctx.translate(Math.round(e.x + sx), Math.round(e.y)); ctx.scale(puff, puff); ctx.drawImage(im, -im.width / ART / 2, -im.height / ART, im.width / ART, im.height / ART); ctx.restore(); }
    if (e.state === 'roar' && Math.floor(e.t * 2) % 2 === 0) text('¡GRRRAAAH!', e.x - S.cam.x, e.y - 48 - S.cam.y, 7, '#ffb08a');
  }
  if (e.hp < e.maxhp && e.maxhp >= 5 && e.kind !== 'critter' && !(e.kind === 'wolf' && e.lies)) { /* no bars: you judge by how it reacts */ }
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
  if (live) { img(MAT_ICON[nd.kind], nd.x + 2, nd.y - 8); if (Math.floor(S.t * 3 + nd.x) % 5 === 0) { ctx.fillStyle = '#ffffff'; ctx.fillRect(Math.round(nd.x) + 4, Math.round(nd.y) - 20, 1, 3); ctx.fillRect(Math.round(nd.x) + 3, Math.round(nd.y) - 19, 3, 1); } }
}
function drawDrop(dr) { const bob = Math.sin(dr.t * 5) * 2; shadow(dr.x, dr.y, 4); img(MAT_ICON[dr.kind], dr.x, dr.y - 2 + bob); }
