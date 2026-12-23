// PROTOTYPE - NOT FOR PRODUCTION
// Sparks, dust, embers, pieces that fly, flashes, camera shake and pauses on impact.
const FX = { p: [], ghosts: [], slashes: [], rings: [], stop: 0, shake: 0, flash: 0, slow: 0, texts: [] };
function part(o) { if (FX.p.length < 700) FX.p.push(Object.assign({ x: 0, y: 0, vx: 0, vy: 0, g: 0, t: 0, life: 0.4, s: 1, col: '#fff', drag: 0, k: 'px' }, o)); }
function sparks(x, y, dir, n, cols = ['#ffffff', '#ffe6a8', '#ffb450'], pow = 1) { for (let i = 0; i < n; i++) { const a = dir + rr(-0.9, 0.9), v = rr(90, 380) * pow; part({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, g: 500, drag: 2.5, life: rr(0.12, 0.42), col: cols[rnd() * cols.length | 0], k: 'line' }); } }
function dust(x, y, n, vx = 0, col = '#a9a894') { for (let i = 0; i < n; i++) part({ x: x + rr(-7, 7), y: y - rr(0, 3), vx: vx * rr(0.3, 1) + rr(-34, 34), vy: rr(-46, -6), drag: 3, life: rr(0.25, 0.6), s: rr(1, 3.9) | 0 || 1, col, k: 'puff' }); }
function chips(x, y, n, cols, dir = -Math.PI / 2, pow = 1) { for (let i = 0; i < n; i++) { const a = dir + rr(-1, 1), v = rr(60, 240) * pow; part({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, g: 760, life: rr(0.5, 1.1), s: 1 + rnd() * 3 | 0, col: cols[rnd() * cols.length | 0], k: 'chip' }); } }
function ring(x, y, r, col, life = 0.25, flat = 1) { FX.rings.push({ x, y, r, col, life, t: 0, flat }); }
function impact(stop, shake) { FX.stop = Math.max(FX.stop, stop); FX.shake = Math.max(FX.shake, shake); }
function slash(set, x, y, face, rot, follow, flipY = 1, life = 0.17) { FX.slashes.push({ set, x, y, face, rot, follow, flipY, t: 0, life }); }
function updateFx(dt) {
  for (const o of FX.p) { o.t += dt; o.vy += o.g * dt; if (o.drag) { const d = Math.exp(-o.drag * dt); o.vx *= d; o.vy *= d; } o.x += o.vx * dt; o.y += o.vy * dt;
    if (o.g && o.y > LEVEL.floor && o.vy > 0 && o.k !== 'line' && !(o.x > LEVEL.spikes[0] && o.x < LEVEL.spikes[1])) { o.y = LEVEL.floor; o.vy *= -0.35; o.vx *= 0.6; } }
  FX.p = FX.p.filter(o => o.t < o.life);
  for (const k of ['ghosts', 'slashes', 'rings', 'texts']) { for (const o of FX[k]) o.t += dt; FX[k] = FX[k].filter(o => o.t < o.life); }
}
function drawParticles(c, front) {
  for (const o of FX.p) { if (!!o.back === front) continue; const k = 1 - o.t / o.life; c.fillStyle = o.col;
    if (o.k === 'line') { const n = 4; for (let i = 0; i < n; i++) c.fillRect(Math.round(o.x - o.vx * 0.008 * i), Math.round(o.y - o.vy * 0.008 * i), i < 2 && k > 0.4 ? 2 : 1, i < 2 && k > 0.4 ? 2 : 1); }
    else if (o.k === 'puff') { c.globalAlpha = k * 0.6; const s = Math.max(1, Math.round(o.s * (0.6 + k))); c.fillRect(Math.round(o.x), Math.round(o.y), s, s); c.globalAlpha = 1; }
    else if (o.k === 'mote') { c.globalAlpha = Math.sin((1 - k) * Math.PI) * o.a; c.fillRect(Math.round(o.x + Math.sin(o.t * 1.3 + o.s) * 6), Math.round(o.y), 1, 1); c.globalAlpha = 1; }
    else if (o.k === 'sprite') { const m = o.src; c.save(); c.translate(o.x, o.y); c.rotate(o.rot = (o.rot || 0) + o.vr); if (k < 0.25) c.globalAlpha = k * 4; c.drawImage(ATLAS, m[0], m[1], m[2], m[3], -m[2] / 2, -m[3] / 2, m[2], m[3]); c.restore(); }
    else c.fillRect(Math.round(o.x), Math.round(o.y), o.s, o.s); }
}
function drawSlashes(c) { for (const s of FX.slashes) { const f = s.set[Math.min(s.set.length - 1, s.t / s.life * s.set.length | 0)], x = s.follow ? s.follow.x + s.x : s.x, y = s.follow ? s.follow.y + s.y : s.y; c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(s.face, 1); c.rotate(s.rot); c.scale(1, s.flipY); c.drawImage(f, -f.width / 2, -f.height / 2); c.restore(); }
  for (const r of FX.rings) { const t = r.t / r.life, R = r.r * (1 - (1 - t) ** 3), n = Math.max(12, R * 3 | 0); c.fillStyle = r.col; const w = t < 0.5 ? 2 : 1; for (let i = 0; i < n; i++) { const a = i / n * 6.283; c.fillRect(Math.round(r.x + Math.cos(a) * R), Math.round(r.y + Math.sin(a) * R * r.flat), w, w); } } }
function glow(c, img, x, y, r, a) { c.globalCompositeOperation = 'lighter'; c.globalAlpha = a; c.imageSmoothingEnabled = true; c.drawImage(img, x - r, y - r, r * 2, r * 2); c.imageSmoothingEnabled = false; c.globalAlpha = 1; c.globalCompositeOperation = 'source-over'; }
