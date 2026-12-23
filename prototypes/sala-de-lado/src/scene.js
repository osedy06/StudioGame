// PROTOTYPE - NOT FOR PRODUCTION
// Sprites and scenery: everything that does not move is painted once at its original pixel size.
let ATLAS, COVER, META, JOINT;
const tints = {};
/** Draws an atlas sprite with its joint (or its feet) at x, y. */
function spr(c, n, x, y, rot = 0, sx = 1, sy = 1, img = ATLAS) {
  const m = META[n];
  if (!rot && sx === 1 && sy === 1) { c.drawImage(img, m[0], m[1], m[2], m[3], x - m[4], y - m[5], m[2], m[3]); return; }
  c.save(); c.translate(x, y); c.rotate(rot); c.scale(sx, sy); c.drawImage(img, m[0], m[1], m[2], m[3], -m[4], -m[5], m[2], m[3]); c.restore();
}
/** The whole atlas washed with one colour: distance, flashes and after-images. */
function tinted(col, a) { const k = col + a; if (!tints[k]) { const c = mk(ATLAS.width, ATLAS.height); c.x.drawImage(ATLAS, 0, 0); c.x.globalCompositeOperation = 'source-atop'; c.x.globalAlpha = a; c.x.fillStyle = col; c.x.fillRect(0, 0, c.width, c.height); tints[k] = c; } return tints[k]; }
const px = (c, x, y, w, h, col) => { c.fillStyle = col; c.fillRect(x | 0, y | 0, w, h); };
const STONE = ['#77766a', '#6b6b62', '#808072', '#5f625c', '#727468'];
function bricks(c, x0, y0, w, h, R) {
  px(c, x0, y0, w, h, '#2c2f33'); let y = y0 - (y0 % 16);
  for (let row = 0; y < y0 + h; row++, y += 16) for (let x = x0 - R() * 30; x < x0 + w;) {
    const bw = 20 + (R() * 24 | 0), col = STONE[R() * STONE.length | 0];
    px(c, x + 1, y + 1, bw - 2, 14, col); px(c, x + 1, y + 1, bw - 2, 1, '#95947f'); px(c, x + 1, y + 2, 1, 12, '#88877a'); px(c, x + 1, y + 13, bw - 2, 2, '#4d4f4c'); px(c, x + bw - 2, y + 2, 1, 12, '#50524e');
    for (let i = 0; i < 5; i++) px(c, x + 3 + R() * (bw - 6), y + 3 + R() * 9, 1 + R() * 3, 1, R() < 0.5 ? '#5b5d57' : '#85847a');
    if (R() < 0.2) { let cx = x + 4 + R() * (bw - 8), cy = y + 1; for (let i = 0; i < 11; i++) { px(c, cx, cy, 1, 1, '#33363a'); cy++; cx += R() < 0.5 ? (R() < 0.5 ? 1 : -1) : 0; } }
    x += bw;
  }
}
function tuft(c, x, y, R, cols = ['#3f6b3a', '#5a8a45', '#2e5233']) { for (let i = 0; i < 4 + R() * 5; i++) { const h = 2 + R() * 6 | 0, xx = x + R() * 12 | 0; px(c, xx, y - h, 1, h, cols[R() * 3 | 0]); if (R() < 0.5) px(c, xx + (R() < 0.5 ? 1 : -1), y - h, 1, 1, cols[1]); } }

