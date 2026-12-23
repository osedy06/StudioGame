// PROTOTYPE - NOT FOR PRODUCTION
// Talking, the notebook, the hidden growth sheet, the forge, the map with feathers, HUD and the
// neighbours' words. Nothing here ever shows a number for strength or level.
'use strict';

const MOTIVES = [
  { img: 'm_lost', short: 'Busco a alguien que perdí', said: 'buscas a alguien que perdiste', mine: 'buscaba a alguien que perdí', they: 'buscaba a alguien que perdió' },
  { img: 'm_flee', short: 'Huyo de algo que dejé atrás', said: 'huyes de algo que dejaste atrás', mine: 'huía de algo que dejé atrás', they: 'huía de algo que dejó atrás' },
  { img: 'm_gold', short: 'Quiero hacer fortuna', said: 'quieres hacer fortuna', mine: 'quería hacer fortuna', they: 'quería hacer fortuna' },
  { img: 'm_dream', short: 'Un sueño me llama', said: 'un sueño te llama', mine: 'un sueño me llamaba', they: 'un sueño le llamaba' },
];
const WHO = { reina: 'La Reina', bestia: 'El Que Escucha', caballero: 'Caballero del Espejo', critter: 'Monstruo del prado' };

// ---- Small messages -----------------------------------------------------------------------------
function notice(s) { if (!S) return; S.notices.push({ s, t: 3.2 }); if (S.notices.length > 3) S.notices.shift(); events.push({ type: 'notice', s }); }

/** Opens a dialogue. Each line is written into the notebook under `who`. Returns the talk so callers can add onEnd. */
function say(name, image, lines, who, focus) {
  const pages = [];
  for (const l of lines) { const w = wrap(l, W - 90, 7); for (let i = 0; i < w.length; i += 5) pages.push({ lines: w.slice(i, i + 5), raw: l }); }
  S.talk = { name, img: image, pages, i: 0, who, focus: focus === undefined ? 0.22 : focus, t: 0, onEnd: null };
  if (who) for (const l of lines) note(WHO[who] || who, l);
  events.push({ type: 'say', name, lines });
  return S.talk;
}
function updateTalk(dt) {
  const k = S.talk; k.t += dt;
  if (k.t > 0.15 && anyPressed('KeyE', 'Space', 'Enter')) { k.i++; k.t = 0; tone(660, 0.03, 'square', 0.06); if (k.i >= k.pages.length) { S.talk = null; if (k.onEnd) k.onEnd(); } }
}
function portrait(image, x, y, w, h, focus) {
  const im = IMG[image]; panel(x, y, w, h, '#2a1e36'); if (!im) return;
  const iw = im.width / ART, ih = im.height / ART, s = Math.max(1, Math.min(3, Math.floor((w - 4) / iw) || 1, Math.floor(h * 2.2 / ih) || 1));
  ctx.save(); ctx.beginPath(); ctx.rect(x, y, w, h); ctx.clip();
  const fy = ih * s * focus; ctx.drawImage(im, snap(x + w / 2 - iw * s / 2), snap(y + h * 0.42 - fy), iw * s, ih * s); ctx.restore();
}
function drawTalk() {
  const k = S.talk, p = k.pages[Math.min(k.i, k.pages.length - 1)], x = 8, y = H - 64, w = W - 16, h = 58;
  panel(x, y, w, h);
  const tx = k.img ? x + 62 : x + 8;
  if (k.img) portrait(k.img, x + 5, y + 5, 50, 48, k.focus);
  text(k.name, tx, y + 8, 7, '#ffd36a', 'left');
  p.lines.forEach((l, i) => text(l, tx, y + 19 + i * 9, 7, '#f4ead8', 'left'));
  if (Math.floor(S.t * 3) % 2) text('▼', x + w - 8, y + h - 7, 7, '#ffd36a');
}

