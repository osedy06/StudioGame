// PROTOTYPE - NOT FOR PRODUCTION
// The plaza: three heights joined by stairs, real 3D houses dressed with Edu's drawings, and the
// one height function that the hero's feet and the creature's claws both read.
const scene = new THREE.Scene(), W = { solids: [], floors: [], boards: [], pillars: [], crates: [], lamps: [], bounds: { x0: -14.4, x1: 14.4, z0: -9.2, z1: 11.6 } };
const PX = 64, HI = 2.4, MID = 1.2; // art pixels per metre; the two upper heights
const floor = (x0, x1, z0, z1, y) => { const f = { x0, x1, z0, z1, y }; W.floors.push(f); return f; };
function groundAt(x, z) { let y = 0; for (const f of W.floors) if (x >= f.x0 && x <= f.x1 && z >= f.z0 && z <= f.z1 && f.y > y) y = f.y; return y; }

function paintGround(x0, z0, w, h, stones, extra) {
  const [c, x] = canvas(w * PX, h * PX), P = (n, w2, h2) => { const [k, q] = canvas(w2 || IMG[n].width, h2 || IMG[n].height); q.drawImage(IMG[n], 0, 0, k.width, k.height); return x.createPattern(k, 'repeat'); };
  x.fillStyle = P('grass'); x.fillRect(0, 0, c.width, c.height);
  const S = 4, shape = (r, grow) => { x.beginPath(); for (let j = 0; j < c.height; j += S) for (let i = 0; i < c.width; i += S) { const wx = x0 + i / PX, wz = z0 + j / PX, n = (Math.sin(wx * 3.1 + wz * 1.7) + Math.sin(wx * 1.3 - wz * 4.3) + Math.sin((wx + wz) * 9)) * .07 + ((i * 7 + j * 13) % 16 === 0 ? .1 : 0); if (r(wx, wz) + n < grow) x.rect(i, j, S, S); } };
  shape(stones, .32); x.fillStyle = '#3c5a26'; x.fill(); shape(stones, .22); x.fillStyle = P('dirt'); x.fill(); shape(stones, 0); x.fillStyle = P('cobble'); x.fill();
  for (let i = 0; i < 26; i++) { const a = rr(0, c.width), b = rr(0, c.height), r = rr(60, 220), g = x.createRadialGradient(a, b, 0, a, b, r), d = i % 2; g.addColorStop(0, d ? 'rgba(30,20,50,.16)' : 'rgba(255,225,150,.10)'); g.addColorStop(1, 'rgba(0,0,0,0)'); x.fillStyle = g; x.fillRect(a - r, b - r, r * 2, r * 2); }
  if (extra) extra(x, (wx, wz) => [(wx - x0) * PX, (wz - z0) * PX]);
  const t = setup(new THREE.CanvasTexture(c)), m = sharp(new THREE.MeshLambertMaterial({ map: t, normalMap: relief(c, 2.6, false) }));
  return m;
}
const box2 = (x0, x1, z0, z1) => (x, z) => Math.max(x0 - x, x - x1, z0 - z, z - z1), union = (...f) => (x, z) => Math.min(...f.map(g => g(x, z)));
function darkEdge(x, a, b, w, h) { const g = x.createLinearGradient(a, b, a, b + h); g.addColorStop(0, 'rgba(18,10,34,.55)'); g.addColorStop(1, 'rgba(18,10,34,0)'); x.fillStyle = g; x.fillRect(a, b, w, h); }

