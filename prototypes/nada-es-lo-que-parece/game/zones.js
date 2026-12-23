// PROTOTYPE - NOT FOR PRODUCTION
// Zones: the town, the forest, the mine and the three boss rooms. Each is rebuilt from the
// current life's world, so neighbours, routes and riddles move when you die.
'use strict';
let Z = null;               // the zone you are in
const groundCache = {};

// ---- Building blocks ------------------------------------------------------------------------------
function newZone(id, name, tw, th, opts) {
  return Object.assign({ id, name, tw, th, w: tw * T, h: th * T, props: [], solids: [], npcs: [], enemies: [], nodes: [], things: [], exits: [],
    lamps: [], wins: [], fires: [], smokes: [], illusions: [], holes: [], grid: null, outdoor: false, dark: 0, arena: false, fx: [], drops: [] }, opts || {});
}
function put(z, k, x, y, solid, extra) { const p = Object.assign({ img: k, x, y }, extra || {}); z.props.push(p); if (solid) z.solids.push({ x: x - solid[0] / 2, y: y - solid[1], w: solid[0], h: solid[1], p }); return p; }
function thing(z, o) { z.things.push(Object.assign({ r: 20 }, o)); }
function exit(z, x, y, w, h, to, tx, ty, extra) { z.exits.push(Object.assign({ x, y, w, h, to, tx, ty }, extra || {})); }
const BLD = { // windows, chimneys and fires on each building image
  tavern: { win: [[43, 46], [85, 46], [31, 70], [59, 70], [86, 70]], smoke: [] },
  cottage: { win: [[54, 50], [18, 52]], smoke: [[67, 4]] },
  smithy: { win: [], smoke: [[29, 2]], fire: [[36, 57]] },
  ruin: { win: [], smoke: [] },
};
function building(z, kind, x, y, flip) {
  const [iw, ih] = isize(kind); put(z, kind, x, y, [iw - 12, 26], { flip });
  const pt = (sx, sy) => [flip ? x - iw / 2 + iw - sx : x - iw / 2 + sx, y - ih + sy];
  for (const w of BLD[kind].win) z.wins.push(pt(...w));
  for (const s of BLD[kind].smoke) z.smokes.push(pt(...s));
  for (const f of BLD[kind].fire || []) z.fires.push(pt(...f));
}
function lamp(z, x, y) { put(z, 'lamp', x, y, [6, 4]); z.lamps.push([x, y - 26]); }
function npc(z, id, name, image, x, y, wander, extra) {
  z.npcs.push(Object.assign({ id, name, img: image, x, y, home: [x, y], wander, flip: false, walkT: 0, goal: null, wait: 1 + rng() * 3 }, extra || {}));
}

// ---- Grounds ------------------------------------------------------------------------------------------
const GREENS = ['#4a6a2e', '#527533', '#5a7f38', '#456229', '#62893c'];
function grassBase(g, w, h, r) {
  g.fillStyle = '#527533'; g.fillRect(0, 0, w, h);
  for (let i = 0; i < w * h / 9; i++) { g.fillStyle = GREENS[Math.floor(r() * 5)]; g.fillRect(Math.floor(r() * w * ART) * F, Math.floor(r() * h * ART) * F, (3 + Math.floor(r() * 6)) * F, (2 + Math.floor(r() * 3)) * F); }
  for (let i = 0; i < w * h / 70; i++) { const x = Math.floor(r() * w * ART) * F, y = Math.floor(r() * h * ART) * F; g.fillStyle = r() < 0.5 ? '#7aa046' : '#3a5626'; g.fillRect(x, y, F, 4 * F); g.fillRect(x + F, y - 2 * F, F, 4 * F); g.fillRect(x - F, y + F, F, 3 * F); }
  for (let i = 0; i < w * h / 3000; i++) { g.fillStyle = 'rgba(92,72,44,.3)'; g.fillRect(Math.floor(r() * w), Math.floor(r() * h), 4 + Math.floor(r() * 8), 2 + Math.floor(r() * 3)); }
}
/** Paints tiles where test(x,y) is true with a surface, then roughs up the edges with grass. */
function surface(g, tw, th, test, paint, r) {
  for (let y = 0; y < th; y++) for (let x = 0; x < tw; x++) if (test(x, y)) paint(g, x * T, y * T, x, y);
  for (let y = 0; y < th; y++) for (let x = 0; x < tw; x++) {
    if (!test(x, y)) continue;
    for (const [dx, dy] of [[0, -1], [0, 1], [-1, 0], [1, 0]]) {
      const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= tw || ny >= th || test(nx, ny)) continue;
      for (let k = 0; k < T * ART; k++) {
        const d = (2 + Math.floor(r() * 10)) * F, q = k * F; g.fillStyle = GREENS[Math.floor(r() * 5)];
        if (dy === -1) g.fillRect(x * T + q, y * T, F, d); if (dy === 1) g.fillRect(x * T + q, y * T + T - d, F, d);
        if (dx === -1) g.fillRect(x * T, y * T + q, d, F); if (dx === 1) g.fillRect(x * T + T - d, y * T + q, d, F);
      }
    }
  }
}
/** The face of a rock wall above an open floor tile (also the fake wall the lantern sees through). */
function wallFace(g, x, y) { g.fillStyle = '#2a2230'; g.fillRect(x, y, T, T); g.fillStyle = '#3a3040'; g.fillRect(x, y + 10, T, 6); g.fillStyle = '#4a3e50'; g.fillRect(x, y + 10, T, 2 * F); g.fillStyle = '#332a3a'; g.fillRect(x + 3, y + 3, 4, F); g.fillRect(x + 9, y + 6, 5, F); g.fillRect(x + 5, y + 12.7, 6, F); }
const cobble = (g, x, y, tx, ty) => g.drawImage(IMG.cobble, (tx % 2) * T * ART, (ty % 2) * T * ART, T * ART, T * ART, x, y, T, T);
function dirt(r) { return (g, x, y) => { g.fillStyle = '#8a6a44'; g.fillRect(x, y, T, T); for (let i = 0; i < 34; i++) { g.fillStyle = ['#7a5c3a', '#9a7a52', '#6e5234'][Math.floor(r() * 3)]; g.fillRect(x + Math.floor(r() * 45) * F, y + Math.floor(r() * 46) * F, (2 + Math.floor(r() * 4)) * F, 2 * F); } }; }
function water(g, x, y) { g.fillStyle = '#2f5f86'; g.fillRect(x, y, T, T); g.fillStyle = '#3a72a0'; g.fillRect(x, y + 4, T, 4 * F); g.fillRect(x + 3, y + 11, 9, 2 * F); g.fillStyle = '#5a92c0'; g.fillRect(x + 5, y + 4, 5, F); g.fillRect(x + 6, y + 11, 3, F); }
function rockFloor(r) { return (g, x, y) => { g.fillStyle = '#3d3540'; g.fillRect(x, y, T, T); for (let i = 0; i < 22; i++) { g.fillStyle = ['#463e4a', '#352e38', '#4e4552'][Math.floor(r() * 3)]; g.fillRect(x + Math.floor(r() * 42) * F, y + Math.floor(r() * 43) * F, (3 + Math.floor(r() * 5)) * F, (2 + Math.floor(r() * 3)) * F); } g.fillStyle = 'rgba(255,255,255,.05)'; g.fillRect(x, y, T, F); }; }

