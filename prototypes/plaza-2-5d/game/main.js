// PROTOTYPE - NOT FOR PRODUCTION
// Camera, light glow, on-screen text and the main loop.
let R, cam, comp, bloom, quality = 2, slowFrames = 0; const look = v3(0, 1, 4), $ = id => document.getElementById(id); let shownHearts = -1;
function initView() {
  R = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance', preserveDrawingBuffer: location.hash.includes('qa') }); R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap; R.toneMapping = THREE.NoToneMapping; document.body.prepend(R.domElement);
  cam = new THREE.PerspectiveCamera(C.camera.fov, 1, 1, 90); const rt = new THREE.WebGLRenderTarget(8, 8, { type: THREE.HalfFloatType, samples: 4 }); comp = new THREE.EffectComposer(R, rt); comp.addPass(new THREE.RenderPass(scene, cam)); bloom = new THREE.UnrealBloomPass(new THREE.Vector2(8, 8), .2, .3, 1.05); comp.addPass(bloom); comp.addPass(new THREE.OutputPass()); addEventListener('resize', size); size();
}
function size() { const w = innerWidth, h = innerHeight; R.setPixelRatio(Math.min(devicePixelRatio || 1, 2)); R.setSize(w, h); comp.setPixelRatio(R.getPixelRatio()); comp.setSize(w, h); cam.aspect = w / h; cam.updateProjectionMatrix(); }
function camera(dt) {
  const T = C.camera; if (G.mode === 'title') { // low, slow turn around the sleeping creature
    const a = .5 + Math.sin(G.t * .16) * .42; cam.position.set(B.p.x + Math.sin(a) * 11.5, HI + 3.6 + Math.sin(G.t * .23) * .5, B.p.z + Math.cos(a) * 11.5); cam.lookAt(B.p.x - 2.6 * Math.cos(a), HI + 1.1, B.p.z + 2.6 * Math.sin(a)); G.yaw = a; return; }
  if (held('KeyQ')) G.wy = (G.wy ?? T.yaw) - dt * 1.3; if (held('KeyE')) G.wy = (G.wy ?? T.yaw) + dt * 1.3; G.wy = clamp(G.wy ?? T.yaw, -T.yawMax, T.yawMax); G.yaw = damp(G.yaw, G.wy, 7, dt);
  const d = Math.hypot(B.p.x - H.p.x, B.p.z - H.p.z), k = B.state === 'sleep' || B.state === 'dead' ? .12 : clamp(.42 - Math.max(0, d - 9) * .03, .1, .42); const tx = lerp(H.p.x, B.p.x, k), tz = lerp(H.p.z, B.p.z, k), ty = lerp(H.p.y, Math.max(0, B.y - 1.6), k) + 1; look.x = damp(look.x, tx, 5, dt); look.y = damp(look.y, ty, 4, dt); look.z = damp(look.z, tz, 5, dt);
  G.dist = damp(G.dist || 20, clamp(T.near + (d - 4) * .75, T.near, T.far), 2.6, dt); G.zoom = damp(G.zoom, 0, 9, dt); const D = G.dist * (1 - G.zoom) * (cam.aspect < 1.2 ? 1.35 : 1), h = Math.cos(T.tilt) * D; cam.position.set(look.x + Math.sin(G.yaw) * h, look.y + Math.sin(T.tilt) * D, look.z + Math.cos(G.yaw) * h);
  cam.lookAt(look); if (G.shake > .001) { const s = G.shake * .34; cam.position.x += Math.sin(G.rt * 71) * s; cam.position.y += Math.sin(G.rt * 93 + 1) * s; cam.rotation.z += Math.sin(G.rt * 57) * s * .035; }
}
function heartsUI() { if (shownHearts === H.hearts) return; shownHearts = H.hearts; const c = $('hearts'), x = c.getContext('2d'), P = ['.XX.XX.', 'XrrXrrX', 'XrwrrrX', '.XrrrX.', '..XrX..', '...X...']; x.clearRect(0, 0, c.width, c.height); for (let i = 0; i < C.hero.hearts; i++) P.forEach((r, j) => [...r].forEach((q, k) => { if (q === '.') return; x.fillStyle = q === 'X' ? '#1b0f1c' : i < H.hearts ? (q === 'w' ? '#ffd0d0' : '#e5303c') : '#4a3a52'; x.fillRect((i * 8 + k) * 4, j * 4, 4, 4); })); }
function say(s) { $('say').textContent = s || ''; $('say').style.opacity = s ? 1 : 0; }
const TIPS = [[0, 'WASD o flechas: moverte · Espacio o clic: atacar · Shift o K: esquivar'], [7, 'Pegarle de frente no sirve: se cubre o salta. Haz que falle y castígala.'], [14, 'Si brilla en rojo va a atacar. Si brilla en dorado, es tu momento.'], [21, 'Q y E: girar la vista · T: que solo te siga, sin pelear'], [28, '']];
function start() { G.mode = 'play'; G.st = 0; $('title').style.display = 'none'; $('hud').style.opacity = 1; B.t = 0; audioOn(); G.yaw = C.camera.yaw + .5; look.set(0, 1.6, 2); G.dist = 23; }
function restart() { rebuild(); resetHero(); resetBeast(); B.wave = null; B.second = false; G.over = null; G.st = 40; $('end').style.display = 'none'; G.slow = 0; }
function tick(real) {
  G.rt = (G.rt || 0) + real; G.freeze -= real; G.slow -= real; let dt = G.freeze > 0 ? 0 : real * (G.slow > 0 ? .3 : 1); if (G.paused) dt = 0; G.t += dt;
  if (G.mode === 'title') { if (hit('Enter', 'Space', 'Mouse')) { start(); for (const k in just) delete just[k]; } }
  else { G.st += real; if (hit('KeyR') || (G.over && G.over.t > 1.8 && hit('Enter'))) restart(); if (hit('Escape', 'KeyP')) G.paused = !G.paused; if (hit('KeyN')) muted = !muted; if (hit('KeyT')) { G.calm = !G.calm; if (!['dead', 'sleep', 'wake', 'air'].includes(B.state)) go('stalk', { think: 1 }); G.note = [G.calm ? 'Modo paseo: súbela por escaleras, muros y ruinas, y mira sus patas. T para pelear.' : 'Modo pelea', 4]; } for (const k of ['KeyR', 'Escape', 'KeyP', 'KeyN', 'KeyT', 'Enter']) delete just[k]; }
  if (dt > 0) {
    const inp = window.QA_INPUT || (G.mode === 'play' ? { x: (held('KeyD', 'ArrowRight') ? 1 : 0) - (held('KeyA', 'ArrowLeft') ? 1 : 0), y: (held('KeyS', 'ArrowDown') ? 1 : 0) - (held('KeyW', 'ArrowUp') ? 1 : 0), atk: hit('Space', 'KeyJ', 'Mouse'), dodge: hit('ShiftLeft', 'ShiftRight', 'KeyK') } : { x: 0, y: 0 });
    for (let left = dt; left > 1e-6;) { const s = Math.min(left, 1 / 60); left -= s; updateHero(s, inp); inp.atk = inp.dodge = false; updateBeast(s); } updateFx(dt, G.yaw); W.push.value[0].copy(H.p); W.push.value[1].set(B.p.x, groundAt(B.p.x, B.p.z), B.p.z);
  }
  if (dt > 0 || G.mode === 'title') for (const k in just) delete just[k]; else if (G.paused) for (const k in just) delete just[k];
  G.shake *= Math.exp(-6 * real); camera(real); for (const b of W.boards) b.rotation.y = G.yaw; W.sun.target.position.set(look.x, look.y, look.z - 2); if (G.mode === 'title') W.sun.target.position.copy(B.p); W.sun.position.copy(W.sun.target.position).add(v3(-15, 21, 15));
  heartsUI(); G.hurt = Math.max(0, (G.hurt || 0) - real * 2.2); $('hurt').style.opacity = G.hurt;
  if (G.mode === 'play') { if (G.note) { G.note[1] -= real; say(G.note[0]); if (G.note[1] < 0) G.note = null; } else say(G.paused ? 'Pausa · Esc para seguir' : G.over ? '' : G.st < 30 ? TIPS.filter(t => t[0] <= G.st).pop()[1] : ''); }
  if (G.over) { G.over.t += real; if (G.over.t > 1.8 && $('end').style.display !== 'flex') { $('end').style.display = 'flex'; $('endt').textContent = G.over.win ? 'La criatura cae' : 'Has caído'; } }
}
function draw() { comp.render(); }
let last = 0; function loop(t) { requestAnimationFrame(loop); const real = Math.min(.05, (t - last) / 1000 || .016); const raw = t - last; last = t; tick(real); draw();
  if (raw < 400 && document.visibilityState === 'visible') { slowFrames = raw > 27 ? slowFrames + 1 : Math.max(0, slowFrames - .5); if (slowFrames > 70 && quality > 0) { slowFrames = 0; quality--; if (quality === 1) { bloom.enabled = false; W.sun.shadow.mapSize.set(1024, 1024); if (W.sun.shadow.map) { W.sun.shadow.map.dispose(); W.sun.shadow.map = null; } } else { comp.renderTarget1.samples = comp.renderTarget2.samples = 0; comp.renderTarget1.dispose(); comp.renderTarget2.dispose(); for (const l of W.lamps) l.visible = false; } } } } // slower computers lose glow, never sharpness
loadArt().then(() => { initView(); buildWorld(); initFx(); initBeast(); initHero(); $('load').style.display = 'none'; $('title').style.display = 'flex'; window.READY = true; if (!location.hash.includes('qa')) requestAnimationFrame(loop); }).catch(e => { $('load').textContent = 'No se pudo abrir: ' + e.message; console.error(e); });
