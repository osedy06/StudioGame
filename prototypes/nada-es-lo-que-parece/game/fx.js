// PROTOTYPE - NOT FOR PRODUCTION
// Visual life, all drawn in code: living fire with sparks, glows, the crypt's rune circle and
// light shaft, carved pedestals, and dark outlines that keep characters readable on any ground.
'use strict';

// ---- Fire --------------------------------------------------------------------------------------------
/** A flickering pixel flame with its foot at (x,y). s scales it (1 = torch, 1.6 = brazier). */
function drawFire(x, y, s, t, seed) {
  const k = seed || 0, f1 = Math.sin(t * 13 + k) * 0.5 + Math.sin(t * 7.3 + k * 2) * 0.5, f2 = Math.sin(t * 17 + k * 3);
  const layers = [['#c8321a', 1, 0], ['#ff6a1a', 0.78, 0.6], ['#ffb02e', 0.55, 1.1], ['#fff2a8', 0.3, 1.5]], X = snap(x);
  for (const [col, sc, dy] of layers) {
    const h = Math.round((9 + f1 * 1.6) * s * sc * ART), w = (5 + f2 * 0.6) * s * sc * ART, Y = snap(y - dy * s);
    ctx.fillStyle = col;
    for (let i = 0; i < h; i++) {
      const p = i / h, ww = Math.max(1, Math.round(w * (1 - p * p) * (i < 2 * ART ? 0.8 : 1))), sway = Math.round(Math.sin(t * 9 + i * 0.7 * F + k) * p * 1.6 * s * ART);
      ctx.fillRect(X + (Math.round(-ww / 2) + sway) * F, Y - (i + 1) * F, ww * F, F);
    }
  }
}
/** Sparks drift up from fires. Call once per frame for each fire. */
function emitSparks(x, y, rate) { if (rng() < rate * STEP * 60 * 0.06) Z.fx.push({ type: 'spark', x: x + (rng() - 0.5) * 6, y, vx: (rng() - 0.5) * 10, t: 0, life: 0.6 + rng() * 0.7 }); }
function drawSpark(f) { const k = f.t / f.life; if (k >= 1) return; ctx.fillStyle = k < 0.4 ? '#fff2a8' : k < 0.7 ? '#ffb02e' : '#ff6a1a'; px(f.x + f.vx * f.t + Math.sin(f.t * 8 + f.x) * 2, f.y - f.t * 26, 2, 2); }
/** Soft additive glow. */
function glow(x, y, r, rgb, a) {
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  const g = ctx.createRadialGradient(x, y, 0, x, y, r); g.addColorStop(0, `rgba(${rgb},${a})`); g.addColorStop(1, `rgba(${rgb},0)`); ctx.fillStyle = g; ctx.fillRect(x - r, y - r, r * 2, r * 2);
  ctx.restore();
}

