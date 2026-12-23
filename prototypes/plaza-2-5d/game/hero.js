// PROTOTYPE - NOT FOR PRODUCTION
// The hero: Edu's pixel art standing in the 3D world, with real height, shadow and light.
const H = { p: v3(0, 0, 8.4), v: v3(), vy: 0, dir: 3, face: Math.PI, hearts: C.hero.hearts, alive: true, walk: 0, atk: null, combo: 0, chain: 0, dodge: 0, dodgeCd: 0, inv: 0, stag: 0, push(x, z) { this.tryMove(x, z); } };
const HF = {};
function initHero() {
  for (const n of Object.keys(IMG)) if (/^(hero|atk)_/.test(n)) { const t = bled(IMG[n]), { w, h, d } = t.userData; let s = 0, c = 0; for (let j = Math.floor(h * .82); j < h; j++) for (let i = 0; i < w; i++) if (d[(j * w + i) * 4 + 3] > 128) { s += i; c++; } HF[n] = { t, n: roundNormals(t.userData.c), w, h, ax: n.startsWith('atk') ? s / c / w : .5 }; }
  H.mat = sharp(new THREE.MeshLambertMaterial({ map: HF.hero_stand.t, normalMap: HF.hero_stand.n, alphaTest: .5, alphaToCoverage: true, side: THREE.DoubleSide, emissive: 0x000000 })); H.m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1).translate(0, .5, 0), H.mat); H.m.castShadow = true; H.m.frustumCulled = false; scene.add(H.m);
  // seen through walls and pillars as a blue silhouette, so the player never loses the hero
  H.back = new THREE.Mesh(H.m.geometry, sharp(new THREE.MeshBasicMaterial({ map: HF.hero_stand.t, alphaTest: .5, depthFunc: THREE.GreaterDepth, depthWrite: false, transparent: true, opacity: .75, side: THREE.DoubleSide }), s => { s.fragmentShader = s.fragmentShader.replace('#include <opaque_fragment>', 'outgoingLight = vec3(.16,.32,.75);\n#include <opaque_fragment>'); })); H.back.renderOrder = 1; H.m.renderOrder = 2; H.mat.transparent = true; H.back.frustumCulled = false; H.m.add(H.back);
  H.glow = new THREE.PointLight(0xffd8b0, 7, 5, 1.6); scene.add(H.glow); // keeps the hero readable at dusk
  H.dots = new THREE.Mesh(new THREE.CircleGeometry(.4, 12).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0x120a1c, transparent: true, opacity: .45, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3 })); scene.add(H.dots);
  setFrame('hero_stand');
}
const HU = C.hero.height / 92; // metres per art pixel
function setFrame(n) { if (H.frame === n) return; H.frame = n; const f = HF[n]; H.mat.map = f.t; H.mat.normalMap = f.n; H.back.material.map = f.t; H.m.scale.set(f.w * HU, f.h * HU * 1.12, 1); H.ox = (.5 - f.ax) * f.w * HU; }
function highAt(x, z) { const r = .16; return Math.max(groundAt(x, z), groundAt(x + r, z), groundAt(x - r, z), groundAt(x, z + r), groundAt(x, z - r)); }
H.tryMove = function (dx, dz) { const ok = (x, z) => highAt(x, z) - this.p.y <= C.hero.stepUp; const x = this.p.x + dx, z = this.p.z + dz; if (ok(x, z)) { this.p.x = x; this.p.z = z; } else if (ok(x, this.p.z)) this.p.x = x; else if (ok(this.p.x, z)) this.p.z = z; const ox = this.p.x, oz = this.p.z; collide(this.p, C.hero.radius); if (highAt(this.p.x, this.p.z) - this.p.y > C.hero.stepUp) { this.p.x = ox; this.p.z = oz; } };
function resetHero() { Object.assign(H, { hearts: C.hero.hearts, alive: true, atk: null, dodge: 0, inv: 0, stag: 0, vy: 0, face: Math.PI, dir: 3, dead: 0, combo: 0, dodgeCd: 0 }); H.p.set(0, 0, 8.4); H.v.set(0, 0, 0); }
function dirOf(yaw) { const a = angDiff(G.yaw, yaw), s = Math.sin(a), c = Math.cos(a); return Math.abs(s) > Math.abs(c) * .9 ? (s > 0 ? 2 : 1) : c > 0 ? 0 : 3; }
function updateHero(dt, inp) {
  const S = C.hero; H.inv -= dt; H.dodgeCd -= dt; H.stag -= dt; H.chain -= dt; let mx = inp.x, my = inp.y; const l = Math.hypot(mx, my); if (l > 1) { mx /= l; my /= l; }
  let wx = mx * Math.cos(G.yaw) + my * Math.sin(G.yaw), wz = -mx * Math.sin(G.yaw) + my * Math.cos(G.yaw); if (!H.alive) { H.dead += dt; wx = wz = 0; }
  const busy = H.dodge > 0 || H.stag > 0 || !H.alive; if (inp.dodge) H.wantD = .18; if (inp.atk) H.wantA = .2; H.wantD -= dt; H.wantA -= dt;
  if (H.wantD > 0 && !busy && H.dodgeCd <= 0) { H.wantD = 0; H.atk = null; H.dodge = S.dodge.time; H.dodgeCd = S.dodge.cooldown; if (l > .1) H.face = Math.atan2(wx, wz); H.dir = dirOf(H.face); H.inv = Math.max(H.inv, S.dodge.invulnerable); H.perfect = false; H.gt = 0; SND.dodge(); dust(H.p, 7, .5, .5); }
  else if (H.wantA > 0 && !busy && (!H.atk || H.atk.t > S.swing.time * .8)) { H.wantA = 0; startSwing(l > .1 ? Math.atan2(wx, wz) : H.face); }
  let vx = wx * S.speed, vz = wz * S.speed;
  if (H.dodge > 0) { H.dodge -= dt; const k = S.dodge.speed * (.45 + .55 * H.dodge / S.dodge.time); vx = Math.sin(H.face) * k; vz = Math.cos(H.face) * k; H.gt -= dt; if (H.gt <= 0) { H.gt = .045; ghost(); } }
  else if (H.atk) { const a = H.atk; a.t += dt; const k = a.t < .16 ? S.swing.lunge : .5; vx = Math.sin(H.face) * k; vz = Math.cos(H.face) * k; if (a.t > S.swing.hitAt && !a.done) { a.done = true; strike(a); } if (a.t > S.swing.time) { H.atk = null; H.chain = S.swing.chainWindow; } }
  else if (l > .1 && !busy) { H.face = Math.atan2(wx, wz); H.dir = dirOf(H.face); H.walk += dt * S.speed * 1.75; if (Math.floor(H.walk / 2) !== H.sf) { H.sf = Math.floor(H.walk / 2); SND.step(.35); if (H.sf % 2) dust(H.p, 1, .2, .28, .7); } }
  if (H.stag > 0) { vx = H.kx * H.stag * 3; vz = H.kz * H.stag * 3; } H.v.set(vx, 0, vz); H.tryMove(vx * dt, vz * dt);
  const g = highAt(H.p.x, H.p.z); if (H.p.y > g + .02 && !(H.p.y - g < .3 && H.vy <= 0)) { H.vy -= S.gravity * dt; H.p.y += H.vy * dt; if (H.p.y <= g) { H.p.y = g; if (H.vy < -6) { dust(H.p, 9, .7, .55); SND.step(1.2); } H.vy = 0; } } else { H.p.y = Math.abs(g - H.p.y) < .32 ? damp(H.p.y, g, 22, dt) : g; H.vy = 0; }
  poseHero(dt, l > .1 && !busy);
}
function poseHero(dt, moving) {
  let rot = 0, sy = 1, y = 0; if (H.atk) { const k = H.atk.t / C.hero.swing.time; setFrame(`atk_${H.dir}_${k < .2 ? 0 : k < .42 ? 1 : k < .78 ? 2 : 3}`); }
  else if (moving) setFrame(`hero_${H.dir}_${Math.floor(H.walk) % 4}`), y = Math.abs(Math.sin(H.walk * 1.57)) * .04; else setFrame(H.dir === 0 ? 'hero_stand' : `hero_${H.dir}_${H.dir === 3 ? 0 : 1}`), sy = 1 + Math.sin(G.t * 3) * .008;
  if (H.dodge > 0) { const k = 1 - H.dodge / C.hero.dodge.time; rot = -(H.dir === 1 ? -1 : 1) * k * 6.2832; y = Math.sin(k * 3.14) * .35; sy = .82; } if (!H.alive) { rot = clamp(H.dead * 4, 0, 1.5); y = .12; } if (H.stag > 0) rot = .25 * (H.kx > 0 ? -1 : 1);
  const f = HF[H.frame], c = Math.cos(G.yaw), s = Math.sin(G.yaw), mid = f.h * HU * .5 * 1.12, ox = H.ox + Math.sin(rot) * mid * (H.dodge > 0 ? 1 : 0), oy = H.dodge > 0 ? mid * (1 - Math.cos(rot)) : 0;
  H.m.position.set(H.p.x + ox * c, H.p.y + y + oy - .03, H.p.z - ox * s); H.m.rotation.set(0, G.yaw, rot, 'YXZ'); H.m.scale.y = f.h * HU * 1.12 * sy; H.glow.position.set(H.p.x + s * 1.2, H.p.y + 1.7, H.p.z + c * 1.2); H.dots.position.set(H.p.x, highAt(H.p.x, H.p.z) + .03, H.p.z);
  H.hurtT = Math.max(0, (H.hurtT || 0) - dt); H.mat.emissive.setRGB(H.hurtT * 5, H.hurtT * .4, H.hurtT * .3); H.m.visible = !(H.inv > 0 && H.dodge <= 0 && H.alive && Math.floor(G.t * 14) % 2 && G.over === null);
}
function ghost() { const f = HF[H.frame], m = new THREE.Mesh(H.m.geometry, new THREE.MeshBasicMaterial({ map: f.t, alphaTest: .5, color: new THREE.Color(.5, 1.1, 2.2), side: THREE.DoubleSide, transparent: true, opacity: .55, depthWrite: false })); m.position.copy(H.m.position); m.rotation.copy(H.m.rotation); m.scale.copy(H.m.scale); const e = m.geometry; scene.add(m); FX.temp.push({ m, d: .22, t: 0, keep: true, fn: t => { m.material.opacity = .55 * (1 - t); if (t > .9) m.material.dispose(); } }); return e; }
function startSwing(yaw) {
  const d = Math.hypot(B.p.x - H.p.x, B.p.z - H.p.z), tb = Math.atan2(B.p.x - H.p.x, B.p.z - H.p.z); if (d < 3.8 && Math.abs(angDiff(yaw, tb)) < 1) yaw = tb; // gentle aim help
  H.face = yaw; H.dir = dirOf(yaw); H.combo = H.chain > 0 || H.atk ? (H.combo + 1) % 3 : 0; H.atk = { t: 0, done: false, n: H.combo }; onHeroSwing(H); SND.swing();
}
function strike(a) {
  const S = C.hero.swing, f = fwd(H.face), p = v3(H.p.x + f.x * .25, H.p.y + .95, H.p.z + f.z * .25), big = a.n === 2, s = a.n === 1 ? -1 : 1; slash(p, H.face, { r: big ? 2.5 : 2.1, w: big ? 1.05 : .8, a0: -1.7 * s, a1: 1.7 * s, tilt: .1, roll: s * (big ? .75 : .32), d: big ? .3 : .24, cols: big ? [[1.5, 1.4, 1.0], [1.35, .8, .15], [.8, .25, .06]] : undefined }); flash(v3(p.x + f.x, p.y + .4, p.z + f.z), big ? 0xffc870 : 0x7fc0ff, big ? 34 : 20, .2);
  for (const c of W.crates) if (c.alive && Math.hypot(c.x - H.p.x - f.x, c.z - H.p.z - f.z) < 1.25 && Math.abs(c.m.position.y - H.p.y) < 1) breakWood(c);
  const dx = B.p.x - H.p.x, dz = B.p.z - H.p.z, d = Math.hypot(dx, dz) || 1; if (d - 1.45 * BS > S.range || (dx * f.x + dz * f.z) / d < S.arcDot || Math.abs(B.y - 1.4 * BS - H.p.y) > 1.7) return;
  const r = hurtBeast(big ? 1.6 : 1, H.p), at = v3(B.p.x - dx / d * 1.4, B.y + .1, B.p.z - dz / d * 1.4);
  if (r === 'block') { SND.block(); sparks(at, 34, [1.6, 2.6, 4], 11, v3(-dx / d, .3, -dz / d)); flash(at, 0x9fd0ff, 80, .25); freeze(.07); shake(.22); H.stag = .28; H.kx = -dx / d * 11; H.kz = -dz / d * 11; H.atk = null; }
  else if (r === 'hit') { SND.hit(); sparks(at, big ? 44 : 26, [4, 1.7, .4], 10, v3(-dx / d, .4, -dz / d), .06); chunks(at, big ? 7 : 4, [0xd8c39a, 0x7a2030], 4.5, .13); flash(at, 0xffb060, big ? 110 : 70, .22); freeze(big ? .11 : .07); shake(big ? .38 : .2); G.zoom = big ? .07 : .03; }
}
function hurtHero(from, power = 1) {
  if (!H.alive || G.calm || G.over) return false; if (H.dodge > 0 || H.inv > 0) { if (H.dodge > 0 && !H.perfect) { H.perfect = true; G.slow = .45; H.inv = Math.max(H.inv, .45); SND.perfect(); sparks(v3(H.p.x, H.p.y + 1, H.p.z), 20, [1, 2, 4], 5); flash(v3(H.p.x, H.p.y + 1.6, H.p.z), 0x80b8ff, 50, .4); } return 'dodge'; }
  H.hearts = Math.max(0, H.hearts - 1); H.inv = C.hero.hurtInvulnerable; H.hurtT = .35; H.stag = C.hero.staggerTime; H.atk = null; const dx = H.p.x - from.x, dz = H.p.z - from.z, d = Math.hypot(dx, dz) || 1; H.kx = dx / d * (power > 1 ? 15 : 10); H.kz = dz / d * (power > 1 ? 15 : 10); if (power > 1) { H.vy = 6; H.p.y += .35; }
  SND.hurt(); freeze(.09); shake(.5); G.hurt = 1; sparks(v3(H.p.x, H.p.y + 1, H.p.z), 24, [4, .5, .3], 8); flash(v3(H.p.x, H.p.y + 1.5, H.p.z), 0xff3020, 80, .3); if (H.hearts <= 0) { H.alive = false; H.dead = 0; G.slow = .9; G.over = { win: false, t: 0 }; } return true;
}
