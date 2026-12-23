// PROTOTYPE - NOT FOR PRODUCTION
// Room rules, camera, light and the order in which everything is painted.
const G = { scene: 'title', time: 0, paused: false, god: false, hero: null, bones: null, bats: [], solids: [], gate: [0, 1], gateTo: [0, 1], check: 0, relic: false, chest: 0, drops: [], fade: null, cam: { x: 0, y: 172, tx: 0 }, stats: null, note: null, wonT: -1, sound: true, maxX: 0,
  /** Shuts or opens the arena. The right gate only opens when the guard falls. */
  closeGates(on) { G.gateTo[0] = on ? 1 : 0; SFX.gate(); G.fight = on; },
  won() { G.fight = false; G.wonT = 0; },
  drop(x, y) { G.drops.push({ x, y, t: 0 }); },
  say(title, text, t = 5) { G.note = { title, text, t: 0, life: t }; },
};
function newGame() { G.hero = new Hero(); G.bones = new Bones(); G.bats = LEVEL.bats.map(b => new Bat(...b)); Object.assign(G, { time: 0, gate: [0, 1], gateTo: [0, 1], check: 0, relic: false, chest: 0, drops: [], fade: null, note: null, wonT: -1, fight: false, maxX: 0, stats: { hurt: 0, hits: 0, blocked: 0, clash: 0, falls: 0, t: 0 } }); FX.p = []; G.cam.x = 0; G.cam.y = 172; syncSolids(); }
function syncSolids() { G.solids = LEVEL.solids.slice(); LEVEL.gates.forEach((x, i) => { if (G.gate[i] > 0.15) G.solids.push([x - 14, 340, 28, 120 * G.gate[i]]); }); }
function respawn() { const h = G.hero; h.spawn(...(G.check ? LEVEL.lantern : LEVEL.start)); if (!G.bones.dead) { G.bones.reset(); G.gate[0] = G.gateTo[0] = 0; G.fight = false; } G.drops = []; for (const b of G.bats) b.reset(); syncSolids(); camera(1, true); }
function camera(dt, snap) {
  const h = G.hero, C = G.cam; C.tx = lerp(C.tx, h.face * 46 + h.vx * 0.12, 1 - Math.exp(-2.6 * dt)); let x = h.x - V.w / 2 + C.tx, y = h.y - 288 + (down('down') && h.ground && Math.abs(h.vx) < 5 ? 24 : 0);
  if (G.fight) { const a = LEVEL.arena[0] - 36, b = LEVEL.arena[1] + 36; const m = (h.x * 0.6 + G.bones.x * 0.4) - V.w / 2; if (h.y > 330) y = LEVEL.camLow; x = b - a > V.w ? clamp(m, a, b - V.w) : (a + b - V.w) / 2; }
  x = clamp(x, 0, LEVEL.w - V.w); y = clamp(y, 0, LEVEL.camLow); C.x = snap ? x : lerp(C.x, x, 1 - Math.exp(-7 * dt)); C.y = snap ? y : lerp(C.y, y, 1 - Math.exp(-(h.vy > 300 ? 9 : 5) * dt));
}
function ambient(dt) {
  const C = G.cam; if (rnd() < dt * 16) part({ x: C.x + rnd() * V.w, y: C.y + rnd() * V.h, vx: rr(-8, 8), vy: rr(-9, 3), life: rr(3, 6), a: rr(0.3, 0.9), s: rnd() * 6, col: rnd() < 0.7 ? '#bfe3ea' : '#ffe2a0', k: 'mote' });
  for (const [x, y] of [...TORCH.map(t => [t[0] + 14, t[1] - 14]), [130, 440]]) if (Math.abs(x - C.x - V.w / 2) < V.w && rnd() < dt * 9) part({ x: x + rr(-4, 4), y, vx: rr(-9, 9), vy: rr(-60, -24), drag: 0.6, life: rr(0.5, 1.4), col: ['#ffd36a', '#ff9a3c', '#ff6a2c'][rnd() * 3 | 0], k: 'px', s: 1 });
}
function update(dt) {
  G.time += dt; const h = G.hero; if (G.scene === 'play') { G.stats.t += dt; }
  h.update(dt); G.bones.update(dt); G.bones.ease(dt); for (const b of G.bats) b.update(dt);
  const bl = h.blade; if (bl) { if (over(bl, G.bones.box)) G.bones.takeHit(h); for (const b of G.bats) if (over(bl, b.box)) b.takeHit(h);
    if (!h.struck.has('wall') && h.swingKind === 'side') for (const [a, b, c, d] of G.solids) { const X = h.x + h.face * 40; if (X > a && X < a + c && h.y - 30 > b && h.y - 30 < b + d) { h.struck.add('wall'); sparks(h.face > 0 ? a : a + c, h.y - 30, h.face > 0 ? Math.PI : 0, 9); SFX.clang(); h.bounce('hit'); break; } }
    if (h.swingKind === 'down' && !h.struck.has('spk') && h.x > LEVEL.spikes[0] && h.x < LEVEL.spikes[1] && h.y + 30 > LEVEL.spikes[2]) { h.struck.add('spk'); SFX.clang(); sparks(h.x, h.y + 24, -Math.PI / 2, 10); h.bounce('hit'); } }
  let moved = false; for (let i = 0; i < 2; i++) if (G.gate[i] !== G.gateTo[i]) { G.gate[i] = approach(G.gate[i], G.gateTo[i], dt * (G.gateTo[i] ? 3.4 : 0.9)); moved = true; if (G.gate[i] === 1) { FX.shake = Math.max(FX.shake, 5); dust(LEVEL.gates[i], 460, 14); } } if (moved) syncSolids();
  if (G.wonT >= 0) { G.wonT += dt; if (G.wonT > 1.8 && G.gateTo[1]) { G.gateTo = [0, 0]; SFX.gate(); } }
  if (!G.check && Math.abs(h.x - LEVEL.lantern[0]) < 34 && h.ground && h.y > 380) { G.check = 1; h.hp = HC.hp; SFX.heal(); ring(LEVEL.lantern[0], 436, 60, '#ffd98a', 0.5); G.say('Farol encendido', 'Si caes, despiertas aquí.', 3.5); }
  for (const d of G.drops) { d.t += dt; if (d.t > 0.5) { const k = 1 - Math.exp(-(2 + d.t * 2) * dt); d.x = lerp(d.x, h.x, k); d.y = lerp(d.y, h.y - 26, k); if (Math.hypot(d.x - h.x, d.y - h.y + 26) < 12) { d.got = true; h.hp = Math.min(HC.hp, h.hp + 2); SFX.heal(); ring(h.x, h.y - 26, 44, '#8ff0ff', 0.4); } } } G.drops = G.drops.filter(d => !d.got);
  if (!G.relic && G.bones.dead && Math.hypot(h.x - LEVEL.relic[0], h.y - 24 - LEVEL.relic[1]) < 40) { G.relic = h.canDouble = true; SFX.relic(); impact(0.25, 3); FX.flash = 0.5; FX.flashCol = '#aef2ff'; ring(LEVEL.relic[0], LEVEL.relic[1], 130, '#aef2ff', 0.8); for (let i = 0; i < 50; i++) { const a = rnd() * 6.28, v = rr(30, 200); part({ x: LEVEL.relic[0], y: LEVEL.relic[1], vx: Math.cos(a) * v, vy: Math.sin(a) * v, drag: 2, life: rr(0.5, 1.4), col: '#aef2ff', s: 2 }); } G.say('Aliento del viento', 'Ahora puedes saltar otra vez en el aire. Quizá llegues a donde antes no llegabas.', 7); }
  if (G.relic && !G.chest && Math.abs(h.x - LEVEL.chest[0]) < 34 && h.ground && h.y < LEVEL.chest[1] + 4) { G.chest = 0.001; SFX.end(); chips(LEVEL.chest[0], 226, 34, ['#ffd86a', '#fff0b0', '#e0a030'], -Math.PI / 2, 1.3); ring(LEVEL.chest[0], 220, 110, '#ffe6a0', 0.8); }
  if (G.chest) { G.chest += dt; if (G.chest > 1.5 && G.scene === 'play') G.scene = 'end'; }
  if (h.dead > 1.5 && !G.fade) G.fade = { t: 0, mid: respawn };
  G.maxX = Math.max(G.maxX, h.x); if (G.note) { G.note.t += dt; if (G.note.t > G.note.life) G.note = null; }
  if (fightGain && AC) fightGain.gain.setTargetAtTime(G.fight ? 0.6 : 0, AC.currentTime, 0.4);
  ambient(dt);
}
/** One fixed step of the whole game: pauses on impact, slow motion and the fade are decided here. */
function tick() {
  const dt = CFG.step; readInput(); if (hit('mute')) { muted = !muted; if (master) master.gain.value = muted ? 0 : 0.5; }
  if (G.scene === 'title') { G.time += dt; ambient(dt); updateFx(dt); if (hit('jump') || hit('hit')) { G.scene = 'play'; IN.was = { ...IN.now }; } return; }
  if (hit('pause')) G.paused = !G.paused; if (G.paused) { if (hit('jump')) G.paused = false; return; }
  FX.flash = Math.max(0, FX.flash - dt); FX.shake *= Math.exp(-9 * dt); if (FX.shake < 0.2) FX.shake = 0;
  if (G.fade) { const was = G.fade.t; G.fade.t += dt; if (was < 0.3 && G.fade.t >= 0.3) G.fade.mid(); if (G.fade.t > 0.65) G.fade = null; }
  if (FX.stop > 0) { FX.stop -= dt; if (hit('jump')) G.hero.buf = HC.buffer; if (hit('hit')) G.hero.swingBuf = HC.swingBuffer; if (hit('dash')) G.keepDash = true; updateFx(dt * 0.15); return; }
  if (G.keepDash) { G.keepDash = false; IN.was.dash = false; IN.now.dash = true; }
  FX.slow = Math.max(0, FX.slow - dt); const k = FX.slow > 0 ? 0.28 : 1; update(dt * k); updateFx(dt * k); camera(dt);
  if (G.scene === 'end' && hit('pause')) G.paused = false;
}