const SC = {};
function buildTerrain() {
  const R = seeded(11), c = mk(LEVEL.w, LEVEL.h), x = c.x, CELL = 4, gw = LEVEL.w / CELL, gh = LEVEL.h / CELL;
  const grid = new Uint8Array(gw * gh);
  for (const [sx, sy, w, h] of LEVEL.solids) for (let j = sy / CELL | 0; j < (sy + h) / CELL; j++) for (let i = sx / CELL | 0; i < (sx + w) / CELL; i++) if (i < gw && j < gh) grid[j * gw + i] = 1;
  const layer = mk(LEVEL.w, LEVEL.h); bricks(layer.x, 0, 0, LEVEL.w, LEVEL.h, R);
  for (const [sx, sy, w, h] of LEVEL.solids) x.drawImage(layer, sx, sy, w, h, sx, sy, w, h);
  // the deeper into the stone, the darker
  const dist = new Int16Array(gw * gh).fill(-1); let q = [];
  for (let i = 0; i < grid.length; i++) if (!grid[i]) { dist[i] = 0; q.push(i); }
  while (q.length) { const n = []; for (const i of q) { const cx = i % gw; for (const [d, ok] of [[-1, cx > 0], [1, cx < gw - 1], [-gw, i >= gw], [gw, i < gw * (gh - 1)]]) if (ok && dist[i + d] < 0) { dist[i + d] = dist[i] + 1; n.push(i + d); } } q = n; }
  for (let i = 0; i < grid.length; i++) if (grid[i]) { const a = clamp((dist[i] - 2) / 9, 0, 1); if (a > 0) { x.fillStyle = `rgba(9,12,22,${Math.round(a * 6) / 6 * 0.97})`; x.fillRect((i % gw) * CELL, (i / gw | 0) * CELL, CELL, CELL); } }
  const solidAt = (X, Y) => X < 0 || Y < 0 || X >= LEVEL.w || Y >= LEVEL.h || grid[(Y / CELL | 0) * gw + (X / CELL | 0)];
  for (const [sx, sy, w] of LEVEL.solids) for (let i = sx; i < sx + w;) { const bw = Math.min(sx + w - i, 14 + R() * 22 | 0);
    if (!solidAt(i + 1, sy - 3) && sy > 0) { px(x, i, sy, bw, 7, '#8b8a78'); px(x, i, sy, bw, 2, '#b3b199'); px(x, i, sy + 6, bw, 2, '#3a3d3e'); px(x, i + bw - 1, sy + 1, 1, 6, '#55574f'); if (R() < 0.35) { px(x, i + 1, sy, bw - 4, 2, '#5a8a45'); px(x, i + 2, sy + 2, R() * bw * 0.7, 1 + R() * 3, '#3f6b3a'); } if (R() < 0.3) tuft(x, i, sy, R); }
    i += bw; }
  // roots under ceilings
  for (let i = 60; i < LEVEL.w - 100; i += 18 + R() * 40) { let y = 0; while (y < 300 && solidAt(i, y)) y += 4; if (y < 60 || R() < 0.2) { let X = i; const n = 10 + R() * 46; for (let k = 0; k < n; k++) { px(x, X, y + k, k < n * 0.5 ? 2 : 1, 1, k % 5 ? '#2d3a30' : '#46603f'); if (R() < 0.25) X += R() < 0.5 ? 1 : -1; if (R() < 0.12) px(x, X - 2, y + k, 5, 2, '#4e7a40'); } } }
  for (const [lx, ly, w] of LEVEL.ledges) {
    for (let i = 0; i < w; i++) { const e = Math.min(i, w - i), d = 7 + Math.min(e * 0.5, 7) + R() * 3; px(x, lx + i, ly, 1, d, '#5c5e57'); px(x, lx + i, ly + d - 2, 1, 2, '#33363a'); }
    for (let i = 0; i < w;) { const bw = Math.min(w - i, 12 + R() * 18 | 0); px(x, lx + i, ly, bw, 6, '#8b8a78'); px(x, lx + i, ly, bw, 2, '#bab8a0'); px(x, lx + i + bw - 1, ly + 1, 1, 6, '#4b4d48'); i += bw; }
    px(x, lx + 3, ly, w * 0.4, 2, '#5a8a45'); tuft(x, lx + R() * w * 0.7, ly, R);
    for (let k = 0; k < 3; k++) { let X = lx + 6 + R() * (w - 12); for (let j = 0; j < 8 + R() * 18; j++) { px(x, X, ly + 10 + j, 1, 1, '#3f6b3a'); if (R() < 0.3) X++; } }
  }
  const [a, b, sy] = LEVEL.spikes; for (let i = a + 2; i < b - 6; i += 9) { const h = 15 + R() * 10 | 0; for (let k = 0; k < h; k++) { const w = Math.max(1, 7 * (1 - k / h) | 0); px(x, i + 4 - w / 2, 520 - k, w, 1, '#8f8d86'); px(x, i + 4 - w / 2, 520 - k, 1, 1, '#d6d2c2'); if (w > 2) px(x, i + 3 + w / 2, 520 - k, 1, 1, '#4a4845'); } }
  SC.terrain = c;
}
function buildDecor() { // things that stand on the floor behind the hero
  const c = mk(LEVEL.w, LEVEL.h), x = c.x, F = LEVEL.floor, dim = tinted('#1a2338', 0.34), dim2 = tinted('#1a2338', 0.18), R = seeded(5);
  const put = (n, X, Y = F, im = dim) => spr(x, n, X, Y, 0, 1, 1, im);
  put('statueBig', 415, F + 4); put('columnBig', 236, F + 4); put('rocks', 505, F + 5, dim2); put('bush', 66, F + 6, dim2); put('column', 627, 522); put('column', 730, 486); put('mushrooms', 470, F + 3, dim2);
  put('column', 860, F + 4); put('mushrooms', 838, F + 2, dim2); put('rocks', 1022, 402, dim2); put('banner', 1078, 380, dim2);
  put('columnBig', 1338, F + 5); put('columnBig', 1950, F + 5); put('statue', 1556, F + 4); put('statue', 1766, F + 4); put('throne', 1664, F + 3); put('skulls', 1404, F + 4, dim2); put('skulls', 1914, F + 4, dim2); put('rocks', 1462, F + 6, dim2); put('mushrooms', 1842, F + 3, dim2);
  put('tomb', 2170, F + 6, dim2); put('columnBig', 2090, F + 5); put('columnBig', 2262, F + 5); put('mushrooms', 2222, F + 3, dim2); put('crystal', 2282, F + 4, ATLAS); put('crystal', 770, 524, ATLAS); put('crystal', 566, 526, ATLAS); put('crystal', 1140, F + 3, ATLAS);
  for (const [tx, ty] of TORCH) spr(x, 'torch', tx, ty + 34, 0, 1, 1, dim2);
  for (let i = 60; i < LEVEL.w; i += 30 + R() * 60) if ((i < 520 || i > 820) && (i < 890 || i > 1130)) tuft(x, i, F, R);
  SC.decor = c;
}
const TORCH = [[236, 352], [1338, 340], [1950, 340], [2090, 352], [860, 398]];
const LIGHTS = []; // filled by main
function pine(x, X, base, h, col, R) { for (let k = 0; k < h; k++) { const t = k / h, w = (t * h * 0.34) * (0.55 + 0.45 * ((k % 9) / 9)) + 1; px(x, X - w + R() * 1.5, base - h + k, w * 2, 1, col); } }
function buildBack() {
  const R = seeded(3), H = 360, W = 1500, cov = COVER, ch = mk(270, 480); ch.x.drawImage(cov, 0, 0); const d = ch.x.getImageData(0, 0, 270, 480).data;
  const sky = mk(W, H), x = sky.x, TOP = 70, CX = SC.coverX = 567;
  for (let y = 0; y < H; y++) { let s = [0, 0, 0], n = 0; for (let q = -8; q <= 8; q += 2) for (const X of [0, 3, 6, 9, 12, 257, 260, 263, 266, 269]) { const row = clamp(y + TOP + q, 0, 250), i = (row * 270 + X) * 4; if (d[i] + d[i + 1] + d[i + 2] > 60) { s[0] += d[i]; s[1] += d[i + 1]; s[2] += d[i + 2]; n++; } } n = n || 1; px(x, 0, y, W, 1, `rgb(${s[0] / n | 0},${s[1] / n | 0},${s[2] / n | 0})`); }
  for (let i = 0; i < 170; i++) { const X = R() * W, Y = R() * R() * 170; px(x, X, Y, 1, 1, R() < 0.3 ? '#cfe6ff' : '#6d7fae'); }
  for (let i = 0; i < 26; i++) { const X = R() * W, Y = 20 + R() * 120, w = 60 + R() * 130; for (let k = 0; k < 7; k++) { x.fillStyle = 'rgba(120,120,170,0.055)'; x.fillRect(X + k * 7 + R() * 8 | 0, Y + k * 2 | 0, w - k * 13 | 0, 2); } }
  // Edu's illustration, with its sides melting into the sky
  const im = mk(270, 480); im.x.drawImage(cov, 0, 0); const e = im.x.getImageData(0, 0, 270, 480); for (let y = 0; y < 480; y++) for (let X = 0; X < 270; X++) { const m = Math.min(X, 269 - X) / 34; if (m < 1) e.data[(y * 270 + X) * 4 + 3] = Math.min(255, (Math.floor(m * 6 + ((X + y) % 2) * 0.8) / 6) * 255); } im.x.putImageData(e, 0, 0);
  x.drawImage(im, 0, TOP, 270, 262, CX, 0, 270, 262);
  for (let y = 0; y < 130; y++) { x.fillStyle = `rgba(58,96,112,${Math.floor(y / 14) * 0.075})`; x.fillRect(0, 230 + y, W, 1); }
  SC.sky = sky;
  // far woods
  const w1 = mk(1900, 420), a = w1.x; for (const [col, base, hh, n] of [['#243c50', 300, 60, 150], ['#1a2d3f', 330, 84, 120]]) { for (let i = 0; i < n; i++) { const X = R() * 1900, h = hh * (0.5 + R() * 0.8); pine(a, X, base + 12, h, col, R); } px(a, 0, base + 8, 1900, 200, col); }
  SC.woods = w1;
  // ruined gallery with open arches
  const GW = 2400 * 0.62 + 500 | 0, GH = 500, gal = mk(GW, GH), b = gal.x; bricks(b, 0, 0, GW, GH, R);
  b.globalCompositeOperation = 'source-atop'; b.fillStyle = 'rgba(17,30,50,0.72)'; b.fillRect(0, 0, GW, GH); b.globalCompositeOperation = 'source-over';
  const arch = (X, w, top, bot) => { // stones round the opening, then the opening
    const r = w / 2, cy = top + r * 1.15;
    for (let k = -90; k <= 90; k += 9) { const t = k * D2R, ex = X + Math.sin(t) * (r + 7), ey = cy - Math.cos(t) * (r * 1.15 + 7); b.save(); b.translate(ex, ey); b.rotate(t); px(b, -7, -7, 13, 14, k % 18 ? '#34465a' : '#3c5065'); px(b, -7, -7, 13, 1, '#5a7288'); b.restore(); }
    for (let y = cy; y < bot; y += 13) for (const s of [-1, 1]) { px(b, X + s * (r + 6) - 7, y, 14, 12, y % 2 ? '#34465a' : '#3b4e63'); px(b, X + s * (r + 6) - 7, y, 14, 1, '#56708a'); }
    b.globalCompositeOperation = 'destination-out'; b.beginPath(); b.ellipse(X, cy, r, r * 1.15, 0, Math.PI, 0); b.lineTo(X + r, bot); b.lineTo(X - r, bot); b.closePath(); b.fillStyle = '#000'; b.fill(); b.globalCompositeOperation = 'source-over';
    px(b, X - r - 12, bot, w + 24, 5, '#4a6076'); px(b, X - r - 12, bot, w + 24, 1, '#7590a6');
  };
  const AX = SC.windowX = 1664 * 0.62 + 122 | 0; // behind the arena
  for (let X = 60; X < GW; X += 168) if (Math.abs(X - AX) > 235) { arch(X, 96, 150, 350); }
  // the broken wall of the arena: a big hole with a ragged edge
  const half = y => { const t = clamp((335 - y) / 220, 0, 1); return Math.round((205 * Math.sqrt(1 - t * t) + (R() - 0.5) * 34) / 4) * 4; };
  let prev = null; for (let y = 112; y < 350; y += 16) { const l = AX - half(y + 8), r = AX + half(y + 8); if (r - l < 30) continue; b.clearRect(l, y, r - l, Math.min(16, 350 - y)); px(b, l - 2, y, 2, 16, '#4d667d'); px(b, r, y, 2, 16, '#22344a');
    if (prev) { if (l > prev[0]) px(b, prev[0], y, l - prev[0], 2, '#6c879d'); if (r < prev[1]) px(b, r, y, prev[1] - r, 2, '#6c879d'); if (l < prev[0]) px(b, l, y - 2, prev[0] - l, 2, '#16243a'); if (r > prev[1]) px(b, prev[1], y - 2, r - prev[1], 2, '#16243a'); } prev = [l, r]; }
  for (let i = 0; i < 46; i++) { const X = AX - 215 + R() * 430; tuft(b, X, 350, R, ['#27463f', '#356055', '#1f3a36']); }
  for (let i = 0; i < 30; i++) { const X = AX - 190 + R() * 380, w = 8 + R() * 20, h = 4 + R() * 12; px(b, X, 350 - h, w, h, '#3b4e63'); px(b, X, 350 - h, w, 1, '#6c879d'); }
  SC.gallery = gal;
  // nearer row of columns
  const mid = mk(2400 * 0.82 + 700, 520), m = mid.x, t1 = tinted('#15233a', 0.62); for (let X = 120; X < mid.width; X += 250 + R() * 90) { const wx = X; if (wx > 1230 && wx < 1650) continue; spr(m, 'columnBig', X, 470, 0, 1, 1, t1); spr(m, 'columnBig', X, 290, 0, 1, 1, t1); spr(m, 'columnBig', X, 110, 0, 1, 1, t1); if (R() < 0.7) spr(m, 'banner', X + 90, 250 + R() * 30, 0, 1, 1, t1); }
  SC.mid = mid;
  // dark shapes that pass in front
  const fr = mk(2400 * 1.3 + 400, 620), f = fr.x, blk = tinted('#05070e', 0.95); 
  for (let X = 0; X < fr.width; X += 60 + R() * 170) { if (X > 1650 && X < 2560) continue; if (R() < 0.6) spr(f, 'bush', X, 628 + R() * 12, 0, 1, 1, blk); let n = 12 + R() * 60; for (let k = 0; k < n; k += 7) { px(f, X, k, 3, 5, '#05070e'); px(f, X + 1, k + 5, 1, 2, '#05070e'); } }
  SC.front = fr;
  // mist in flat steps, so it stays crisp
  const fog = mk(1024, 70), fx = fog.x, blobs = []; for (let i = 0; i < 46; i++) blobs.push([R() * 1024, 48 + R() * 24, 40 + R() * 90, 8 + R() * 20]);
  const id = fx.createImageData(1024, 70); for (let y = 0; y < 70; y++) for (let X = 0; X < 1024; X++) { let v = 0; for (const [bx, by, bw, bh] of blobs) { let dx = Math.abs(X - bx); dx = Math.min(dx, 1024 - dx) / bw; const dy = (y - by) / bh, q2 = dx * dx + dy * dy; if (q2 < 1) v += (1 - q2) * 0.6; } v = Math.min(1, v) * clamp((70 - y) / 22, 0, 1); v = Math.floor(v * 5 + ((X + y) & 1) * 0.5) / 5; const i = (y * 1024 + X) * 4; id.data[i] = 130; id.data[i + 1] = 175; id.data[i + 2] = 195; id.data[i + 3] = Math.min(1, v) * 58; } fx.putImageData(id, 0, 0);
  SC.fog = fog;
  // light shafts
  const ray = mk(260, 330), y2 = ray.x; for (let y = 0; y < 330; y++) { const f0 = 1 - y / 330; for (const [o, w, al] of [[0, 34, 0.2], [48, 14, 0.13], [74, 40, 0.17], [128, 10, 0.1]]) { y2.fillStyle = `rgba(150,215,235,${Math.round(al * f0 * 26) / 26})`; y2.fillRect(120 + o - y * 0.36 | 0, y, w + y * 0.05 | 0, 1); } }
  SC.ray = ray;
  const glow = (r0, g0, b0) => { const c = mk(128, 128), q3 = c.x.createRadialGradient(64, 64, 0, 64, 64, 64); q3.addColorStop(0, `rgba(${r0},${g0},${b0},1)`); q3.addColorStop(0.4, `rgba(${r0},${g0},${b0},.42)`); q3.addColorStop(1, `rgba(${r0},${g0},${b0},0)`); c.x.fillStyle = q3; c.x.fillRect(0, 0, 128, 128); return c; };
  SC.warm = glow(255, 160, 70); SC.cold = glow(90, 200, 255); SC.white = glow(255, 255, 255); SC.red = glow(255, 60, 40);
}
/** Slash drawings, one per moment of the blow: a crescent made of whole pixels. */
function buildSlashes() {
  const make = (R0, a0, a1, cols, n, thick) => { const out = []; for (let f = 0; f < n; f++) { const S = R0 * 2 + 6, c = mk(S, S), t = f / (n - 1), head = lerp(a0, a1, Math.min(1, 0.5 + t * 1.3)), tail = lerp(a0, a1, clamp(t * 1.5 - 0.45, 0, 0.97)); const id = c.x.createImageData(S, S);
    for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const dx = x - S / 2, dy = (y - S / 2) * 1.18, r = Math.hypot(dx, dy); let a = Math.atan2(dy, dx) / D2R; if (a1 > 180 && a < -90) a += 360; const k = (a - tail) / (head - tail || 1); if (k < 0 || k > 1) continue; const th = 0.01 + thick * Math.sin(Math.PI * k ** 1.7) * (1 - t * 0.45), e = (R0 - r) / th; if (e < 0 || e > 1) continue; const col = e < 0.22 ? cols[1] : e < 0.62 ? cols[0] : cols[2]; if (e > 0.62 && ((x + y) & 1) && t > 0.3) continue; const i = (y * S + x) * 4; id.data[i] = col[0]; id.data[i + 1] = col[1]; id.data[i + 2] = col[2]; id.data[i + 3] = 255; }
    c.x.putImageData(id, 0, 0); out.push(c); } return out; };
  SC.slashHero = make(54, -112, 58, [[255, 255, 255], [190, 232, 255], [120, 190, 235]], 6, 26);
  SC.slashBones = make(98, -125, 48, [[255, 246, 226], [255, 205, 140], [214, 120, 60]], 6, 40);
}
