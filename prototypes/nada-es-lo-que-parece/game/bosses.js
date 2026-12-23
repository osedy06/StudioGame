// PROTOTYPE - NOT FOR PRODUCTION
// Three bosses, three ways to win, none by brute force:
// the Queen (a story told in the right order), the One Who Listens (sound), the Mirror Knight (space).
'use strict';

// ---- La Reina Sin Vida ----------------------------------------------------------------------------
function makeQueen() {
  const flames = WORLD.queen.flames.map(f => ({ ...f, lit: true }));
  const b = { name: 'queen', flames, done: [], q: { x: 213, y: 120, state: 'float', t: 0, gap: 2.0, fade: 1, face: 1, cast: 0 }, hazards: [], wisps: [], rage: 0, mistakes: 0, won: false, channel: 0, channelOn: null, soulT: 8, t: 0 };
  b.blocks = (x, y) => flames.some(f => Math.abs(f.x - x) < 12 && y > f.y - 7 && y < f.y + 2);
  b.onSwing = (hx, hy, reach) => {
    for (const w of b.wisps) if (Math.hypot(w.x - hx, w.y - hy) < reach + 4) { w.dead = true; fxSpawn('poof', w.x, w.y + 8, { px: 2 }); tone(880, 0.08, 'triangle', 0.15); wearSword(1); dropItem('esencia', w.x, w.y + 8); gainXp(tune.xpKill); }
    if (!b.won && Math.hypot(b.q.x - hx, b.q.y - 30 - hy) < reach + 22 && b.q.fade > 0.5) Z.fx.push({ type: 'txt', x: b.q.x, y: b.q.y - 80, t: 0, s: 'Inmune: tus golpes la atraviesan' });
    return true;
  };
  b.update = (dt) => {
    const h = S.hero, q = b.q; b.t += dt; b.rage = Math.max(0, b.rage - dt); q.cast = Math.max(0, q.cast - dt);
    if (b.won) { b.winT = (b.winT || 0) + dt; q.fade = Math.max(0, 1 - Math.max(0, b.winT - 3) / 2.5); if (b.winT > 6 && !b.ended) { b.ended = true; Z.boss = null; checkEnding(); } return; }
    // hold E beside a lit flame to put it out
    const near = flames.find(f => f.lit && Math.hypot(f.x - h.x, f.y + 6 - h.y) < 24);
    b.nearFlame = near;
    if (near && held('KeyE') && h.dodge <= 0 && !S.talk) { b.channelOn = near; b.channel += dt; S.lock = true; if (b.channel >= tune.channelTime * (P.gear.snuffer ? tune.snufferFactor : 1)) { b.channel = 0; b.channelOn = null; putOut(b, near); } }
    else { b.channel = 0; b.channelOn = null; }
    q.t += dt;
    if (q.state === 'float') {
      q.x += (213 + Math.sin(b.t * 0.7) * 60 - q.x) * dt * 0.8; q.y += (128 + Math.sin(b.t * 1.1) * 14 - q.y) * dt * 0.8; q.fade = Math.min(1, q.fade + dt * 2);
      q.gap -= dt; if (q.gap <= 0) { queenAttack(b); q.gap = Math.max(0.6, tune.queenGap - b.done.length * tune.queenGapPerFlame) * (b.rage > 0 ? 0.5 : 1); }
    } else if (q.state === 'vanish') { q.fade = Math.max(0, 1 - q.t / 0.35); if (q.t > 0.4) { q.x = q.target[0]; q.y = q.target[1]; q.state = 'windup'; q.t = 0; q.face = h.x < q.x ? -1 : 1; } }
    else if (q.state === 'windup') { q.fade = Math.min(1, q.t / 0.2); if (q.t > tune.slashWarn * warnMult()) { q.state = 'slash'; q.t = 0; tone(160, 0.15, 'sawtooth', 0.2); fxSpawn('slash', q.x + q.face * 16, q.y - 30, { angle: 0, flip: q.face < 0, radius: Math.round(34 * ART * 0.85), layer: 'over' }); S.shake = Math.max(S.shake, 0.08); const dx = h.x - q.x; if (Math.hypot(dx, h.y - q.y) < 34 && Math.sign(dx || q.face) === q.face) hurt(1, q.x, q.y); } }
    else if (q.state === 'slash') { if (q.t > 0.35) { q.state = 'float'; q.t = 0; q.gap = 1.6; } }
    for (const hz of b.hazards) {
      const was = hz.t; hz.t += dt; if (was < 0 && hz.t >= 0) tone(hz.type === 'wail' ? 220 : 140, 0.18, 'sawtooth', 0.15);
      if (hz.t >= 0 && hz.t < hz.life) { const hit = hz.type === 'hands' ? Math.hypot(h.x - hz.x, (h.y - hz.y) * 1.4) < hz.r : hz.vertical ? Math.abs(h.x - hz.at) < hz.w / 2 : Math.abs(h.y - 4 - hz.at) < hz.w / 2; if (hit) hurt(1, hz.x || h.x, hz.y || h.y); }
    }
    b.hazards = b.hazards.filter(hz => hz.t < hz.life);
    for (const w of b.wisps) { const dx = h.x - w.x, dy = h.y - 10 - w.y, d = Math.hypot(dx, dy) || 1; w.x += dx / d * tune.wispSpeed * dt; w.y += dy / d * tune.wispSpeed * dt; w.t += dt; if (d < 8) { if (hurt(1, w.x, w.y)) w.dead = true; } }
    b.wisps = b.wisps.filter(w => !w.dead);
    b.soulT -= dt; if (b.soulT <= 0 && b.wisps.length < 3) { b.soulT = 10; b.wisps.push({ x: q.x, y: q.y - 30, t: 0 }); }
  };
  b.draw = () => {
    const q = b.q;
    for (const hz of b.hazards) {
      const k = hz.t < 0 ? 1 + hz.t / hz.warn : 1;
      if (hz.type === 'hands') { ctx.strokeStyle = `rgba(140,220,255,${0.3 + k * 0.5})`; ctx.beginPath(); ctx.ellipse(hz.x, hz.y, hz.r, hz.r * 0.7, 0, 0, 6.29); ctx.stroke(); if (hz.t >= 0) { ctx.fillStyle = 'rgba(160,230,255,.6)'; for (let i = -2; i <= 2; i++) ctx.fillRect(Math.round(hz.x + i * 4), Math.round(hz.y - 10 + Math.abs(i) * 2), 2, 10 - Math.abs(i) * 2); } }
      else { ctx.fillStyle = `rgba(150,210,255,${hz.t < 0 ? 0.1 + k * 0.2 : 0.55})`; if (hz.vertical) ctx.fillRect(hz.at - hz.w / 2, 60, hz.w, H - 60); else ctx.fillRect(0, hz.at - hz.w / 2, W, hz.w); }
    }
    for (const f of flames) drawBrazier(f, b);
  };
  b.drawActors = (list) => {
    const q = b.q;
    list.push({ y: q.y, f: () => {
      if (q.fade <= 0.01) return;
      const yb = q.y + Math.sin(b.t * 2) * 2;
      let k = 'q_calm', flip = false;
      if (b.won) k = b.winT > 3 ? 'q_fade' : 'q_kneel';
      else if (q.state === 'windup' || q.state === 'slash') { k = 'q_lunge'; flip = q.face < 0; }
      else if (b.rage > 0) k = 'q_scream'; else if (q.cast > 0) k = 'q_cast';
      ctx.save(); ctx.globalCompositeOperation = 'lighter'; const g = ctx.createRadialGradient(q.x, yb - 36, 0, q.x, yb - 36, 46); g.addColorStop(0, `rgba(120,170,230,${0.25 * q.fade})`); g.addColorStop(1, 'rgba(120,170,230,0)'); ctx.fillStyle = g; ctx.fillRect(q.x - 46, yb - 82, 92, 92); ctx.restore();
      glow(q.x, yb - 34, 52, '90,160,255', 0.22 * q.fade);
      // the body acts too: drawn back before the cut, flung forward with afterimages, thinned to smoke when she vanishes
      let sx = 1 + Math.sin(b.t * 2.2) * 0.02, sy = 1 - Math.sin(b.t * 2.2) * 0.02, dx = 0, dy = 0, rot = 0;
      if (q.state === 'vanish') { const v = Math.min(1, q.t / 0.35); sx = 1 - 0.55 * v; sy = 1 + 0.35 * v; }
      else if (q.state === 'windup') { const w = Math.min(1, q.t / (tune.slashWarn * warnMult())); dx = -q.face * 5 * w + (w > 0.7 ? (Math.floor(q.t * 40) % 2) * 0.7 : 0); sx = 1 + 0.06 * w; sy = 1 - 0.07 * w; rot = -q.face * 0.08 * w; }
      else if (q.state === 'slash') { const w = Math.max(0, 1 - q.t / 0.25); dx = q.face * 9 * w; sx = 1 + 0.16 * w; sy = 1 - 0.1 * w; rot = q.face * 0.12 * w; for (let i = 1; i <= 3; i++) body(k, q.x + dx - q.face * i * 7 * w, yb, { flip, sx, sy, rot, alpha: q.fade * 0.25 * w * (1 - i * 0.25) }); }
      else if (b.rage > 0) { dx = Math.floor(b.t * 30) % 2 ? 1 : -1; const p = 1.04 + Math.sin(b.t * 18) * 0.03; sx = p; sy = p; }
      else if (q.cast > 0) { dy = -3 * Math.min(1, q.cast * 3); sy = 1.05 + Math.sin(b.t * 12) * 0.02; sx = 0.97; }
      body(k, q.x + dx, yb + dy, { flip, sx, sy, rot, alpha: q.fade * (0.9 + Math.sin(b.t * 5) * 0.08) });
      if (!b.won && q.fade > 0.3) { const hy = yb - 44, sp = k === 'q_cast' ? 15 : 10; for (const sx of [-1, 1]) { const hx = q.x + sx * sp + Math.sin(b.t * 6 + sx) * 1.5; glow(hx, hy, k === 'q_cast' ? 12 : 7, '120,200,255', 0.55 * q.fade); ctx.fillStyle = `rgba(210,240,255,${q.fade})`; ctx.fillRect(Math.round(hx) - 1, Math.round(hy) - 1, 2, 2); } }
      if (q.state === 'windup') { ctx.strokeStyle = 'rgba(255,90,90,.7)'; ctx.beginPath(); ctx.arc(q.x, q.y - 4, 34, q.face > 0 ? -1.2 : Math.PI - 1.2, q.face > 0 ? 1.2 : Math.PI + 1.2); ctx.stroke(); }
    } });
    for (const w of b.wisps) list.push({ y: w.y + 12, f: () => { shadow(w.x, w.y + 12, 4); img('i_essence', w.x, w.y + 6 + Math.sin(w.t * 6) * 2); } });
  };
  b.lights = () => flames.filter(f => f.lit).map(f => [f.x, f.y - 30, 58, 1]);
  return b;
}
function queenAttack(b) {
  const h = S.hero, q = b.q, roll = rng(); q.cast = 0.7;
  if (roll < 0.4) { const spots = [[h.x, h.y]]; for (let i = 0; i < 2 + b.done.length; i++) spots.push([h.x + (rng() - 0.5) * 90, h.y + (rng() - 0.5) * 60]); for (const [x, y] of spots) b.hazards.push({ type: 'hands', x, y, r: 15, t: -tune.handsWarn * warnMult(), warn: tune.handsWarn * warnMult(), life: 0.35 }); }
  else if (roll < 0.7) { const vertical = rng() < 0.5; b.hazards.push({ type: 'wail', vertical, at: vertical ? h.x : h.y, w: 26, t: -tune.wailWarn * warnMult(), warn: tune.wailWarn * warnMult(), life: 0.3 }); }
  else { q.state = 'vanish'; q.t = 0; q.target = [h.x + (rng() < 0.5 ? -26 : 26), h.y - 4]; }
}
function putOut(b, f) {
  const expected = WORLD.queen.answer[b.done.length];
  if (f.id === expected) {
    f.lit = false; b.done.push(f.id); S.shake = 0.15; gainXp(tune.xpFlame); chord([660, 880], 0.12, 'triangle', 0.25); events.push({ type: 'flameOut', id: f.id });
    for (let i = 0; i < 6; i++) Z.fx.push({ type: 'smoke', x: f.x + (rng() - 0.5) * 8, y: f.y - 18, t: -i * 0.05 });
    if (b.done.length === 4) {
      gainXp(tune.xpBoss); b.won = true; b.hazards = []; b.wisps = []; fxSpawn('magic', b.q.x, b.q.y, { px: 2, glow: 0.8 }); P.bosses.reina = true; saveGame();
      const names = WORLD.queen.answer.map(id => FLAME_NAME[id]);
      say('La Reina Sin Vida', 'q_calm', [`${names[0][0].toUpperCase() + names[0].slice(1)}, ${names[1]}, ${names[2]}... y ${names[3]}. Así fue.`, 'Por fin alguien entendió mi historia en vez de golpearla. Gracias... ya puedo descansar.'], 'reina', 0.12);
    } else notice(`Se apaga ${f.name}. La Reina se debilita... y se enfurece.`);
  } else {
    b.mistakes++; b.done = []; for (const fl of b.flames) fl.lit = true; b.rage = tune.rageTime; S.shake = 0.35;
    for (let i = 0; i < 2; i++) b.wisps.push({ x: b.q.x + (rng() - 0.5) * 30, y: b.q.y - 20, t: 0 });
    tone(98, 0.6, 'sawtooth', 0.25);
    const taunts = ['Ja. Esa llama no me traicionó entonces.', '¿Pruebas al azar? Así no se cuenta una historia.', 'Equivocado. Todas vuelven a arder.'];
    notice(`La Reina ríe: «${taunts[b.mistakes % taunts.length]}»`); events.push({ type: 'mistake', id: f.id });
  }
}
function flameSymbol(id, x, y) {
  // the four signs, drawn smooth in art pixels with a dark rim so they read on the plaque
  const o = '#120c1c'; ctx.save(); ctx.lineJoin = 'round'; ctx.lineCap = 'round';
  const disc = (cx, cy, r, c) => { ctx.fillStyle = c; ctx.beginPath(); ctx.arc(cx, cy, r, 0, 6.29); ctx.fill(); };
  if (id === 'sol') {
    for (const [w, c] of [[3.2, o], [1.6, '#ffd23b']]) { ctx.strokeStyle = c; ctx.lineWidth = w * F; ctx.beginPath(); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; ctx.moveTo(x + Math.cos(a) * 3.4, y + Math.sin(a) * 3.4); ctx.lineTo(x + Math.cos(a) * 5.2, y + Math.sin(a) * 5.2); } ctx.stroke(); }
    disc(x, y, 3.3, o); disc(x, y, 2.6, '#ffd23b'); disc(x - 0.6, y - 0.6, 1.3, '#fff2a8');
  } else if (id === 'luna') {
    const cres = (dx, dy, c) => { ctx.save(); ctx.beginPath(); ctx.rect(x - 8, y - 8, 16, 16); ctx.arc(x + 1.7 + dx, y - 1 + dy, 2.9, 0, 6.29, true); ctx.clip('evenodd'); disc(x + dx, y + dy, 3.6, c); ctx.restore(); };
    cres(0, 0, o); ctx.save(); ctx.translate(0, 0); cres(0.4, 0.2, '#dfe8ff'); ctx.restore(); disc(x - 2, y + 0.6, 0.6, '#ffffff');
  } else if (id === 'rosa') {
    ctx.strokeStyle = o; ctx.lineWidth = 3 * F; ctx.beginPath(); ctx.moveTo(x, y + 1); ctx.lineTo(x, y + 5.5); ctx.stroke();
    ctx.strokeStyle = '#3f8a3a'; ctx.lineWidth = 1.4 * F; ctx.stroke(); ctx.fillStyle = '#3f8a3a'; ctx.beginPath(); ctx.ellipse(x + 1.6, y + 3.6, 1.6, 0.8, -0.5, 0, 6.29); ctx.fill();
    disc(x, y - 1, 3.4, o); disc(x, y - 1, 2.7, '#e8384a');
    ctx.strokeStyle = '#a01c2c'; ctx.lineWidth = 1.2 * F; ctx.beginPath(); ctx.arc(x + 0.2, y - 1, 1.5, 0.3, 5.2); ctx.stroke(); disc(x - 1.2, y - 2.2, 0.6, '#ff9aa4');
  } else {
    const crown = () => { ctx.beginPath(); ctx.moveTo(x - 4, y + 2.5); ctx.lineTo(x - 4.2, y - 2.5); ctx.lineTo(x - 2, y - 0.3); ctx.lineTo(x, y - 3.4); ctx.lineTo(x + 2, y - 0.3); ctx.lineTo(x + 4.2, y - 2.5); ctx.lineTo(x + 4, y + 2.5); ctx.closePath(); };
    crown(); ctx.strokeStyle = o; ctx.lineWidth = 2.4 * F; ctx.stroke(); ctx.fillStyle = '#f2c14e'; ctx.fill();
    ctx.fillStyle = '#b8862a'; px(x - 4, y + 1.2, 24, 3); disc(x, y + 0.8, 0.8, '#e8384a'); disc(x - 2.6, y + 1, 0.6, '#4ac0e8'); disc(x + 2.6, y + 1, 0.6, '#4ac0e8');
  }
  ctx.restore();
}
function drawBrazier(f, b) {
  const x = f.x, y = f.y;
  const [sx, sy] = pedestal(x, y);
  flameSymbol(f.id, sx, sy);
  const ct = tune.channelTime * (P.gear.snuffer ? tune.snufferFactor : 1), ch = b.channelOn === f ? b.channel / ct : 0;
  if (f.lit) {
    const s = 1.5 * (1 - ch * 0.75);
    glow(x, y - 32, 30, '255,150,60', 0.35 * (1 - ch * 0.6));
    drawFire(x, y - 26, s, b.t, x);
    if (!ch) emitSparks(x, y - 34, 1.4);
  } else { ctx.fillStyle = 'rgba(170,160,190,.5)'; const k = (b.t * 8) % 8; px(x - 1 + Math.sin(b.t * 3), y - 30 - k, 4, 4); ctx.fillStyle = '#3a1a10'; px(x - 5, y - 27, 30, 2); }
  if (b.nearFlame === f && !S.talk) {
    S.hint = { s: b.channelOn === f ? 'Apagando...' : 'Mantén E: apagar', x: x - S.cam.x, y: y - 50 - S.cam.y };
    if (b.channelOn === f) { ctx.fillStyle = '#120c1c'; ctx.fillRect(x - 13, y - 44, 26, 4); ctx.fillStyle = '#ffd23b'; ctx.fillRect(x - 12, y - 43, Math.round(24 * ch), 2); }
  }
}