const TILE = { wall: [248 / 88, 134 / 88], cap: [248 / 88, 38 / 88], flag: [248 / 88, 40 / 88], cliff: [122 / 64, 120 / 64], plank: [132 / 88, 24 / 88], slate: [358 / 64, 230 / 64], thatch: [198 / 64, 174 / 64] };
const facing = { s: (x0, x1, z) => [[x0, z], [x1, z]], n: (x0, x1, z) => [[x1, z], [x0, z]], e: (z0, z1, x) => [[x, z1], [x, z0]], w: (z0, z1, x) => [[x, z0], [x, z1]] };
function wall(b, n, [p, q], y0, y1) { const [tw, th] = TILE[n], L = Math.hypot(q[0] - p[0], q[1] - p[1]), o = (p[0] + p[1]) / tw % 1; b.quad([p[0], y0, p[1]], [q[0], y0, q[1]], [q[0], y1, q[1]], [p[0], y1, p[1]], o, -(y1 - y0) / th, o + L / tw, 0); }
function topFace(b, n, x0, x1, z0, z1, y) { const [tw, th] = TILE[n]; b.quad([x0, y, z1], [x1, y, z1], [x1, y, z0], [x0, y, z0], x0 / tw, -z1 / th, x1 / tw, -z0 / th); }
function block(b, side, topB, x0, x1, z0, z1, y0, y1) { wall(b, side, facing.s(x0, x1, z1), y0, y1); wall(b, side, facing.n(x0, x1, z0), y0, y1); wall(b, side, facing.e(z0, z1, x1), y0, y1); wall(b, side, facing.w(z0, z1, x0), y0, y1); topFace(topB, 'flag', x0, x1, z0, z1, y1); }

function terrain() {
  const cap = new Build(), wal = new Build(), flg = new Build(), edge = (dir, a, b, at, y) => { const o = .1, f = facing[dir]; const at2 = at + (dir === 's' || dir === 'e' ? o : -o); wall(cap, 'cap', f(a, b, at2), y - .34, y + .05);
    if (dir === 's') topFace(flg, 'flag', a, b, at - .35, at2, y + .05); else if (dir === 'e') topFace(flg, 'flag', at - .35, at2, a, b, y + .05); };
  // lower plaza
  const low = paintGround(-22, -3, 44, 20, union(box2(-8.6, 9, -3, 9.6), box2(-2.2, 2.2, 6, 18), box2(6, 23, 3.4, 6.4)), (x, q) => {
    let [a, b] = q(-22, -3); darkEdge(x, a, b, 44 * PX, 60); [a, b] = q(-15, 4); darkEdge(x, a, b, 6 * PX, 50); });
  new Build().quad([-22, 0, 17], [22, 0, 17], [22, 0, -3], [-22, 0, -3]).mesh(low, scene, false);
  // upper terrace
  floor(-22, 22, -30, -3, HI);
  const up = paintGround(-22, -21, 44, 18, union(box2(-13.5, 12.6, -9.6, -3), box2(-.4, 2.8, -22, -5)), (x, q) => { const [a, b] = q(-22, -10.6); darkEdge(x, a, b, 44 * PX, 50); });
  new Build().quad([-22, HI, -3], [22, HI, -3], [22, HI, -21], [-22, HI, -21]).mesh(up, scene, false);
  wall(wal, 'wall', facing.s(-22, 22, -3), 0, HI);
  edge('s', -22, -14.2, -3, HI); edge('s', -11, -3, -3, HI); edge('s', 3, 22, -3, HI);
  // middle terrace on the left
  floor(-22, -9, -3, 4, MID);
  const md = paintGround(-22, -3, 13, 7, box2(-14.6, -9, -3, 3.2), (x, q) => { const [a, b] = q(-22, -3); darkEdge(x, a, b, 13 * PX, 50); });
  new Build().quad([-22, MID, 4], [-9, MID, 4], [-9, MID, -3], [-22, MID, -3]).mesh(md, scene, false);
  wall(wal, 'wall', facing.s(-22, -9, 4), 0, MID); wall(wal, 'wall', facing.e(-3, 4, -9), 0, MID); edge('s', -22, -8.9, 4, MID); edge('e', 2.4, 4, -9, MID); edge('e', -3, -1.8, -9, MID);
  // stairs: every step is its own floor, so feet land on each one
  const step = (x0, x1, z0, z1, y) => { floor(x0, x1, z0, z1, y); block(cap, 'cap', flg, x0, x1, z0, z1, Math.max(0, y - .43), y); };
  for (let i = 0; i < 9; i++) step(-3, 3, -3.05, -3 + (9 - i) * .52, (i + 1) * .24);
  for (let i = 0; i < 4; i++) step(-9.05, -9 + (4 - i) * .46, -1.8, 2.4, (i + 1) * .24);
  for (let i = 0; i < 4; i++) step(-14.2, -11, -3.05, -3 + (4 - i) * .46, MID + (i + 1) * .24);
  for (const s of [-1, 1]) { const x0 = s > 0 ? 3 : -3.55; for (let i = 0; i < 3; i++) { const y = 2.75 - i * .8, z1 = -3 + (i + 1) * 1.62; floor(x0, x0 + .55, z1 - 1.64, z1, y); block(wal, 'wall', flg, x0, x0 + .55, z1 - 1.64, z1, 0, y); wall(cap, 'cap', facing.s(x0 - .05, x0 + .6, z1 + .04), y - .25, y + .02); } }
  // broken ground on the right: slabs at uneven heights, made for the creature to climb over
  for (const [x, z, w, d, y] of [[9.2, -1.6, 2.1, 1.7, .45], [10.9, -2, 2, 2, 1.05], [12.6, -1.7, 2.2, 2.4, 1.65], [10.4, .2, 1.9, 1.5, .7], [12.3, .6, 1.7, 1.5, 1.1], [9, .9, 1.2, 1.1, .28], [11.3, 1.9, 1.5, 1.2, .42], [13.3, 2, 1.3, 1.1, .6]]) { floor(x - w / 2, x + w / 2, z - d / 2, z + d / 2, y); block(wal, 'wall', flg, x - w / 2, x + w / 2, z - d / 2, z + d / 2, 0, y); }
  cap.mesh(mat('cap'), scene); wal.mesh(mat('wall'), scene); flg.mesh(mat('flag'), scene);
}