// ---- The town -----------------------------------------------------------------------------------------
function buildPlaza() {
  const z = newZone('plaza', 'Plaza de Robleda', 44, 32, { outdoor: true });
  const paved = []; for (let y = 0; y < z.th; y++) paved.push(new Array(z.tw).fill(false));
  const pave = (x0, y0, x1, y1) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) paved[y][x] = true; };
  pave(12, 11, 31, 21); pave(20, 2, 23, 10); pave(20, 22, 23, 30); pave(0, 15, 11, 17); pave(32, 15, 43, 17);
  z.groundFn = (g, r) => { grassBase(g, z.w, z.h, r); surface(g, z.tw, z.th, (x, y) => paved[y][x], cobble, r); };
  building(z, 'tavern', 17 * T, 11 * T - 2);
  building(z, 'cottage', 27 * T, 11 * T - 2);
  building(z, 'cottage', 6 * T, 13 * T + 8, true);
  building(z, 'smithy', 37 * T, 15 * T - 2);
  building(z, 'ruin', 8 * T, 27 * T);
  building(z, 'cottage', 34 * T, 27 * T);
  const WELL = { x: 22 * T, y: 16 * T + 8 }; z.well = WELL;
  put(z, 'well', WELL.x, WELL.y, [30, 14]);
  put(z, 'stall', 14 * T + 4, 15 * T + 2, [38, 12]); put(z, 'crate', 16 * T + 4, 15 * T + 2, [10, 6]); put(z, 'barrel', 12 * T + 14, 14 * T + 4, [10, 6]);
  put(z, 'stall', 29 * T, 20 * T, [38, 12]); put(z, 'barrel', 30 * T + 14, 20 * T, [10, 6]); put(z, 'crate', 31 * T + 2, 20 * T + 2, [10, 6]); put(z, 'crate', 27 * T + 6, 20 * T + 4, [10, 6]);
  put(z, 'bench', 18 * T, 21 * T + 4, [22, 6]); put(z, 'bench', 26 * T, 13 * T, [22, 6]);
  put(z, 'barrel', 23 * T + 4, 11 * T + 4, [10, 6]); put(z, 'barrel', 24 * T, 11 * T + 8, [10, 6]); put(z, 'crate', 32 * T + 4, 17 * T + 4, [10, 6]);
  put(z, 'sign', 23 * T + 12, 25 * T, [6, 4]); put(z, 'sign', 41 * T, 14 * T + 10, [6, 4]); put(z, 'sign', 19 * T + 4, 4 * T, [6, 4]);
  put(z, 'arch', 22 * T, z.h - 2, [20, 10]); z.solids.push({ x: 22 * T - 23, y: z.h - 40, w: 12, h: 38 }, { x: 22 * T + 11, y: z.h - 40, w: 12, h: 38 });
  put(z, 'rocks', 21 * T, 2 * T + 6, [22, 8]); put(z, 'rocks', 22 * T + 10, 2 * T + 2, [22, 8]); put(z, 'rocks', 23 * T + 10, 2 * T + 8, [22, 8]); put(z, 'rocks', 20 * T, 2 * T + 12, [16, 8]);
  const chest = put(z, P.flags.plazaChest ? 'chest_open' : 'chest', 11 * T + 8, 28 * T, [12, 6]);
  for (const [x, y] of [[12 * T + 6, 11 * T + 6], [31 * T + 10, 11 * T + 6], [12 * T + 6, 21 * T + 14], [31 * T + 10, 21 * T + 14], [19 * T + 8, 7 * T], [24 * T + 8, 27 * T], [6 * T, 15 * T - 2], [39 * T, 15 * T - 2]]) lamp(z, x, y);
  const trees = [[2, 4], [6, 2], [12, 3], [15, 5], [29, 4], [33, 3], [38, 5], [42, 9], [2, 10], [3, 21], [2, 30], [6, 31], [15, 28], [17, 31], [27, 30], [29, 26], [39, 31], [42, 22], [42, 29], [41, 12], [9, 6], [26, 6], [36, 8]];
  for (const [tx, ty] of trees) put(z, 'tree', tx * T + 8, ty * T + 12, [12, 6]);
  scatter(z, makeRng(42), 120, (tx, ty) => !paved[ty][tx] && !(paved[ty][tx - 1]) && !(paved[ty][tx + 1]));
  // edges: the forest to the east, the crypt to the south, a rockfall to the north
  z.solids.push({ x: 0, y: 0, w: z.w, h: 2 * T }, { x: 0, y: 0, w: 6, h: z.h }, { x: z.w - 6, y: 0, w: 6, h: 15 * T }, { x: z.w - 6, y: 18 * T, w: 6, h: z.h }, { x: 0, y: z.h - 4, w: z.w, h: 4 });
  exit(z, z.w - 8, 15 * T, 8, 3 * T, 'bosque', 2 * T, 21 * T + 8);
  exit(z, 22 * T - 10, z.h - 16, 20, 14, 'cripta', 213, 210);
  // people
  const w = WORLD.homes;
  npc(z, 'marta', 'Marta, la tabernera', 'v_woman', ...w.marta, 8);
  npc(z, 'bruno', 'Bruno, el herrero', 'v_smith', ...w.bruno, 6, { forge: true });
  npc(z, 'tobias', 'Tobías, el anciano', 'v_oldbroom', ...w.tobias, 12, { sweeps: true });
  npc(z, 'lia', 'Lía', 'v_girl', ...w.lia, 26, { quick: true });
  npc(z, 'capa', '¿...?', 'v_hood', 10 * T + 4, 24 * T + 4, 3);
  // things to read and use
  thing(z, { id: 'pozo', name: 'Inscripción del pozo', x: WELL.x, y: WELL.y + 4, r: 24, use: usePlazaWell });
  thing(z, { id: 'posada', name: 'Puerta de El Jarro Torcido', x: 17 * T - 2, y: 11 * T, rest: 'posada', pages: ['Te sientas junto al fuego de la posada y descansas. Si caes, despertarás aquí.'] });
  thing(z, { id: 'cartelSur', name: 'Poste del camino', x: 23 * T + 12, y: 25 * T + 2, pages: ['Sur: Cripta de la Reina.'] });
  thing(z, { id: 'cartelEste', name: 'Poste del camino', x: 41 * T, y: 15 * T, pages: ['Este: Bosque de las Campanas. Mina del Espejo.'] });
  thing(z, { id: 'cartelNorte', name: 'Poste del camino', x: 19 * T + 4, y: 4 * T + 2, pages: ['Norte: camino cortado por un derrumbe. (Algún día...)'] });
  thing(z, { id: 'cofre', name: 'Cofre viejo', x: 11 * T + 8, y: 28 * T + 4, use: () => openChest('plazaChest', chest, true) });
  return z;
}
function scatter(z, r, n, ok) {
  for (let i = 0; i < n; i++) {
    const tx = Math.floor(r() * z.tw), ty = Math.floor(r() * z.th); if (!ok(tx, ty)) continue;
    const k = ['bush', 'flowers', 'flowers', 'rocks', 'mushrooms', 'stump', 'bush', 'flowers'][Math.floor(r() * 8)], x = tx * T + 8, y = ty * T + 14;
    if (z.solids.some(s => x > s.x - 6 && x < s.x + s.w + 6 && y > s.y - 6 && y < s.y + s.h + 14)) continue;
    put(z, k, x, y, k === 'bush' || k === 'rocks' || k === 'stump' ? [12, 5] : null);
  }
}

