// Modela la bestia con formulas (funciones de distancia) y guarda sus piezas en bestia_piezas.json.
// Uso: node juego-godot/herramientas/modelar_bestia.js   y despues   godot --headless --path juego-godot -s res://codigo/nucleo/hornear_modelos.gd
const clamp = (x, a, b) => Math.max(a, Math.min(b, x)), lerp = (a, b, t) => a + (b - a) * t;
const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * .25; };
const ell = (x, y, z, cx, cy, cz, a, b, c) => { const dx = (x - cx) / a, dy = (y - cy) / b, dz = (z - cz) / c, l = Math.hypot(dx, dy, dz); return (l - 1) * Math.min(a, b, c); };
const caps = (x, y, z, a, b, ra, rb) => { const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], px = x - a[0], py = y - a[1], pz = z - a[2], t = clamp((px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz), 0, 1); return Math.hypot(px - bx * t, py - by * t, pz - bz * t) - lerp(ra, rb, t); };
function skin(f, lo, hi, cell, kind, shade) { // surface nets
  const n = [0, 1, 2].map(i => Math.ceil((hi[i] - lo[i]) / cell) + 1), [nx, ny, nz] = n, V = new Float32Array(nx * ny * nz), at = (i, j, k) => i + nx * (j + ny * k), P = [], id = [], map = new Int32Array(V.length).fill(-1);
  for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) V[at(i, j, k)] = f(lo[0] + i * cell, lo[1] + j * cell, lo[2] + k * cell);
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) { let s = [0, 0, 0], c = 0; const cv = (a, b, d) => V[at(i + a, j + b, k + d)];
    for (let a = 0; a < 2; a++) for (let b = 0; b < 2; b++) { let u = cv(0, a, b), v = cv(1, a, b); if (u < 0 !== v < 0) { s[0] += u / (u - v); s[1] += a; s[2] += b; c++; } u = cv(a, 0, b); v = cv(a, 1, b); if (u < 0 !== v < 0) { s[0] += a; s[1] += u / (u - v); s[2] += b; c++; } u = cv(a, b, 0); v = cv(a, b, 1); if (u < 0 !== v < 0) { s[0] += a; s[1] += b; s[2] += u / (u - v); c++; } }
    if (c) { map[at(i, j, k)] = P.length / 3; P.push(lo[0] + (i + s[0] / c) * cell, lo[1] + (j + s[1] / c) * cell, lo[2] + (k + s[2] / c) * cell); } }
  const q = (a, b, c, d, flip) => flip ? id.push(a, c, b, a, d, c) : id.push(a, b, c, a, c, d);
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) { const v = V[at(i, j, k)] < 0;
    if (v !== V[at(i + 1, j, k)] < 0) q(map[at(i, j - 1, k - 1)], map[at(i, j, k - 1)], map[at(i, j, k)], map[at(i, j - 1, k)], !v);
    if (v !== V[at(i, j + 1, k)] < 0) q(map[at(i - 1, j, k - 1)], map[at(i - 1, j, k)], map[at(i, j, k)], map[at(i, j, k - 1)], !v);
    if (v !== V[at(i, j, k + 1)] < 0) q(map[at(i - 1, j - 1, k)], map[at(i, j - 1, k)], map[at(i, j, k)], map[at(i - 1, j, k)], !v); }
  const N = [], C = [], e = .01, U = [];
  for (let i = 0; i < P.length; i += 3) {
    const [x, y, z] = [P[i], P[i + 1], P[i + 2]], a = f(x + e, y, z) - f(x - e, y, z), b = f(x, y + e, z) - f(x, y - e, z), c = f(x, y, z + e) - f(x, y, z - e), l = Math.hypot(a, b, c) || 1;
    N.push(a / l, b / l, c / l); C.push((kind ? kind(x, y, z) : 0) / 2, shade ? shade(x, y, z) : 0);
  }
  for (let i = 0; i < id.length; i += 3) [id[i + 1], id[i + 2]] = [id[i + 2], id[i + 1]]; // Godot mira las caras al reves
  const r = v => v.map(q => +q.toFixed(4)); return { p: r(P), n: r(N), c: r(C), i: id };
}
const spine = []; for (let i = 0; i < 8; i++) { const z = 1.0 - i * .33; spine.push([z, .52 + .3 * Math.exp(-((z - .55) ** 2) * 2.2) - Math.max(0, -z - .5) * .2, .5 - Math.abs(i - 2) * .05]); }
const bodyF = (x, y, z) => { const X = Math.abs(x); let d = ell(x, y, z, 0, .12, .55, .62, .62, .72); d = smin(d, ell(x, y, z, 0, .0, -.35, .42, .4, .7), .35); d = smin(d, ell(x, y, z, 0, .02, -1.05, .36, .36, .5), .3); d = smin(d, caps(x, y, z, [0, .08, -1.4], [0, .3, -2.15], .2, .12), .2); d = smin(d, caps(x, y, z, [0, .3, -2.15], [0, .75, -2.85], .13, .03), .1); for (let i = 0; i < 4; i++) d = smin(d, caps(x, y, z, [0, .22 + i * .1, -1.65 - i * .26], [0, .62 + i * .13, -1.85 - i * .3], .075, .01), .05); for (let i = 0; i < 5; i++) d = smin(d, caps(X, y, z, [.3, .38 - i * .03, .75 - i * .36], [.62 - i * .02, .72 - i * .05, .45 - i * .4], .1, .012), .07); d = smin(d, ell(X, y, z, .5, .3, .78, .36, .34, .36), .22); d = smin(d, caps(x, y, z, [0, .2, 1.0], [0, .1, 1.55], .33, .25), .25);
  for (let i = 0; i < 5; i++) d = smin(d, Math.abs(Math.hypot(x / .62, (y - .02) / .52) - 1) * .5 + Math.abs(z - .62 + i * .2) * .9 - .035, .06) ; // ribs under the skin
  for (const [sz, sy, h] of spine) d = smin(d, caps(x, y, z, [0, sy - .12, sz], [0, sy + h * .75, sz - h * .55], .12, .015), .07); return d; };