// ---- The crypt's floor magic --------------------------------------------------------------------------
/** The Queen's rune circle: two glowing rings with runes, pulsing. power 0..1. */
function runeCircle(cx, cy, rx, ry, t, power) {
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  const a = 0.35 + 0.25 * power + Math.sin(t * 2) * 0.08;
  for (const [k, w, al] of [[1, 6, 0.18], [1, 1.5, 0.9], [0.8, 1.5, 0.7]]) {
    ctx.strokeStyle = `rgba(90,170,255,${a * al})`; ctx.lineWidth = w * F; ctx.beginPath(); ctx.ellipse(cx, cy, rx * k, ry * k, 0, 0, 6.29); ctx.stroke();
  }
  // runes between the rings, slowly turning
  const n = 18; ctx.fillStyle = `rgba(150,210,255,${a})`;
  for (let i = 0; i < n; i++) {
    const ang = i / n * 6.29 + t * 0.15, rx0 = cx + Math.cos(ang) * rx * 0.9 - 5 * F, ry0 = cy + Math.sin(ang) * ry * 0.9 - 4 * F, r = makeRng(i * 13 + 5);
    for (let j = 0; j < 9; j++) { const gx = Math.floor(r() * 5), gy = Math.floor(r() * 4); if (r() < 0.6) px(rx0 + gx * 2 * F, ry0 + gy * 2 * F, 2, 2); }
  }
  // four diamond nodes
  for (let i = 0; i < 4; i++) { const ang = i * Math.PI / 2 + t * 0.15, dx = cx + Math.cos(ang) * rx, dy = cy + Math.sin(ang) * ry; ctx.fillStyle = `rgba(170,225,255,${a + 0.2})`; px(dx - 1 * F, dy - 6 * F, 2, 12); px(dx - 4 * F, dy - 3 * F, 8, 6); px(dx - 6 * F, dy - 1 * F, 12, 2); }
  ctx.restore();
  glow(cx, cy, rx * 0.9, '60,130,255', 0.08 + 0.06 * power);
}
/** A beam of pale light falling from (x, y0) to (x, y1). */
function lightShaft(x, y0, y1, w, t) {
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  const g = ctx.createLinearGradient(0, y0, 0, y1); g.addColorStop(0, 'rgba(170,200,255,0)'); g.addColorStop(0.35, 'rgba(170,200,255,.10)'); g.addColorStop(1, 'rgba(190,215,255,.20)');
  ctx.fillStyle = g; ctx.fillRect(x - w / 2, y0, w, y1 - y0);
  ctx.fillStyle = 'rgba(200,225,255,.06)'; ctx.fillRect(x - w / 4, y0, w / 2, y1 - y0);
  for (let i = 0; i < 10; i++) { const r = makeRng(i * 7 + 3), py = y0 + ((r() * (y1 - y0) - t * (6 + r() * 6)) % (y1 - y0) + (y1 - y0)) % (y1 - y0), mx = x + (r() - 0.5) * w * 0.8; ctx.fillStyle = 'rgba(230,240,255,.35)'; px(mx, py, 2, 2); }
  ctx.restore();
}
/** A carved stone pedestal with a framed plaque. Returns the plaque centre. */
function pedestal(x, y) {
  // carved stone, bevelled and worn, drawn in art pixels (F = one art pixel)
  x = snap(x); y = snap(y); const o = '#120c1c', f = F, r = makeRng(Math.round(x * 7 + y * 3));
  ctx.fillStyle = 'rgba(10,8,20,.4)'; ctx.beginPath(); ctx.ellipse(x, y, 13, 4, 0, 0, 6.29); ctx.fill();
  ctx.fillStyle = o; ctx.fillRect(x - 12, y - 22, 24, 22);
  ctx.fillStyle = '#4c4664'; ctx.fillRect(x - 12 + 2 * f, y - 22 + 2 * f, 24 - 4 * f, 22 - 4 * f);
  ctx.fillStyle = '#625a80'; ctx.fillRect(x - 12 + 2 * f, y - 22 + 2 * f, 24 - 4 * f, 4 * f); ctx.fillRect(x - 12 + 2 * f, y - 22 + 2 * f, 4 * f, 22 - 4 * f);
  ctx.fillStyle = '#7a72a0'; ctx.fillRect(x - 12 + 2 * f, y - 22 + 2 * f, 24 - 4 * f, f);
  ctx.fillStyle = '#35304a'; ctx.fillRect(x - 12 + 2 * f, y - 6 * f, 24 - 4 * f, 4 * f); ctx.fillRect(x + 12 - 6 * f, y - 22 + 2 * f, 4 * f, 22 - 4 * f);
  for (let i = 0; i < 34; i++) { ctx.fillStyle = r() < 0.5 ? '#57506f' : '#403a58'; const sx = x - 11 + r() * 21, sy = y - 21 + r() * 19; if (Math.abs(sx - x) < 8.5 && sy > y - 18.5 && sy < y - 4.5) continue; px(sx, sy, 1 + Math.floor(r() * 2), 1); }
  ctx.fillStyle = o; ctx.fillRect(x - 8, y - 18, 16, 13); ctx.fillStyle = '#2a2540'; ctx.fillRect(x - 8 + 2 * f, y - 18 + 2 * f, 16 - 4 * f, 13 - 4 * f);
  ctx.fillStyle = '#3a3454'; ctx.fillRect(x - 8 + 2 * f, y - 18 + 2 * f, 16 - 4 * f, 2 * f); ctx.fillStyle = '#1e1a30'; ctx.fillRect(x - 8 + 2 * f, y - 5 - 4 * f, 16 - 4 * f, 2 * f);
  // the bowl on top
  ctx.fillStyle = o; ctx.fillRect(x - 10, y - 27, 20, 6); ctx.fillStyle = '#6a5a4a'; ctx.fillRect(x - 10 + 2 * f, y - 27 + 2 * f, 20 - 4 * f, 6 - 4 * f);
  ctx.fillStyle = '#9a8a70'; ctx.fillRect(x - 10 + 2 * f, y - 27 + 2 * f, 20 - 4 * f, f); ctx.fillStyle = '#4a3c30'; ctx.fillRect(x - 10 + 2 * f, y - 21 - 3 * f, 20 - 4 * f, f);
  ctx.fillStyle = '#2a1a10'; ctx.fillRect(x - 7, y - 27, 14, 2 * f);
  return [x, y - 11];
}

