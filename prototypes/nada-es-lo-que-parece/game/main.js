// PROTOTYPE - NOT FOR PRODUCTION
// Scenes, the fixed-step loop, moving between zones, light and dark, death and the world that changes.
'use strict';
let scene = 'boot';
const NEW = { name: '', motive: 0, opt: 0 };

function newSession(x, y) {
  return { hero: newHero(x, y), cam: { x: 0, y: 0 }, t: 0, shake: 0, notices: [], banner: null, talk: null, menu: null, panel: null, input: null,
    fallen: null, slash: null, exitArmed: false, prompt: null, growI: 0, safe: { x, y }, saveT: 0, lock: false, endT: 0, noteScroll: 0 };
}

// ---- Starting, travelling, dying -----------------------------------------------------------------------
function startGame(fresh) {
  if (fresh) { P = newProgress(); P.name = NEW.name || 'Sin Nombre'; P.motive = NEW.motive; }
  WORLD = genWorld(P.n);
  const at = P.at && !['cripta', 'claro', 'espejo'].includes(P.at.zone) ? P.at : P.rest;
  S = newSession(at.x, at.y); scene = 'play';
  go(at.zone, at.x, at.y);
  if (fresh) { S.panel = 'help'; notice(`Hoy ${P.name} sale de aventura.`); }
  else notice('Continúas donde lo dejaste.');
  events.push({ type: 'start', fresh });
}
/** Moves the hero to another zone (or another spot) and saves. */
function go(zone, x, y, msg) {
  if (Z) syncFog();
  Z = makeZone(zone); attachBoss(Z);
  const h = S.hero; h.x = x; h.y = y; h.kt = 0; h.dodge = 0; S.safe = { x, y };
  S.exitArmed = false; S.banner = { s: Z.name, t: 2.4 }; S.talk = null;
  if (Z.arena) Z.fog.fill(2);
  snapCam(); P.at = { zone, x, y }; syncFog(); saveGame();
  if (msg) notice(msg);
  firstTime('zona_' + zone, tune.xpFind);
  events.push({ type: 'zone', id: zone });
}
function fall() { if (S.fallen) return; S.fallen = { t: 0 }; S.talk = null; S.menu = null; S.panel = null; tone(196, 0.3, 'triangle', 0.25); tone(147, 0.5, 'triangle', 0.25, 0.3); tone(98, 0.9, 'triangle', 0.25, 0.7); events.push({ type: 'fall' }); }
function die() {
  syncFog();
  P.n++; P.deaths++; WORLD = genWorld(P.n);
  // the map you drew stays, but it is a memory now: this world may not match it
  for (const k of Object.keys(P.maps)) P.maps[k] = P.maps[k].replace(/2/g, '1');
  P.hp = maxHearts(); S.fallen = null; Z = null;
  go(P.rest.zone, P.rest.x, P.rest.y);
  Z.fog.fill(0); if (P.maps[Z.id]) for (let i = 0; i < Z.fog.length; i++) Z.fog[i] = P.maps[Z.id].charCodeAt(i) - 48;
  if (Z.arena) Z.fog.fill(2);
  say(P.name, 'hero_0_0', ['Despiertas. Te duele todo... pero estás vivo.', 'Algo es distinto. La gente, los caminos... como si el mundo se hubiera barajado mientras dormías.'], null, 0.25);
  events.push({ type: 'die', n: P.n });
}
function checkEnding() { saveGame(); if (P.bosses.reina && P.bosses.bestia && P.bosses.caballero) S.endT = 3; }
function toTitle() { scene = 'title'; NEW.opt = 0; S = null; Z = null; }

// ---- Camera --------------------------------------------------------------------------------------------------
function snapCam() { const h = S.hero; S.cam.x = Z.arena ? 0 : clamp(h.x - W / 2, 0, Math.max(0, Z.w - W)); S.cam.y = Z.arena ? 0 : clamp(h.y - 12 - H / 2, 0, Math.max(0, Z.h - H)); }
function moveCam(dt) { const h = S.hero; if (Z.arena) { S.cam.x = 0; S.cam.y = 0; return; } const tx = clamp(h.x - W / 2, 0, Math.max(0, Z.w - W)), ty = clamp(h.y - 12 - H / 2, 0, Math.max(0, Z.h - H)); S.cam.x += (tx - S.cam.x) * Math.min(1, dt * 8); S.cam.y += (ty - S.cam.y) * Math.min(1, dt * 8); }

// ---- Day and night -------------------------------------------------------------------------------------------
// time: 0 dawn · 0.1-0.45 day · 0.45-0.62 dusk · 0.62-0.95 night
function nightK() { const t = P.time; if (t < 0.1) return 1 - t / 0.1; if (t < 0.52) return 0; if (t < 0.64) return (t - 0.52) / 0.12; return 1; }
function duskK() { const t = P.time; return t > 0.42 && t < 0.66 ? Math.sin((t - 0.42) / 0.24 * Math.PI) : t > 0.92 || t < 0.08 ? 0.4 * Math.sin(((t + 0.08) % 1) / 0.16 * Math.PI) : 0; }
function lanternOn() { return P.gear.lantern && P.gear.lampOn; }

