// PROTOTYPE - NOT FOR PRODUCTION
// The player's progress (what survives death) and each life's world (what changes on death).
'use strict';

// ---- Progress: kept across deaths, saved to the browser ----------------------------------------
const SAVE_KEY = 'nada-es-lo-que-parece-v1';
let P = null;
function newProgress() {
  return { name: '', motive: 0, n: 0, rest: { zone: 'plaza', x: 17 * T, y: 12 * T + 6, id: 'posada' },
    xp: 0, level: 1, points: 0, stats: { fuerza: 0, agilidad: 0, resistencia: 0, percepcion: 0 }, hp: tune.hearts, bonus: 0,
    gear: { sword: 'vieja', dur: tune.swordDur, snuffer: false, lantern: false, lampOn: true },
    inv: { hierro: 0, cristal: 0, esencia: 0, llave: 0 }, notes: [], maps: {}, feathers: [],
    bosses: { reina: false, bestia: false, caballero: false }, flags: {}, deaths: 0, time: tune.startTime, seen: {}, heard: {}, playTime: 0 };
}
function saveGame() { if (!P) return; try { localStorage.setItem(SAVE_KEY, JSON.stringify(P)); } catch (e) { /* private mode */ } events.push({ type: 'save' }); }
function loadGame() { try { const s = JSON.parse(localStorage.getItem(SAVE_KEY)); if (s && s.name) return Object.assign(newProgress(), s); } catch (e) { /* none */ } return null; }
function hasSave() { try { return !!localStorage.getItem(SAVE_KEY); } catch (e) { return false; } }

// ---- Hidden growth: you feel it, you never read a number -------------------------------------------
const STATS = [
  { k: 'fuerza', name: 'Mis brazos', what: 'Siento la espada más ligera en la mano.' },
  { k: 'agilidad', name: 'Mis piernas', what: 'Quiero moverme antes de que me alcancen.' },
  { k: 'resistencia', name: 'Mi aguante', what: 'Quiero poder seguir en pie un poco más.' },
  { k: 'percepcion', name: 'Mis ojos', what: 'Quiero ver venir el peligro antes.' },
];
function xpNeed(l) { return Math.round(tune.xpBase * Math.pow(tune.xpGrowth, l - 1)); }
function gainXp(n) {
  if (!n || !P) return; P.xp += n;
  while (P.level < tune.maxLevel && P.xp >= xpNeed(P.level)) { P.xp -= xpNeed(P.level); P.level++; P.points++; notice('Algo ha cambiado en ti... (C)'); chord([523, 659, 784, 1046]); }
}
function maxHearts() { return tune.hearts + Math.floor(P.stats.resistencia * tune.heartsPerResist) + P.bonus; }
function warnMult() { return 1 + P.stats.percepcion * tune.perceptionStep; }
function dodgeCd() { return tune.dodgeCooldown * Math.max(0.3, 1 - P.stats.agilidad * tune.agilityStep); }
function swordMax() { return P.gear.sword === 'templada' ? tune.temperedDur : tune.swordDur; }
function swordDamage() { if (P.gear.dur <= 0) return 0.34; return (P.gear.sword === 'templada' ? tune.temperedDamage : 1) + P.stats.fuerza * tune.damagePerStrength; }
function swordReach() { return tune.attackRange + (P.gear.sword === 'templada' ? tune.temperedReach : 0) + P.stats.fuerza * tune.reachStep; }
function wearSword(n) {
  const g = P.gear; if (g.dur <= 0) return; g.dur = Math.max(0, g.dur - n);
  if (g.dur === 0) { notice('¡Tu espada se ha roto! Bruno la puede reparar con hierro.'); tone(180, 0.3, 'square', 0.2); }
}
/** Writes what you heard or read into the notebook, word for word. */
function note(who, line) {
  if (P.notes.some(n => n.who === who && n.text === line && n.life === P.n)) return;
  P.notes.push({ who, text: line, life: P.n });
  const key = who + '|' + line; if (!P.heard[key]) { P.heard[key] = 1; gainXp(tune.xpNew); }
}
function firstTime(id, xp) { if (P.seen[id]) return false; P.seen[id] = 1; gainXp(xp === undefined ? tune.xpFind : xp); return true; }

