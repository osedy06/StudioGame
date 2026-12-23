// PROTOTYPE - NOT FOR PRODUCTION
// Effects with volume: everything here is a solid thing in the 3D world that lights, bounces or hugs the ground.
const FX = { chunks: [], sparks: [], puffs: [], temp: [], flashes: [], ghosts: [] };
const _o = new THREE.Object3D(), _c = new THREE.Color(), _a = v3(), _b = v3();
function initFx() {
  const pool = (geo, m, n, cast) => { const i = new THREE.InstancedMesh(geo, m, n); i.count = 0; i.frustumCulled = false; i.castShadow = cast; i.instanceMatrix.setUsage(THREE.DynamicDrawUsage); i.setColorAt(0, _c.set(1, 1, 1)); scene.add(i); return i; };
  FX.mChunk = pool(new THREE.DodecahedronGeometry(.5, 0), new THREE.MeshLambertMaterial({ flatShading: true }), 220, true);
  FX.mSpark = pool(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial({ toneMapped: false }), 420, false);
  const [c, x] = canvas(22, 22), lobes = [[11, 12, 6.5], [6, 13, 4.6], [16, 13.5, 4.4], [8.5, 7.5, 4.4], [14.5, 7.8, 4.8], [11, 17, 4]]; for (let j = 0; j < 22; j++) for (let i = 0; i < 22; i++) { const d = (di, dj) => Math.min(...lobes.map(q => Math.hypot(i + .5 - q[0] + di, j + .5 - q[1] + dj) - q[2])); if (d(0, 0) < 0) { x.fillStyle = d(-3, -3.5) < 0 && d(2, 2) > -4 && j < 13 ? '#ffffff' : d(1.6, 2.2) > -.4 ? '#a8968f' : '#dccfc4'; x.fillRect(i, j, 1, 1); } }
  FX.mPuff = pool(new THREE.PlaneGeometry(1, 1), sharp(new THREE.MeshLambertMaterial({ map: setup(new THREE.CanvasTexture(c)), alphaTest: .5, alphaToCoverage: true, emissive: 0x2c2838 })), 260, false);
  for (let i = 0; i < 3; i++) { const l = new THREE.PointLight(0xffffff, 0, 13, 1.6); scene.add(l); FX.flashes.push({ l, t: 0, d: 1, i: 0 }); }
  // braziers on the pillars: pixel fire made by a formula
  FX.fireMat = new THREE.ShaderMaterial({ uniforms: { t: { value: 0 } }, transparent: true, depthWrite: false, side: THREE.DoubleSide,
    vertexShader: 'varying vec2 u; varying float s; void main(){ u=uv; s=modelMatrix[3].x*3.; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `uniform float t; varying vec2 u; varying float s; float h(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
      void main(){ vec2 p=(floor(u*vec2(20.,28.))+.5)/vec2(20.,28.); float q=floor(t*14.)/14.; float w=n(vec2(p.x*4.+s,p.y*3.-q*3.4))*.6+n(vec2(p.x*9.-s,p.y*7.-q*6.))*.4; float d=1.-abs(p.x-.5)*2.4-p.y*1.05+w*.75-.42; if(d<.08)discard; vec3 c=d>.62?vec3(1.7,1.45,.7):d>.38?vec3(1.6,.78,.12):d>.2?vec3(1.15,.3,.04):vec3(.5,.07,.05); gl_FragColor=vec4(c,1.); }` });
  for (const f of W.fires) { f.m = new THREE.Mesh(new THREE.PlaneGeometry(1.1, 1.5).translate(0, .62, 0), FX.fireMat); f.m.position.copy(f.p); scene.add(f.m); f.l = new THREE.PointLight(0xff8a45, 12, 10, 1.6); f.l.position.copy(f.p).y += .5; f.l.position.z += .9; scene.add(f.l); }
}
const add = (list, max, o) => { if (list.length < max) list.push(o); };
function sparks(p, n, col, sp = 8, dir, size = .05) { for (let i = 0; i < n; i++) { const v = v3(rr(-1, 1), rr(-.2, 1.2), rr(-1, 1)).normalize().multiplyScalar(rr(.3, 1) * sp); if (dir) v.addScaledVector(dir, sp * rr(.3, .9)); add(FX.sparks, 400, { p: p.clone(), v, t: 0, d: rr(.22, .6), s: size * rr(.7, 1.5), c: col, g: 18 }); } }
function dust(p, n, spread = .5, size = .6, up = 1.2, col = 0xcbb79c) { for (let i = 0; i < n; i++) { const a = rr(0, 6.28), r = rr(.2, 1) * spread; add(FX.puffs, 250, { p: v3(p.x + Math.cos(a) * r * .4, p.y + .15, p.z + Math.sin(a) * r * .4), v: v3(Math.cos(a) * r * 3, rr(.3, 1) * up, Math.sin(a) * r * 3), t: 0, d: rr(.35, .85), s: size * rr(.6, 1.3), c: col, r: rr(0, 6) }); } }
function chunks(p, n, col, sp = 6, size = .28) { for (let i = 0; i < n; i++) add(FX.chunks, 215, { p: v3(p.x + rr(-.4, .4), p.y + rr(0, .6), p.z + rr(-.4, .4)), v: v3(rr(-1, 1) * sp, rr(.5, 1.4) * sp, rr(-1, 1) * sp), t: 0, d: rr(1.4, 3.6), s: size * rr(.4, 1.4), c: Array.isArray(col) ? col[i % col.length] : col, r: v3(rr(0, 6), rr(0, 6), rr(0, 6)), w: v3(rr(-9, 9), rr(-9, 9), rr(-9, 9)), q: rr(.5, 1) }); }
function flash(p, col, i = 60, d = .22) { i *= .42; const f = FX.flashes.reduce((a, b) => a.t / a.d > b.t / b.d ? a : b); f.l.color.set(col); f.l.position.copy(p); f.t = 0; f.d = d; f.i = i; }
function temp(m, d, fn) { scene.add(m); FX.temp.push({ m, d, t: 0, fn }); fn(0, m); return m; }

// A blade of light: a curved 3D ribbon that sweeps, with hard colour bands instead of a soft fade.
const slashVS = 'varying vec2 u; void main(){ u=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }';
const slashFS = `uniform float t; uniform vec3 a,b,c; varying vec2 u; float h(vec2 p){return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5);}
  void main(){ vec2 q=vec2(floor(u.x*46.)/46.,floor(u.y*9.)/9.); float head=t*1.9, x=head-q.x; if(x<0.||x>1.05) discard; float w=sin(clamp(q.x*1.05,0.,1.)*3.1416)*(1.-x*.75)*min(1.,x*6.+.06); float e=q.y; if(e<1.-w) discard; if(x>.55&&h(q)<(x-.55)*2.2) discard; vec3 k=x<.05||e>.9?a:e>.6?b:c; gl_FragColor=vec4(k,1.); }`;
function slash(p, yaw, o = {}) {
  const { r = 1.9, w = .75, a0 = -1.5, a1 = 1.5, tilt = 0, roll = 0, d = .24, cols = [[1.3, 1.4, 1.5], [.3, .85, 1.4], [.08, .3, .9]], bow = .25 } = o, N = 32, g = new THREE.PlaneGeometry(1, 1, N, 3), P = g.attributes.position;
  for (let i = 0; i < P.count; i++) { const u = g.attributes.uv.getX(i), v = g.attributes.uv.getY(i), a = lerp(a0, a1, u), R = r - w * (1 - v); P.setXYZ(i, Math.sin(a) * R, Math.sin(v * Math.PI) * bow, Math.cos(a) * R); }
  const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: { t: { value: 0 }, a: { value: v3(...cols[0]) }, b: { value: v3(...cols[1]) }, c: { value: v3(...cols[2]) } }, vertexShader: slashVS, fragmentShader: slashFS, side: THREE.DoubleSide }));
  m.position.copy(p); m.rotation.set(tilt, yaw, roll, 'YXZ'); m.frustumCulled = false; return temp(m, d, k => { m.material.uniforms.t.value = k; });
}
// A wave that runs over the ground and climbs every step it meets.
function wave(p, reach, speed, col = [1.2, .38, .06]) {
  const N = 90, g = new THREE.BufferGeometry(), pos = new Float32Array(N * 8 * 3), id = []; for (let i = 0; i < N; i++) for (let k = 0; k < 3; k++) { const a = i * 8 + k, b = a + 4; id.push(a, b, a + 1, b, b + 1, a + 1); }
  const colr = new Float32Array(N * 24); for (let i = 0; i < N * 2; i++) [[.3, .05, .05], col, [1.3, .8, .16], [.6, .12, .06]].forEach((c, k) => colr.set(c, (i * 4 + k) * 3)); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.BufferAttribute(colr, 3)); g.setIndex(id);
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, toneMapped: false })); m.frustumCulled = false; let last = 0;
  temp(m, reach / speed, t => { const R = .5 + t * reach, h = .75 * (1 - t * t); for (let i = 0; i < N; i++) { const mid = [0, 1].map(e => { const a = (i + e) / N * 6.28319, x = p.x + Math.sin(a) * R, z = p.z + Math.cos(a) * R; return groundAt(x, z); }), broken = Math.abs(mid[0] - mid[1]) > .5;
      for (let e = 0; e < 2; e++) { const j = (i + e) % N, a = j / N * 6.28319, s = Math.sin(a), c = Math.cos(a), jag = 1 + .35 * Math.sin(j * 2.4 + t * 30); [[-.75, .03], [-.2, .35 * jag], [0, 1 * jag], [.12, .02]].forEach(([d, y], k) => { const r = Math.max(.05, R + d * (1 - t * .7)); pos.set(broken ? [p.x, -5, p.z] : [p.x + s * r, mid[e] + .04 + y * h, p.z + c * r], (i * 8 + e * 4 + k) * 3); }); } } g.attributes.position.needsUpdate = true;
    if (R - last > .55) { last = R; for (let i = 0; i < 9; i++) { const a = rr(0, 6.28), x = p.x + Math.sin(a) * R, z = p.z + Math.cos(a) * R; chunks(v3(x, groundAt(x, z), z), 1, 0x8d8478, 2.6, .16); dust(v3(x, groundAt(x, z), z), 1, .3, .5); } } });
}
// Ground warnings follow the terrain too, so the danger is readable on stairs.
function warnLine(from, yaw, len, wid, d) {
  const N = 60, g = new THREE.PlaneGeometry(1, 1, N, 4), P = g.attributes.position, U = g.attributes.uv; for (let i = 0; i < P.count; i++) { const l = U.getX(i) * len, s = (U.getY(i) - .5) * wid, x = from.x + Math.sin(yaw) * l + Math.cos(yaw) * s, z = from.z + Math.cos(yaw) * l - Math.sin(yaw) * s; P.setXYZ(i, x, groundAt(x, z) + .07, z); }
  decal(g, d, `vec2 q=vec2(floor(u.x*${(len * 9).toFixed(1)})/${(len * 9).toFixed(1)},floor(u.y*18.)/18.); float e=abs(q.y-.5)*2.; float ch=fract(q.x*${(len * .8).toFixed(1)}+e*.45-t*5.); if(q.x>t*1.7) discard; float k=e>.86?1.:step(.62,ch)*.8; if(k<.1) discard; gl_FragColor=vec4(vec3(1.25,.2,.07)*k,1.);`);
}
function warnCircle(p, r, d) { const g = new THREE.PlaneGeometry(1, 1, 28, 28), P = g.attributes.position; for (let i = 0; i < P.count; i++) { const x = p.x + P.getX(i) * 2 * r, z = p.z + P.getY(i) * 2 * r; P.setXYZ(i, x, groundAt(x, z) + .07, z); }
  decal(g, d, 'vec2 q=(floor(u*40.)+.5)/40.-.5; float l=length(q)*2.; if(l>1.) discard; float a=atan(q.y,q.x); bool e=l>.88, f=abs(l-t)<.06, s=l<t&&fract(a*2.5+l*2.)<.3; if(!(e||f||s)) discard; gl_FragColor=vec4(vec3(1.25,.2,.07)*(e||f?1.:.55),1.);'); }
function decal(g, d, fs) { const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: { t: { value: 0 } }, vertexShader: 'varying vec2 u; varying vec3 w; void main(){ u=uv; w=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', fragmentShader: 'uniform float t; varying vec2 u; varying vec3 w; void main(){ if(abs(normalize(cross(dFdx(w),dFdy(w))).y)<.3) discard; ' + fs + '}', side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -2 })); m.frustumCulled = false; temp(m, d, t => { m.material.uniforms.t.value = t; }); }

function updateFx(dt, camYaw) {
  FX.fireMat.uniforms.t.value = G.t; W.wind.value = G.t;
  for (const f of W.fires) { const on = f.pillar.alive; f.m.visible = on; f.m.rotation.y = camYaw; f.l.intensity = on ? 13 + 3 * Math.sin(G.t * 11 + f.p.x) + 2 * Math.sin(G.t * 23 + f.p.z) : 0; if (on && rnd() < dt * 5) add(FX.sparks, 400, { p: f.p.clone().add(v3(rr(-.3, .3), .6, 0)), v: v3(rr(-.4, .4), rr(1, 2.2), rr(-.4, .4)), t: 0, d: rr(.6, 1.4), s: .035, c: [3, 1.2, .2], g: -1 }); }
  W.lamps.forEach((l, i) => l.intensity = 11 + .8 * Math.sin(G.t * 7 + i * 2)); 
  if (rnd() < dt * 7) { const x = rr(-14, 14), z = rr(-9, 12); add(FX.sparks, 300, { p: v3(x, groundAt(x, z) + rr(.4, 1.8), z), v: v3(rr(-.4, .4), rr(-.1, .3), rr(-.4, .4)), t: 0, d: rr(2, 4), s: .045, c: [1.5, 2.2, .5], g: 0, fly: 1 }); }
  if (W.chimney && rnd() < dt * 3) add(FX.puffs, 200, { p: W.chimney.clone(), v: v3(.5, 1.1, .1), t: 0, d: 3, s: 1.1, c: 0x9a90ac, r: 0, float: 1 });
  let n = 0; FX.chunks = FX.chunks.filter(p => (p.t += dt) < p.d); for (const p of FX.chunks) { p.v.y -= 20 * dt; p.p.addScaledVector(p.v, dt); const g = groundAt(p.p.x, p.p.z) + p.s * .3; if (p.p.y < g) { if (g - p.p.y > .5) { p.v.x *= -.4; p.v.z *= -.4; } p.p.y = g; p.v.y = Math.abs(p.v.y) > 1.5 ? -p.v.y * .38 : 0; p.v.x *= .6; p.v.z *= .6; p.w.multiplyScalar(.5); } p.r.addScaledVector(p.w, dt); const s = p.s * Math.min(1, (p.d - p.t) * 4); _o.position.copy(p.p); _o.rotation.set(p.r.x, p.r.y, p.r.z); _o.scale.set(s, s * p.q, s * .8); _o.updateMatrix(); FX.mChunk.setMatrixAt(n, _o.matrix); FX.mChunk.setColorAt(n++, _c.set(p.c)); } flush(FX.mChunk, n);
  n = 0; FX.sparks = FX.sparks.filter(p => (p.t += dt) < p.d); for (const p of FX.sparks) { p.v.y -= p.g * dt; if (p.fly) { p.v.x += Math.sin(G.t * 3 + p.d * 9) * dt; p.v.z += Math.cos(G.t * 2 + p.d * 7) * dt; } p.p.addScaledVector(p.v, dt); if (p.g > 0) { const g = groundAt(p.p.x, p.p.z); if (p.p.y < g + .03) { p.p.y = g + .03; p.v.y *= -.45; p.v.x *= .7; p.v.z *= .7; } } const k = p.fly ? Math.max(0, Math.sin(p.t / p.d * 3.14 * 3)) : 1 - p.t / p.d, sp = p.v.length(); _o.position.copy(p.p); _o.up.set(0, 1, 0); _o.lookAt(_a.copy(p.p).add(p.v)); _o.scale.set(p.s * k + .001, p.s * k + .001, p.g > 0 ? p.s + sp * .035 * k : p.s * k + .001); _o.updateMatrix(); FX.mSpark.setMatrixAt(n, _o.matrix); FX.mSpark.setColorAt(n++, _c.setRGB(...p.c)); } flush(FX.mSpark, n); _o.rotation.set(0, 0, 0);
  n = 0; FX.puffs = FX.puffs.filter(p => (p.t += dt) < p.d); for (const p of FX.puffs) { p.p.addScaledVector(p.v, dt); if (!p.float) p.v.multiplyScalar(Math.exp(-4 * dt)); const t = p.t / p.d, s = p.s * Math.min(1, t * 7) * (1 - t * t) * (p.float ? 1 : 1.15); _o.position.copy(p.p); _o.position.y += s * .3; _o.rotation.set(0, camYaw, 0); _o.scale.set(s, s, 1); _o.updateMatrix(); FX.mPuff.setMatrixAt(n, _o.matrix); FX.mPuff.setColorAt(n++, _c.set(p.c)); } flush(FX.mPuff, n);
  FX.temp = FX.temp.filter(e => { e.t += dt; if (e.t >= e.d) { scene.remove(e.m); if (!e.keep) { e.m.geometry.dispose(); e.m.material.dispose(); } return false; } e.fn(e.t / e.d, e.m); return true; });
  for (const f of FX.flashes) { f.t += dt; f.l.intensity = f.t < f.d ? f.i * (1 - f.t / f.d) ** 2 : 0; }
}
function flush(m, n) { m.count = n; m.instanceMatrix.needsUpdate = true; if (m.instanceColor) m.instanceColor.needsUpdate = true; }
const shake = v => { G.shake = Math.max(G.shake, v); }, freeze = t => { G.freeze = Math.max(G.freeze, t); };
function breakWood(c, dir) { if (!c.alive) return; c.alive = false; c.s.off = true; scene.remove(c.m); const p = c.m.position; chunks(p, 14, [0x8a5a2e, 0xb07a44, 0x5c3a1e], 5, .3); dust(p, 6); SND.crash(); shake(.18); }
function breakPillar(q) { if (!q.alive) return; q.alive = false; q.s.r = .01; q.s.off = true; scene.remove(q.m); const p = q.m.position; q.stump = new THREE.Group(); scene.add(q.stump); for (let y = .3; y < 3.6; y += .55) chunks(v3(p.x, y, p.z), 9, [0x8d8b84, 0xa8a49a, 0x6c6a70], 5, .55); dust(p, 26, 1.6, 1.3, 2.4); sparks(v3(p.x, 3.6, p.z), 40, [3, 1.2, .25], 9); flash(v3(p.x, 3, p.z), 0xff8a40, 120, .5);
  const c = new Build(), t = new Build(); block(c, 'cap', t, p.x - .62, p.x + .62, p.z - .62, p.z + .62, 0, .4); c.mesh(mat('cap'), q.stump); t.mesh(mat('flag'), q.stump); q.f = floor(p.x - .62, p.x + .62, p.z - .62, p.z + .62, .4); SND.crash(); }
// A new round puts pillars, crates and barrels back.
function rebuild() { for (const q of W.pillars) if (!q.alive) { q.alive = true; q.s.off = false; q.s.r = .62; scene.remove(q.stump); W.floors.splice(W.floors.indexOf(q.f), 1); scene.add(q.m); } for (const c of W.crates) if (!c.alive) { c.alive = true; c.s.off = false; scene.add(c.m); } }