// ---- Update ------------------------------------------------------------------------------------------------------
function update(dt) {
  S.t += dt; S.shake = Math.max(0, S.shake - dt); P.time = (P.time + dt / tune.dayLength) % 1; P.playTime += dt;
  for (const n of S.notices) n.t -= dt; S.notices = S.notices.filter(n => n.t > 0); if (S.banner) S.banner.t -= dt;
  if (S.endT > 0) { S.endT -= dt; if (S.endT <= 0) { scene = 'ending'; S.endingT = 0; saveGame(); events.push({ type: 'ending' }); return; } }
  if (S.fallen) { S.fallen.t += dt; if (S.fallen.t > 1.6 && anyPressed('KeyE', 'Enter', 'Space')) die(); updateFx(dt); return; }
  if (S.input) { updateInput(); return; }
  if (S.talk) updateTalk(dt);
  else if (S.menu) updateMenu();
  else if (S.panel) {
    if (S.panel === 'map') { updateMap(dt); if (pressed('KeyM') || pressed('Escape')) S.panel = null; }
    else if (S.panel === 'notes') { if (anyPressed('ArrowUp', 'KeyW')) S.noteScroll -= 3; if (anyPressed('ArrowDown', 'KeyS')) S.noteScroll += 3; if (pressed('KeyQ') || pressed('Escape')) S.panel = null; }
    else if (S.panel === 'growth') { updateGrowth(); if (pressed('KeyC') || pressed('Escape')) S.panel = null; }
    else if (S.panel === 'help' || S.panel === 'credits') { if (anyPressed('Escape', 'KeyE', 'Enter', 'Space')) S.panel = null; }
    return;
  } else {
    if (pressed('Escape')) { openPause(); return; }
    if (pressed('KeyQ')) { S.panel = 'notes'; S.noteScroll = 0; return; }
    if (pressed('KeyM')) { openMap(); return; }
    if (pressed('KeyC')) { S.panel = 'growth'; return; }
    if (pressed('KeyN')) { muted = !muted; notice(muted ? 'Sonido apagado' : 'Sonido encendido'); }
    if (pressed('KeyL') && P.gear.lantern) { P.gear.lampOn = !P.gear.lampOn; tone(P.gear.lampOn ? 880 : 440, 0.06, 'triangle', 0.12); }
    if (pressed('KeyF')) placeFeather(Z.id, S.hero.x, S.hero.y);
  }
  const locked = !!(S.talk || S.menu || S.input || S.lock);
  updateHero(dt, locked); S.lock = false;
  if (S.slash) { S.slash.t += dt; if (S.slash.t > 0.2) S.slash = null; }
  updateNpcs(dt);
  if (!S.talk) updateEnemies(dt);
  for (const nd of Z.nodes) nd.back -= dt;
  if (Z.boss && !S.talk) Z.boss.update(dt);
  if (!locked && !S.talk) interact();
  holes(); exits(); updateFx(dt); fxUpdate(dt); moveCam(dt);
  revealAround(S.hero.x, S.hero.y - 8, Z.dark ? (lanternOn() ? tune.lanternLight : tune.heroLight + 12) : tune.revealRadius);
  S.saveT += dt; if (S.saveT > 20) { S.saveT = 0; P.at = { zone: Z.id, x: S.hero.x, y: S.hero.y }; syncFog(); saveGame(); }
}
function updateNpcs(dt) {
  const h = S.hero;
  for (const n of Z.npcs) {
    const d = Math.hypot(h.x - n.x, h.y - n.y);
    if (S.talk || d < 26) { n.goal = null; n.flip = h.x < n.x; continue; }
    n.wait -= dt;
    if (n.goal) { if (walkTo(n, n.goal[0], n.goal[1], n.quick ? 34 : 16, dt)) { n.goal = null; n.wait = 1.5 + rng() * 3; } }
    else if (n.wait <= 0 && n.wander) n.goal = [n.home[0] + (rng() - 0.5) * n.wander * 2, n.home[1] + (rng() - 0.5) * n.wander];
    if (n.sweeps && !n.goal && rng() < dt * 2) Z.fx.push({ type: 'dust', x: n.x + (n.flip ? -8 : 8), y: n.y - 1, t: 0 });
  }
}
function interact() {
  const h = S.hero; let best = null, bd = 1e9;
  const consider = (d, o) => { if (d < bd) { bd = d; best = o; } };
  for (const n of Z.npcs) { const d = Math.hypot(n.x - h.x, n.y - h.y); if (d < tune.talkRange + 6) consider(d, { kind: 'npc', o: n, s: 'E: hablar', x: n.x, y: n.y - 34 }); }
  for (const t of Z.things) { const d = Math.hypot(t.x - h.x, t.y - h.y); if (d < t.r) consider(d, { kind: 'thing', o: t, s: t.rest ? 'E: descansar' : t.use ? 'E: usar' : 'E: leer', x: t.x, y: t.y - 30 }); }
  for (const nd of Z.nodes) { const d = Math.hypot(nd.x - h.x, nd.y - h.y); if (d < 22 && nd.back <= 0) consider(d, { kind: 'node', o: nd, s: 'E: recoger', x: nd.x, y: nd.y - 26 }); }
  for (const f of P.feathers) if (f.zone === Z.id) { const d = Math.hypot(f.x - h.x, f.y - h.y); if (d < 14) consider(d - 4, { kind: 'feather', o: f, s: 'E: leer pluma', x: f.x, y: f.y - 16 }); }
  S.prompt = best;
  if (!best || !pressed('KeyE')) return;
  const o = best.o;
  if (best.kind === 'npc') { talkTo(o); events.push({ type: 'talk', id: o.id }); }
  else if (best.kind === 'node') gather(o);
  else if (best.kind === 'feather') say('Pluma' + (o.life !== P.n ? ' (de otra vida)' : ''), null, [o.text || '(sin nota)']);
  else if (o.rest) { P.rest = { zone: Z.id, x: h.x, y: h.y, id: o.rest }; P.hp = maxHearts(); P.at = { zone: Z.id, x: h.x, y: h.y }; syncFog(); saveGame(); chord([392, 494, 587]); fxSpawn('healring', h.x, h.y, { px: 2 }); say(o.name, null, o.pages); events.push({ type: 'rest', id: o.rest }); }
  else if (o.use) o.use();
  else { say(o.name, null, o.pages, o.name); firstTime('leer_' + o.id, tune.xpNew); }
}
function holes() {
  const h = S.hero; if (!Z.holes.length) return;
  const inHole = Z.holes.find(o => Math.hypot(o.x - h.x, o.y - h.y) < o.r);
  if (inHole && h.dodge <= 0) {
    S.shake = 0.3; tone(110, 0.4, 'sawtooth', 0.25); h.inv = 0; hurt(1);
    if (!S.fallen) { h.x = S.safe.x; h.y = S.safe.y; h.inv = tune.iframes; notice('¡Un agujero! Sales trepando, magullado.'); } events.push({ type: 'hole' });
  } else if (!Z.holes.some(o => Math.hypot(o.x - h.x, o.y - h.y) < o.r + 14)) { S.safe.x = h.x; S.safe.y = h.y; }
}
function exits() {
  const h = S.hero; let inside = null;
  for (const e of Z.exits) if (h.x > e.x - 10 && h.x < e.x + e.w + 10 && h.y > e.y - 10 && h.y < e.y + e.h + 10) inside = e;
  if (!inside) { S.exitArmed = true; return; }
  if (S.exitArmed && !S.fallen) go(inside.to, inside.tx, inside.ty);
}
function updateFx(dt) {
  for (const f of Z.fx) f.t += dt;
  Z.fx = Z.fx.filter(f => f.t < (f.type === 'txt' ? 1.6 : f.type === 'smoke' ? 2.2 : f.type === 'dust' ? 0.6 : f.type === 'spark' ? f.life : 0.45));
  if (Z.outdoor || Z.id === 'plaza') for (const [x, y] of Z.smokes) if (rng() < dt * 3) Z.fx.push({ type: 'smoke', x: x + (rng() - 0.5) * 3, y, t: 0 });
}