// ---- Generic menu -------------------------------------------------------------------------------
function menu(title, items, onCancel) { S.menu = { title, items, i: 0, onCancel }; }
function updateMenu() {
  const m = S.menu;
  if (anyPressed('ArrowUp', 'KeyW')) { m.i = (m.i + m.items.length - 1) % m.items.length; tone(520, 0.03, 'square', 0.06); }
  if (anyPressed('ArrowDown', 'KeyS')) { m.i = (m.i + 1) % m.items.length; tone(520, 0.03, 'square', 0.06); }
  if (anyPressed('KeyE', 'Space', 'Enter')) { const it = m.items[m.i]; if (it.can && !it.can()) { tone(140, 0.12, 'square', 0.12); notice(it.why || 'No puedes.'); return; } S.menu = null; it.fn(); }
  if (pressed('Escape')) { S.menu = null; if (m.onCancel) m.onCancel(); }
}
function drawMenu() {
  const m = S.menu, w = 250, h = 22 + m.items.length * 14, x = (W - w) / 2, y = (H - h) / 2 - 10;
  panel(x, y, w, h); text(m.title, W / 2, y + 9, 8, '#ffd36a');
  m.items.forEach((it, i) => { const ok = !it.can || it.can(); text((i === m.i ? '▶ ' : '  ') + it.label, x + 10, y + 24 + i * 14, 7, i === m.i ? (ok ? '#ffffff' : '#c08080') : (ok ? '#cfc2b0' : '#7a6a6a'), 'left'); });
}

// ---- Typing (names, feather notes) ------------------------------------------------------------------
function askText(prompt, max, onDone, start) { S.input = { prompt, text: start || '', max, onDone }; typed.length = 0; }
function updateInput() {
  const k = S.input;
  for (const ch of typed) if (k.text.length < k.max && ch !== ' ' || (ch === ' ' && k.text.length && k.text.length < k.max)) k.text += ch;
  typed.length = 0;
  if (pressed('Backspace')) k.text = k.text.slice(0, -1);
  if (pressed('Enter')) { S.input = null; k.onDone(k.text.trim()); }
  if (pressed('Escape')) { S.input = null; k.onDone(null); }
}
function drawInput() {
  const k = S.input, w = 300, x = (W - w) / 2, y = 92; panel(x, y, w, 52);
  text(k.prompt, W / 2, y + 10, 7, '#ffd36a');
  const lines = wrap(k.text + (Math.floor(S.t * 2) % 2 ? '_' : ' '), w - 16, 7); lines.slice(-2).forEach((l, i) => text(l, x + 8, y + 24 + i * 9, 7, '#ffffff', 'left'));
  text('Enter: aceptar · Esc: cancelar', W / 2, y + 46, 6, '#cbbba6');
}

// ---- Notebook (Q) -----------------------------------------------------------------------------------
function drawNotebook() {
  const x = 20, y = 14, w = W - 40, h = H - 28; panel(x, y, w, h, '#efe2c4');
  text('Cuaderno de ' + P.name, W / 2, y + 9, 8, '#5a3a1a');
  const rows = [];
  const notes = [...P.notes].reverse();
  for (const n of notes) { const old = n.life !== P.n; const ls = wrap(`${n.who}: «${n.text}»`, w - 60, 7); ls.forEach((l, i) => rows.push({ l, old, first: i === 0 })); if (old) rows[rows.length - 1].tag = true; }
  if (!rows.length) rows.push({ l: 'Aún no has escrito nada. Habla con la gente, lee lo que encuentres.', old: false });
  const per = 19; S.noteScroll = clamp(S.noteScroll || 0, 0, Math.max(0, rows.length - per));
  rows.slice(S.noteScroll, S.noteScroll + per).forEach((r, i) => { text(r.l, x + 10, y + 24 + i * 9.5, 7, r.old ? '#7a6a54' : '#2a1a0a', 'left'); if (r.tag) text('(otra vida)', x + w - 8, y + 24 + i * 9.5, 6, '#8a4a2a', 'right'); });
  text('↑↓ pasar hojas · Q cerrar', W / 2, y + h - 7, 6, '#5a3a1a');
}

