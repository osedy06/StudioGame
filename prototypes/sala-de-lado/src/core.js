// PROTOTYPE - NOT FOR PRODUCTION
// Canvas, input, sound and small helpers.
const clamp = (v, a, b) => v < a ? a : v > b ? b : v, lerp = (a, b, t) => a + (b - a) * t, D2R = Math.PI / 180;
const approach = (v, to, d) => v < to ? Math.min(to, v + d) : Math.max(to, v - d);
/** Seeded random: the scenery is the same every time. */
function seeded(a) { return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
let rnd = Math.random;
const rr = (a, b) => a + rnd() * (b - a);
function mk(w, h) { const c = document.createElement('canvas'); c.width = Math.ceil(w); c.height = Math.ceil(h); const x = c.getContext('2d'); x.imageSmoothingEnabled = false; c.x = x; return c; }

const screen = document.getElementById('game'), g = screen.getContext('2d', { alpha: false });
const V = { w: 640, h: CFG.view.h, s: 2 };
/** The picture is drawn at a whole multiple of the art size and only then fitted to the window: always sharp. */
function fit() {
  const W = innerWidth, H = innerHeight;
  V.w = clamp(Math.round(V.h * W / H), CFG.view.minW, CFG.view.maxW);
  const css = Math.min(W / V.w, H / V.h);
  V.s = clamp(Math.ceil(css * (devicePixelRatio || 1) - 0.02), 2, CFG.view.maxScale);
  screen.width = V.w * V.s; screen.height = V.h * V.s;
  screen.style.width = V.w * css + 'px'; screen.style.height = V.h * css + 'px';
  g.imageSmoothingEnabled = false;
}
addEventListener('resize', fit);

// ---------- input ----------
const KEYMAP = {
  left: ['ArrowLeft', 'KeyA'], right: ['ArrowRight', 'KeyD'], up: ['ArrowUp', 'KeyW'], down: ['ArrowDown', 'KeyS'],
  jump: ['Space', 'KeyZ'], hit: ['KeyJ', 'KeyX', 'Mouse0'], dash: ['ShiftLeft', 'ShiftRight', 'KeyK', 'KeyC'], pause: ['Escape', 'KeyP'], mute: ['KeyM'],
};
const held = {}, IN = { now: {}, was: {}, bot: null };
addEventListener('keydown', e => { if (/^(Arrow|Space)/.test(e.code)) e.preventDefault(); if (!e.repeat) { held[e.code] = true; latch[e.code] = true; } wakeSound(); });
addEventListener('keyup', e => { held[e.code] = false; });
addEventListener('mousedown', e => { if (e.button === 0) { held.Mouse0 = latch.Mouse0 = true; } wakeSound(); });
addEventListener('mouseup', () => { held.Mouse0 = false; });
addEventListener('blur', () => { for (const k in held) held[k] = false; if (typeof G !== 'undefined' && G.scene === 'play' && !IN.bot) G.paused = true; });
const latch = {};
function readInput() {
  IN.was = IN.now; const n = IN.now = {};
  if (IN.bot) { Object.assign(n, IN.bot()); return; }
  for (const k in KEYMAP) n[k] = KEYMAP[k].some(c => held[c] || latch[c]);
  for (const k in latch) delete latch[k];
  const p = navigator.getGamepads && [...navigator.getGamepads()].find(Boolean);
  if (p) {
    const b = i => p.buttons[i] && p.buttons[i].pressed, ax = p.axes[0] || 0, ay = p.axes[1] || 0;
    n.left = n.left || ax < -0.4 || b(14); n.right = n.right || ax > 0.4 || b(15); n.up = n.up || ay < -0.5 || b(12); n.down = n.down || ay > 0.5 || b(13);
    n.jump = n.jump || b(0); n.hit = n.hit || b(2) || b(3); n.dash = n.dash || b(1) || b(5) || b(7); n.pause = n.pause || b(9);
    if (b(0) || b(2)) wakeSound();
  }
}
const down = k => !!IN.now[k], hit = k => !!IN.now[k] && !IN.was[k];

// ---------- sound (all synthesised here) ----------
let AC = null, master = null, noiseBuf = null, muted = false, fightGain = null;
function wakeSound() {
  if (AC) { if (AC.state === 'suspended') AC.resume(); return; }
  try { AC = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return; }
  master = AC.createGain(); master.gain.value = muted ? 0 : 0.5; master.connect(AC.destination);
  noiseBuf = AC.createBuffer(1, AC.sampleRate * 2, AC.sampleRate); const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  // wind
  const n = AC.createBufferSource(); n.buffer = noiseBuf; n.loop = true; const f = AC.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 340; f.Q.value = 1.4;
  const gn = AC.createGain(); gn.gain.value = 0.05; const lfo = AC.createOscillator(), lg = AC.createGain(); lfo.frequency.value = 0.09; lg.gain.value = 160; lfo.connect(lg).connect(f.frequency); lfo.start();
  n.connect(f).connect(gn).connect(master); n.start();
  // drone
  for (const [hz, v] of [[73.4, 0.05], [110, 0.03], [174.6, 0.014]]) { const o = AC.createOscillator(), a = AC.createGain(); o.type = 'triangle'; o.frequency.value = hz; a.gain.value = v; o.connect(a).connect(master); o.start(); }
  fightGain = AC.createGain(); fightGain.gain.value = 0; fightGain.connect(master);
  const beat = () => { if (!AC) return; const t = AC.currentTime + 0.05; for (const [d2, v] of [[0, 0.5], [0.25, 0.22], [0.75, 0.32]]) { const o = AC.createOscillator(), a = AC.createGain(); o.frequency.setValueAtTime(92, t + d2); o.frequency.exponentialRampToValueAtTime(38, t + d2 + 0.16); a.gain.setValueAtTime(v, t + d2); a.gain.exponentialRampToValueAtTime(0.001, t + d2 + 0.24); o.connect(a).connect(fightGain); o.start(t + d2); o.stop(t + d2 + 0.3); } };
  setInterval(beat, 1000);
}
function tone(f0, f1, t, type, v, wait = 0) { if (!AC) return; const s = AC.currentTime + wait, o = AC.createOscillator(), a = AC.createGain(); o.type = type; o.frequency.setValueAtTime(f0, s); o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), s + t); a.gain.setValueAtTime(v, s); a.gain.exponentialRampToValueAtTime(0.0008, s + t); o.connect(a).connect(master); o.start(s); o.stop(s + t + 0.02); }
function hiss(f0, f1, t, v, q = 1, type = 'bandpass', wait = 0) { if (!AC) return; const s = AC.currentTime + wait, n = AC.createBufferSource(), f = AC.createBiquadFilter(), a = AC.createGain(); n.buffer = noiseBuf; f.type = type; f.Q.value = q; f.frequency.setValueAtTime(f0, s); f.frequency.exponentialRampToValueAtTime(f1, s + t); a.gain.setValueAtTime(v, s); a.gain.exponentialRampToValueAtTime(0.0008, s + t); n.connect(f).connect(a).connect(master); n.start(s, Math.random()); n.stop(s + t + 0.02); }
const SFX = {
  swing() { hiss(900 + rr(0, 300), 3800, 0.13, 0.32, 1.5); },
  hit() { hiss(2600, 300, 0.12, 0.7, 0.8); tone(210, 70, 0.13, 'square', 0.2); tone(1300, 500, 0.05, 'triangle', 0.2); },
  clang() { for (const f of [820, 1410, 2230]) tone(f * rr(0.97, 1.03), f * 0.98, 0.3, 'triangle', 0.17); hiss(4000, 2500, 0.07, 0.4); },
  clash() { for (const f of [1180, 1770, 2960, 3710]) tone(f, f * 0.99, 0.65, 'triangle', 0.18); hiss(6000, 1500, 0.2, 0.5); tone(120, 40, 0.25, 'sine', 0.6); },
  jump() { tone(230, 420, 0.1, 'triangle', 0.1); hiss(600, 1200, 0.07, 0.09); }, air() { tone(400, 900, 0.18, 'sine', 0.16); hiss(1500, 4000, 0.2, 0.15); },
  land() { hiss(420, 120, 0.09, 0.35, 0.7, 'lowpass'); }, step() { hiss(rr(500, 900), 250, 0.035, 0.08, 1); }, dash() { hiss(700, 2600, 0.2, 0.35, 0.9); },
  hurt() { tone(330, 80, 0.3, 'sawtooth', 0.22); hiss(1200, 200, 0.2, 0.5); }, glint() { tone(2100, 2900, 0.16, 'sine', 0.13); tone(3100, 3900, 0.12, 'sine', 0.06, 0.03); },
  heavy() { hiss(500, 1600, 0.2, 0.42, 0.8); tone(140, 60, 0.18, 'sine', 0.25); }, smash() { tone(95, 28, 0.5, 'sine', 0.9); hiss(900, 80, 0.45, 0.9, 0.5, 'lowpass'); },
  bones() { for (let i = 0; i < 7; i++) tone(rr(500, 1300), rr(300, 500), 0.05, 'square', 0.07, i * rr(0.03, 0.06)); }, shatter() { hiss(1800, 300, 0.4, 0.9, 0.6); for (let i = 0; i < 6; i++) tone(rr(300, 900), 150, 0.08, 'square', 0.1, i * 0.035); },
  gate() { hiss(300, 120, 0.4, 0.7, 0.8, 'lowpass'); for (const f of [180, 263, 391]) tone(f, f * 0.97, 0.5, 'square', 0.07, 0.12); }, bat() { tone(2300, 3300, 0.07, 'square', 0.05); tone(2900, 2100, 0.08, 'square', 0.04, 0.08); },
  heal() { [523, 659, 784].forEach((f, i) => tone(f, f, 0.3, 'triangle', 0.13, i * 0.07)); }, relic() { [392, 523, 659, 784, 1047].forEach((f, i) => tone(f, f, 0.7, 'triangle', 0.14, i * 0.12)); },
  end() { [262, 330, 392, 523].forEach((f, i) => tone(f, f, 1.4, 'triangle', 0.12, i * 0.16)); },
};