// ---------- painting ----------
const snap = v => Math.round(v * V.s) / V.s;
function text(t, x, y, size, col = '#f4ecd6', align = 'center', font = 'Verdana, sans-serif', weight = '') { g.font = `${weight} ${size}px ${font}`; g.textAlign = align; g.lineJoin = 'round'; g.lineWidth = Math.max(2, size * 0.26); g.strokeStyle = 'rgba(6,9,18,.92)'; g.strokeText(t, x, y); g.fillStyle = col; g.fillText(t, x, y); }
function heart(x, y, full) { const m = ['01100110', '12211221', '12222221', '12222221', '01222210', '00122100', '00011000']; for (let j = 0; j < 7; j++) for (let i = 0; i < 8; i++) { const v = m[j][i]; if (v === '0') continue; g.fillStyle = v === '1' ? '#1b0c12' : full ? (j < 3 && i < 4 ? '#ff7a6a' : '#d8323a') : '#3a2a34'; g.fillRect(x + i * 2, y + j * 2, 2, 2); } }
let LM = null;
function lights(cx, cy) {
  const w = Math.ceil(V.w / 4), h = V.h / 4; if (!LM || LM.width !== w) LM = mk(w, h); const l = LM.x; l.globalCompositeOperation = 'source-over'; l.fillStyle = G.fight ? '#7d7a98' : '#8089a6'; l.fillRect(0, 0, w, h); l.globalCompositeOperation = 'lighter';
  const put = (img, x, y, r, a) => { l.globalAlpha = a; l.drawImage(img, (x - cx - r) / 4, (y - cy - r) / 4, r / 2, r / 2); }, fl = i => 1 + Math.sin(G.time * 9 + i * 2) * 0.05 + Math.sin(G.time * 23 + i) * 0.03;
  TORCH.forEach(([x, y], i) => put(SC.warm, x + 14, y - 8, 170 * fl(i), 0.75)); put(SC.warm, 130, 440, 190 * fl(9), 0.85); if (G.check) put(SC.warm, LEVEL.lantern[0], 430, 170 * fl(4), 0.8);
  put(SC.white, G.hero.x, G.hero.y - 26, 130, 0.4); if (!G.relic) put(SC.cold, ...LEVEL.relic, 150, 0.7); for (const [x, y] of [[2282, 436], [770, 500], [566, 500], [1140, 436]]) put(SC.cold, x, y, 90, 0.6); if (G.bones.active) put(SC.white, G.bones.x, G.bones.y - 60, 140, 0.32); put(SC.white, 1640, 330, 330, 0.3);
  for (const s of FX.slashes) put(SC.white, (s.follow ? s.follow.x : 0) + s.x, (s.follow ? s.follow.y : 0) + s.y, 110, 0.4 * (1 - s.t / s.life)); l.globalAlpha = 1;
  g.globalCompositeOperation = 'multiply'; g.imageSmoothingEnabled = true; g.drawImage(LM, cx, cy, w * 4, h * 4); g.imageSmoothingEnabled = false; g.globalCompositeOperation = 'source-over';
}
function gateDraw(x, k) { if (k <= 0.02) return; const y = 340 - 120 * (1 - k); g.save(); g.beginPath(); g.rect(x - 24, 340, 48, 121); g.clip(); for (let i = -2; i <= 2; i++) { const X = x + i * 9 - 2; px(g, X, y, 5, 114, '#23201f'); px(g, X + 1, y, 2, 114, '#7a6256'); px(g, X + 3, y, 1, 114, '#4a3a34'); px(g, X + 1, y + 114, 3, 3, '#7a6256'); px(g, X + 2, y + 117, 1, 3, '#b59a86'); } for (const q of [14, 56, 98]) { px(g, x - 22, y + q, 44, 6, '#23201f'); px(g, x - 22, y + q + 1, 44, 2, '#8a7062'); px(g, x - 22, y + q + 3, 44, 2, '#54433c'); } g.restore(); }
function draw() {
  const S = V.s, C = G.cam; let sx = 0, sy = 0; if (FX.shake) { sx = (Math.random() - 0.5) * FX.shake * 1.6; sy = (Math.random() - 0.5) * FX.shake * 1.6; } const cx = snap(clamp(C.x + sx, 0, LEVEL.w - V.w)), cy = snap(clamp(C.y + sy, 0, LEVEL.h - V.h));
  g.setTransform(S, 0, 0, S, 0, 0); g.globalAlpha = 1; g.fillStyle = '#121a30'; g.fillRect(0, 0, V.w, V.h);
  g.drawImage(SC.sky, -snap(cx * 0.3), -snap((cy - 172) * 0.05)); g.drawImage(SC.woods, -snap(cx * 0.42) - 40, -snap((cy - 172) * 0.2) - 50);
  const fogAt = (y, f, v, a) => { const o = ((cx * f + G.time * v) % 1024 + 1024) % 1024; g.globalAlpha = a; for (let X = -o; X < V.w; X += 1024) g.drawImage(SC.fog, snap(X), snap(y)); g.globalAlpha = 1; };
  fogAt(200 - (cy - 172) * 0.3, 0.45, 9, 0.8);
  g.drawImage(SC.gallery, -snap(cx * 0.62), -snap((cy - 172) * 0.62) - 87);
  g.globalCompositeOperation = 'lighter'; for (const [X, a] of [[90, 0.6], [600, 0.55], [1120, 1], [1560, 0.7]]) { g.globalAlpha = a * (0.55 + 0.2 * Math.sin(G.time * 0.6 + X)); g.drawImage(SC.ray, snap(X - cx * 0.66), -snap((cy - 172) * 0.62) - 2); } g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
  g.drawImage(SC.mid, -snap(cx * 0.82) - 60, -snap((cy - 172) * 0.82) - 187); fogAt(233 - (cy - 172) * 0.85, 0.85, -14, 0.7);
  g.save(); g.translate(-cx, -cy);
  g.drawImage(SC.decor, 0, 0); gateDraw(LEVEL.gates[0], G.gate[0]); gateDraw(LEVEL.gates[1], G.gate[1]);
  spr(g, 'campfire', 130, 464); spr(g, 'lantern', LEVEL.lantern[0], 462, 0, 0.8, 0.8, G.check ? ATLAS : tinted('#10182a', 0.62)); spr(g, 'chest', LEVEL.chest[0], LEVEL.chest[1] + 3);
  drawParticles(g, true); G.bones.draw(g); for (const b of G.bats) b.draw(g);
  for (const o of FX.ghosts) { g.globalAlpha = 0.5 * (1 - o.t / o.life); G.hero.drawBody(g, o.d, tinted('#e0524a', 0.8)); g.globalAlpha = 1; }
  g.drawImage(SC.terrain, 0, 0); if (!G.hero.dead || G.hero.dead < 1.7) G.hero.draw(g);
  if (!G.relic) { const y = LEVEL.relic[1] + Math.sin(G.time * 2) * 5 + 24; g.globalAlpha = G.bones.dead ? 1 : 0.75; spr(g, 'wisp', LEVEL.relic[0], y); g.globalAlpha = 1; } for (const d of G.drops) spr(g, 'wisp', d.x, d.y + 12 + Math.sin(G.time * 5) * 3, 0, 0.55, 0.55);
  lights(cx, cy);
  TORCH.forEach(([x, y], i) => { for (let k = 0; k < 5; k++) { const t = (G.time * 2.2 + k / 5 + i * 0.3) % 1, w = 7 * (1 - t) * (0.7 + 0.3 * Math.sin(k * 7)); px(g, x + 14 + Math.sin(G.time * 8 + k * 2) * 2 * t - w / 2 + 0.5, y - 6 - t * 16, w | 0 || 1, 3, t < 0.3 ? '#fff0a8' : t < 0.65 ? '#ffb83c' : '#ff7a2a'); } glow(g, SC.warm, x + 14, y - 10, 62 + Math.sin(G.time * 11 + i) * 3, 0.34); });
  glow(g, SC.warm, 130, 440, 74 + Math.sin(G.time * 10) * 4, 0.36); if (G.check) glow(g, SC.warm, LEVEL.lantern[0], 438, 56, 0.4); if (!G.relic) glow(g, SC.cold, LEVEL.relic[0], LEVEL.relic[1], 70 + Math.sin(G.time * 3) * 6, 0.5); for (const d of G.drops) glow(g, SC.cold, d.x, d.y, 40, 0.6); for (const [x, y] of [[2282, 436], [770, 500], [566, 500], [1140, 436]]) glow(g, SC.cold, x, y, 44, 0.3);
  drawSlashes(g); drawParticles(g, false); if (G.bones.active && G.bones.eyeAt) glow(g, G.bones.eye > 0.5 ? SC.red : SC.cold, ...G.bones.eyeAt, G.bones.eye > 0.5 ? 30 : 18, 0.6); if (G.bones.glintAt) glow(g, G.bones.glintAt[2] ? SC.red : SC.white, G.bones.glintAt[0], G.bones.glintAt[1], 40 * G.bones.glintAt[3] + 1, 0.8);
  g.restore(); fogAt(290 - (cy - 172), 1.05, 20, 0.75); g.drawImage(SC.front, -snap(cx * 1.3), -snap((cy - 172) * 1.3) - 227);
  if (FX.flash > 0) { const q = g.createRadialGradient(V.w / 2, V.h / 2, V.h * 0.35, V.w / 2, V.h / 2, V.w * 0.62); q.addColorStop(0, FX.flashCol + '00'); q.addColorStop(1, FX.flashCol); g.globalAlpha = Math.min(0.6, FX.flash * 3); g.fillStyle = q; g.fillRect(0, 0, V.w, V.h); g.globalAlpha = 1; }
  hud();
}
const TIPS = [[0, 320, 'Flechas o A y D: moverte    ·    Espacio: saltar (mantén pulsado para subir más)'], [320, 560, 'Shift o K: esquivar, también en el aire'], [800, 1040, 'J, X o clic: golpear    ·    con arriba o abajo eliges hacia dónde']];
const FT = 'Georgia, "Times New Roman", serif';
function hud() {
  const W = V.w, H = V.h, m = W / 2;
  if (G.scene === 'title') { const q = g.createLinearGradient(0, 0, 0, H); q.addColorStop(0, 'rgba(7,10,22,.82)'); q.addColorStop(0.6, 'rgba(7,10,22,.45)'); q.addColorStop(1, 'rgba(7,10,22,.85)'); g.fillStyle = q; g.fillRect(0, 0, W, H); text('Nada es lo que parece', m, 128, 38, '#f7ecce', 'center', FT, 'bold'); text('Sala de prueba vista de lado', m, 156, 15, '#9fdcea');
    if (Math.sin(G.time * 4) > -0.5) text('Pulsa Espacio para empezar', m, 214, 15); text('Moverte: flechas o A y D   ·   Saltar: Espacio   ·   Golpear: J, X o clic', m, 268, 11, '#d5d2c4'); text('Esquivar: Shift o K   ·   Pausa: Esc   ·   Sonido: M   ·   También con mando', m, 286, 11, '#d5d2c4'); return; }
  if (G.scene === 'end') { g.fillStyle = `rgba(7,10,22,${Math.min(0.8, (G.chest - 1.5) * 1.2)})`; g.fillRect(0, 0, W, H); const s = G.stats, t = s.t | 0; text('Encontraste el secreto', m, 116, 32, '#f7ecce', 'center', FT, 'bold'); text('Volviste con algo nuevo y se abrió un sitio que ya habías visto.', m, 146, 13, '#9fdcea'); text(`Tiempo ${t / 60 | 0}:${String(t % 60).padStart(2, '0')}    ·    Golpes recibidos ${s.hurt}    ·    Caídas ${s.falls}    ·    Choques de espada ${s.clash}`, m, 190, 12); text('Fin de la prueba. Pulsa R para jugarla otra vez.', m, 232, 14); return; }
  for (let i = 0; i < HC.hp; i++) heart(14 + i * 21, 14, i < G.hero.hp);
  if (G.maxX < 1050) for (const [a, b, t] of TIPS) if (G.hero.x >= a && G.hero.x < b && G.maxX < b + 60) { g.fillStyle = 'rgba(7,10,22,.72)'; g.font = '12px Verdana, sans-serif'; const w = g.measureText(t).width + 28; g.fillRect(m - w / 2, H - 38, w, 24); text(t, m, H - 22, 12); }
  if (G.note) { const n = G.note, a = Math.min(1, n.t * 4, (n.life - n.t) * 2); g.globalAlpha = Math.max(0, a); g.fillStyle = 'rgba(7,10,22,.7)'; g.fillRect(0, 58, W, 56); text(n.title, m, 82, 19, '#aef2ff', 'center', FT, 'bold'); text(n.text, m, 102, 12); g.globalAlpha = 1; }
  if (G.fade) { const k = G.fade.t, a = k < 0.3 ? k / 0.3 : 1 - (k - 0.3) / 0.35; g.fillStyle = `rgba(4,6,12,${clamp(a, 0, 1)})`; g.fillRect(0, 0, W, H); }
  if (G.paused) { g.fillStyle = 'rgba(7,10,22,.82)'; g.fillRect(0, 0, W, H); text('Pausa', m, 110, 30, '#f7ecce', 'center', FT, 'bold'); ['Moverte: flechas o A y D', 'Saltar: Espacio (mantén para subir más)', 'Golpear: J, X o clic (con arriba o abajo cambias la dirección)', 'Esquivar: Shift o K', 'Bajar de una plataforma: abajo y Espacio', 'Sonido: M     ·     Empezar de nuevo: R'].forEach((t, i) => text(t, m, 146 + i * 20, 12)); text('Espacio o Esc para seguir', m, 292, 13, '#9fdcea'); }
}
let last = 0, acc = 0;
function frame(t) { requestAnimationFrame(frame); if (window.HOLD) return; acc += Math.min(0.1, (t - last) / 1000 || 0); last = t; while (acc >= CFG.step) { tick(); acc -= CFG.step; } draw(); }
addEventListener('keydown', e => { if (e.code === 'KeyR' && (G.paused || G.scene === 'end')) { newGame(); G.scene = 'play'; G.paused = false; } });
const load = src => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = no; i.src = src; });
(async () => {
  [ATLAS, COVER] = await Promise.all([load(ART.atlas), load(ART.cover)]); META = ART.meta.s; JOINT = ART.meta.joints;
  fit(); buildTerrain(); buildDecor(); buildBack(); buildSlashes(); newGame(); window.READY = true; requestAnimationFrame(frame);
})();