// ---- Houses: Edu's fronts folded into real walls, gables and roofs ----------------------------------
function house(o) {
  const g = new THREE.Group(); g.position.set(o.x, o.y, o.z); scene.add(g); const s = o.scale / 64, M = IMG[o.main], N = IMG[o.wing], S = IMG[o.side];
  const wm = M.width * s * (o.stretch || 1), hm = M.height * s, ww = N.width * s, D = o.depth, P = 1.3, x0 = 0, x1 = wm, wx0 = -ww, eave = o.eave * N.height * s, hw = N.height * s, ridge = hm + D * .5 * 1.05, ax = wx0 + o.apex * ww;
  new Build().quad([x0, 0, 0], [x1, 0, 0], [x1, hm, 0], [x0, hm, 0], 0, 0, o.stretch || 1, 1).mesh(mat(o.main), g);
  const we = hw - eave, W1 = mat(o.wing);
  new Build().quad([wx0, 0, P], [0, 0, P], [0, we, P], [wx0, we, P], 0, 0, 1, we / hw).tri([wx0, we, P], [0, we, P], [ax, hw, P], [0, we / hw], [1, we / hw], [o.apex, 1]).mesh(W1, g);
  const sd = new Build().quad([x1, 0, 0], [x1, 0, -D], [x1, hm, -D], [x1, hm, 0]).quad([0, 0, P], [0, 0, 0], [0, we, 0], [0, we, P], 0, 0, .3, 1).quad([wx0, 0, -D], [wx0, 0, P], [wx0, we, P], [wx0, we, -D]);
  sd.tri([x1, hm, 0], [x1, hm, -D], [x1, ridge, -D / 2], [0, .55], [1, .55], [.5, 1]); sd.mesh(mat(o.side), g);
  const rf = new Build(), [tw, th] = TILE[o.roof], O = .45, T = .16;
  const slab = (a, b, c, d) => { // two-sided slope with a visible thick edge
    const U = Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]) / tw, V = Math.hypot(d[0] - a[0], d[1] - a[1], d[2] - a[2]) / th, up = p => [p[0], p[1] + T, p[2]];
    rf.quad(up(a), up(b), up(c), up(d), 0, 0, U, V).quad(b, a, d, c, 0, 0, U, V).quad(a, b, up(b), up(a), 0, 0, U, .09).quad(b, c, up(c), up(b), 0, 0, V, .09).quad(d, a, up(a), up(d), 0, 0, V, .09); };
  const k = (ridge - hm) / (D / 2); slab([wx0 + .2, hm - O * k, O], [x1 + O, hm - O * k, O], [x1 + O, ridge, -D / 2], [wx0 + .2, ridge, -D / 2]); slab([x1 + O, hm - O * k, -D - O], [wx0 + .2, hm - O * k, -D - O], [wx0 + .2, ridge, -D / 2], [x1 + O, ridge, -D / 2]);
  const kl = (hw - we) / (ax - wx0), kr = (hw - we) / -ax, F = P + .35, R = -D / 2;
  slab([wx0 - O, we - O * kl, R], [wx0 - O, we - O * kl, F], [ax, hw, F], [ax, hw, R]); slab([O, we - O * kr, F], [O, we - O * kr, R], [ax, hw, R], [ax, hw, F]);
  rf.mesh(mat(o.roof, true), g);
  if (o.chimney) { const c = new Build(), t = new Build(), cx = x1 * .6, cz = -D * .3; block(c, 'wall', t, cx - .5, cx + .5, cz - .45, cz + .45, hm, ridge + 1); c.mesh(mat('wall'), g); t.mesh(mat('flag'), g); W.chimney = v3(o.x + cx, o.y + ridge + 1, o.z + cz); }
  W.solids.push({ x0: o.x + wx0, x1: o.x, z0: o.z - D, z1: o.z + P }, { x0: o.x, x1: o.x + x1, z0: o.z - D, z1: o.z });
  // lit windows: only the glass of the drawing glows
  if (o.glow) for (const [n, ...wins] of o.glow) { const i = IMG[n], [c, x] = canvas(i.width, i.height); x.drawImage(i, 0, 0); const im = x.getImageData(0, 0, c.width, c.height), d = im.data, q = new Uint8ClampedArray(d.length); for (let k = 3; k < q.length; k += 4) q[k] = 255;
    for (const [a, b, e, f] of wins) for (let v = b; v < f; v++) for (let u = a; u < e; u++) { const k = (v * c.width + u) * 4; if (d[k + 2] >= d[k] - 6) { const l = .55 + .45 * (1 - (v - b) / (f - b)); q[k] = 255 * l; q[k + 1] = 168 * l; q[k + 2] = 70 * l; } } x.putImageData(new ImageData(q, c.width, c.height), 0, 0); Object.assign(mat(n), { emissiveMap: setup(new THREE.CanvasTexture(c)), emissive: new THREE.Color(1.5, 1.5, 1.5) }); (W.glass = W.glass || []).push(mat(n)); }
}