// ---- The forest ---------------------------------------------------------------------------------------
const FOREST_PATHS = [[0, 20, 12, 22], [11, 5, 13, 22], [11, 5, 27, 7], [24, 0, 27, 6], [12, 20, 40, 22], [39, 9, 41, 22], [39, 9, 58, 11], [39, 22, 41, 33],
  [11, 22, 13, 35], [11, 34, 36, 36], [46, 35, 57, 37], [56, 11, 58, 37], [39, 3, 41, 9], [24, 3, 41, 5], [13, 27, 16, 29]];
const FOREST_OPEN = [[35, 31, 47, 39], [16, 25, 27, 32], [4, 38, 10, 42], [57, 8, 62, 13]]; // camp, meadow, hidden grove, mine mouth
const FOREST_GATES = { G1: [11, 13, 13, 14], G2: [20, 20, 21, 22], G3: [11, 30, 13, 31], G4: [48, 9, 49, 11], G5: [56, 24, 58, 25], G6: [39, 27, 41, 28], G7: [34, 3, 35, 5] };
const FOREST_SECRET = [6, 35, 10, 37]; // trees that are not trees
function buildBosque() {
  const z = newZone('bosque', 'Bosque de las Campanas', 64, 44, { outdoor: true });
  const kind = []; for (let y = 0; y < z.th; y++) kind.push(new Array(z.tw).fill(0)); // 0 forest, 1 verge, 2 path, 3 water, 4 bridge, 5 open
  const fill = (r, v) => { for (let y = r[1]; y <= r[3]; y++) for (let x = r[0]; x <= r[2]; x++) if (x >= 0 && y >= 0 && x < z.tw && y < z.th) kind[y][x] = Math.max(kind[y][x], v); };
  for (const r of FOREST_PATHS) fill(r, 2);
  for (const r of FOREST_OPEN) fill(r, 5);
  fill(FOREST_SECRET, 5);
  for (let y = 0; y < z.th; y++) for (let x = 30; x <= 32; x++) kind[y][x] = kind[y][x] === 2 ? 4 : 3;
  for (let y = 0; y < z.th; y++) for (let x = 0; x < z.tw; x++) if (kind[y][x] === 0) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const k = (kind[y + dy] || [])[x + dx]; if (k === 2 || k === 5 || k === 4) { kind[y][x] = 1; break; } }
  for (let y = 0; y < z.th; y++) for (let x = 0; x < z.tw; x++) if (kind[y][x] === 1 && (x >= 29 && x <= 33)) kind[y][x] = 3; // no wading round the bridges
  // a lone patch of deep forest in a clearing reads as a glitch: make it verge
  for (let y = 1; y < z.th - 1; y++) for (let x = 1; x < z.tw - 1; x++) if (kind[y][x] === 0 && [[1, 0], [-1, 0], [0, 1], [0, -1]].filter(([dx, dy]) => kind[y + dy][x + dx] !== 0).length >= 3) kind[y][x] = 1;
  z.kind = kind;
  z.grid = kind.map((row, y) => row.map((k, x) => (k === 0 || k === 3) && !(x >= FOREST_SECRET[0] && x <= FOREST_SECRET[2] && y >= FOREST_SECRET[1] && y <= FOREST_SECRET[3]) ? 1 : 0));
  z.groundFn = (g, r) => {
    grassBase(g, z.w, z.h, r);
    surface(g, z.tw, z.th, (x, y) => kind[y][x] === 2 || kind[y][x] === 4, dirt(r), r);
    for (let y = 0; y < z.th; y++) for (let x = 0; x < z.tw; x++) {
      if (kind[y][x] === 3 || kind[y][x] === 4) water(g, x * T, y * T);
      if (kind[y][x] === 4) { g.fillStyle = '#4e3420'; g.fillRect(x * T, y * T + 1, T, T - 2); g.fillStyle = '#8a6038'; for (let i = 0; i < 4; i++) { g.fillRect(x * T + i * 4, y * T + 1 + 2 * F, 4 - 2 * F, T - 2 - 4 * F); g.fillStyle = '#a07448'; g.fillRect(x * T + i * 4, y * T + 1 + 2 * F, F, T - 2 - 4 * F); g.fillStyle = '#8a6038'; } g.fillStyle = '#2a1a10'; g.fillRect(x * T, y * T + 1, T, 2 * F); g.fillRect(x * T, y * T + T - 1 - 2 * F, T, 2 * F); }
      if (kind[y][x] === 0) { g.fillStyle = 'rgba(20,40,18,.55)'; g.fillRect(x * T, y * T, T, T); }
    }
  };
  // trees fill the forest; the hidden grove's way in is drawn with the same trees but they are illusions
  const r = makeRng(1234);
  for (let y = 0; y < z.th; y += 2) for (let x = 0; x < z.tw; x += 2) {
    const tx = x + (r() < 0.5 ? 0 : 1), ty = y + (r() < 0.5 ? 0 : 1); if (tx >= z.tw || ty >= z.th) continue;
    const k = kind[ty][tx], secret = tx >= FOREST_SECRET[0] && tx <= FOREST_SECRET[2] && ty >= FOREST_SECRET[1] && ty <= FOREST_SECRET[3];
    if (k === 0 || secret) { const p = put(z, 'tree', tx * T + 8 + (r() - 0.5) * 8, ty * T + 14, null, { illusion: secret }); if (secret) z.illusions.push(p); }
  }
  scatter(z, makeRng(77), 220, (tx, ty) => kind[ty][tx] === 1 || kind[ty][tx] === 5);
  // the brambles of this life
  for (const g of WORLD.closed) {
    const [x0, y0, x1, y1] = FOREST_GATES[g];
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { z.grid[y][x] = 1; z.props.push({ bramble: true, x: x * T + 8, y: y * T + 15 }); }
    for (let y = y0 - 1; y <= y1 + 1; y++) for (let x = x0 - 1; x <= x1 + 1; x++) if (z.grid[y] && kind[y][x] === 1) z.grid[y][x] = 1;
  }
  // camp, river folk, mine mouth
  put(z, 'campfire', 41 * T, 35 * T + 8, [12, 6]); z.fires.push([41 * T, 35 * T]);
  put(z, 'bench', 43 * T + 8, 36 * T + 8, [22, 6]); put(z, 'barrel', 38 * T, 33 * T + 10, [10, 6]); put(z, 'crate', 39 * T, 33 * T + 12, [10, 6]);
  put(z, 'arch', 60 * T, 11 * T + 12, [20, 10]); z.solids.push({ x: 60 * T - 23, y: 11 * T - 26, w: 12, h: 38 }, { x: 60 * T + 11, y: 11 * T - 26, w: 12, h: 38 });
  put(z, 'torch', 58 * T + 10, 10 * T); put(z, 'torch', 61 * T + 6, 10 * T); z.lamps.push([58 * T + 10, 10 * T - 12], [61 * T + 6, 10 * T - 12]);
  put(z, 'sign', 13 * T + 12, 19 * T + 10, [6, 4]);
  put(z, 'chest', 7 * T, 40 * T, [12, 6], { id: 'groveChest' }); if (P.flags.groveChest) z.props[z.props.length - 1].img = 'chest_open';
  const gch = z.props[z.props.length - 1];
  npc(z, 'nico', 'Nico, el pescador', 'v_fisher', 34 * T + 4, 23 * T + 12, 4);
  npc(z, 'emi', 'Emi, el cazador', 'v_young', 44 * T, 34 * T + 4, 10);
  thing(z, { id: 'campamento', name: 'Hoguera del campamento', x: 41 * T, y: 36 * T, rest: 'campamento', pages: ['Te calientas junto a la hoguera de Emi. Si caes, despertarás aquí.'] });
  thing(z, { id: 'cartelBosque', name: 'Poste del bosque', x: 13 * T + 12, y: 20 * T, pages: ['Norte: el Claro de la Bestia. Este: Mina del Espejo. Sur: campamento.', 'Alguien ha rayado debajo: «las zarzas se mueven cuando nadie mira».'] });
  thing(z, { id: 'cofreBosque', name: 'Cofre cubierto de musgo', x: 7 * T, y: 40 * T + 4, use: () => openChest('groveChest', gch, false) });
  // creatures: each life decides which ones lie about their strength
  const L = WORLD.lies;
  z.enemies.push(makeEnemy('wolf', 36 * T, 21 * T, { lies: L.wolfA }), makeEnemy('wolf', 48 * T, 10 * T + 8, { lies: L.wolfB }));
  z.enemies.push(makeEnemy('bunny', 19 * T, 28 * T, { lies: L.bunnyA }), makeEnemy('bunny', 25 * T, 26 * T, { lies: L.bunnyB }));
  z.enemies.push(makeEnemy('slime', 18 * T, 35 * T), makeEnemy('slime', 26 * T, 35 * T + 8), makeEnemy('slime', 12 * T, 10 * T), makeEnemy('slime', 50 * T, 36 * T));
  z.enemies.push(makeEnemy('stump', 45 * T, 31 * T + 12, { lies: true }), makeEnemy('stump', 57 * T, 20 * T, { lies: true }));
  z.enemies.push(makeEnemy('critter', 22 * T, 29 * T));
  for (const [k, x, y] of [['hierro', 14 * T + 8, 29 * T], ['hierro', 52 * T, 36 * T + 8], ['hierro', 45 * T, 8 * T + 8], ['cristal', 26 * T, 3 * T + 8], ['cristal', 57 * T + 6, 30 * T], ['cristal', 8 * T, 41 * T]]) z.nodes.push(makeNode(k, x, y));
  z.solids.push({ x: 0, y: 0, w: 4, h: z.h });
  exit(z, 0, 20 * T, 6, 3 * T, 'plaza', 42 * T, 16 * T + 8);
  exit(z, 24 * T, 0, 4 * T, 6, 'claro', 213, 214);
  exit(z, 60 * T - 10, 11 * T - 4, 20, 10, 'mina', 4 * T, 17 * T + 8);
  return z;
}

