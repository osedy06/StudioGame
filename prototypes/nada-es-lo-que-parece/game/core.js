// PROTOTYPE - NOT FOR PRODUCTION
// Core: canvas, seeded random, images, input, sound, text and small drawing helpers.
'use strict';
const W = 426, H = 240, T = 16, STEP = 1 / 60;
// ART: the art is cut ART times finer than the world grid. Positions, sizes and collisions stay in world
// units; one world unit holds ART x ART art pixels, so faces and clothes keep their detail.
const ART = 3, F = 1 / ART, snap = (v) => Math.round(v * ART) / ART;
/** A rectangle of w x h art pixels at world (x, y): everything drawn in code uses the same pixel as the art. */
function px(x, y, w, h) { ctx.fillRect(snap(x), snap(y), w * F, h * F); }
const canvas = document.getElementById('c'), ctx = canvas.getContext('2d');
const params = new URLSearchParams(location.search);
const tune = new Proxy({}, { get: (_, k) => (CONFIG[k] && typeof CONFIG[k] === 'object' ? CONFIG[k].value : CONFIG[k]) });
// The game is drawn in a 426x240 world, but the canvas itself is as big as the screen shows it, so
// pixel art is scaled up sharply (no smoothing) and text is drawn at full screen resolution.
let SCALE = 1;
function fit() {
  const f = Math.min(innerWidth / W, innerHeight / H), s = Math.max(0.5, f), dpr = window.devicePixelRatio || 1;
  canvas.style.width = Math.round(W * s) + 'px'; canvas.style.height = Math.round(H * s) + 'px';
  SCALE = s * dpr; canvas.width = Math.round(W * SCALE); canvas.height = Math.round(H * SCALE);
  ctx.imageSmoothingEnabled = false; baseT();
}
/** Resets the transform to world units (one unit = one game pixel). */
function baseT() { ctx.setTransform(canvas.width / W, 0, 0, canvas.height / H, 0, 0); }
addEventListener('resize', fit); fit();
if (window.matchMedia) { try { matchMedia(`(resolution: ${window.devicePixelRatio || 1}dppx)`).addEventListener('change', fit); } catch (e) { /* old browser */ } }
const FONT = (size) => `${size >= 9 ? 700 : 600} ${size}px Verdana, "DejaVu Sans", Tahoma, Arial, sans-serif`;