// ---- Drawings that stand up in the 3D world and turn to the camera ------------------------------------
function board(name, x, z, h, o = {}) {
  const t = TEX['b_' + name] || (TEX['b_' + name] = bled(IMG[name])), n = TEX['n_' + name] || (TEX['n_' + name] = roundNormals(t.userData.c)), w = h * t.userData.w / t.userData.h;
  const m = MATS['b_' + name] || (MATS['b_' + name] = sharp(new THREE.MeshLambertMaterial({ map: t, normalMap: n, alphaTest: .5, alphaToCoverage: true, side: THREE.DoubleSide })));
  const o3 = new THREE.Mesh(new THREE.PlaneGeometry(w, h * 1.12).translate((o.dx || 0) * w, h * .56 - .04, 0), m); o3.position.set(x, o.y ?? groundAt(x, z), z); o3.castShadow = true; o3.receiveShadow = false; scene.add(o3); W.boards.push(o3);
  if (o.r) W.solids.push({ x, z, r: o.r }); return o3;
}
function lamp(x, z) { board('lamp', x, z, 3.3, { r: .22, dx: .22 }); const y = groundAt(x, z), l = new THREE.PointLight(0xffb264, 12, 9, 1.6); l.position.set(x + .75, y + 2.3, z + 1.3); scene.add(l); W.lamps.push(l); }