// ---- The mine -----------------------------------------------------------------------------------------
const MINE_ROOMS = [[2, 12, 14, 22], [14, 16, 26, 17], [26, 10, 38, 24], [38, 16, 45, 17], [44, 10, 45, 16], [38, 2, 48, 9]];
const MINE_FAKE = [44, 12, 45, 13]; // a wall that is not a wall
function buildMina() {
  const z = newZone('mina', 'Mina del Espejo', 50, 30, { dark: 0.76 });
  const open = []; for (let y = 0; y < z.th; y++) open.push(new Array(z.tw).fill(false));
  for (const r of MINE_ROOMS) for (let y = r[1]; y <= r[3]; y++) for (let x = r[0]; x <= r[2]; x++) open[y][x] = true;
  for (let y = 16; y <= 18; y++) open[y][1] = open[y][0] = true;
  z.open = open;
  z.grid = open.map((row, y) => row.map((o, x) => (!o && !(x >= MINE_FAKE[0] && x <= MINE_FAKE[2] && y >= MINE_FAKE[1] && y <= MINE_FAKE[3])) ? 1 : 0));
  z.groundFn = (g, r) => {
    g.fillStyle = '#100c14'; g.fillRect(0, 0, z.w, z.h);
    for (let y = 0; y < z.th; y++) for (let x = 0; x < z.tw; x++) {
      const fake = x >= MINE_FAKE[0] && x <= MINE_FAKE[2] && y >= MINE_FAKE[1] && y <= MINE_FAKE[3];
      if (open[y][x] || fake) rockFloor(r)(g, x * T, y * T);
      else if ((open[y + 1] || [])[x] || fake) wallFace(g, x * T, y * T, r);
      else { g.fillStyle = ['#1a141e', '#1e1822', '#16111a'][Math.floor(r() * 3)]; g.fillRect(x * T, y * T, T, T); }
    }
  };
  // the fake wall looks exactly like rock until the lantern shows the truth
  for (let y = MINE_FAKE[1]; y <= MINE_FAKE[3]; y++) for (let x = MINE_FAKE[0]; x <= MINE_FAKE[2]; x++) z.illusions.push({ wall: true, x: x * T + 8, y: y * T + T, tx: x, ty: y });
  // holes you only see with good light
  for (const [x, y] of [[29, 13], [34, 12], [31, 20], [36, 19], [28, 22], [33, 16]]) z.holes.push({ x: x * T + 8, y: y * T + 8, r: 7 });
  put(z, 'campfire', 6 * T, 17 * T + 4, [12, 6]); z.fires.push([6 * T, 17 * T]);
  thing(z, { id: 'hoguera', name: 'Hoguera de la mina', x: 6 * T, y: 17 * T + 10, rest: 'hoguera', pages: ['Las brasas aún calientan. Si caes, despertarás aquí.'] });
  for (const [x, y] of [[3, 12], [13, 12], [27, 10], [37, 10], [39, 2], [47, 2]]) { put(z, 'torch', x * T + 8, y * T + 14); z.lamps.push([x * T + 8, y * T + 2]); }
  put(z, 'skulls', 10 * T, 21 * T + 10); put(z, 'column', 27 * T, 23 * T + 14, [10, 6]); put(z, 'column', 37 * T, 23 * T + 14, [10, 6]); put(z, 'coffin', 12 * T, 13 * T + 12, [26, 8]);
  thing(z, { id: 'insc1', name: 'Grabado en la roca', x: 9 * T, y: 13 * T + 4, pages: ['«Lo que tú haces, él lo hace. Donde tú pisas, él pisa al otro lado del espejo.»'] });
  thing(z, { id: 'insc2', name: 'Grabado en la roca', x: 32 * T, y: 11 * T, pages: ['«Bajo la luz verdadera, el suelo dice la verdad.»'] });
  thing(z, { id: 'insc3', name: 'Grabado en la roca', x: 41 * T, y: 3 * T, pages: ['«Su armadura no se rompe. El suelo, sí.»', '«Y no te quedes quieto: el reflejo se cansa de esperar.»'] });
  // the lantern
  if (!P.gear.lantern) thing(z, { id: 'farol', name: 'Farol en un pedestal', x: 32 * T, y: 17 * T + 8, item: true, use: takeLantern });
  z.pedestal = { x: 32 * T, y: 17 * T + 8 };
  put(z, 'statue', 32 * T, 17 * T + 6, [14, 6], { pedestal: true });
  // the shortcut up into the town well
  thing(z, { id: 'escalera', name: 'Escalera de hierro', x: 40 * T, y: 4 * T, use: () => { if (!P.gear.lantern) return say('Escalera de hierro', null, ['Una escalera sube hacia la oscuridad. Sin luz no ves dónde acaba.']); go('plaza', 22 * T, 18 * T + 6, 'Subes por la escalera... y sales por el pozo de Robleda.'); firstTime('atajoPozo'); } });
  put(z, 'gate', 43 * T, 2 * T + 12, [30, 10]);
  exit(z, 42 * T, 2 * T + 2, 2 * T, 10, 'espejo', 120, 212);
  exit(z, 0, 16 * T, 6, 3 * T, 'bosque', 58 * T, 12 * T + 8);
  z.enemies.push(makeEnemy('skeleton', 11 * T, 18 * T), makeEnemy('bat', 8 * T, 14 * T), makeEnemy('bat', 20 * T, 16 * T + 8));
  z.enemies.push(makeEnemy('skeleton', 30 * T, 15 * T), makeEnemy('skeleton', 35 * T, 21 * T), makeEnemy('bat', 33 * T, 12 * T), makeEnemy('bat', 43 * T, 5 * T), makeEnemy('skeleton', 46 * T, 6 * T));
  for (const [k, x, y] of [['hierro', 4 * T, 21 * T], ['hierro', 25 * T, 17 * T + 6], ['hierro', 37 * T, 13 * T], ['hierro', 47 * T, 8 * T], ['cristal', 27 * T, 11 * T], ['cristal', 39 * T, 8 * T]]) z.nodes.push(makeNode(k, x, y));
  return z;
}