// ---- El Que Escucha (the forest clearing) ----------------------------------------------------------------
const BELL_POSTS = [[64, 96], [362, 96], [64, 200], [362, 200]];
const BELL_TONE = { bronce: 392, plata: 880, hierro: 523, hueso: 196 };
function makeBeast() {
  const bells = WORLD.bells.pos.map((metal, i) => ({ metal, x: BELL_POSTS[i][0], y: BELL_POSTS[i][1], cd: 0, swing: 0 }));
  const b = { name: 'beast', bells, x: 213, y: 120, state: 'sniff', t: 0, hits: 0, stun: 0, rage: 0, target: null, head: 0, flip: false, counter: 0, dead: false };
  b.blocks = (x, y) => bells.some(bl => Math.abs(bl.x - x) < 6 && y > bl.y - 5 && y < bl.y + 2);
  b.hear = (x, y, r, metal) => {
    if (b.dead || b.state === 'stun' || b.state === 'charge') return;
    const d = Math.hypot(b.x - x, b.y - y);
    if (metal) {
      if (WORLD.bells.good.includes(metal)) { b.state = 'tell'; b.t = 0; b.target = { x, y, bell: metal }; }
      else { b.rage = 6; b.state = 'tell'; b.t = 0; b.target = { x: S.hero.x, y: S.hero.y }; notice('¡Ese tañido le encanta! Ahora está hambriento.'); tone(70, 0.5, 'sawtooth', 0.3); }
      return;
    }
    if (d < r) { b.state = 'tell'; b.t = 0; b.target = { x, y }; }
  };
  b.onSwing = (hx, hy, reach) => {
    if (b.dead) return true;
    if (Math.hypot(b.x - hx, b.y - 22 - hy) > reach + 22) return true;
    if (b.state === 'stun') {
      b.hits += 1 + Math.floor(P.stats.fuerza / 4); b.flash = 0.12; fxHit(b.x, b.y - 30, S.hero.x, S.hero.y, true); wearSword(1); tone(300, 0.08, 'square', 0.18);
      if (b.hits >= tune.beastHits) beastDown(b);
    } else { Z.fx.push({ type: 'txt', x: b.x, y: b.y - 66, t: 0, s: 'Te oye venir y aparta tu espada' }); b.counter = 0.35; b.flip = S.hero.x < b.x; tone(150, 0.1, 'square', 0.15); }
    return true;
  };
  b.update = (dt) => {
    const h = S.hero; b.t += dt; b.flash = Math.max(0, (b.flash || 0) - dt); b.rage = Math.max(0, b.rage - dt);
    for (const bl of bells) { bl.cd = Math.max(0, bl.cd - dt); bl.swing = Math.max(0, bl.swing - dt); }
    if (b.dead) { b.deadT = (b.deadT || 0) + dt; if (b.deadT > 3 && !b.ended) { b.ended = true; Z.boss = null; checkEnding(); } return; }
    if (b.counter > 0) { b.counter -= dt; if (b.counter <= 0 && Math.hypot(h.x - b.x, h.y - b.y) < 34) hurt(1, b.x, b.y); }
    // ring a bell: E beside a post
    const near = bells.find(bl => Math.hypot(bl.x - h.x, bl.y + 6 - h.y) < 22); b.nearBell = near;
    if (near && pressed('KeyE') && !S.talk) {
      if (near.cd > 0) notice('La campana aún vibra.');
      else { near.cd = tune.bellCooldown; near.swing = 0.8; tone(BELL_TONE[near.metal], 0.9, 'triangle', 0.35); tone(BELL_TONE[near.metal] * 2, 0.6, 'sine', 0.15, 0.05); b.hear(near.x, near.y, 999, near.metal); events.push({ type: 'bell', metal: near.metal }); }
    }
    if (h.moving && h.dodge <= 0 && b.state === 'sniff') b.hear(h.x, h.y, tune.beastHearWalk * (b.rage > 0 ? 2.5 : 1));
    if (b.state === 'sniff') {
      b.head = Math.sin(b.t * 1.3); const tx = 213 + Math.sin(b.t * 0.35) * 110, ty = 140 + Math.cos(b.t * 0.5) * 40;
      if (b.rage > 0) { const dx = h.x - b.x, dy = h.y - b.y, l = Math.hypot(dx, dy) || 1; b.x += dx / l * 34 * dt; b.y += dy / l * 34 * dt; b.flip = dx < 0; if (l < 22) hurt(1, b.x, b.y); }
      else { b.x += (tx - b.x) * dt * 0.4; b.y += (ty - b.y) * dt * 0.4; b.flip = tx < b.x; }
    } else if (b.state === 'tell') {
      b.flip = b.target.x < b.x;
      if (b.t > tune.beastTell * warnMult() * (b.rage > 0 ? 0.6 : 1)) { b.state = 'charge'; b.t = 0; tone(80, 0.4, 'sawtooth', 0.3); }
    } else if (b.state === 'charge') {
      const dx = b.target.x - b.x, dy = b.target.y - b.y, l = Math.hypot(dx, dy) || 1, sp = tune.beastChargeSpeed * (b.rage > 0 ? 1.2 : 1) * dt;
      if (l > sp) { b.x += dx / l * sp; b.y += dy / l * sp; }
      if (rng() < dt * 40) kickDust(b.x, b.y, 1); b.trailT = (b.trailT || 0) - dt; if (b.trailT <= 0) { b.trailT = 0.04; b.trail = [[b.x, b.y], ...(b.trail || [])].slice(0, 3); }
      if (Math.hypot(h.x - b.x, h.y - b.y) < 18) hurt(2, b.x, b.y);
      if (l <= sp + 2 || b.t > 1.2) {
        b.trail = [];
        if (b.target.bell) { b.state = 'stun'; b.stun = tune.beastStun; S.shake = 0.3; fxSpawn('blunt', b.x, b.y - 10, { px: 2 }); Z.fx.push({ type: 'ring', x: b.x, y: b.y, r: 34, t: 0 }); kickDust(b.x, b.y, 6); tone(60, 0.5, 'square', 0.3); const bl = bells.find(q => q.metal === b.target.bell); if (bl) bl.swing = 1.4; notice('¡Se estrella contra la campana! Está aturdida.'); }
        else { b.state = 'sniff'; b.t = 0; }
      }
    } else if (b.state === 'stun') { b.stun -= dt; if (b.stun <= 0) { b.state = 'sniff'; b.t = 0; } }
    b.x = clamp(b.x, 40, W - 40); b.y = clamp(b.y, 80, H - 18);
  };
  b.draw = () => { for (const bl of bells) drawBellPost(bl, b); };
  b.drawActors = (list) => {
    if (b.dead && b.deadT > 3) return;
    list.push({ y: b.y, f: () => {
      shadow(b.x, b.y - 1, 20);
      // breathes and sways its head while it listens; crouches and trembles before a charge; stretches long as it runs
      const dir = b.flip ? -1 : 1; let sx = 1 + Math.sin(b.t * 2) * 0.02, sy = 1 - Math.sin(b.t * 2) * 0.03, rot = 0, dx = 0, dy = 0;
      if (b.state === 'sniff') { rot = (b.head || 0) * 0.04; dy = Math.round(Math.sin(b.t * 3)); }
      else if (b.state === 'tell') { const w = Math.min(1, b.t / (tune.beastTell * warnMult() * (b.rage > 0 ? 0.6 : 1))); sx = 1 + 0.1 * w; sy = 1 - 0.12 * w; dx = -dir * 3 * w + (w > 0.6 ? (Math.floor(b.t * 40) % 2) * 0.8 : 0); }
      else if (b.state === 'charge') { sx = 1.16; sy = 0.88; dx = dir * 3; rot = dir * 0.06; (b.trail || []).forEach(([x, y], i) => body('beast', x, y, { flip: b.flip, sx, sy, rot, alpha: 0.28 - i * 0.07 })); }
      else if (b.state === 'stun') { rot = dir * (0.12 + Math.sin(b.t * 5) * 0.06); sy = 0.95 + Math.sin(b.t * 9) * 0.02; }
      if (b.dead) { const k = Math.min(1, b.deadT / 0.5); rot = dir * 0.5 * k; sy = 1 - 0.1 * k; }
      if (b.flash > 0) { sx *= 1.1; sy *= 0.9; }
      body('beast', b.x + dx, b.y + dy, { flip: b.flip, sx, sy, rot, white: b.flash > 0, alpha: b.dead ? Math.max(0, 1 - (b.deadT - 1.5) / 1.5) : undefined });
      if (b.state === 'tell') text('!', b.x - S.cam.x, b.y - 64 - S.cam.y, 12, '#ffdf6a');
      if (b.state === 'stun') for (let i = 0; i < 3; i++) { const a = b.t * 4 + i * 2.1; ctx.fillStyle = '#ffe94a'; const sx = b.x + Math.cos(a) * 12, sy = b.y - 60 + Math.sin(a) * 4; px(sx - F, sy - 3 * F, 2, 8); px(sx - 3 * F, sy - F, 8, 2); }
      if (b.rage > 0 && b.state !== 'stun') { ctx.fillStyle = '#ff4a3a'; px(b.x - 1, b.y - 66, 5, 5); }
    } });
  };
  return b;
}
function drawBellPost(bl, b) {
  // a wooden post with a beam and a cast bell, drawn in art pixels
  const o = '#1a120e', x = snap(bl.x), y = snap(bl.y), sw = bl.swing > 0 ? Math.sin(bl.swing * 20) * 4 : 0, f = F, r = makeRng(Math.round(x * 5 + y));
  shadow(x, y, 10);
  ctx.fillStyle = o; ctx.fillRect(x - 3, y - 44, 7, 44); ctx.fillRect(x - 15, y - 47, 30, 5);
  ctx.fillStyle = '#7a5434'; ctx.fillRect(x - 3 + 2 * f, y - 44 + 2 * f, 7 - 4 * f, 44 - 2 * f); ctx.fillRect(x - 15 + 2 * f, y - 47 + 2 * f, 30 - 4 * f, 5 - 4 * f);
  ctx.fillStyle = '#a07048'; ctx.fillRect(x - 3 + 2 * f, y - 44 + 2 * f, 2 * f, 44 - 2 * f); ctx.fillRect(x - 15 + 2 * f, y - 47 + 2 * f, 30 - 4 * f, f);
  ctx.fillStyle = '#5a3c22'; ctx.fillRect(x + 4 - 4 * f, y - 44 + 2 * f, 2 * f, 44 - 2 * f);
  for (let i = 0; i < 10; i++) { ctx.fillStyle = '#5a3c22'; px(x - 2 + r() * 4, y - 40 + r() * 38, 1, 3 + Math.floor(r() * 4)); }
  const col = { bronce: ['#c8843a', '#8a5420', '#f0b060'], plata: ['#e8edf6', '#9aa4b8', '#ffffff'], hierro: ['#7e7a88', '#4a4654', '#a8a4b4'], hueso: ['#efe4c6', '#b0a080', '#fffaf0'] }[bl.metal];
  const bx = snap(x + 9 + sw), by = y - 42;
  ctx.fillStyle = o; px(bx - F, by, 3, 10);
  const bell = (g) => { ctx.beginPath(); ctx.moveTo(bx - 1.2 - g, by + 3 - g); ctx.quadraticCurveTo(bx - 5.5 - g, by + 4, bx - 5.5 - g, by + 12); ctx.lineTo(bx - 7 - g, by + 15 + g); ctx.lineTo(bx + 8 + g, by + 15 + g); ctx.lineTo(bx + 6.5 + g, by + 12); ctx.quadraticCurveTo(bx + 6.5 + g, by + 4, bx + 2.2 + g, by + 3 - g); ctx.closePath(); ctx.fill(); };
  ctx.fillStyle = o; bell(0.7); ctx.fillStyle = col[1]; bell(0);
  ctx.save(); ctx.beginPath(); ctx.rect(bx - 8, by, 9, 16); ctx.clip(); ctx.fillStyle = col[0]; bell(-0.9); ctx.restore();
  ctx.fillStyle = col[2]; px(bx - 3, by + 5, 2, 15); px(bx - 2, by + 4, 3, 2);
  ctx.fillStyle = col[1]; px(bx - 6, by + 13, 42, 2);
  ctx.fillStyle = o; ctx.beginPath(); ctx.arc(bx + 0.5, by + 16.3, 1.3, 0, 6.29); ctx.fill();
  if (b.nearBell === bl && !S.talk) S.hint = { s: `E: tocar la campana de ${bl.metal}`, x: x - S.cam.x, y: y - 56 - S.cam.y };
}
function beastDown(b) {
  b.dead = true; b.deadT = 0; fxSpawn('blunt', b.x, b.y, { px: 2 }); P.bosses.bestia = true; gainXp(tune.xpBoss); P.inv.cristal += 2; P.inv.esencia += 3; saveGame(); chord([392, 523, 659, 784]);
  say('El Que Escucha', 'beast', ['(La bestia se desploma. Por primera vez en años, el claro queda en silencio.)', 'Entre sus campanas encuentras cristales y esencias.'], 'bestia', 0.15);
}