// ---- Growth (C): you choose how you change, in words ----------------------------------------------------
function feel(v) { return v <= 0 ? 'como siempre' : v <= 2 ? 'un poco mejor' : v <= 4 ? 'mejor que antes' : v <= 7 ? 'mucho mejor' : 'como nunca'; }
function drawGrowth() {
  const x = 50, y = 30, w = W - 100, h = 170; panel(x, y, w, h);
  text(P.points ? 'Algo ha cambiado en ti. ¿Qué sientes?' : 'Cómo te sientes', W / 2, y + 10, 8, '#ffd36a');
  STATS.forEach((s, i) => {
    const yy = y + 30 + i * 30, sel = S.growI === i;
    if (sel && P.points) { ctx.fillStyle = 'rgba(255,211,106,.12)'; ctx.fillRect(x + 6, yy - 6, w - 12, 26); }
    text((sel && P.points ? '▶ ' : '') + s.name + ': ' + feel(P.stats[s.k]), x + 12, yy, 7, '#ffffff', 'left');
    text(s.what, x + 20, yy + 11, 6, '#bfae98', 'left');
  });
  text(P.points ? '↑↓ elegir · E aceptar · C cerrar' : 'Sigue explorando y aprendiendo. C cerrar', W / 2, y + h - 8, 6, '#cbbba6');
}
function updateGrowth() {
  if (anyPressed('ArrowUp', 'KeyW')) S.growI = (S.growI + 3) % 4; if (anyPressed('ArrowDown', 'KeyS')) S.growI = (S.growI + 1) % 4;
  if (P.points && anyPressed('KeyE', 'Enter', 'Space')) {
    const s = STATS[S.growI]; if (P.stats[s.k] >= tune.statCap) { notice('Ahí ya no notas cambio.'); return; }
    P.stats[s.k]++; P.points--; chord([523, 784]); if (s.k === 'resistencia') P.hp = Math.min(maxHearts(), P.hp + 1); saveGame();
  }
}

// ---- The forge (Bruno) ------------------------------------------------------------------------------------
function openForge() {
  const inv = P.inv, g = P.gear;
  menu('La forja de Bruno', [
    { label: 'Reparar la espada (2 hierro)', can: () => inv.hierro >= 2 && g.dur < swordMax(), why: g.dur >= swordMax() ? 'Tu espada está bien.' : 'Te falta hierro.', fn: () => { inv.hierro -= 2; g.dur = swordMax(); forged('Como nueva. Bueno, como la dejaste la última vez.'); } },
    { label: 'Templar una espada mejor (4 hierro, 2 cristal)', can: () => g.sword !== 'templada' && inv.hierro >= 4 && inv.cristal >= 2, why: g.sword === 'templada' ? 'Ya llevas la mejor que sé hacer.' : 'Me faltan materiales para eso.', fn: () => { inv.hierro -= 4; inv.cristal -= 2; g.sword = 'templada'; g.dur = swordMax(); forged('Templada con cristal. Llega más lejos y aguanta mucho más.'); } },
    { label: 'Apagallamas (1 hierro, 2 esencia)', can: () => !g.snuffer && inv.hierro >= 1 && inv.esencia >= 2, why: g.snuffer ? 'Ya tienes uno.' : 'Necesito esencias de alma para eso.', fn: () => { inv.hierro -= 1; inv.esencia -= 2; g.snuffer = true; forged('Una campana de hierro con alma dentro. Ahoga cualquier fuego en la mitad de tiempo.'); } },
    { label: 'Nada, gracias', fn: () => {} },
  ]);
}
function forged(line) { chord([392, 523, 659]); S.shake = 0.1; saveGame(); say('Bruno, el herrero', 'v_smith', [line]); events.push({ type: 'forge' }); }