// ---- Boss rooms (one screen each) ---------------------------------------------------------------------
function buildCripta() {
  const z = newZone('cripta', 'Cripta de la Reina', 27, 15, { arena: true, dark: 0.42, bounds: { x0: 20, x1: W - 20, y0: 70, y1: H - 14 } });
  z.floorFx = (t) => { runeCircle(213, 150, 72, 44, t, P.bosses.reina ? 0.2 : 1); const e = fxLoop('runes', 'runes', 213, 168, { px: 2, palette: ['#0c1030', '#1a2460', '#2a3c9a', '#3a64d0', '#5a9cf0', '#8cd0ff', '#c8eeff', '#ffffff'] }); if (e) { e.alpha = P.bosses.reina ? 0.35 : 1; e.glow = P.bosses.reina ? 0.3 : 1; fxDraw(e); } };
  z.airFx = (t) => lightShaft(213, 60, H, 30, t);
  z.groundFn = (g, r) => {
    g.fillStyle = '#16152a'; g.fillRect(0, 0, W, H);
    for (let y = 56; y < H; y += 12) for (let x = ((y / 12) % 2) * 8 - 8; x < W; x += 16) { g.fillStyle = ['#2e3050', '#34365a', '#2a2b48', '#30314f'][Math.floor(r() * 4)]; g.fillRect(x, y, 16 - 2 * F, 12 - 2 * F); g.fillStyle = 'rgba(170,180,255,.12)'; g.fillRect(x, y, 16 - 2 * F, F); g.fillStyle = 'rgba(0,0,20,.28)'; g.fillRect(x, y + 12 - 3 * F, 16 - 2 * F, F); if (r() < 0.12) { g.fillStyle = 'rgba(10,10,30,.5)'; const cx = x + 3 + Math.floor(r() * 8); g.fillRect(cx, y + 3, F, 4); g.fillRect(cx + F, y + 5, F, 2); g.fillRect(cx, y + 6, 3, F); } }
    g.fillStyle = '#211d38'; g.fillRect(0, 0, W, 56); for (let y = 0; y < 56; y += 7) for (let x = ((y / 7) % 2) * 8 - 8; x < W; x += 16) { g.fillStyle = ['#2c2848', '#302c4e', '#28244a'][Math.floor(r() * 3)]; g.fillRect(x, y, 16 - 2 * F, 7 - 2 * F); g.fillStyle = 'rgba(170,170,255,.09)'; g.fillRect(x, y, 16 - 2 * F, F); }
    for (const ax of [60, 140, 286, 366]) { g.fillStyle = '#0c0912'; g.fillRect(ax - 14, 18, 28, 38); g.beginPath(); g.arc(ax, 18, 14, Math.PI, 0); g.fill(); }
    g.fillStyle = '#4b4066'; g.fillRect(0, 56, W, 2);
    for (let i = 0; i < 4; i++) { g.fillStyle = i % 2 ? '#3a3248' : '#443a54'; g.fillRect(193 - i * 2, H - 12 + i * 3, 40 + i * 4, 3); }
  };
  put(z, 'throne', 213, 62); put(z, 'banner', 100, 50); put(z, 'banner', 326, 50); put(z, 'column', 30, 112, [10, 6]); put(z, 'column', 396, 112, [10, 6]); put(z, 'column', 30, 214, [10, 6]); put(z, 'column', 396, 214, [10, 6]);
  put(z, 'coffin', 160, 70); put(z, 'coffin_open', 266, 70); put(z, 'skulls', 40, 230); put(z, 'skulls', 390, 150); put(z, 'tomb', 380, 236);
  for (const [x, y] of [[60, 40], [140, 40], [286, 40], [366, 40]]) { put(z, 'torch', x, y); z.lamps.push([x, y - 12]); }
  put(z, 'campfire', 170, H - 10); z.fires.push([170, H - 16]);
  thing(z, { id: 'fogata', name: 'Fogata', x: 170, y: H - 12, rest: 'fogata', pages: ['Te calientas junto al fuego. Si caes, despertarás aquí.'] });
  exit(z, 193, H - 6, 40, 6, 'plaza', 22 * T, 29 * T);
  return z;
}
function buildClaro() {
  const z = newZone('claro', 'Claro de la Bestia', 27, 15, { arena: true, outdoor: true, bounds: { x0: 24, x1: W - 24, y0: 52, y1: H - 12 } });
  z.groundFn = (g, r) => {
    grassBase(g, W, H, r); g.fillStyle = 'rgba(20,40,18,.55)'; g.fillRect(0, 0, W, 40); g.fillRect(0, 0, 20, H); g.fillRect(W - 20, 0, 20, H);
    // the trodden way in, and the beast's den: flattened, darker grass in a ring
    for (let i = 0; i < 60; i++) { const y = H - i * 1.6, x = 213 + Math.sin(i * 0.25) * 6; g.fillStyle = i % 3 ? '#7a6040' : '#8a6c48'; g.beginPath(); g.ellipse(x + (r() - 0.5) * 6, y, 8 - i * 0.08, 3, 0, 0, 6.29); g.fill(); }
    for (let i = 0; i < 260; i++) { const a = r() * 6.29, d = 40 + r() * 34; g.fillStyle = r() < 0.5 ? '#3e5a26' : '#4a5a2a'; g.fillRect(snap(213 + Math.cos(a) * d * 1.5), snap(146 + Math.sin(a) * d * 0.75), 3, 2 * F); }
    for (let i = 0; i < 400; i++) { const x = 24 + r() * (W - 48), y = 50 + r() * (H - 60); g.fillStyle = r() < 0.5 ? '#6f9a42' : '#3f6226'; g.fillRect(snap(x), snap(y), F, 2 + Math.floor(r() * 2)); g.fillRect(snap(x) + F, snap(y) + F, F, 1 + Math.floor(r() * 2)); }
  };
  for (let x = 0; x < W + 40; x += 34) put(z, 'tree', x, 44 + (x % 3) * 3);
  for (let y = 70; y < H; y += 40) { put(z, 'tree', 8, y); put(z, 'tree', W - 8, y); }
  put(z, 'bush', 120, 150, [12, 5]); put(z, 'rocks', 300, 120, [12, 5]); put(z, 'flowers', 200, 90); put(z, 'mushrooms', 250, 200); put(z, 'stump', 150, 205, [12, 5]);
  const dr = makeRng(909);
  for (let i = 0; i < 40; i++) {
    const x = 36 + dr() * (W - 72), y = 70 + dr() * (H - 90);
    if (Math.hypot((x - 213) / 1.5, y - 146) < 70 || BELL_POSTS.some(([bx, by]) => Math.hypot(x - bx, y - by) < 28) || Math.abs(x - 213) < 16 && y > 190) continue;
    const k = ['flowers', 'flowers', 'mushrooms', 'bush', 'rocks', 'flowers'][Math.floor(dr() * 6)];
    put(z, k, x, y, k === 'bush' || k === 'rocks' ? [12, 5] : null);
  }
  put(z, 'skulls', 286, 176); put(z, 'skulls', 140, 112);
  exit(z, 196, H - 6, 34, 6, 'bosque', 25 * T + 8, 2 * T);
  return z;
}
function buildEspejo() {
  const z = newZone('espejo', 'Sala del Espejo', 27, 15, { arena: true, dark: 0.62, bounds: { x0: 26, x1: W - 26, y0: 74, y1: H - 16 } });
  z.groundFn = (g, r) => {
    g.fillStyle = '#100c14'; g.fillRect(0, 0, W, H);
    for (let y = 60; y < H; y += 12) for (let x = 0; x < W; x += 16) { g.fillStyle = ['#2c2a36', '#302e3a', '#28262f'][Math.floor(r() * 3)]; g.fillRect(x, y, 16 - 2 * F, 12 - 2 * F); g.fillStyle = 'rgba(200,220,255,.07)'; g.fillRect(x, y, 16 - 2 * F, F); }
    g.fillStyle = '#1e1a26'; g.fillRect(0, 0, W, 60); for (let y = 0; y < 60; y += 7) for (let x = ((y / 7) % 2) * 8; x < W; x += 16) { g.fillStyle = '#28222f'; g.fillRect(x, y, 16 - 2 * F, 7 - 2 * F); }
    g.fillStyle = '#3a3a4a'; g.fillRect(0, 60, W, 2);
  };
  z.floorFx = (t) => { ctx.save(); ctx.globalCompositeOperation = 'lighter'; for (let i = 0; i < 26; i++) { const r = makeRng(i * 31 + 7), x = 30 + r() * 366, y = 70 + r() * 150, a = 0.12 + 0.12 * Math.sin(t * 1.5 + i); ctx.fillStyle = `rgba(150,190,255,${a})`; ctx.fillRect(Math.round(x), Math.round(y), 6, 1); } ctx.restore(); glow(213, 150, 60, '120,160,255', 0.08 + 0.03 * Math.sin(t)); };
  put(z, 'statue', 60, 64); put(z, 'statue', 366, 64, null, { flip: true }); put(z, 'column', 140, 70); put(z, 'column', 286, 70);
  for (const [x, y] of [[100, 44], [326, 44]]) { put(z, 'torch', x, y); z.lamps.push([x, y - 12]); }
  put(z, 'gate', 120, H - 2);
  exit(z, 104, H - 8, 32, 8, 'mina', 43 * T, 4 * T + 8);
  return z;
}
const BUILD = { plaza: buildPlaza, bosque: buildBosque, mina: buildMina, cripta: buildCripta, claro: buildClaro, espejo: buildEspejo };
function makeZone(id) {
  const z = BUILD[id]();
  if (!groundCache[id]) groundCache[id] = fineGround(z, id);
  z.ground = groundCache[id]; z.wallTile = groundCache[id + '_wall'];
  buildMapPicture(z);
  z.cw = Math.ceil(z.w / 8); z.ch = Math.ceil(z.h / 8);
  const saved = P.maps[id]; z.fog = new Uint8Array(z.cw * z.ch);
  if (saved && saved.length === z.fog.length) for (let i = 0; i < saved.length; i++) z.fog[i] = saved.charCodeAt(i) - 48;
  return z;
}
function syncFog() { if (Z && Z.fog) { let s = ''; for (let i = 0; i < Z.fog.length; i++) s += String.fromCharCode(48 + Z.fog[i]); P.maps[Z.id] = s; } }