// ---- Readable characters ------------------------------------------------------------------------------
/** Gives every character sprite a one-pixel dark outline so it never melts into the ground. */
function outlineSprites() {
  const pick = /^(hero_|atk_|v_|wolf_|bunny|slime|bat|skeleton|stump_alive|critter|beast)/;
  for (const [k, im] of Object.entries(IMG)) {
    if (!pick.test(k) || !im.width) continue;
    const c = document.createElement('canvas'); c.width = im.width + 2; c.height = im.height + 2; const g = c.getContext('2d');
    for (const [dx, dy] of [[0, 1], [2, 1], [1, 0], [1, 2]]) g.drawImage(im, dx, dy);
    g.globalCompositeOperation = 'source-in'; g.fillStyle = '#140a16'; g.fillRect(0, 0, c.width, c.height);
    g.globalCompositeOperation = 'source-over'; g.drawImage(im, 1, 1);
    IMG[k] = c;
  }
}

// ---- Life in the air (drawn after the light, in world space) ---------------------------------------------
/** Fireflies at dusk and night, butterflies by day, leaves in the forest, motes in the dark. */
function ambientLife(t, N, D, cam) {
  const r = makeRng(Z.id.length * 97 + 11), view = (x, y) => [((x - cam.x) % (W + 40) + W + 40) % (W + 40) - 20 + cam.x, ((y - cam.y) % (H + 40) + H + 40) % (H + 40) - 20 + cam.y];
  if (Z.outdoor && N + D > 0.25) {
    const k = Math.min(1, N + D);
    for (let i = 0; i < 22; i++) {
      const bx = r() * 900, by = r() * 600, sp = 0.3 + r() * 0.5, ph = r() * 6;
      const [x, y] = view(bx + Math.sin(t * sp + ph) * 18, by + Math.cos(t * sp * 1.3 + ph) * 10);
      const on = 0.5 + 0.5 * Math.sin(t * 3 + ph * 4); if (on < 0.25) continue;
      glow(x, y, 6, '190,255,120', 0.35 * on * k); ctx.fillStyle = `rgba(230,255,170,${on * k})`; px(x, y, 2, 2);
    }
  }
  if (Z.outdoor && N < 0.3) {
    const cols = ['#ffe14a', '#ff8ac8', '#9ad8ff', '#ffffff'];
    for (let i = 0; i < 7; i++) {
      const bx = r() * 900, by = r() * 600, ph = r() * 6, c = cols[i % 4];
      const [x, y] = view(bx + t * 6 + Math.sin(t * 0.7 + ph) * 30, by + Math.sin(t * 1.1 + ph) * 14);
      const flap = Math.floor(t * 12 + ph) % 2; ctx.fillStyle = '#2a1a10'; px(x - F, y - F, 2, 4); ctx.fillStyle = c; if (flap) { px(x - 6 * F, y - 2 * F, 5, 3); px(x + F, y - 2 * F, 5, 3); } else { px(x - 3 * F, y - 4 * F, 2, 5); px(x + F, y - 4 * F, 2, 5); }
    }
  }
  if (Z.id === 'bosque' || Z.id === 'claro') {
    const cols = ['#c8782a', '#e0a03a', '#7aa03a', '#a85a24'];
    for (let i = 0; i < 12; i++) {
      const bx = r() * 900, ph = r() * 6, fall = (t * (10 + r() * 8) + r() * 600) % 600;
      const [x, y] = view(bx + Math.sin(t * 1.5 + ph) * 10 + fall * 0.3, fall);
      ctx.fillStyle = cols[i % 4]; if (Math.floor(t * 4 + ph) % 2) { px(x, y, 5, 2); px(x + F, y + 2 * F, 3, 1); } else { px(x + F, y - F, 2, 4); px(x, y, 4, 2); }
    }
  }
  if (!Z.outdoor) {
    for (let i = 0; i < 16; i++) {
      const bx = r() * 900, by = r() * 600, ph = r() * 6;
      const [x, y] = view(bx + Math.sin(t * 0.3 + ph) * 12, by - t * 3);
      ctx.fillStyle = `rgba(220,210,255,${0.25 + 0.2 * Math.sin(t * 2 + ph)})`; px(x, y, 2, 2);
    }
  }
}
