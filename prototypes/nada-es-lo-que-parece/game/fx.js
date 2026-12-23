// PROTOTYPE - NOT FOR PRODUCTION
// Visual life, all drawn in code: living fire with sparks, glows, the crypt's rune circle and
// light shaft, carved pedestals, and dark outlines that keep characters readable on any ground.
'use strict';

// ---- Fire --------------------------------------------------------------------------------------------
/** A flickering pixel flame with its foot at (x,y). s scales it (1 = torch, 1.6 = brazier). */
function drawFire(x, y, s, t, seed) {
  const k = seed || 0, f1 = Math.sin(t * 13 + k) * 0.5 + Math.sin(t * 7.3 + k * 2) * 0.5, f2 = Math.sin(t * 17 + k * 3);
  const layers = [['#c8321a', 1, 0], ['#ff6a1a', 0.78, 0.6], ['#ffb02e', 0.55, 1.1], ['#fff2a8', 0.3, 1.5]];
  for (const [col, sc, dy] of layers) {
    const h = Math.round((9 + f1 * 1.6) * s * sc), w = Math.round((5 + f2 * 0.6) * s * sc);
    ctx.fillStyle = col;
    for (let i = 0; i < h; i++) {
      const p = i / h, ww = Math.max(1, Math.round(w * (1 - p * p) * (i < 2 ? 0.8 : 1))), sway = Math.round(Math.sin(t * 9 + i * 0.7 + k) * p * 1.6 * s);
      ctx.fillRect(Math.round(x - ww / 2) + sway, Math.round(y - dy * s - i), ww, 1);
    }
  }
}
/** Sparks drift up from fires. Call once per frame for each fire. */
function emitSparks(x, y, rate) { if (rng() < rate * STEP * 60 * 0.06) Z.fx.push({ type: 'spark', x: x + (rng() - 0.5) * 6, y, vx: (rng() - 0.5) * 10, t: 0, life: 0.6 + rng() * 0.7 }); }
function drawSpark(f) { const k = f.t / f.life; if (k >= 1) return; ctx.fillStyle = k < 0.4 ? '#fff2a8' : k < 0.7 ? '#ffb02e' : '#ff6a1a'; ctx.fillRect(Math.round(f.x + f.vx * f.t + Math.sin(f.t * 8 + f.x) * 2), Math.round(f.y - f.t * 26), 1, 1); }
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
  for (const [k, w, al] of [[1, 3, 0.18], [1, 1, 0.9], [0.8, 1, 0.7]]) {
    ctx.strokeStyle = `rgba(90,170,255,${a * al})`; ctx.lineWidth = w; ctx.beginPath(); ctx.ellipse(cx, cy, rx * k, ry * k, 0, 0, 6.29); ctx.stroke();
  }
  // runes between the rings, slowly turning
  const n = 18; ctx.fillStyle = `rgba(150,210,255,${a})`;
  for (let i = 0; i < n; i++) {
    const ang = i / n * 6.29 + t * 0.15, px = cx + Math.cos(ang) * rx * 0.9, py = cy + Math.sin(ang) * ry * 0.9, r = makeRng(i * 13 + 5);
    for (let j = 0; j < 4; j++) ctx.fillRect(Math.round(px + (r() - 0.5) * 4), Math.round(py + (r() - 0.5) * 3), r() < 0.5 ? 2 : 1, 1);
  }
  // four diamond nodes
  for (let i = 0; i < 4; i++) { const ang = i * Math.PI / 2 + t * 0.15, px = Math.round(cx + Math.cos(ang) * rx), py = Math.round(cy + Math.sin(ang) * ry); ctx.fillStyle = `rgba(170,225,255,${a + 0.2})`; ctx.fillRect(px - 1, py - 2, 2, 4); ctx.fillRect(px - 2, py - 1, 4, 2); }
  ctx.restore();
  glow(cx, cy, rx * 0.9, '60,130,255', 0.08 + 0.06 * power);
}
/** A beam of pale light falling from (x, y0) to (x, y1). */
function lightShaft(x, y0, y1, w, t) {
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  const g = ctx.createLinearGradient(0, y0, 0, y1); g.addColorStop(0, 'rgba(170,200,255,0)'); g.addColorStop(0.35, 'rgba(170,200,255,.10)'); g.addColorStop(1, 'rgba(190,215,255,.20)');
  ctx.fillStyle = g; ctx.fillRect(x - w / 2, y0, w, y1 - y0);
  ctx.fillStyle = 'rgba(200,225,255,.06)'; ctx.fillRect(x - w / 4, y0, w / 2, y1 - y0);
  for (let i = 0; i < 10; i++) { const r = makeRng(i * 7 + 3), py = y0 + ((r() * (y1 - y0) - t * (6 + r() * 6)) % (y1 - y0) + (y1 - y0)) % (y1 - y0), px = x + (r() - 0.5) * w * 0.8; ctx.fillStyle = 'rgba(230,240,255,.35)'; ctx.fillRect(Math.round(px), Math.round(py), 1, 1); }
  ctx.restore();
}
/** A carved stone pedestal with a framed plaque. Returns the plaque centre. */
function pedestal(x, y) {
  const o = '#120c1c';
  ctx.fillStyle = 'rgba(10,8,20,.4)'; ctx.beginPath(); ctx.ellipse(x, y, 13, 4, 0, 0, 6.29); ctx.fill();
  ctx.fillStyle = o; ctx.fillRect(x - 12, y - 22, 24, 22);
  ctx.fillStyle = '#4c4664'; ctx.fillRect(x - 11, y - 21, 22, 20);
  ctx.fillStyle = '#625a80'; ctx.fillRect(x - 11, y - 21, 22, 2); ctx.fillRect(x - 11, y - 21, 2, 20);
  ctx.fillStyle = '#35304a'; ctx.fillRect(x - 11, y - 3, 22, 2); ctx.fillRect(x + 9, y - 21, 2, 20);
  ctx.fillStyle = o; ctx.fillRect(x - 8, y - 18, 16, 13); ctx.fillStyle = '#2a2540'; ctx.fillRect(x - 7, y - 17, 14, 11); ctx.fillStyle = '#3a3454'; ctx.fillRect(x - 7, y - 17, 14, 1);
  // the bowl on top
  ctx.fillStyle = o; ctx.fillRect(x - 10, y - 27, 20, 6); ctx.fillStyle = '#6a5a4a'; ctx.fillRect(x - 9, y - 26, 18, 4); ctx.fillStyle = '#8a7a64'; ctx.fillRect(x - 9, y - 26, 18, 1); ctx.fillStyle = '#2a1a10'; ctx.fillRect(x - 7, y - 27, 14, 1);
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
      glow(x, y, 6, '190,255,120', 0.35 * on * k); ctx.fillStyle = `rgba(230,255,170,${on * k})`; ctx.fillRect(Math.round(x), Math.round(y), 1, 1);
    }
  }
  if (Z.outdoor && N < 0.3) {
    const cols = ['#ffe14a', '#ff8ac8', '#9ad8ff', '#ffffff'];
    for (let i = 0; i < 7; i++) {
      const bx = r() * 900, by = r() * 600, ph = r() * 6, c = cols[i % 4];
      const [x, y] = view(bx + t * 6 + Math.sin(t * 0.7 + ph) * 30, by + Math.sin(t * 1.1 + ph) * 14);
      const flap = Math.floor(t * 12 + ph) % 2; ctx.fillStyle = c; ctx.fillRect(Math.round(x) - (flap ? 2 : 1), Math.round(y), flap ? 2 : 1, flap ? 1 : 2); ctx.fillRect(Math.round(x) + 1, Math.round(y), flap ? 2 : 1, flap ? 1 : 2);
    }
  }
  if (Z.id === 'bosque' || Z.id === 'claro') {
    const cols = ['#c8782a', '#e0a03a', '#7aa03a', '#a85a24'];
    for (let i = 0; i < 12; i++) {
      const bx = r() * 900, ph = r() * 6, fall = (t * (10 + r() * 8) + r() * 600) % 600;
      const [x, y] = view(bx + Math.sin(t * 1.5 + ph) * 10 + fall * 0.3, fall);
      ctx.fillStyle = cols[i % 4]; ctx.fillRect(Math.round(x), Math.round(y), 2, 1); if (Math.floor(t * 4 + ph) % 2) ctx.fillRect(Math.round(x) + 1, Math.round(y) + 1, 1, 1);
    }
  }
  if (!Z.outdoor) {
    for (let i = 0; i < 16; i++) {
      const bx = r() * 900, by = r() * 600, ph = r() * 6;
      const [x, y] = view(bx + Math.sin(t * 0.3 + ph) * 12, by - t * 3);
      ctx.fillStyle = `rgba(220,210,255,${0.25 + 0.2 * Math.sin(t * 2 + ph)})`; ctx.fillRect(Math.round(x), Math.round(y), 1, 1);
    }
  }
}