function barrelMesh() {
  const [c, x] = canvas(96, 48); x.drawImage(IMG.plank, 0, 0, 96, 48); for (let i = 0; i < 12; i++) { x.fillStyle = i % 2 ? '#8a5a2e' : '#a06a38'; x.globalAlpha = .55; x.fillRect(i * 8, 0, 8, 48); x.globalAlpha = 1; x.fillStyle = '#4a2c18'; x.fillRect(i * 8, 0, 1, 48); } for (const y of [7, 36]) { x.fillStyle = '#3b3c46'; x.fillRect(0, y, 96, 6); x.fillStyle = '#7a7c8a'; x.fillRect(0, y, 96, 1); }
  const pts = [[.001, 0], [.3, 0], [.37, .25], [.4, .48], [.37, .71], [.3, .96], [.28, .96], [.27, .88], [.001, .88]].map(p => new THREE.Vector2(...p)); return new THREE.Mesh(new THREE.LatheGeometry(pts, 14), sharp(new THREE.MeshLambertMaterial({ map: setup(new THREE.CanvasTexture(c)) })));
}
function crateMesh() {
  const [c, x] = canvas(48, 48); for (let i = 0; i < 4; i++) { x.drawImage(IMG.plank, 0, 0, 100, 24, 0, i * 12, 48, 12); x.fillStyle = '#4a2c18'; x.fillRect(0, i * 12, 48, 1); }
  x.fillStyle = '#5c3a1e'; x.fillRect(0, 0, 48, 7); x.fillRect(0, 41, 48, 7); x.fillRect(0, 0, 7, 48); x.fillRect(41, 0, 7, 48); x.fillStyle = '#b57c44'; x.fillRect(1, 1, 46, 4); x.fillRect(1, 42, 46, 4); x.fillRect(1, 1, 4, 46); x.fillRect(42, 1, 4, 46); x.save(); x.translate(24, 24); x.rotate(.785); x.fillStyle = '#5c3a1e'; x.fillRect(-26, -4, 52, 8); x.fillStyle = '#a87038'; x.fillRect(-24, -3, 48, 5); x.restore();
  return new THREE.Mesh(new THREE.BoxGeometry(.85, .85, .85).translate(0, .425, 0), sharp(new THREE.MeshLambertMaterial({ map: setup(new THREE.CanvasTexture(c)) })));
}
function props() {
  const B = barrelMesh(), K = crateMesh(), put = (src, x, z, a) => { const m = src.clone(); m.position.set(x, groundAt(x, z), z); m.rotation.y = a; m.castShadow = m.receiveShadow = true; scene.add(m); const s = { x, z, r: .42 }; W.solids.push(s); W.crates.push({ m, s, x, z, alive: true, wood: true }); };
  for (const [x, z, a] of [[-6.6, 8.4, .2], [-7.5, 8.9, .8], [7.6, 1.9, .4], [-8, -4.1, .3], [6.6, 9.2, .5]]) put(K, x, z, a); for (const [x, z] of [[-7.2, 7.4], [8, 2.9], [7.3, 8.6], [-3.6, -8.9], [-2.7, -9.1], [-13, 2.6]]) put(B, x, z, x);
  // stone pillars: the creature's charge breaks them, and the stump stays as uneven ground
  for (const [x, z] of [[-5.6, 3.6], [5.6, 3.4], [-4.4, 9.2], [4.6, 9]]) {
    const g = new THREE.Group(), w = new Build(), c = new Build(), t = new Build(); block(c, 'cap', t, -.62, .62, -.62, .62, 0, .4); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.2832, b = (i + 1) / 8 * 6.2832, r = .43, p = q => [Math.sin(q) * r, Math.cos(q) * r]; wall(w, 'wall', [p(a), p(b)], .4, 3.1); } block(c, 'cap', t, -.56, .56, -.56, .56, 3.1, 3.5);
    w.mesh(mat('wall'), g); c.mesh(mat('cap'), g); t.mesh(mat('flag'), g); g.position.set(x, 0, z); scene.add(g); const s = { x, z, r: .62 }; W.solids.push(s); W.pillars.push({ m: g, s, x, z, alive: true });
    const bowl = new THREE.Mesh(new THREE.CylinderGeometry(.42, .2, .3, 8), new THREE.MeshLambertMaterial({ color: 0x3a3a48 })); bowl.position.y = 3.65; bowl.castShadow = true; g.add(bowl); W.fires = W.fires || []; W.fires.push({ p: v3(x, 3.85, z), pillar: W.pillars[W.pillars.length - 1] });
  }
  // well: stone ring, water and a little roof
  const wx = 8.2, wz = -7.4, w = new Build(), c = new Build(), t = new Build(), g = new THREE.Group(); for (let i = 0; i < 10; i++) { const p = (q, r) => [Math.sin(q * .6283) * r, Math.cos(q * .6283) * r]; wall(w, 'wall', [p(i, 1), p(i + 1, 1)], 0, .8); wall(w, 'wall', [p(i + 1, .74), p(i, .74)], .2, .8); const [a, b] = p(i, 1.07), [d, e] = p(i + 1, 1.07), [f, h] = p(i + 1, .72), [k, l] = p(i, .72); c.quad([a, .86, b], [d, .86, e], [f, .86, h], [k, .86, l], i * .25, 0, i * .25 + .25, 1); wall(c, 'cap', [[a, b], [d, e]], .62, .86); }
  w.mesh(mat('wall'), g); c.mesh(mat('cap'), g); const wat = new THREE.Mesh(new THREE.CircleGeometry(.76, 10).rotateX(-Math.PI / 2), mat('water')); wat.position.y = .55; g.add(wat);
  const pl = mat('plank'); for (const s of [-1, 1]) { const p = new THREE.Mesh(new THREE.BoxGeometry(.16, 2.3, .16), pl); p.position.set(s * .95, 1.15, 0); p.castShadow = true; g.add(p); } const rf = new Build(); for (const s of [-1, 1]) { const a = [-1.2 * s, 1.95, .8 * s], b = [1.2 * s, 1.95, .8 * s], d = [1.2 * s, 2.9, 0], e = [-1.2 * s, 2.9, 0]; rf.quad(a, b, d, e, 0, 0, .42, .26).quad(b, a, e, d, 0, 0, .42, .26); } rf.mesh(mat('slate', true), g);
  g.position.set(wx, HI, wz); scene.add(g); W.solids.push({ x: wx, z: wz, r: 1.15 });
}
function plants() {
  for (const [x, z, h] of [[-17.5, -4.6, 6], [17, -5, 6.4], [16.6, 1, 5.6], [17.5, 8, 6.2], [-17, 1.5, 5.2], [-16.8, 8, 6], [15.8, -13, 7], [-20, -10, 7], [4.4, -15, 6.6], [-2.6, -17, 6.4], [19.6, 4.5, 6]]) board('tree', x, z, h);
  for (const [x, z, h] of [[-15.6, 5.5, 1.5], [-15.8, 10.6, 1.7], [15.7, 10.4, 1.6], [15.4, 3.6, 1.3], [-12, 5, 1.2], [15.6, -3.8, 1.4], [-10.4, 12.9, 1.5], [10.6, 12.9, 1.6], [-5, 13.2, 1.3], [5.5, 13.1, 1.4], [13.8, 12.6, 1.5], [-14, 12.8, 1.4], [13.7, -8.7, 1.4], [-15.2, -8.4, 1.5]]) board('bush', x, z, h);
  for (const [x, z] of [[-11, 6.8], [11.6, 9], [-13.2, 9.4], [12.8, 6.9], [3.9, 12.4], [-3.4, 12.2], [14, -4.2]]) board('flowers', x, z, .85); board('mushrooms', 14.2, 7.8, .6); board('sign', 3.2, 11.3, 1.7, { r: .2 }); board('bench', -5.2, -4.4, 1.35, { r: .55 }); board('stall', 12, -5.6, 3.1, { r: 1.05 });
  W.folk = [board('v_woman', -5.4, -7.2, 1.72, { r: .35 }), board('v_oldbroom', 3.7, -8.6, 1.75, { r: .35 }), board('v_smith', 10.6, -8.8, 1.86, { r: .35 })];
  lamp(-10.2, -4); lamp(8.4, -3.9); lamp(-9.8, 5); lamp(9.2, 7.4);
  // grass blades: thousands of small sharp strokes that bend with the wind and when someone passes
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-.09, 0, 0, .02, 0, 0, -.12, .34, 0, -.03, 0, 0, .06, 0, 0, .02, .46, 0, .03, 0, 0, .12, 0, 0, .15, .3, 0], 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(Array(9).fill([0, 1, .3]).flat(), 3));
  W.wind = { value: 0 }; W.push = { value: [v3(), v3()] };
  const m = new THREE.MeshLambertMaterial({ side: THREE.DoubleSide }); m.onBeforeCompile = s => { s.uniforms.wind = W.wind; s.uniforms.push = W.push; s.vertexShader = 'uniform float wind; uniform vec3 push[2];\n' + s.vertexShader.replace('#include <project_vertex>', `
    vec4 wp = modelMatrix * instanceMatrix * vec4(transformed, 1.); float k = position.y * 2.2; wp.x += k * .13 * sin(wind * 2.1 + wp.x * .7 + wp.z * .5) + k * .05 * sin(wind * 5.3 + wp.x * 3.);
    for (int i = 0; i < 2; i++) { vec2 d = wp.xz - push[i].xz; float r = i == 0 ? 1. : 2.6, f = max(0., 1. - length(d) / r) * step(abs(wp.y - push[i].y), 1.4); wp.xz += normalize(d + .001) * f * k * .5; wp.y -= f * k * .16; }
    vec4 mvPosition = viewMatrix * wp; gl_Position = projectionMatrix * mvPosition;`); };
  const spots = []; const grassy = (x, z) => { if (z > -3) { if (x < -9 && z < 4) return x < -14.9; return !(x > -9.1 && x < 9.5 && z < 10.1) && !(Math.abs(x) < 2.7) && !(x > 5.5 && z > 2.9 && z < 6.9) && !(x > 7.8 && x < 14.2 && z < 2.8); } return (x < -13.9 || x > 13) && z > -14; };
  for (let i = 0; i < 9000 && spots.length < 4200; i++) { const x = rr(-20, 20), z = rr(-13, 16); if (grassy(x, z) && Math.sin(x * 1.3) + Math.cos(z * 1.7 + x) + rr(-1, 1.4) > 0) spots.push([x, z]); }
  const im = new THREE.InstancedMesh(g, m, spots.length), o = new THREE.Object3D(), col = new THREE.Color(), pal = [0x5d9636, 0x74ab3c, 0x4b8232, 0x93c24c]; spots.forEach(([x, z], i) => { o.position.set(x, groundAt(x, z), z); o.rotation.y = rr(-.5, .7); o.scale.setScalar(rr(.7, 1.35)); o.updateMatrix(); im.setMatrixAt(i, o.matrix); im.setColorAt(i, col.setHex(pal[i % 4])); }); im.receiveShadow = true; im.frustumCulled = false; scene.add(im);
}
function lights() {
  scene.background = new THREE.Color(0x2b2547); scene.fog = new THREE.Fog(0x3a2f58, 30, 62);
  scene.add(new THREE.HemisphereLight(0xaab8ff, 0x6f5a5c, 1.95));
  const sun = W.sun = new THREE.DirectionalLight(0xffdcb4, 2.7); const fill = new THREE.DirectionalLight(0x7f8cff, .55); fill.position.set(18, 9, 4); scene.add(fill); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -17, right: 17, top: 17, bottom: -17, near: 1, far: 70 }); sun.shadow.bias = -.0006; sun.shadow.normalBias = .035; sun.shadow.radius = 1.2; scene.add(sun, sun.target);
}
function buildWorld() {
  terrain(); lights();
  house({ x: -5.2, y: HI, z: -11, scale: .92, main: 'tav_main', wing: 'tav_wing', side: 'tav_side', roof: 'slate', apex: .442, eave: .31, depth: 5.5, chimney: true, glow: [['tav_wing', [96, 178, 184, 262]], ['tav_main', [74, 10, 134, 76], [74, 186, 134, 262]]] });
  house({ x: 9.6, y: HI, z: -11, scale: 1.02, main: 'cot_main', wing: 'cot_wing', side: 'cot_side', roof: 'thatch', apex: .5, eave: .34, depth: 4.6, glow: [['cot_main', [56, 30, 116, 102]]] });
  house({ x: -14.9, y: HI, z: -12.4, scale: .85, main: 'ruin_main', wing: 'ruin_wing', side: 'tav_side', roof: 'slate', apex: .48, eave: .3, depth: 5 });
  const w = new Build(), t = new Build(); for (const [a, b, h, d] of [[-24, 24, 6.5, 1.2], [-9.5, -6.5, 9.5, 2.4], [6, 9, 9.5, 2.4]]) block(w, 'wall', t, a, b, -24 - d / 2, -24 + d, HI, HI + h); for (let x = -24; x < 24; x += 1.7) block(w, 'wall', t, x, x + .95, -23.4, -22.8, HI + 6.5, HI + 7.3); w.mesh(mat('wall'), scene); t.mesh(mat('flag'), scene);
  const back = new THREE.Mesh(new THREE.PlaneGeometry(60, 5).rotateX(-Math.PI / 2), mat('grass')); mat('grass').map.repeat.set(20, 1.7); back.position.set(0, HI - .01, -22.5); scene.add(back);
  props(); plants();
}
// Pushes a round body out of houses, pillars and props. Returns what it touched.
function collide(p, r, skip) {
  let touched = null; for (const s of W.solids) { if (s.off || (skip && skip(s))) continue;
    if (s.r) { const dx = p.x - s.x, dz = p.z - s.z, d = Math.hypot(dx, dz), m = s.r + r; if (d < m) { p.x = s.x + dx / (d || 1) * m; p.z = s.z + dz / (d || 1) * m; touched = s; } }
    else { const cx = clamp(p.x, s.x0, s.x1), cz = clamp(p.z, s.z0, s.z1), dx = p.x - cx, dz = p.z - cz, d = Math.hypot(dx, dz); if (d < r) { if (d) { p.x = cx + dx / d * r; p.z = cz + dz / d * r; } else p.z = s.z1 + r; touched = s; } } }
  const b = W.bounds; if (p.x < b.x0 || p.x > b.x1 || p.z < b.z0 || p.z > b.z1) { p.x = clamp(p.x, b.x0, b.x1); p.z = clamp(p.z, b.z0, b.z1); touched = touched || { edge: true }; } return touched;
}