// ---- The neighbours ------------------------------------------------------------------------------------------
function talkTo(n) {
  const name = P.name, mot = MOTIVES[P.motive].said, again = P.n > 0, q = WORLD.queen.clue, b = WORLD.bells.clue;
  n.facing = S.hero.x < n.x;
  if (n.id === 'marta') {
    const lines = again ? [`¿Nos conocemos? Tienes cara de haber dormido en el suelo de la cripta, ${name}.`, q.marta] : [`¡${name}! Así que te vas de aventura porque ${mot}. Ten cuidado ahí fuera.`, 'Dicen que a la Reina de la cripta no se la vence a espadazos. Hay que entender su historia.', q.marta];
    if (P.bosses.reina) lines.push('La cripta está en silencio. Hasta el pozo suena distinto.');
    say(n.name, n.img, lines, 'Marta', 0.25);
  } else if (n.id === 'bruno') {
    const t = say(n.name, n.img, [again ? 'Tú otra vez... ¿o es la primera? Juraría que ayer forjé algo para ti.' : 'Si me traes hierro, cristal o esencias, te forjo lo que necesites.', q.bruno], 'Bruno', 0.2);
    t.onEnd = openForge;
  } else if (n.id === 'tobias') {
    say(n.name, n.img, [again ? 'Barro y barro, y la plaza nunca está igual que ayer.' : 'Llevo setenta años barriendo esta plaza. La historia de la Reina me la sé de memoria.', q.tobias], 'Tobías', 0.2);
  } else if (n.id === 'lia') {
    const lines = ['¿Sabes qué? En el prado del bosque vive un monstruo enorme que ruge muchísimo.', 'Pero yo lo he visto de cerca. Tiembla más que yo cuando me riñen.'];
    if (P.gear.lantern) lines.push('¡Uy, qué farol tan raro! Con él el señor de la capa no da tanto miedo, ¿a que no?');
    else if (rng() < 0.5) lines.push('Dicen que debajo del pozo hay túneles. Mi madre dice que no me asome.');
    say(n.name, n.img, lines, 'Lía', 0.25);
  } else if (n.id === 'nico') {
    say(n.name, n.img, ['Al norte hay un claro con cuatro campanas viejas. Ahí vive una bestia sin ojos.', 'No ve nada, pero oye hasta un suspiro. Si das un paso cerca de ella, se te echa encima.', b.nico], 'Nico', 0.22);
  } else if (n.id === 'emi') {
    say(n.name, n.img, ['Las zarzas de este bosque cambian de sitio. Juro que ayer el camino era otro.', b.emi, 'Si quieres descansar, mi hoguera es tuya.'], 'Emi', 0.22);
  } else if (n.id === 'capa') talkCapa(n);
}
function capaSeen(n) { return P.gear.lantern && P.gear.lampOn && Math.hypot(n.x - S.hero.x, n.y - S.hero.y) < tune.lanternLight * 0.8; }
function talkCapa(n) {
  if (!capaSeen(n)) { say('¿...?', 'v_hood', [P.flags.capaMet ? '...' : 'No me mires. Todavía no puedes verme bien.'], null, 0.2); return; }
  const firstFeather = P.feathers.find(f => f.text);
  const lines = [`${P.name}. Por fin me ves con la luz verdadera.`, `Yo también salí de Robleda porque ${MOTIVES[P.motive].mine}. Igual que tú. Exactamente igual que tú.`];
  lines.push(P.deaths ? `Has caído ${P.deaths === 1 ? 'una vez' : P.deaths + ' veces'}. Cada vez el mundo se reordena... y yo me quedo un poco más atrás.` : 'Aún no has caído ni una vez. Yo sí. Por eso estoy aquí.');
  if (firstFeather) lines.push(`Escribiste en tu mapa: «${firstFeather.text}». Yo también lo escribí, hace mucho.`);
  if (!P.flags.capaKey) lines.push('Toma. La llave del cofre viejo junto a la ruina. A mí ya no me sirve.');
  else lines.push('No le cuentes a nadie que me has visto. Nadie te creería.');
  const t = say('Tú, de otra vida', 'hero_0_0', lines, 'Tú, de otra vida', 0.25);
  t.onEnd = () => { if (!P.flags.capaKey) { P.flags.capaKey = true; P.inv.llave++; notice('+1 llave'); chord([659, 880, 1175]); } P.flags.capaMet = true; firstTime('capa', tune.xpBoss * 0.5); saveGame(); events.push({ type: 'capa' }); };
}