/**
 * The ground is drawn ART times finer than the world: the zone's own painter works in world units on a
 * scaled canvas, then a fine pass breaks every big block into small pixels (grain, and blades on grass)
 * so the floor has the same pixel size as the characters standing on it.
 */
function fineGround(z, id) {
  const c = document.createElement('canvas'); c.width = z.w * ART; c.height = z.h * ART; const g = c.getContext('2d');
  g.imageSmoothingEnabled = false; g.scale(ART, ART); z.groundFn(g, makeRng(77 + id.length));
  const d = g.getImageData(0, 0, c.width, c.height), a = d.data, r = makeRng(991 + id.length), cw = c.width, n = cw * c.height;
  grain(a, n, r);
  if (z.outdoor) for (let i = 0; i < n / 40; i++) {
    const p = Math.floor(r() * n), j = p * 4, R = a[j], G = a[j + 1], B = a[j + 2]; if (!(G > R + 8 && G > B + 8)) continue;
    const len = 2 + Math.floor(r() * 3), lit = r() < 0.5 ? 1.25 : 0.72;
    for (let y = 0; y < len; y++) { const q = (p - y * cw) * 4; if (q < 0) break; a[q] = R * lit; a[q + 1] = G * lit; a[q + 2] = B * lit; }
  }
  g.putImageData(d, 0, 0);
  if (id === 'mina') { const t = document.createElement('canvas'); t.width = t.height = T * ART; const tg = t.getContext('2d'); tg.scale(ART, ART); wallFace(tg, 0, 0); const td = tg.getImageData(0, 0, t.width, t.height); grain(td.data, t.width * t.height, makeRng(5)); tg.putImageData(td, 0, 0); groundCache.mina_wall = t; }
  return c;
}
/** Fine grain: a third of the art pixels a little darker or lighter. */
function grain(a, n, r) { for (let i = 0; i < n; i++) { const k = r(); if (k > 0.34) continue; const f = k < 0.17 ? 0.9 : 1.09, j = i * 4; a[j] *= f; a[j + 1] *= f; a[j + 2] *= f; } }
/** A picture of the zone for the map: ground plus houses, trees, rocks and brambles (no people, no secrets). */
const mapCache = {};
function buildMapPicture(z) {
  const c = document.createElement('canvas'); c.width = z.w; c.height = z.h; const g = c.getContext('2d');
  g.imageSmoothingEnabled = true; g.drawImage(z.ground, 0, 0, z.w, z.h);
  const props = [...z.props].sort((a, b) => a.y - b.y);
  for (const p of props) {
    if (p.bramble) { g.fillStyle = '#2e4a1c'; g.beginPath(); g.ellipse(p.x, p.y - 6, 9, 7, 0, 0, 6.29); g.fill(); g.fillStyle = '#7a2a2a'; g.fillRect(p.x - 1, p.y - 8, 2, 2); continue; }
    const im = IMG[p.img]; if (!im || !im.width) continue;
    const [iw, ih] = isize(p.img), dx = Math.round(p.x - iw / 2), dy = Math.round(p.y - ih);
    if (p.flip) { g.save(); g.translate(dx + iw, dy); g.scale(-1, 1); g.drawImage(im, 0, 0, iw, ih); g.restore(); } else g.drawImage(im, dx, dy, iw, ih);
  }
  for (const il of z.illusions) if (il.wall) { g.fillStyle = '#2a2230'; g.fillRect(il.x - 8, il.y - 16, 16, 16); }
  mapCache[z.id] = c;
}