// ---- El Caballero del Espejo (deep in the mine) ------------------------------------------------------------
function makeKnight() {
  const cracks = WORLD.cracks.map(c => ({ ...c, broken: false }));
  const b = { name: 'knight', cracks, x: W - 120, y: 212, state: 'mirror', t: 0, falls: 0, flip: false, dead: false };
  b.blocks = (x, y) => cracks.some(c => c.broken && Math.hypot(c.x - x, (c.y - y) * 1.3) < 12);
  b.onSwing = (hx, hy, reach) => {
    if (b.dead || b.state === 'fall') return true;
    const h = S.hero;
    if (Math.hypot(b.x - hx, b.y - 24 - hy) < reach + 14) { fxHit(b.x, b.y - 24, h.x, h.y); Z.fx.push({ type: 'txt', x: h.x, y: h.y - 44, t: 0, s: 'Tu golpe rebota en el espejo' }); hurt(1, b.x, b.y); tone(1200, 0.1, 'square', 0.15); }
    return true;
  };
  b.update = (dt) => {
    const h = S.hero; b.t += dt;
    if (b.dead) { b.deadT = (b.deadT || 0) + dt; if (b.deadT > 2.5 && !b.ended) { b.ended = true; Z.boss = null; checkEnding(); } return; }
    // you fall too if you step on a crack
    for (const c of cracks) if (!c.broken && Math.hypot(c.x - h.x, (c.y - h.y) * 1.3) < 9 && h.dodge <= 0) { c.broken = true; S.shake = 0.3; tone(90, 0.4, 'sawtooth', 0.3); if (hurt(1)) { h.x = 120; h.y = 212; notice('El suelo cede bajo tus pies. Vuelves a la entrada, magullado.'); } }
    if (b.state === 'mirror') {
      b.x += ((W - h.x) - b.x) * Math.min(1, dt * 12); b.y += (h.y - b.y) * Math.min(1, dt * 12); b.flip = h.dir === 2 ? true : h.dir === 1 ? false : b.flip;
      for (const c of cracks) if (!c.broken && Math.hypot(c.x - b.x, (c.y - b.y) * 1.3) < 9) { c.broken = true; b.state = 'fall'; b.t = 0; b.falls++; fxSpawn('blunt', b.x, b.y, { px: 2 }); S.shake = 0.4; tone(70, 0.6, 'sawtooth', 0.35); notice(b.falls >= tune.knightFalls ? '¡El suelo se lo traga y su armadura estalla!' : '¡El suelo cede bajo su peso! Su armadura se agrieta.'); events.push({ type: 'knightFall', n: b.falls }); }
      b.cool = Math.max(0, (b.cool || 0) - dt);
      if (b.cool <= 0 && (h.still > tune.knightStill || Math.abs(h.x - 213) < 14) && b.state === 'mirror') { b.state = 'wind'; b.t = 0; tone(200, 0.2, 'square', 0.2); }
    } else if (b.state === 'wind') { if (b.t > 0.7 * warnMult()) { b.state = 'lunge'; b.t = 0; const dx = h.x - b.x, dy = h.y - b.y, l = Math.hypot(dx, dy) || 1; b.v = [dx / l * 220, dy / l * 220]; } }
    else if (b.state === 'lunge') { b.x += b.v[0] * dt; b.y += b.v[1] * dt; b.trailT = (b.trailT || 0) - dt; if (b.trailT <= 0) { b.trailT = 0.035; b.trail = [[b.x, b.y], ...(b.trail || [])].slice(0, 4); } if (rng() < dt * 30) kickDust(b.x, b.y, 1); if (Math.hypot(h.x - b.x, h.y - b.y) < 16) hurt(1, b.x, b.y); if (b.t > 0.45) { b.state = 'mirror'; h.still = 0; b.cool = 1.5; b.trail = []; S.shake = Math.max(S.shake, 0.06); } }
    else if (b.state === 'fall') { if (b.t > 1.6) { if (b.falls >= tune.knightFalls) knightDown(b); else { b.state = 'mirror'; b.x = W - h.x; b.y = h.y; } } }
    b.x = clamp(b.x, 26, W - 26); b.y = clamp(b.y, 74, H - 16);
  };
  b.draw = () => {
    // the mirror line, and the cracks: plain to see in the lantern's light, nearly invisible without
    ctx.fillStyle = `rgba(190,220,255,${0.08 + Math.sin(b.t * 2) * 0.04})`; px(213 - F, 62, 3, (H - 62) * ART);
    const lit = P.gear.lantern && P.gear.lampOn, h = S.hero;
    for (const c of cracks) {
      if (c.broken) { ctx.fillStyle = '#07050a'; ctx.beginPath(); ctx.ellipse(c.x, c.y, 11, 7, 0, 0, 6.29); ctx.fill(); ctx.fillStyle = '#4a4458'; px(c.x - 8, c.y - 6, 10, 5); px(c.x + 4, c.y + 3, 8, 4); ctx.fillStyle = '#6a6478'; px(c.x - 8, c.y - 6, 10, 1); px(c.x - 2, c.y - 7, 4, 3); continue; }
      const a = lit ? 0.85 : Math.max(0, 1 - Math.hypot(c.x - h.x, c.y - h.y) / 26) * 0.5; if (a <= 0.02) continue;
      ctx.strokeStyle = `rgba(${lit ? '170,230,255' : '20,16,24'},${a})`; ctx.lineWidth = 2.5 * F; ctx.beginPath();
      ctx.moveTo(c.x - 9, c.y - 1); ctx.lineTo(c.x - 3, c.y + 2); ctx.lineTo(c.x + 1, c.y - 3); ctx.lineTo(c.x + 8, c.y + 1); ctx.moveTo(c.x - 3, c.y + 2); ctx.lineTo(c.x - 1, c.y + 6); ctx.moveTo(c.x + 1, c.y - 3); ctx.lineTo(c.x + 2, c.y - 6); ctx.stroke();
    }
  };
  b.drawActors = (list) => {
    if (b.dead && b.deadT > 2.4) return;
    list.push({ y: b.y, f: () => {
      if (b.state === 'fall') { const k = Math.min(1, b.t / 0.4); ctx.save(); ctx.beginPath(); ctx.rect(b.x - 30, b.y - 80, 60, 80); ctx.clip(); img('knight', b.x, b.y + k * 50, b.flip, 1 - k * 0.3); ctx.restore(); return; }
      shadow(b.x, b.y - 1, 9);
      const cracked = b.falls, a = b.dead ? Math.max(0, 1 - b.deadT / 2) : 0.92, h = S.hero, toward = h.x < b.x ? -1 : 1;
      // copies you while it breathes; draws back and shivers before the lunge; flies at you with afterimages
      let sx = 1 + Math.sin(b.t * 2.4) * 0.015, sy = 1 - Math.sin(b.t * 2.4) * 0.02, dx = 0, rot = 0;
      if (b.state === 'wind') { const w = Math.min(1, b.t / (0.7 * warnMult())); dx = -toward * 4 * w + (w > 0.6 ? (Math.floor(b.t * 40) % 2) * 0.7 : 0); sx = 1 + 0.08 * w; sy = 1 - 0.1 * w; rot = -toward * 0.08 * w; }
      else if (b.state === 'lunge') { const dir = b.v[0] < 0 ? -1 : 1; sx = 1.14; sy = 0.9; rot = dir * 0.1; (b.trail || []).forEach(([x, y], i) => body('knight', x, y, { flip: b.flip, sx, sy, rot, alpha: 0.3 - i * 0.07 })); }
      if (b.dead) { const k = Math.min(1, b.deadT / 0.6); sy = 1 - 0.2 * k; sx = 1 + 0.1 * k; }
      body('knight', b.x + dx, b.y, { flip: b.flip, sx, sy, rot, alpha: a });
      if (cracked) { ctx.strokeStyle = 'rgba(30,20,40,.8)'; for (let i = 0; i < cracked * 2; i++) { const yy = b.y - 50 + i * 9; ctx.beginPath(); ctx.moveTo(b.x - 6 + (i % 2) * 6, yy); ctx.lineTo(b.x + 2 - (i % 2) * 4, yy + 6); ctx.stroke(); } }
      if (b.state === 'wind') text('!', b.x - S.cam.x, b.y - 68 - S.cam.y, 12, '#ffdf6a');
    } });
  };
  b.lights = () => [[b.x, b.y - 30, 26]];
  return b;
}
function knightDown(b) {
  b.dead = true; b.deadT = 0; fxSpawn('crit', b.x, b.y - 30, { px: 2 }); P.bosses.caballero = true; gainXp(tune.xpBoss); P.inv.hierro += 4; P.inv.cristal += 2; P.bonus++; P.hp = Math.min(maxHearts(), P.hp + 1); saveGame(); chord([523, 659, 784, 1046]);
  say('Caballero del Espejo', 'knight', ['Mi reflejo... por fin... roto.', '(Entre los pedazos de armadura encuentras hierro, cristal... y un corazón de cristal. Te sientes más entero.)'], 'caballero', 0.1);
}
function attachBoss(z) {
  if (z.id === 'cripta' && !P.bosses.reina) z.boss = makeQueen();
  if (z.id === 'claro' && !P.bosses.bestia) z.boss = makeBeast();
  if (z.id === 'espejo' && !P.bosses.caballero) z.boss = makeKnight();
}
