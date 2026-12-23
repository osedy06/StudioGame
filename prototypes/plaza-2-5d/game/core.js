// PROTOTYPE - NOT FOR PRODUCTION
// Shared state, input, sound, maths and the materials that keep pixel art sharp in 3D.
const V3 = THREE.Vector3, C = window.CFG;
const v3 = (x = 0, y = 0, z = 0) => new V3(x, y, z);
const clamp = (x, a, b) => Math.max(a, Math.min(b, x)), lerp = (a, b, t) => a + (b - a) * t;
const ease = t => t * t * (3 - 2 * t), damp = (a, b, k, dt) => lerp(a, b, 1 - Math.exp(-k * dt));
const angDiff = (a, b) => { let d = (b - a) % (Math.PI * 2); if (d > Math.PI) d -= Math.PI * 2; if (d < -Math.PI) d += Math.PI * 2; return d; };
let seed = 7; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const G = { t: 0, freeze: 0, slow: 0, shake: 0, zoom: 0, yaw: C.camera.yaw, mode: 'title', calm: false, over: null };

// ---- Input ---------------------------------------------------------------------------------------
const keys = {}, just = {};
addEventListener('keydown', e => { if (!keys[e.code]) just[e.code] = true; keys[e.code] = true; if (/^(Arrow|Space|Tab)/.test(e.code)) e.preventDefault(); audioOn(); });
addEventListener('keyup', e => { keys[e.code] = false; });
addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
addEventListener('mousedown', e => { audioOn(); if (e.button === 0) just.Mouse = true; });
const hit = (...k) => k.some(c => just[c]), held = (...k) => k.some(c => keys[c]);

// ---- Sound: everything is synthesised, no recorded files -------------------------------------------
let au = null, muted = false;
function audioOn() {
  if (au) { if (au.ac.state === 'suspended') au.ac.resume(); return; }
  try {
    const ac = new (window.AudioContext || window.webkitAudioContext)(), out = ac.createGain(); out.gain.value = C.volume; out.connect(ac.destination);
    const n = ac.createBuffer(1, ac.sampleRate, ac.sampleRate), d = n.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    au = { ac, out, n };
  } catch (e) { au = null; }
}
function tone(f0, f1, dur, type = 'square', vol = 0.3, delay = 0) {
  if (!au || muted) return; const t = au.ac.currentTime + delay, o = au.ac.createOscillator(), g = au.ac.createGain();
  o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), t + dur);
  g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur); o.connect(g); g.connect(au.out); o.start(t); o.stop(t + dur + 0.02);
}
function noise(freq, dur, vol = 0.4, q = 1, end = freq) {
  if (!au || muted) return; const t = au.ac.currentTime, s = au.ac.createBufferSource(), f = au.ac.createBiquadFilter(), g = au.ac.createGain();
  s.buffer = au.n; s.loop = true; f.type = 'bandpass'; f.Q.value = q; f.frequency.setValueAtTime(freq, t); f.frequency.exponentialRampToValueAtTime(end, t + dur);
  g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur); s.connect(f); f.connect(g); g.connect(au.out); s.start(t, Math.random()); s.stop(t + dur + 0.02);
}
const SND = {
  swing: () => noise(900, 0.16, 0.35, 1.2, 3200), hit: () => { noise(500, 0.14, 0.8, 0.8, 160); tone(180, 60, 0.16, 'square', 0.35); },
  block: () => { tone(1500, 900, 0.22, 'triangle', 0.4); tone(2210, 1700, 0.3, 'sine', 0.25); noise(3200, 0.08, 0.4); },
  step: v => noise(140, 0.09, 0.28 * v, 1, 70), thud: () => { noise(120, 0.35, 1.1, 0.7, 45); tone(90, 32, 0.4, 'sine', 0.8); },
  crash: () => { noise(300, 0.6, 1.1, 0.5, 80); noise(1800, 0.3, 0.4, 0.6, 500); tone(110, 28, 0.5, 'sine', 0.8); },
  roar: () => { tone(170, 58, 0.9, 'sawtooth', 0.42); tone(121, 47, 1.0, 'sawtooth', 0.38); noise(600, 0.8, 0.35, 1.5, 220); },
  growl: () => { tone(82, 55, 0.4, 'sawtooth', 0.3); noise(260, 0.35, 0.2, 2, 140); }, warn: () => tone(420, 760, 0.18, 'triangle', 0.22),
  dodge: () => noise(1400, 0.2, 0.22, 0.8, 500), hurt: () => { tone(260, 90, 0.25, 'square', 0.35); noise(700, 0.15, 0.5); },
  perfect: () => { tone(880, 1320, 0.3, 'sine', 0.3); tone(1320, 1760, 0.4, 'sine', 0.2, 0.08); }, win: () => [523, 659, 784, 1046].forEach((f, i) => tone(f, f, 0.35, 'triangle', 0.25, i * 0.13)),
};

