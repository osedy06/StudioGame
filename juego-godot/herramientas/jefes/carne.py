"""Lo común de los monstruos pequeños: carne lisa sobre huesos (cápsulas y elipsoides que se funden), color leído de la lámina y guardado."""
from scipy.spatial import cKDTree
from placas import *

FLOW = '/mnt/project-files/arte/flow-5/'


def carne(partes, h, clase='carne', k=14., kp=9., suave=.2):
    """partes: (hueso, [(x, y, z, radio), ...]) o (hueso, centro, radios). Cada punto sigue a los huesos que tiene más cerca."""
    def dist(p): return [cadena(p, q[1]) if len(q) == 2 else eli(p, q[1], q[2]) for q in partes]
    def f(p):
        d = None
        for e in dist(p): d = e if d is None else smin(d, e, k)
        return d
    c = np.concatenate([np.array([np.r_[np.array(v[:3]) - v[3], np.array(v[:3]) + v[3]] for v in q[1]]) if len(q) == 2 else np.r_[A3(*q[1]) - q[2], A3(*q[1]) + q[2]][None] for q in partes])
    P, T = redes(f, c[:, :3].min(0) - 3 * h, c[:, 3:].max(0) + 3 * h, h)
    def pesos(Q):
        W = np.zeros((len(Q), len(HUESOS)))
        for q, d in zip(partes, dist(np.asarray(Q, np.float32))): i = ID_de(q[0]); W[:, i] = np.maximum(W[:, i], np.exp(-np.maximum(d, -3 * kp) / kp))
        return W / W.sum(1, keepdims=True)
    anadir(P, T, clase, pesos)


def espejo(q, s): return [(v[0] * s, *v[1:]) for v in q]


def terminar(nombre, lam, ESCALA, SUELO, colores, corte={}, borde={}, tonos=26, semilla=5):
    """colores[clase]: imagen para proyectar, (imagen, 'fe') si el lado de la lámina no vale, o función(puntos, normales, rng)."""
    rng = np.random.default_rng(semilla); Ps, Ns, Ts, Ws, Bs, Zs, tot, planos = [], [], [], [], [], [], 0, []
    for P, T, clase, peso in piezas:
        Q, N, U = aristas(P, T, corte.get(clase, .2)); w = fijo(len(Q), peso) if isinstance(peso, str) else peso(Q)
        Ps.append(Q); Ns.append(N); Ts.append(U + tot); Ws.append(w); Bs.append(np.full(len(Q), borde.get(clase, .7))); planos.append((Q, U, clase)); tot += len(Q)
    P, N, T, W, BORDES = map(np.concatenate, (Ps, Ns, Ts, Ws, Bs))
    W = np.pad(W, ((0, 0), (0, max(0, 4 - W.shape[1]))))       # Godot quiere siempre cuatro pesos por punto
    orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= np.maximum(w4.sum(1, keepdims=True), 1e-6)
    C = CUBO / ESCALA; lo = np.floor(P.min(0) / C).astype(int) - 2; n = np.ceil(P.max(0) / C).astype(int) + 2 - lo
    print(nombre, len(P), 'puntos', len(T), 'triángulos', len(HUESOS), 'huesos, color', n)
    S_, M_, K_ = [], [], []
    for Q, U, clase in planos:
        a, b, c = Q[U[:, 0]], Q[U[:, 1]], Q[U[:, 2]]; nn = np.cross(b - a, c - a); ar = np.linalg.norm(nn, axis=1); nn /= ar[:, None] + 1e-9
        m = np.ceil(ar / 2 / (C * C) * 12).astype(int) + 4; i = np.repeat(np.arange(len(U)), m); r1, r2 = np.sqrt(rng.random(len(i))), rng.random(len(i))
        S_.append(a[i] * (1 - r1)[:, None] + b[i] * (r1 * (1 - r2))[:, None] + c[i] * (r1 * r2)[:, None]); M_.append(nn[i]); K_ += [clase] * len(i)
    S, M, K = np.concatenate(S_), np.concatenate(M_), np.array(K_); col = np.zeros((len(S), 3), np.float32)
    # lo que tapa a lo demás en la lámina se mira con todas las piezas juntas
    for clase in set(K):
        c = colores[clase]; m = K == clase
        if callable(c): col[m] = c(S[m], M[m], rng); continue
        img, vistas = c if isinstance(c, tuple) else (c, 'fel'); Mv = M.copy()
        if 'l' not in vistas: Mv[:, 0] = 0
        v, ve = proyectar(lam, img, S, Mv, 1.6 * C, C / 2 + 1); v, ve = v[m], ve[m]
        if ve.any() and not ve.all():
            si = np.flatnonzero(ve)[::3]; _, i = cKDTree(S[m][si]).query(S[m][~ve]); v[~ve] = v[si][i] * .88
        col[m] = v
    col = reducir(np.clip(col, 0, 255), tonos, rng); vol = np.zeros(tuple(n) + (3,), np.uint8); lleno = np.zeros(tuple(n), bool)
    for hondo in (1.2, .45):
        q = np.floor((S - M * C * hondo) / C - lo).astype(int); suma = np.zeros(tuple(n) + (3,), np.float32); cu = np.zeros(tuple(n), np.float32)
        np.add.at(suma, tuple(q.T), col); np.add.at(cu, tuple(q.T), 1); g = cu > 0; vol[g] = reducir(suma[g] / cu[g][:, None], tonos, rng); lleno |= g
    i = ndimage.distance_transform_edt(~lleno, return_distances=False, return_indices=True); vol = vol[tuple(i)]
    y0 = SUELO / C - (lo[1] + n[1]); vol = vol[:, ::-1]
    guardar(nombre, P, N, T, orden, w4, HUESOS, ESCALA, SUELO, vol.transpose(2, 1, 0, 3).copy(), BORDES, [float(lo[0]), float(y0), float(lo[2])])