// ---- Drawing the world ---------------------------------------------------------------------------------------------------
function drawBramble(x, y) {
  // a thorny bush in art pixels: green mound, leaves, winding brown stems with pale thorns, a few berries; seeded so it never flickers
  const r = makeRng(Math.round(x * 31 + y * 17)); shadow(x, y - 1, 10);
  ctx.fillStyle = '#1c2c14'; ctx.beginPath(); ctx.ellipse(x, y - 6, 10.4, 7.4, 0, 0, 6.29); ctx.fill();
  ctx.fillStyle = '#24381a'; ctx.beginPath(); ctx.ellipse(x, y - 6, 10, 7, 0, 0, 6.29); ctx.fill();
  ctx.fillStyle = '#3a5a24'; ctx.beginPath(); ctx.ellipse(x - 1, y - 8, 8, 5, 0, 0, 6.29); ctx.fill();
  for (let i = 0; i < 26; i++) { ctx.fillStyle = r() < 0.5 ? '#4f7a2e' : '#62903a'; const lx = x - 8 + r() * 15, ly = y - 13 + r() * 10; px(lx, ly, 3, 2); px(lx + F, ly - F, 1, 1); }
  for (let i = 0; i < 5; i++) {
    let sx = x - 8 + r() * 16, sy = y - 2, a = -Math.PI / 2 + (r() - 0.5) * 2.2; const len = (7 + Math.floor(r() * 8)) * ART;
    for (let k = 0; k < len; k++) {
      ctx.fillStyle = (k >> 2) % 2 ? '#6a4428' : '#7e5432'; px(sx, sy, 2, 2);
      if (k % 7 === 6) { ctx.fillStyle = '#f0e4bc'; px(sx + Math.cos(a + 1.6) * 1.2, sy + Math.sin(a + 1.6) * 1.2, 1, 2); }
      sx += Math.cos(a) * F; sy += Math.sin(a) * F; if (k % 3 === 2) a += (r() - 0.5) * 0.7;
    }
  }
  for (let i = 0; i < 3; i++) if (r() < 0.6) { const bx = x - 5 + r() * 10, by = y - 11 + r() * 6; ctx.fillStyle = '#7a1420'; px(bx, by, 5, 5); ctx.fillStyle = '#c42a3a'; px(bx, by, 4, 4); ctx.fillStyle = '#ff8a8a'; px(bx + F, by + F, 1, 1); }
}
function visible(x, y) { return x > S.cam.x - 80 && x < S.cam.x + W + 80 && y > S.cam.y - 10 && y < S.cam.y + H + 120; }
function buildList() {
  const list = [], h = S.hero, lit = lanternOn();
  for (const p of Z.props) {
    if (!visible(p.x, p.y)) continue;
    if (p.bramble) list.push({ y: p.y, f: () => drawBramble(p.x, p.y) });
    else if (p.illusion) list.push({ y: p.y, f: () => { const near = lit && Math.hypot(p.x - h.x, p.y - h.y) < tune.lanternLight; img(p.img, p.x + (near ? Math.sin(S.t * 9 + p.x) : 0), p.y, p.flip, near ? 0.3 + Math.sin(S.t * 5) * 0.1 : 1); } });
    else if (p.img === 'torch') list.push({ y: p.y, f: () => { glow(p.x, p.y - 15, 16, '255,150,60', 0.3); fxDraw(fxLoop('torch' + p.x + ',' + p.y, 'torch', p.x, p.y + 4, { px: 2 })); } });
    else if (p.img === 'campfire') list.push({ y: p.y, f: () => { glow(p.x, p.y - 6, 22, '255,140,50', 0.3); fxDraw(fxLoop('fire' + p.x + ',' + p.y, 'campfire', p.x, p.y + 2, { px: 2 })); } });
    else list.push({ y: p.y, f: () => img(p.img, p.x, p.y, p.flip) });
  }
  for (const n of Z.npcs) list.push({ y: n.y, act: true, f: () => drawNpc(n) });
  for (const e of Z.enemies) if (!e.gone && visible(e.x, e.y)) list.push({ y: e.y, act: true, f: () => drawEnemy(e) });
  for (const nd of Z.nodes) if (visible(nd.x, nd.y)) list.push({ y: nd.y, f: () => drawNode(nd) });
  for (const f of P.feathers) if (f.zone === Z.id) list.push({ y: f.y, f: () => { shadow(f.x, f.y, 3); featherIcon(f.x, f.y, f.life !== P.n); } });
  list.push({ y: h.y, act: true, f: drawHero });
  if (Z.boss && Z.boss.drawActors) { const a = []; Z.boss.drawActors(a); for (const x of a) { x.act = true; list.push(x); } }
  if (Z.id === 'plaza' && !P.bosses.reina && nightK() > 0.7 && Math.hypot(h.x - 22 * T, h.y - (Z.h - 40)) < 140) list.push({ y: Z.h - 44, f: () => img('q_calm', 22 * T, Z.h - 44, false, 0.18 + Math.sin(S.t * 1.5) * 0.08) });
  list.sort((a, b) => a.y - b.y);
  return list;
}
function drawNpc(n) {
  shadow(n.x, n.y - 1, 6);
  if (n.id === 'capa' && capaSeen(n)) {
    ctx.save(); ctx.globalCompositeOperation = 'lighter'; const g = ctx.createRadialGradient(n.x, n.y - 15, 0, n.x, n.y - 15, 22); g.addColorStop(0, 'rgba(120,170,255,.35)'); g.addColorStop(1, 'rgba(120,170,255,0)'); ctx.fillStyle = g; ctx.fillRect(n.x - 22, n.y - 37, 44, 44); ctx.restore();
    img('hero_0_0', n.x + (Math.floor(S.t * 12) % 9 === 0 ? 1 : 0), n.y, false, 0.75 + Math.sin(S.t * 4) * 0.1);
    img('v_hood', n.x, n.y, n.flip, 0.18);
    return;
  }
  const bob = n.goal ? Math.floor(n.walkT * 6) % 2 : 0;
  img(n.img, n.x, n.y - bob, n.flip);
}
function drawFx() {
  for (const f of Z.fx) {
    if (f.t < 0) continue;
    if (f.type === 'txt') text(f.s, f.x - S.cam.x, f.y - f.t * 10 - S.cam.y, 6, '#ffe9c8');
    else if (f.type === 'puff') { ctx.fillStyle = `rgba(240,240,255,${1 - f.t / 0.45})`; const r = 3 + f.t * 20; for (let i = 0; i < 5; i++) px(f.x + Math.cos(i * 1.26) * r, f.y + Math.sin(i * 1.26) * r * 0.6, 4, 4); }
    else if (f.type === 'smoke') { const a = 0.35 * (1 - f.t / 2.2); ctx.fillStyle = `rgba(200,195,210,${a})`; const s = 2 + f.t * 3; ctx.beginPath(); ctx.arc(snap(f.x + Math.sin(f.t * 2 + f.x) * 4 + f.t * 4), snap(f.y - f.t * 14), s * 0.6, 0, 6.29); ctx.fill(); }
    else if (f.type === 'spark') drawSpark(f);
    else if (f.type === 'dust') { const k = f.t / 0.6; ctx.fillStyle = `rgba(205,188,150,${0.55 * (1 - k)})`; const r = 2 + k * 3; ctx.beginPath(); ctx.ellipse(snap(f.x + f.t * 6), snap(f.y - f.t * 8), r, r * 0.7, 0, 0, 6.29); ctx.fill(); }
    else if (f.type === 'ring') { const k = f.t / 0.45, r = 6 + (f.r - 6) * Math.sqrt(k); ctx.strokeStyle = `rgba(255,236,200,${0.85 * (1 - k)})`; ctx.lineWidth = (4 - 3 * k) * F * 2; ctx.beginPath(); ctx.ellipse(f.x, f.y, r, r * 0.62, 0, 0, 6.29); ctx.stroke(); ctx.lineWidth = 2.5 * F; }
    else if (f.type === 'fall') { const k = Math.min(1, f.t / 0.3); body(f.k, f.x, f.y + k * 2, { flip: f.flip, rot: (f.side > 0 ? 1 : -1) * k * 1.3, sx: 1 + k * 0.1, sy: 1 - k * 0.25, alpha: Math.max(0, 1 - f.t / 0.45) }); }
  }
}
function drawWorld() {
  const sx = S.shake > 0 ? (rng() - 0.5) * 4 : 0, sy = S.shake > 0 ? (rng() - 0.5) * 4 : 0;
  ctx.save(); ctx.translate(-Math.round(S.cam.x + sx), -Math.round(S.cam.y + sy));
  ctx.drawImage(Z.ground, 0, 0, Z.w, Z.h);
  ctx.lineWidth = 2.5 * F;   // lines drawn in code (warnings, cracks) use the art pixel too
  const h = S.hero, lit = lanternOn();
  for (const o of Z.holes) { const d = Math.hypot(o.x - h.x, o.y - h.y), a = lit && d < tune.lanternLight ? 1 : d < 40 ? Math.min(1, (40 - d) / 22) : 0; if (a <= 0) continue; ctx.globalAlpha = a; ctx.fillStyle = '#050307'; ctx.beginPath(); ctx.ellipse(o.x, o.y, o.r + 2, o.r * 0.7 + 1, 0, 0, 6.29); ctx.fill(); ctx.fillStyle = '#4a3e50'; px(o.x - o.r, o.y - o.r * 0.7, o.r * 2 * ART, 2); ctx.globalAlpha = 1; }
  for (const il of Z.illusions) if (il.wall) { const near = lit && Math.hypot(il.x - h.x, il.y - h.y) < tune.lanternLight; ctx.globalAlpha = near ? 0.25 + Math.sin(S.t * 6) * 0.1 : 1; if (Z.wallTile) ctx.drawImage(Z.wallTile, il.x - 8, il.y - 16, 16, 16); ctx.globalAlpha = 1; }
  if (Z.floorFx) Z.floorFx(S.t);
  if (Z.boss) Z.boss.draw();
  for (const dr of Z.drops) drawDrop(dr);
  const list = buildList(); for (const it of list) it.f();
  if (Z.airFx) Z.airFx(S.t);
  drawFx(); fxDrawLive();
  ctx.restore();
  return list;
}