// ---- Each life's world --------------------------------------------------------------------------------
const FLAME_IDS = ['sol', 'luna', 'rosa', 'corona'];
const FLAME_NAME = { sol: 'el Sol', luna: 'la Luna', rosa: 'la Rosa', corona: 'la Corona' };
const DESC = {
  sol: ['quien le daba la luz del día', 'el que calentaba sus mañanas'],
  luna: ['la que velaba sus noches', 'la pálida compañera de la oscuridad'],
  rosa: ['la flor de su jardín', 'la que escondía espinas'],
  corona: ['el oro que pesaba en su frente', 'lo que llevaba sobre la cabeza'],
};
function perms(a) { if (a.length < 2) return [a]; const out = []; a.forEach((x, i) => perms([...a.slice(0, i), ...a.slice(i + 1)]).forEach(r => out.push([x, ...r]))); return out; }
function factHolds(f, o) {
  const i = id => o.indexOf(id);
  if (f.t === 'first') return o[0] === f.a; if (f.t === 'last') return o[3] === f.a;
  if (f.t === 'next') return i(f.b) === i(f.a) + 1; if (f.t === 'before') return i(f.a) < i(f.b);
  if (f.t === 'notFirst') return o[0] !== f.a; if (f.t === 'notLast') return o[3] !== f.a;
  return false;
}
function factText(f, r) {
  const d = id => DESC[id][Math.floor(r() * 2)], cap = t => t[0].toUpperCase() + t.slice(1);
  if (f.t === 'first') return `Mi abuela cantaba: «Antes que nadie, ${d(f.a)} le dio la espalda».`;
  if (f.t === 'last') return `Dicen que ${d(f.a)} fue lo último que le quedó... y lo último que la traicionó.`;
  if (f.t === 'next') return `${cap(d(f.b))} nunca hacía nada sola: esperaba a que ${d(f.a)} diera el primer paso, y entonces la seguía.`;
  if (f.t === 'before') return `De algo estoy seguro: ${d(f.a)} la traicionó antes que ${d(f.b)}.`;
  if (f.t === 'notFirst') return `${cap(d(f.a))} no fue la primera en traicionarla. Tardó en decidirse.`;
  return `${cap(d(f.a))} no fue la última. Otros esperaron más.`;
}
const BELLS = ['bronce', 'plata', 'hierro', 'hueso'];
function bellHolds(f, good) {
  const g = b => good.includes(b);
  if (f.t === 'hates') return g(f.a); if (f.t === 'loves') return !g(f.a);
  if (f.t === 'same') return g(f.a) === g(f.b); if (f.t === 'xor') return g(f.a) !== g(f.b);
  return false;
}
function bellText(f) {
  if (f.t === 'hates') return `Una vez hice sonar una campana de ${f.a} y la bestia salió corriendo, como si le quemara los oídos.`;
  if (f.t === 'loves') return `El tañido del ${f.a} la calma... y le abre el hambre. Ni se te ocurra tocarlo cerca de ella.`;
  if (f.t === 'same') return `Para esa bestia, el ${f.a} y el ${f.b} suenan igual. Lo que hace uno, lo hace el otro.`;
  return `Del ${f.a} y del ${f.b}, solo uno le hace daño en los oídos. El otro le encanta.`;
}
const PLAZA_SPOTS = [[15 * T, 12 * T + 8], [36 * T + 4, 17 * T + 12], [19 * T, 18 * T + 8], [25 * T, 14 * T], [27 * T, 20 * T + 6], [33 * T, 19 * T + 4], [14 * T, 19 * T + 6], [29 * T + 8, 13 * T + 8]];
const GATES = ['G1', 'G2', 'G3', 'G4', 'G5', 'G6', 'G7'];
const GATE_EDGES = { G1: ['J1', 'C'], G2: ['J1', 'J2'], G3: ['J1', 'K'], G4: ['J2', 'M'], G5: ['K', 'M'], G6: ['J2', 'K'], G7: ['J2', 'C'] };
function routesOk(closed) {
  const adj = { E: ['J1'], J1: ['E'] };
  for (const g of GATES) if (!closed.includes(g)) { const [a, b] = GATE_EDGES[g]; (adj[a] = adj[a] || []).push(b); (adj[b] = adj[b] || []).push(a); }
  const seen = new Set(['E']), stack = ['E'];
  while (stack.length) { const v = stack.pop(); for (const u of adj[v] || []) if (!seen.has(u)) { seen.add(u); stack.push(u); } }
  return ['J1', 'C', 'J2', 'M', 'K'].every(v => seen.has(v));
}
/** Builds life number n. Every riddle in it has exactly one answer (checked by brute force). */
function genWorld(n) {
  const r = makeRng(n * 7919 + 101);
  // the Queen's flames: order, places, three clues
  const answer = n === 0 ? ['sol', 'rosa', 'luna', 'corona'] : shuffled(FLAME_IDS, r);
  const all = [];
  for (const a of FLAME_IDS) for (const t of ['first', 'last', 'notFirst', 'notLast']) all.push({ t, a });
  for (const a of FLAME_IDS) for (const b of FLAME_IDS) if (a !== b) { all.push({ t: 'next', a, b }); all.push({ t: 'before', a, b }); }
  const truths = all.filter(f => factHolds(f, answer)), PS = perms(FLAME_IDS);
  let facts = n === 0 ? [{ t: 'first', a: 'sol' }, { t: 'last', a: 'corona' }, { t: 'next', a: 'rosa', b: 'luna' }] : null;
  for (let k = 0; k < 400 && !facts; k++) { const p3 = shuffled(truths, r).slice(0, 3); if (PS.filter(o => p3.every(f => factHolds(f, o))).length === 1) facts = p3; }
  if (!facts) facts = [{ t: 'first', a: answer[0] }, { t: 'last', a: answer[3] }, { t: 'next', a: answer[1], b: answer[2] }];
  const qwho = n === 0 ? ['marta', 'bruno', 'tobias'] : shuffled(['marta', 'bruno', 'tobias'], r);
  const queenClue = {}; qwho.forEach((id, i) => (queenClue[id] = factText(facts[i], r)));
  const corners = n === 0 ? ['corona', 'rosa', 'sol', 'luna'] : shuffled(FLAME_IDS, r);
  const flames = corners.map((id, i) => ({ id, name: FLAME_NAME[id], x: [96, 330, 96, 330][i], y: [100, 100, 196, 196][i] }));
  // where the neighbours stand
  const spots = n === 0 ? [PLAZA_SPOTS[0], PLAZA_SPOTS[1], PLAZA_SPOTS[2], PLAZA_SPOTS[3]] : shuffled(PLAZA_SPOTS, r).slice(0, 4);
  const homes = { marta: spots[0], bruno: spots[1], tobias: spots[2], lia: spots[3] };
  // forest routes: two bramble walls close, everything stays reachable
  let closed = n === 0 ? ['G3', 'G5'] : null;
  for (let k = 0; k < 100 && !closed; k++) { const c = shuffled(GATES, r).slice(0, 2); if (routesOk(c)) closed = c; }
  // the beast's bells: two hurt it, two feed it; three clues pin them down
  const combos = []; for (let i = 0; i < 4; i++) for (let j = i + 1; j < 4; j++) combos.push([BELLS[i], BELLS[j]]);
  const good = n === 0 ? ['hierro', 'hueso'] : combos[Math.floor(r() * combos.length)];
  const ball = [];
  for (const a of BELLS) { ball.push({ t: 'hates', a }); ball.push({ t: 'loves', a }); }
  for (let i = 0; i < 4; i++) for (let j = i + 1; j < 4; j++) { ball.push({ t: 'same', a: BELLS[i], b: BELLS[j] }); ball.push({ t: 'xor', a: BELLS[i], b: BELLS[j] }); }
  const btrue = ball.filter(f => bellHolds(f, good));
  let bfacts = null;
  for (let k = 0; k < 600 && !bfacts; k++) { const p3 = shuffled(btrue, r).slice(0, 3); if (p3.filter(f => f.t === 'hates').length > 1) continue; if (combos.filter(c => p3.every(f => bellHolds(f, c))).length === 1) bfacts = p3; }
  if (!bfacts) bfacts = [{ t: 'hates', a: good[0] }, { t: 'same', a: good[0], b: good[1] }, { t: 'loves', a: BELLS.find(b => !good.includes(b)) }];
  const bwho = n === 0 ? ['nico', 'emi', 'critter'] : shuffled(['nico', 'emi', 'critter'], r);
  const bellClue = {}; bwho.forEach((id, i) => (bellClue[id] = bellText(bfacts[i])));
  const bellPos = shuffled(BELLS, r);
  // the mirror knight's floor: cracks whose mirror images are solid
  const cracks = [];
  for (let k = 0; k < 2000 && cracks.length < 4; k++) {
    const c = { x: 40 + r() * 346, y: 84 + r() * 126 };
    if (Math.abs(c.x - 213) < 34) continue;
    if (cracks.some(o => Math.hypot(o.x - c.x, o.y - c.y) < 48 || Math.hypot(426 - o.x - c.x, o.y - c.y) < 34)) continue;
    if (Math.hypot(c.x - 120, c.y - 214) < 40 || Math.hypot(c.x - 306, c.y - 214) < 40) continue;
    cracks.push(c);
  }
  return { n, queen: { answer, clue: queenClue, flames }, homes, closed, bells: { good, clue: bellClue, pos: bellPos }, cracks,
    lies: { wolfA: n === 0 ? true : r() < 0.5, wolfB: n === 0 ? false : r() < 0.5, bunnyA: n === 0 ? true : r() < 0.5, bunnyB: n === 0 ? false : r() < 0.5, stumps: r() < 0.5 } };
}
let WORLD = null;