// ---- Things in the world ----------------------------------------------------------------------------------------
function usePlazaWell() {
  const insc = '«Quien apague las luces en el orden en que la traicionaron, la dejará descansar.»';
  if (!P.gear.lantern) { say('Inscripción del pozo', null, [insc, 'Del fondo sube un aire frío. Sin luz no ves nada ahí abajo.'], 'Pozo'); return; }
  const t = say('Inscripción del pozo', null, [insc], 'Pozo');
  t.onEnd = () => menu('El pozo', [{ label: 'Bajar con el farol', fn: () => go('mina', 40 * T, 5 * T + 4, 'Bajas por la escalera del pozo... a la mina.') }, { label: 'Quedarme arriba', fn: () => {} }]);
}
function takeLantern() {
  P.gear.lantern = true; P.gear.lampOn = true; Z.things = Z.things.filter(t => t.id !== 'farol'); firstTime('farol', tune.xpBoss * 0.5); saveGame();
  chord([523, 659, 784, 1046], 0.1, 'triangle', 0.2); events.push({ type: 'lantern' });
  say('Farol del espejo', 'i_lantern', ['Un farol de cristal frío. Su luz no es como la de una antorcha.', 'Bajo esta luz, lo que no es de verdad tiembla... y lo que está escondido se deja ver.', '(L enciende y apaga el farol.)'], 'Farol', 0.3);
}
function openChest(flag, prop, needsKey) {
  if (P.flags[flag]) { notice('Está vacío.'); return; }
  if (needsKey && !P.inv.llave) { say('Cofre viejo', 'chest', ['Está cerrado con una llave que no tienes.'], null, 0.5); return; }
  if (needsKey) P.inv.llave--;
  P.flags[flag] = true; prop.img = 'chest_open'; P.bonus++; P.hp = Math.min(maxHearts(), P.hp + 1); chord([523, 659, 784, 1046, 1319], 0.07, 'triangle', 0.2); firstTime(flag, tune.xpFind * 2); events.push({ type: 'chest', flag });
  if (flag === 'groveChest') { P.inv.cristal += 3; say('Cofre cubierto de musgo', 'i_letter', ['Dentro hay tres cristales, un corazón de cristal que late... y una carta.', '«Si lees esto, ya has visto que los árboles mienten. La gente también. Y tú, cuando te miras al espejo.»', 'Te sientes más entero.'], 'Carta del cofre', 0.4); }
  else say('Cofre viejo', 'chest', ['Dentro hay un corazón de cristal que late como el tuyo.', 'Te sientes más entero.'], null, 0.5);
  saveGame();
}