const headF = (x, y, z) => { const X = Math.abs(x); let d = ell(x, y, z, 0, .1, .1, .32, .3, .4); d = smin(d, ell(x, y, z, 0, .0, .48, .22, .19, .36), .2); d = smin(d, caps(X, y, z, [.1, .22, .36], [.24, .28, .12], .08, .09), .08); d = smin(d, caps(X, y, z, [.24, .22, -.05], [.62, .62, -.5], .13, .02), .08); d = smin(d, caps(X, y, z, [.16, .34, -.05], [.26, .72, -.42], .08, .015), .06);
  d = Math.max(d, -ell(X, y, z, .19, .13, .42, .085, .075, .12)); d = Math.max(d, -ell(x, y, z, 0, -.2, .5, .17, .13, .5)); for (let i = 0; i < 4; i++) d = Math.min(d, caps(X, y, z, [.15 - i * .035, -.09, .42 + i * .11], [.145 - i * .035, -.25 + (i % 2) * .05, .45 + i * .11], .035, .006)); return d; };
const jawF = (x, y, z) => { const X = Math.abs(x); let d = caps(X, y, z, [.2, 0, 0], [.07, -.05, .72], .085, .07); d = smin(d, ell(x, y, z, 0, -.07, .4, .15, .055, .38), .08); for (let i = 0; i < 4; i++) d = Math.min(d, caps(X, y, z, [.15 - i * .028, .03, .3 + i * .12], [.155 - i * .028, .2 - (i % 2) * .05, .3 + i * .12], .033, .006)); return d; };
const handF = (x, y, z) => { let d = ell(x, y, z, 0, .1, .02, .17, .12, .19); for (const [a, l] of [[-.85, .32], [-.28, .42], [.25, .42], [.8, .34], [2.7, .22]]) { const s = Math.sin(a), c = Math.cos(a), k = [s * l, .13, c * l]; d = smin(d, caps(x, y, z, [s * .1, .1, c * .1], k, .075, .06), .05); d = smin(d, caps(x, y, z, k, [s * (l + .2), .0, c * (l + .2)], .055, .008), .02); } return d; };
const plateF = (x, y, z) => { let d = Math.max(ell(x, y, z, 0, 0, 0, .3, .24, .72), -ell(x, y, z, 0, -.2, 0, .27, .24, .8)); for (let i = -1; i < 2; i++) d = smin(d, caps(x, y, z, [0, .16, i * .36], [0, .36, i * .36 - .16], .07, .012), .06); return d; };

const piezas = {
  mano: skin(handF, [-.75, -.12, -.5], [.75, .32, .75], .04, (x, y, z) => Math.hypot(x, z) > .43 && y < .12 ? 1 : 0, () => .8),
  placa: skin(plateF, [-.4, -.3, -.85], [.4, .5, .85], .05, () => 1),
  cuerpo: skin(bodyF, [-1.05, -.75, -3], [1.05, 1.35, 2], .05, (x, y, z) => { const s = spine.some(([sz, sy]) => Math.abs(x) < .12 && y > sy + .1 && Math.abs(z - sz) < .4); const q = Math.abs(x) > .4 && y > .5 || z < -1.6 && y > .42 + (-1.6 - z) * .42 + .1; return s || q ? 1 : 0; }, (x, y, z) => clamp(.5 + (y - .16) * 1.5 + Math.max(0, -z - .9) * .5, 0, 1)),
  cabeza: skin(headF, [-.75, -.4, -.65], [.75, .85, .95], .032, (x, y, z) => (y < -.07 && z > .3 && Math.abs(x) > .02 && y < -.1) || (Math.abs(x) > .33 || y > .42) ? 1 : (y < -.02 && z > .05 && z < .85 && Math.abs(x) < .15 ? 2 : 0), (x, y, z) => clamp(.1 + y * 1.2 - z * .5, 0, 1)),
  mandibula: skin(jawF, [-.4, -.25, -.2], [.4, .32, .95], .032, (x, y) => y > .035 ? 1 : 0),
};
for (const [n, m] of Object.entries(piezas)) console.log(n, m.p.length / 3, 'puntos');
require('fs').writeFileSync(require('path').join(__dirname, 'bestia_piezas.json'), JSON.stringify(piezas));