// ---- Light --------------------------------------------------------------------------------------------------------------
const LC = document.createElement('canvas'); LC.width = W; LC.height = H; const lg = LC.getContext('2d');
let VIG = null;
function drawLight(list) {
  const N = Z.outdoor ? nightK() : 0, D = Z.outdoor ? duskK() : 0, h = S.hero, cx = S.cam.x, cy = S.cam.y;
  const a = Z.outdoor ? Math.min(tune.nightDark, tune.nightDark * N + 0.1 * D) : Z.dark;
  // dusk: warm and contrasty, never muddy
  if (D > 0.02) { ctx.save(); ctx.globalCompositeOperation = 'overlay'; ctx.fillStyle = `rgba(255,120,50,${0.32 * D})`; ctx.fillRect(0, 0, W, H); ctx.globalCompositeOperation = 'soft-light'; ctx.fillStyle = `rgba(255,190,120,${0.25 * D})`; ctx.fillRect(0, 0, W, H); ctx.restore(); }
  const lights = [];
  const lampsOn = !Z.outdoor || N > 0.15 || D > 0.5;
  if (lampsOn) for (const [x, y] of Z.lamps) lights.push([x, y, tune.lampRadius, 1]);
  for (const [x, y] of Z.fires) lights.push([x, y, tune.lampRadius * 0.9, 1]);
  if (N > 0.2 || D > 0.6) for (const [x, y] of Z.wins) lights.push([x, y, tune.windowGlow, 1]);
  if (Z.boss && Z.boss.lights) for (const l of Z.boss.lights()) lights.push([l[0], l[1], l[2], l[3] === undefined ? 0.6 : l[3]]);
  lights.push([h.x, h.y - 12, lanternOn() ? tune.lanternLight : tune.heroLight, 0]);
  if (a > 0.02) {
    lg.globalCompositeOperation = 'source-over'; lg.clearRect(0, 0, W, H);
    lg.fillStyle = Z.outdoor ? `rgba(16,14,48,${a})` : `rgba(6,4,12,${a})`; lg.fillRect(0, 0, W, H);
    lg.globalCompositeOperation = 'destination-out';
    for (const [x, y, r] of lights) { const sx = x - cx, sy = y - cy; if (sx < -r || sy < -r || sx > W + r || sy > H + r) continue; const fl = 1 + Math.sin(S.t * 9 + x) * 0.03; const g = lg.createRadialGradient(sx, sy, 0, sx, sy, r * fl); g.addColorStop(0, 'rgba(0,0,0,1)'); g.addColorStop(0.55, 'rgba(0,0,0,.75)'); g.addColorStop(1, 'rgba(0,0,0,0)'); lg.fillStyle = g; lg.fillRect(sx - r * 1.1, sy - r * 1.1, r * 2.2, r * 2.2); }
    ctx.imageSmoothingEnabled = true; ctx.drawImage(LC, 0, 0); ctx.imageSmoothingEnabled = false;
  }
  // warm glows
  if (a > 0.15) { ctx.save(); ctx.globalCompositeOperation = 'lighter'; for (const [x, y, r, warm] of lights) { if (!warm) continue; const sx = x - cx, sy = y - cy; if (sx < -r || sy < -r || sx > W + r || sy > H + r) continue; const g = ctx.createRadialGradient(sx, sy, 0, sx, sy, r * 0.6); g.addColorStop(0, `rgba(255,150,60,${0.45 * a})`); g.addColorStop(1, 'rgba(255,170,80,0)'); ctx.fillStyle = g; ctx.fillRect(sx - r, sy - r, r * 2, r * 2); } if (lanternOn()) { const g = ctx.createRadialGradient(h.x - cx, h.y - 12 - cy, 0, h.x - cx, h.y - 12 - cy, tune.lanternLight * 0.7); g.addColorStop(0, 'rgba(150,200,255,.12)'); g.addColorStop(1, 'rgba(150,200,255,0)'); ctx.fillStyle = g; ctx.fillRect(h.x - cx - 80, h.y - cy - 92, 160, 160); } ctx.restore(); }
  // characters pop out of the dusk and the night so they never melt into the ground
  if (Z.outdoor && a + D * 0.3 > 0.1) { const pop = tune.actorPop * Math.min(1, a + D * 0.4); ctx.save(); ctx.translate(-Math.round(cx), -Math.round(cy)); for (const it of list) if (it.act) { ctx.globalAlpha = pop; it.f(); } ctx.globalAlpha = 1; ctx.restore(); }
  // after the dark: lamps, windows and crystals shine, and the air is alive
  ctx.save(); ctx.translate(-Math.round(cx), -Math.round(cy));
  if (lampsOn && Z.outdoor) for (const [x, y] of Z.lamps) { glow(x, y, 16, '255,150,50', 0.4); ctx.fillStyle = '#ffe6a0'; px(x - 1, y - 1, 6, 6); ctx.fillStyle = '#ffffff'; px(x - F, y - F, 2, 2); }
  if (N > 0.2 || D > 0.6) for (const [x, y] of Z.wins) { glow(x, y, 10, '255,180,80', 0.45 * Math.max(N, D)); ctx.fillStyle = `rgba(255,210,120,${0.7 * Math.max(N, D)})`; ctx.fillRect(Math.round(x) - 2, Math.round(y) - 3, 4, 5); }
  for (const nd of Z.nodes) if (nd.kind === 'cristal' && nd.back <= 0 && visible(nd.x, nd.y)) glow(nd.x + 2, nd.y - 14, 14, '120,220,255', 0.35 + 0.15 * Math.sin(S.t * 3 + nd.x));
  for (const dr of Z.drops) glow(dr.x, dr.y - 8, 10, dr.kind === 'esencia' ? '140,200,255' : '255,230,160', 0.4);
  ambientLife(S.t, N, D, S.cam); fxDrawLights();
  ctx.restore();
  // in the dark, eyes still shine: you can tell something is there before it reaches you
  if (!Z.outdoor && a > 0.4) for (const e of Z.enemies) { if (e.gone) continue; const d = Math.hypot(e.x - h.x, e.y - h.y); if (d > 150) continue; const ex = Math.round(e.x - cx), ey = Math.round(e.y - cy - (e.kind === 'bat' ? 8 : e.kind === 'skeleton' ? 23 : 10)); const bl = Math.floor(S.t * 1.3 + e.x) % 5 === 0; if (bl) continue; ctx.fillStyle = e.kind === 'bat' ? '#ffd23b' : '#ff4a3a'; px(ex - 2, ey, 2, 2); px(ex + 2, ey, 2, 2); }
  if (!VIG) { VIG = document.createElement('canvas'); VIG.width = W; VIG.height = H; const g = VIG.getContext('2d'), gr = g.createRadialGradient(W / 2, H / 2, H * 0.35, W / 2, H / 2, W * 0.62); gr.addColorStop(0, 'rgba(0,0,0,0)'); gr.addColorStop(1, `rgba(0,0,0,${tune.vignette})`); g.fillStyle = gr; g.fillRect(0, 0, W, H); }
  ctx.imageSmoothingEnabled = true; ctx.drawImage(VIG, 0, 0); ctx.imageSmoothingEnabled = false;
}