// ---- The map that draws itself, and the feathers ----------------------------------------------------------------
const ZONE_NAME = { plaza: 'Plaza de Robleda', bosque: 'Bosque de las Campanas', mina: 'Mina del Espejo', cripta: 'Cripta de la Reina', claro: 'Claro de la Bestia', espejo: 'Sala del Espejo' };
function revealAround(x, y, r) {
  const z = Z; if (!z.fog) return; const c0 = Math.max(0, Math.floor((x - r) / 8)), c1 = Math.min(z.cw - 1, Math.floor((x + r) / 8)), r0 = Math.max(0, Math.floor((y - r) / 8)), r1 = Math.min(z.ch - 1, Math.floor((y + r) / 8));
  for (let cy = r0; cy <= r1; cy++) for (let cx = c0; cx <= c1; cx++) if (Math.hypot(cx * 8 + 4 - x, cy * 8 + 4 - y) < r) z.fog[cy * z.cw + cx] = 2;
}
function openMap() {
  syncFog(); const zones = Object.keys(P.maps); if (!zones.includes(Z.id)) zones.push(Z.id);
  S.panel = 'map'; S.map = { zones, zi: zones.indexOf(Z.id), cx: S.hero.x, cy: S.hero.y };
}
function mapZone() { return S.map.zones[S.map.zi]; }
function mapGeom(id) {
  const g = groundCache[id], zw = g ? g.width / ART : W, zh = g ? g.height / ART : H, s = Math.min((W - 40) / zw, (H - 60) / zh);
  return { s, x: Math.round((W - zw * s) / 2), y: Math.round(30 + (H - 60 - zh * s) / 2), zw, zh };
}
function updateMap(dt) {
  const m = S.map, id = mapZone(), gm = mapGeom(id), sp = 140 * dt / Math.max(0.3, gm.s);
  if (held('ArrowLeft') || held('KeyA')) m.cx -= sp; if (held('ArrowRight') || held('KeyD')) m.cx += sp; if (held('ArrowUp') || held('KeyW')) m.cy -= sp; if (held('ArrowDown') || held('KeyS')) m.cy += sp;
  m.cx = clamp(m.cx, 0, gm.zw); m.cy = clamp(m.cy, 0, gm.zh);
  if (pressed('Tab')) { m.zi = (m.zi + 1) % m.zones.length; const g2 = mapGeom(mapZone()); m.cx = g2.zw / 2; m.cy = g2.zh / 2; if (mapZone() === Z.id) { m.cx = S.hero.x; m.cy = S.hero.y; } }
  const near = P.feathers.find(f => f.zone === id && Math.hypot(f.x - m.cx, f.y - m.cy) < 10 / gm.s + 4);
  m.near = near;
  if (pressed('KeyF')) placeFeather(id, m.cx, m.cy);
  if (near && pressed('KeyX')) { P.feathers = P.feathers.filter(f => f !== near); notice('Quitas la pluma.'); saveGame(); }
  if (near && anyPressed('KeyE', 'Enter')) { S.panel = null; say('Pluma' + (near.life !== P.n ? ' (de otra vida)' : ''), null, [near.text || '(sin nota)']); }
}
function placeFeather(zone, x, y) {
  askText('¿Qué quieres recordar aquí?', 80, (t) => { if (t === null) return; P.feathers.push({ zone, x: Math.round(x), y: Math.round(y), text: t, life: P.n }); tone(880, 0.06, 'triangle', 0.12); if (Z && zone === Z.id) fxSpawn('feather', x, y - 4, { px: 2 }); notice('Pluma clavada.'); events.push({ type: 'feather', zone, text: t }); saveGame(); });
}
function featherIcon(x, y, old) {
  // a quill stuck in the ground, in art pixels: dark shaft, a curved vane, a red tip (grey if from another life)
  x = snap(x); y = snap(y); const vane = old ? '#9a948a' : '#f4f0e6', edge = old ? '#6e6a62' : '#bdb6a6';
  ctx.fillStyle = '#1a120e'; ctx.beginPath(); ctx.moveTo(x - 0.4, y + 1); ctx.quadraticCurveTo(x + 4.6, y - 5, x + 1.5, y - 9.6); ctx.quadraticCurveTo(x - 2.4, y - 6, x - 0.4, y + 1); ctx.fill();
  ctx.fillStyle = vane; ctx.beginPath(); ctx.moveTo(x, y - 0.5); ctx.quadraticCurveTo(x + 4, y - 5, x + 1.5, y - 9); ctx.quadraticCurveTo(x - 1.8, y - 6, x, y - 0.5); ctx.fill();
  ctx.strokeStyle = edge; ctx.lineWidth = F; ctx.beginPath(); for (let i = 0; i < 5; i++) { const t = 0.2 + i * 0.15, sx = x + 0.3 + t * 1.6, sy = y - 1 - t * 8; ctx.moveTo(sx, sy); ctx.lineTo(sx + 1.6, sy - 0.9); } ctx.stroke();
  ctx.strokeStyle = '#3a2a1a'; ctx.lineWidth = F; ctx.beginPath(); ctx.moveTo(x, y + 1); ctx.quadraticCurveTo(x + 1.4, y - 4, x + 1.5, y - 9); ctx.stroke();
  ctx.fillStyle = old ? '#6a6a7a' : '#d83a3a'; ctx.beginPath(); ctx.ellipse(x + 1.5, y - 8.6, 1, 1.4, 0.3, 0, 6.29); ctx.fill();
}
function drawMap() {
  const m = S.map, id = mapZone(), gm = mapGeom(id), g = mapCache[id] || groundCache[id];
  ctx.fillStyle = '#d9c7a0'; ctx.fillRect(0, 0, W, H); ctx.fillStyle = '#c8b28a'; for (let i = 0; i < 240; i++) px((i * 97) % W + (i % 3) * F, (i * 53) % H + (i % 2) * F, 4, 2);
  text(`Mapa · ${ZONE_NAME[id]}`, W / 2, 12, 8, '#4a2a10');
  ctx.fillStyle = '#3a2410'; ctx.fillRect(gm.x - 2, gm.y - 2, gm.zw * gm.s + 4, gm.zh * gm.s + 4);
  if (g) { ctx.save(); ctx.imageSmoothingEnabled = true; ctx.drawImage(g, gm.x, gm.y, gm.zw * gm.s, gm.zh * gm.s); ctx.restore(); }
  const fog = id === Z.id ? Z.fog : (P.maps[id] ? Uint8Array.from(P.maps[id], ch => ch.charCodeAt(0) - 48) : null), cw = Math.ceil(gm.zw / 8);
  if (fog) for (let i = 0; i < fog.length; i++) {
    const cx = i % cw, cy = Math.floor(i / cw), x = gm.x + cx * 8 * gm.s, y = gm.y + cy * 8 * gm.s, s = 8 * gm.s + 0.6;
    if (fog[i] === 0) { ctx.fillStyle = '#d9c7a0'; ctx.fillRect(x, y, s, s); }
    else if (fog[i] === 1) { ctx.fillStyle = 'rgba(160,120,70,.62)'; ctx.fillRect(x, y, s, s); }
  }
  // the town folk you've met are not marked: the map only holds what you saw and what you wrote
  for (const f of P.feathers) if (f.zone === id) featherIcon(gm.x + f.x * gm.s, gm.y + f.y * gm.s, f.life !== P.n);
  if (id === Z.id && Math.floor(S.t * 3) % 2) { ctx.fillStyle = '#d82020'; ctx.fillRect(Math.round(gm.x + S.hero.x * gm.s) - 2, Math.round(gm.y + S.hero.y * gm.s) - 2, 4, 4); }
  const cx = gm.x + m.cx * gm.s, cy = gm.y + m.cy * gm.s; ctx.strokeStyle = '#2a1404'; ctx.strokeRect(Math.round(cx) - 4.5, Math.round(cy) - 4.5, 9, 9);
  if (m.near) { const lines = wrap((m.near.life !== P.n ? '(otra vida) ' : '') + (m.near.text || '(sin nota)'), 200, 6); panel(W / 2 - 104, H - 52, 208, 10 + lines.length * 8, '#efe2c4'); lines.forEach((l, i) => text(l, W / 2 - 98, H - 45 + i * 8, 6, '#2a1a0a', 'left')); }
  const anyOld = fog && fog.some(v => v === 1);
  text(`Flechas: mover · F: clavar pluma · E: leer · X: quitar${m.zones.length > 1 ? ' · Tab: otra zona' : ''} · M: cerrar`, W / 2, H - 8, 6, '#4a2a10');
  if (anyOld) text('Lo sombreado lo viste en otra vida. Puede que ya no sea así.', W / 2, 22, 6, '#7a4a20');
}