/** Seeded random. Gameplay uses rng(); each life's world uses its own makeRng(life). */
function makeRng(s) { return () => { s |= 0; s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
let rng = makeRng(Number(params.get('seed')) || CONFIG.seed);
function shuffled(a, r) { a = [...a]; for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);

// ---- Images (Edu's art, inlined in assets.js) --------------------------------------------------
const IMG = {}; let loading = 0;
for (const [k, src] of Object.entries(window.ASSETS || {})) { loading++; const im = new Image(); im.onload = () => loading--; im.onerror = () => loading--; im.src = src; IMG[k] = im; }
/** Draws image k with its foot at (x,y). */
function img(k, x, y, flip, alpha, scale) {
  const im = IMG[k]; if (!im) return; const s = (scale || 1) / ART, w = im.width * s, h = im.height * s, dx = snap(x - w / 2), dy = snap(y - h);
  if (alpha !== undefined) ctx.globalAlpha = alpha;
  if (flip) { ctx.save(); ctx.translate(dx + w, dy); ctx.scale(-1, 1); ctx.drawImage(im, 0, 0, w, h); ctx.restore(); } else ctx.drawImage(im, dx, dy, w, h);
  ctx.globalAlpha = 1;
}
/** A white silhouette of image k (hit flash). */
const flashCache = {};
function flashImg(k) {
  if (flashCache[k]) return flashCache[k]; const im = IMG[k]; if (!im || !im.width) return null;
  const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const g = c.getContext('2d');
  g.drawImage(im, 0, 0); g.globalCompositeOperation = 'source-in'; g.fillStyle = '#ffffff'; g.fillRect(0, 0, c.width, c.height);
  return (flashCache[k] = c);
}
function imgFlash(k, x, y, flip) { const c = flashImg(k); if (!c) return; const w = c.width / ART, h = c.height / ART, dx = snap(x - w / 2), dy = snap(y - h); if (flip) { ctx.save(); ctx.translate(dx + w, dy); ctx.scale(-1, 1); ctx.drawImage(c, 0, 0, w, h); ctx.restore(); } else ctx.drawImage(c, dx, dy, w, h); }
/** World size of image k (its art is ART times finer). */
function isize(k) { const im = IMG[k]; return im && im.width ? [im.width / ART, im.height / ART] : [0, 0]; }
function shadow(x, y, w) { ctx.fillStyle = 'rgba(16,10,24,.32)'; ctx.beginPath(); ctx.ellipse(Math.round(x), Math.round(y), w, w * 0.32, 0, 0, 6.29); ctx.fill(); }

// ---- Input --------------------------------------------------------------------------------------
const keys = {}, justPressed = {}, typed = [];
addEventListener('keydown', e => {
  if (!keys[e.code]) justPressed[e.code] = true; keys[e.code] = true;
  if (e.key && e.key.length === 1) typed.push(e.key);
  if (e.code.startsWith('Arrow') || e.code === 'Space' || e.code === 'Backspace' || e.code === 'Tab') e.preventDefault();
  startAudio();
});
addEventListener('keyup', e => { keys[e.code] = false; });
const pressed = k => !!justPressed[k], held = k => !!keys[k];
const anyPressed = (...ks) => ks.some(pressed);

// ---- Sound: small square-wave blips ----------------------------------------------------------------
let audio = null, muted = false;
function startAudio() { if (audio) return; try { const ac = new (window.AudioContext || window.webkitAudioContext)(); const out = ac.createGain(); out.gain.value = tune.volume; out.connect(ac.destination); audio = { ac, out }; } catch (e) { audio = null; } }
function tone(freq, dur, type = 'square', vol = 0.3, delay = 0) {
  if (!audio || muted) return; const { ac, out } = audio, t0 = ac.currentTime + delay;
  const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(freq, t0);
  g.gain.setValueAtTime(vol, t0); g.gain.exponentialRampToValueAtTime(0.001, t0 + dur); o.connect(g); g.connect(out); o.start(t0); o.stop(t0 + dur + 0.02);
}
function chord(fs, step = 0.08, type = 'square', vol = 0.15) { fs.forEach((f, i) => tone(f, 0.14, type, vol, i * step)); }

// ---- Text and panels ------------------------------------------------------------------------------
function text(s, x, y, size, color, align) {
  // always screen space: world code passes world position minus the camera
  ctx.save(); baseT(); size = Math.max(6, size);
  ctx.font = FONT(size); ctx.textAlign = align || 'center'; ctx.textBaseline = 'middle';
  const tw = ctx.measureText(s).width;
  if (!align || align === 'center') x = Math.max(tw / 2 + 3, Math.min(W - tw / 2 - 3, x)); else if (align === 'left') x = Math.max(3, Math.min(W - tw - 3, x)); else x = Math.max(tw + 3, Math.min(W - 3, x));
  if (!isDark(color)) { ctx.lineJoin = 'round'; ctx.lineWidth = Math.max(1, size * 0.22); ctx.strokeStyle = 'rgba(12,8,18,.92)'; ctx.strokeText(s, x, y); } ctx.fillStyle = color; ctx.fillText(s, x, y);
  ctx.restore();
}
/** Dark text (on paper) gets no dark outline. */
function isDark(c) { const m = /^#([0-9a-f]{6})$/i.exec(c); if (!m) return false; const n = parseInt(m[1], 16); return ((n >> 16) * 0.3 + ((n >> 8) & 255) * 0.59 + (n & 255) * 0.11) < 110; }
function wrap(s, maxW, size) { ctx.font = FONT(Math.max(6, size)); const out = []; for (const para of String(s).split('\n')) { let line = ''; for (const w of para.split(' ')) { const t = line ? line + ' ' + w : w; if (ctx.measureText(t).width > maxW && line) { out.push(line); line = w; } else line = t; } out.push(line); } return out; }
function panel(x, y, w, h, fill) {
  ctx.fillStyle = '#0c0812'; ctx.fillRect(x - 2, y - 2, w + 4, h + 4); ctx.fillStyle = '#c9a04a'; ctx.fillRect(x - 1, y - 1, w + 2, h + 2);
  ctx.fillStyle = fill || '#1c1226'; ctx.fillRect(x, y, w, h);
}
function heart(x, y, full) {
  // a round heart drawn in art pixels: dark rim, body, a soft shade and a shine
  const hp = (cx, cy, r) => { ctx.beginPath(); ctx.moveTo(cx, cy + r * 0.95); ctx.bezierCurveTo(cx - r * 1.25, cy + r * 0.05, cx - r * 0.95, cy - r * 1.05, cx, cy - r * 0.35); ctx.bezierCurveTo(cx + r * 0.95, cy - r * 1.05, cx + r * 1.25, cy + r * 0.05, cx, cy + r * 0.95); ctx.fill(); };
  const cx = x + 4.5, cy = y + 4;
  ctx.fillStyle = '#1a0c14'; hp(cx, cy + 0.2, 5.2);
  ctx.fillStyle = full === 1 ? '#e8384a' : full === 0.5 ? '#9a2a3a' : '#3a2430'; hp(cx, cy, 4.2);
  if (full) { ctx.fillStyle = '#b8243a'; ctx.beginPath(); ctx.ellipse(cx + 1.2, cy + 1.3, 2.2, 1.6, 0.5, 0, 6.29); ctx.fill(); ctx.fillStyle = '#ffb0b8'; px(x + 2, y + 1.7, 3, 2); px(x + 2.4, y + 3, 1, 2); }
}
const events = [];