# ---------------------------------------------------------------- color sin lámina de cuatro vistas
liso = lambda *h: (lambda S, M, r: hexa(*h)[r.integers(0, len(h), len(S))])


def tinte(t, *h):
    """Color según t, de 0 a 1, pasando por los colores dados."""
    c = hexa(*h); x = np.linspace(0, 1, len(h)); return np.stack([np.interp(t, x, c[:, i]) for i in range(3)], 1)


def ruido(S, largo, semilla=1):
    """Manchas suaves entre -1 y 1. largo: tamaño de la mancha en cada eje."""
    g = np.random.default_rng(semilla); y = 0
    for _ in range(7): k = g.normal(size=3); k *= g.uniform(.6, 1.4) / np.linalg.norm(k); y = y + np.sin(np.asarray(S) / np.array(largo) @ k * 6.28 + g.random() * 6.28)
    return np.clip(y / 3.2, -1, 1)


def corteza(S, M, r):
    a = np.arctan2(S[:, 0], S[:, 2]) * 100; v = ruido(np.stack([a, S[:, 1], a], 1), (22, 190, 22), 3) + .45 * ruido(S, (30, 60, 30), 4)
    return tinte(np.clip(.5 + .42 * v, 0, 1), '3d2817', '5b3c22', '7a5230', '94683c', 'ab7f4c')


def bipedo(cadera, vientre, pecho, cuello, cabeza, hombro, codo, mano, ingle, rodilla, pie, dedos=30):
    """Los huesos que mueve CuerpoJefe, con brazos y piernas a los dos lados."""
    HUESOS.append(('cadera', -1, cadera)); hueso('vientre', 'cadera', vientre); hueso('pecho', 'vientre', pecho); hueso('cuello', 'pecho', cuello); hueso('cabeza', 'cuello', cabeza)
    for s, l in ((-1, 'd'), (1, 'i')):
        q = lambda p, *mas: tuple(np.array([p[0] * s, p[1], p[2]]) + (mas or (0, 0, 0)))
        hueso(f'clavicula_{l}', 'pecho', q((hombro[0] * .4, *hombro[1:]))); hueso(f'brazo_{l}', f'clavicula_{l}', q(hombro)); hueso(f'antebrazo_{l}', f'brazo_{l}', q(codo)); hueso(f'mano_{l}', f'antebrazo_{l}', q(mano))
        hueso(f'dedos_{l}', f'mano_{l}', q(mano, 0, dedos, 4)); hueso(f'puntas_{l}', f'dedos_{l}', q(mano, 0, 2 * dedos, 6)); hueso(f'pulgar_{l}', f'mano_{l}', q(mano, -10 * s, dedos * .5, 6))
        hueso(f'muslo_{l}', 'cadera', q(ingle)); hueso(f'pierna_{l}', f'muslo_{l}', q(rodilla)); hueso(f'pie_{l}', f'pierna_{l}', q(pie)); hueso(f'dedos_pie_{l}', f'pie_{l}', q(pie, 0, 18, 40))