// ---- HUD --------------------------------------------------------------------------------------------------------
function drawHud() {
  const mh = maxHearts();
  for (let i = 0; i < mh; i++) heart(6 + (i % 10) * 11, 6 + Math.floor(i / 10) * 10, P.hp >= i + 1 ? 1 : 0);
  // sword and how worn it is (a feeling, not a number)
  const sk = P.gear.dur <= 0 ? 'i_sword_broken' : P.gear.sword === 'templada' ? 'i_sword_tempered' : 'i_sword', bx = 6, by = mh > 10 ? 40 : 30;
  img(sk, bx + 7, by + 14); const k = P.gear.dur / swordMax();
  ctx.fillStyle = '#0c0812'; ctx.fillRect(bx + 16, by + 8, 26, 4); ctx.fillStyle = k > 0.5 ? '#9ad06a' : k > 0.2 ? '#e8b84a' : '#e84a3a'; ctx.fillRect(bx + 17, by + 9, Math.round(24 * k), 2);
  if (P.gear.lantern) { img('i_lantern', bx + 52, by + 14, false, P.gear.lampOn ? 1 : 0.4); }
  if (P.gear.snuffer) img('i_bell', bx + 64, by + 14);
  let mx = W - 8;
  for (const kk of ['llave', 'esencia', 'cristal', 'hierro']) { const n = P.inv[kk]; if (!n && kk === 'llave') continue; text(String(n), mx, 12, 7, '#ffffff', 'right'); img(MAT_ICON[kk], mx - 14, 18); mx -= 30; }
  if (P.points) { const on = Math.floor(S.t * 2) % 2; ctx.fillStyle = 'rgba(12,8,18,.7)'; ctx.fillRect(bx, by + 20, 122, 11); text('Algo cambió en ti: pulsa C', bx + 3, by + 26, 6, on ? '#ffd36a' : '#ffffff', 'left'); }
  if (P.playTime < 90 && !S.panel && !S.talk) { ctx.globalAlpha = Math.min(1, (90 - P.playTime) / 10); text('Esc: controles · E: hablar y usar · M: mapa', 4, H - 6, 6, '#e8dcc0', 'left'); ctx.globalAlpha = 1; }
  S.notices.forEach((nn, i) => { const a = Math.min(1, nn.t); ctx.globalAlpha = a; ctx.font = FONT(7); const w = Math.min(W - 20, ctx.measureText(nn.s).width + 14); ctx.fillStyle = 'rgba(12,8,18,.7)'; ctx.fillRect(W / 2 - w / 2, 32 + i * 12, w, 11); text(nn.s, W / 2, 38 + i * 12, 7, '#fff2c8'); ctx.globalAlpha = 1; });
  if (S.banner && S.banner.t > 0) { const a = Math.min(1, S.banner.t); ctx.globalAlpha = a; text(S.banner.s, W / 2, H / 2 - 24, 10, '#ffe7a0'); ctx.globalAlpha = 1; }
  if (S.hint && !S.talk && !S.menu && !S.panel) { text(S.hint.s, S.hint.x, S.hint.y, 7, '#ffe9a8'); } S.hint = null;
  if (S.prompt && !S.talk && !S.menu && !S.panel) text(S.prompt.s, S.prompt.x - S.cam.x, S.prompt.y - S.cam.y, 6, '#ffe9a8');
}