// ---- Screens ----------------------------------------------------------------------------------------------------------------
function sky(t) {
  const g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0, '#120c2a'); g.addColorStop(0.6, '#3a1e4a'); g.addColorStop(1, '#a8463a'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  const r = makeRng(5); for (let i = 0; i < 70; i++) { const x = r() * W, y = r() * H * 0.55; ctx.fillStyle = `rgba(255,255,240,${0.3 + 0.5 * Math.abs(Math.sin(t + i))})`; px(x, y, 2, 2); }
  for (let x = -20; x < W + 40; x += 30) img('tree', x, H + 8 + (x % 7), false, 1);
}
function drawTitle(t) {
  const im = IMG.cover;
  if (im && im.width) { const oy = 290 - Math.cos(t * 0.12) * 130; ctx.imageSmoothingEnabled = true; ctx.drawImage(im, 0, -oy); ctx.imageSmoothingEnabled = false; } else sky(t);
  const g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0, 'rgba(10,6,24,.75)'); g.addColorStop(0.3, 'rgba(10,6,24,0)'); g.addColorStop(0.7, 'rgba(10,6,24,0)'); g.addColorStop(1, 'rgba(10,6,24,.85)'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  text('Nada es lo que parece', W / 2, 26, 18, '#ffe7a0');
  text('un juego de Edu', W / 2, 44, 7, '#e8d4b8');
  const opts = hasSave() ? ['Continuar', 'Nueva partida'] : ['Nueva partida'];
  opts.forEach((o, i) => text((NEW.opt === i ? '▶ ' : '  ') + o, W / 2, 200 + i * 13, 8, NEW.opt === i ? '#ffffff' : '#bfae98'));
  text('Flechas y Enter', W / 2, H - 7, 6, '#bfae98');
  return opts;
}
function updateTitle() {
  const opts = hasSave() ? ['Continuar', 'Nueva partida'] : ['Nueva partida'];
  if (anyPressed('ArrowUp', 'KeyW', 'ArrowDown', 'KeyS')) NEW.opt = (NEW.opt + 1) % opts.length;
  NEW.opt = Math.min(NEW.opt, opts.length - 1);
  if (anyPressed('Enter', 'Space', 'KeyE')) { tone(660, 0.08, 'triangle', 0.2); if (opts[NEW.opt] === 'Continuar') { P = loadGame(); if (P) startGame(false); } else { scene = 'name'; NEW.name = ''; typed.length = 0; } }
}
function updateName() {
  for (const ch of typed) if (NEW.name.length < 12 && /[\p{L}\p{N} .'-]/u.test(ch) && (ch !== ' ' || NEW.name.length)) NEW.name += ch;
  typed.length = 0;
  if (pressed('Backspace')) NEW.name = NEW.name.slice(0, -1);
  if (pressed('Enter') && NEW.name.trim()) { NEW.name = NEW.name.trim(); scene = 'motive'; tone(660, 0.08, 'triangle', 0.2); }
  if (pressed('Escape')) scene = 'title';
}
function drawName(t) {
  sky(t); panel(W / 2 - 120, 70, 240, 80);
  text('¿Cómo se llama quien sale hoy de aventura?', W / 2, 86, 7, '#ffd36a');
  text(NEW.name + (Math.floor(t * 2) % 2 ? '_' : ' '), W / 2, 112, 12, '#ffffff');
  text('Escribe y pulsa Enter', W / 2, 138, 6, '#cbbba6');
  img('hero_0_0', W / 2, 220, false, 1, 2);
}
function updateMotive() {
  if (anyPressed('ArrowLeft', 'KeyA')) NEW.motive = (NEW.motive + 3) % 4; if (anyPressed('ArrowRight', 'KeyD')) NEW.motive = (NEW.motive + 1) % 4;
  if (anyPressed('Enter', 'Space', 'KeyE')) { startGame(true); tone(880, 0.1, 'triangle', 0.2); }
  if (pressed('Escape')) scene = 'name';
}
function drawMotive(t) {
  sky(t); text(`¿Por qué sale ${NEW.name} de aventura?`, W / 2, 16, 8, '#ffd36a');
  MOTIVES.forEach((m, i) => {
    const x = 18 + i * 100, y = 30, sel = NEW.motive === i, im = IMG[m.img];
    panel(x, y, 90, 170, sel ? '#3a2a4a' : '#1c1226');
    if (im) { ctx.globalAlpha = sel ? 1 : 0.55; ctx.drawImage(im, x + 3, y + 3, 84, 150); ctx.globalAlpha = 1; }
    wrap(m.short, 84, 6).forEach((l, j) => text(l, x + 45, y + 158 + j * 7, 6, sel ? '#ffffff' : '#cbbba6'));
  });
  text('← → elegir · Enter: empezar', W / 2, H - 10, 7, '#bfae98');
}
function drawEnding() {
  const t = S.endingT; ctx.fillStyle = '#0c0812'; ctx.fillRect(0, 0, W, H);
  const lines = [
    'La Reina descansa. El claro guarda silencio. El espejo está roto.',
    `${P.name} salió de Robleda porque ${MOTIVES[P.motive].they}...`,
    'y volvió sabiendo que nada era lo que parecía.',
    P.deaths ? `Caíste ${P.deaths === 1 ? 'una vez' : P.deaths + ' veces'}. Cada vez el mundo cambió, y cada vez lo volviste a entender.` : 'No caíste ni una sola vez. Robleda hablará de ti mucho tiempo.',
    P.flags.capaMet ? 'Y en la plaza, alguien con capa sonríe con tu misma cara.' : 'En la plaza, alguien con capa te mira pasar. ¿Quién será?',
    'Gracias por jugar.',
  ];
  lines.forEach((l, i) => { const a = clamp((t - i * 1.6) / 1.2, 0, 1); if (a <= 0) return; ctx.globalAlpha = a; wrap(l, W - 60, 7).forEach((w, j) => text(w, W / 2, 40 + i * 28 + j * 9, 7, i === lines.length - 1 ? '#ffe7a0' : '#f4ead8')); ctx.globalAlpha = 1; });
  if (t > lines.length * 1.6) text('E: seguir explorando', W / 2, H - 10, 6, '#cbbba6');
}

// ---- The loop -----------------------------------------------------------------------------------------------------------------
let titleT = 0;
function tick() {
  titleT += STEP;
  if (scene === 'title') updateTitle();
  else if (scene === 'name') updateName();
  else if (scene === 'motive') updateMotive();
  else if (scene === 'play') { if (S.freeze > 0) { S.freeze -= STEP; fxUpdate(STEP * 0.2); return; } update(STEP); }   // hit-stop keeps the keys you press
  else if (scene === 'ending') { S.endingT += STEP; if (S.endingT > 10 && anyPressed('KeyE', 'Enter', 'Space')) { scene = 'play'; S.endT = 0; } }
  for (const k in justPressed) delete justPressed[k];
  if (!(S && S.input) && scene !== 'name') typed.length = 0;
}
function draw() {
  baseT(); ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
  if (scene === 'boot') { ctx.fillStyle = '#0c0812'; ctx.fillRect(0, 0, W, H); text('Cargando...', W / 2, H / 2, 8, '#ffe7a0'); return; }
  if (scene === 'title') return void drawTitle(titleT);
  if (scene === 'name') return drawName(titleT);
  if (scene === 'motive') return drawMotive(titleT);
  if (scene === 'ending') return drawEnding();
  ctx.fillStyle = '#000'; ctx.fillRect(0, 0, W, H);
  const list = drawWorld(); drawLight(list);
  drawHud();
  if (S.fallen && S.fallen.t > 0.6) { ctx.fillStyle = `rgba(20,0,10,${Math.min(0.7, (S.fallen.t - 0.6))})`; ctx.fillRect(0, 0, W, H); text('Has caído', W / 2, H / 2 - 10, 14, '#ff9a8a'); if (S.fallen.t > 1.6) text('E: despertar', W / 2, H / 2 + 12, 7, '#f4ead8'); }
  if (S.panel === 'map') drawMap(); else if (S.panel === 'notes') drawNotebook(); else if (S.panel === 'growth') drawGrowth(); else if (S.panel === 'help') drawHelp(); else if (S.panel === 'credits') drawCredits();
  if (S.menu) drawMenu();
  if (S.talk) drawTalk();
  if (S.input) drawInput();
}
const MANUAL = params.has('manual');
let acc = 0, last = 0;
function frame(ts) {
  const dt = Math.min(0.1, (ts - (last || ts)) / 1000); last = ts;
  if (!MANUAL && scene !== 'boot') { acc += dt; while (acc >= STEP) { tick(); acc -= STEP; } }
  draw(); requestAnimationFrame(frame);
}
function makeOpenChest() {
  const im = IMG.chest; if (!im || !im.width) return;
  const c = document.createElement('canvas'); c.width = im.width; c.height = im.height + 3; const g = c.getContext('2d');
  const A = ART; c.height = im.height + 3 * A;
  g.drawImage(im, 0, 3 * A); g.fillStyle = '#1a0c08'; g.fillRect(2 * A, 5 * A, im.width - 4 * A, 5 * A); g.fillStyle = '#ffd36a'; g.fillRect(5 * A, 6 * A, 2 * A, A);
  g.drawImage(im, 0, 0, im.width, 5 * A, 0, 0, im.width, 4 * A);
  IMG.chest_open = c;
}
function boot() {
  if (loading > 0) return setTimeout(boot, 30);
  makeOpenChest(); outlineSprites(); scene = 'title';
  if (params.has('autostart')) { NEW.name = params.get('name') || 'Edu'; NEW.motive = Number(params.get('motive') || 0); startGame(true); S.panel = null; }
}
boot(); requestAnimationFrame(frame);

// ---- Hooks for automated play-testing ---------------------------------------------------------------------------------------------------
window.game = {
  get scene() { return scene; }, get P() { return P; }, get S() { return S; }, get Z() { return Z; }, get WORLD() { return WORLD; }, events,
  press(code) { justPressed[code] = true; keys[code] = true; setTimeout(() => (keys[code] = false), 0); },
  tap(code) { justPressed[code] = true; },
  hold(code, on) { keys[code] = !!on; if (on) justPressed[code] = true; },
  type(s) { for (const ch of s) typed.push(ch); },
  step(n) { for (let i = 0; i < (n || 1); i++) tick(); draw(); },
  go(zone, x, y) { go(zone, x, y); },
  state() { return { scene, zone: Z && Z.id, hero: S && { x: Math.round(S.hero.x), y: Math.round(S.hero.y) }, hp: P && P.hp, n: P && P.n, bosses: P && P.bosses, talk: !!(S && S.talk), panel: S && S.panel, menu: !!(S && S.menu) }; },
};