// ---- Pixel art, sharp at any size ------------------------------------------------------------------
// Each art pixel keeps a hard edge exactly one screen pixel wide: no blur, no shimmer.
const SHARP = `
#ifdef USE_MAP
  vec2 pSize = vec2(textureSize(map, 0)), pUv = vMapUv * pSize, pW = max(fwidth(pUv), vec2(1e-4)), pSeam = floor(pUv + .5);
  vec4 sampledDiffuseColor = textureGrad(map, (pSeam + clamp((pUv - pSeam) / pW, -.5, .5)) / pSize, dFdx(vMapUv), dFdy(vMapUv));
  diffuseColor *= sampledDiffuseColor;
#endif`;
function sharp(mat, extra) {
  mat.onBeforeCompile = s => { s.fragmentShader = s.fragmentShader.replace('#include <map_fragment>', SHARP); if (extra) extra(s); };
  mat.customProgramCacheKey = () => 'sharp' + (extra ? extra.toString().length : 0); return mat;
}
const IMG = {}, TEX = {};
function loadArt() { return Promise.all(Object.entries(window.ASSETS).map(([n, u]) => new Promise((ok, no) => { const i = new Image(); i.onload = () => { IMG[n] = i; ok(); }; i.onerror = () => no(new Error(n)); i.src = u; }))); }
function setup(t, srgb = true) { t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace; t.needsUpdate = true; return t; }
function tex(n, mirror) { const k = n + (mirror ? '_m' : ''); if (TEX[k]) return TEX[k]; const t = setup(new THREE.Texture(IMG[n])); t.wrapS = t.wrapT = mirror ? THREE.MirroredRepeatWrapping : THREE.RepeatWrapping; return TEX[k] = t; }
function canvas(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d', { willReadFrequently: true })]; }
// Relief: light parts of the drawing stand out, dark joints sink, so lamps and hits light every stone.
function relief(src, strength, repeat = true) {
  const w = src.width, h = src.height, [c, x] = canvas(w, h); x.drawImage(src, 0, 0); const im = x.getImageData(0, 0, w, h), d = im.data, L = new Float32Array(w * h);
  for (let i = 0; i < L.length; i++) L[i] = Math.min(150, d[i * 4] * .3 + d[i * 4 + 1] * .59 + d[i * 4 + 2] * .11) / 255 * strength;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const p = j * w + i, nx = L[j * w + (i + w - 1) % w] - L[j * w + (i + 1) % w], ny = L[((j + 1) % h) * w + i] - L[((j + h - 1) % h) * w + i], k = 1 / Math.hypot(nx, ny, 1);
    d[p * 4] = 127.5 + nx * k * 127.5; d[p * 4 + 1] = 127.5 + ny * k * 127.5; d[p * 4 + 2] = 127.5 + k * 127.5; d[p * 4 + 3] = 255;
  }
  x.putImageData(im, 0, 0); const t = setup(new THREE.CanvasTexture(c), false); if (repeat) t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}
const MATS = {};
function mat(n, mirror) { return MATS[n] || (MATS[n] = sharp(new THREE.MeshLambertMaterial({ map: tex(n, mirror), normalMap: Object.assign(relief(IMG[n], 1.6), { wrapS: mirror ? 1002 : 1000, wrapT: mirror ? 1002 : 1000 }) }))); }
// A flat drawing gets rounded shading: its normals bulge from the middle of each row to the sides.
function roundNormals(src) {
  const w = src.width, h = src.height, [c, x] = canvas(w, h); x.drawImage(src, 0, 0); const im = x.getImageData(0, 0, w, h), d = im.data;
  for (let j = 0; j < h; j++) {
    let a = -1, b = -1; for (let i = 0; i < w; i++) if (d[(j * w + i) * 4 + 3] > 128) { if (a < 0) a = i; b = i; }
    for (let i = 0; i < w; i++) { const p = (j * w + i) * 4, u = b > a ? clamp((i - (a + b) / 2) / ((b - a) / 2 + 1), -1, 1) : 0, nx = u * .75, ny = .3, nz = Math.sqrt(1 - nx * nx) , k = 1 / Math.hypot(nx, ny, nz); d[p] = 127.5 + nx * k * 127.5; d[p + 1] = 127.5 + ny * k * 127.5; d[p + 2] = 127.5 + nz * k * 127.5; d[p + 3] = 255; }
  }
  x.putImageData(im, 0, 0); return setup(new THREE.CanvasTexture(c), false);
}
function bled(img) { // colour runs past the outline so the edge has no pale fringe
  const w = img.width + 2, h = img.height + 2, [c, x] = canvas(w, h); x.drawImage(img, 1, 1); const im = x.getImageData(0, 0, w, h), d = im.data, s = d.slice();
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const p = (j * w + i) * 4; if (s[p + 3] > 128) { d[p + 3] = 255; continue; } let r = 0, g = 0, b = 0, n = 0;
    for (let v = -1; v < 2; v++) for (let u = -1; u < 2; u++) { const a = i + u, e = j + v; if (a < 0 || e < 0 || a >= w || e >= h) continue; const q = (e * w + a) * 4; if (s[q + 3] > 128) { r += s[q]; g += s[q + 1]; b += s[q + 2]; n++; } }
    if (n) { d[p] = r / n; d[p + 1] = g / n; d[p + 2] = b / n; } else { d[p] = 30; d[p + 1] = 20; d[p + 2] = 20; } d[p + 3] = 0; }
  // straight pixels, not premultiplied canvas data, so the bled colour survives
  const t = new THREE.DataTexture(new Uint8Array(d.buffer), w, h, THREE.RGBAFormat); t.flipY = true; setup(t); t.userData = { w, h, c, d }; return t;
}
// Builds one mesh out of textured quads and triangles.
class Build {
  constructor() { this.p = []; this.u = []; }
  tri(a, b, c, ua, ub, uc) { this.p.push(...a, ...b, ...c); this.u.push(...ua, ...ub, ...uc); return this; }
  quad(a, b, c, d, u0 = 0, v0 = 0, u1 = 1, v1 = 1) { return this.tri(a, b, c, [u0, v0], [u1, v0], [u1, v1]).tri(a, c, d, [u0, v0], [u1, v1], [u0, v1]); } // bottom-left, bottom-right, top-right, top-left
  mesh(m, parent, cast = true) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(this.u, 2)); g.computeVertexNormals(); const o = new THREE.Mesh(g, m); o.castShadow = cast; o.receiveShadow = true; parent.add(o); return o; }
}