// ---- Pause and help ------------------------------------------------------------------------------------------------
const HELP = ['Flechas o WASD: moverte', 'Espacio: atacar · Shift o K: esquivar', 'E: hablar, leer, usar (mantén E en algunas cosas)', 'Q: cuaderno · M: mapa · C: cómo te sientes', 'F: clavar una pluma con una nota · L: farol', 'N: silenciar · Esc: pausa'];
function openPause() {
  menu('Pausa', [
    { label: 'Seguir', fn: () => {} },
    { label: 'Controles', fn: () => { S.panel = 'help'; } },
    { label: 'Créditos', fn: () => { S.panel = 'credits'; } },
    { label: muted ? 'Activar sonido' : 'Silenciar', fn: () => { muted = !muted; } },
    { label: 'Guardar y volver al título', fn: () => { syncFog(); saveGame(); toTitle(); } },
  ]);
}
const CREDITS = ['Arte: Edu (imágenes propias hechas con Google Flow)', 'Diseño y código: Edu con Claude',
  'Efectos: pixelfx, de Patch y Hugo Duprez (licencia MIT)', 'Incluye trabajo de Sprite Fusion (Hugo Duprez, MIT)', 'y de Hollow Crown (rehan-remade, MIT).', 'Textos completos de las licencias dentro del archivo del juego.'];
function drawCredits() { const x = 40, y = 40, w = W - 80, h = 140; panel(x, y, w, h); text('Créditos', W / 2, y + 10, 8, '#ffd36a'); CREDITS.forEach((l, i) => text(l, x + 12, y + 30 + i * 14, 7, '#f4ead8', 'left')); text('Esc o E: cerrar', W / 2, y + h - 8, 6, '#cbbba6'); }
function drawHelp() { const x = 60, y = 40, w = W - 120, h = 140; panel(x, y, w, h); text('Controles', W / 2, y + 10, 8, '#ffd36a'); HELP.forEach((l, i) => text(l, x + 12, y + 30 + i * 14, 7, '#f4ead8', 'left')); text('Esc o E: cerrar', W / 2, y + h - 8, 6, '#cbbba6'); }
