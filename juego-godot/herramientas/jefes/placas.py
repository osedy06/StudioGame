"""Modelar por piezas sueltas: tubos, planchas y púas cerrados, cada uno pegado a sus huesos. Lo usan el Caballero y el Ladrón."""
from modelado import *

HUESOS = []      # (nombre, padre, articulación)
A3 = lambda *p: np.array(p, float)


def ID_de(n): return next(i for i, h in enumerate(HUESOS) if h[0] == n)
def hueso(n, padre, j): HUESOS.append((n, ID_de(padre), tuple(map(float, j))))


def paso(v, c, k): t = np.clip((v - c) / k + .5, 0, 1); return t * t * (3 - 2 * t)
def fijo(n, h): W = np.zeros((n, len(HUESOS))); W[:, ID_de(h)] = 1; return W


def entre(a, b, corte, k, eje=1):
    """Pasa de un hueso a otro según la altura."""
    def f(P): t = paso(P[:, eje], corte, k)[:, None]; return fijo(len(P), a) * (1 - t) + fijo(len(P), b) * t
    return f


# ---------------------------------------------------------------- piezas: sólidos cerrados de caras planas
piezas = []      # (puntos, triángulos, clase, hueso o función de pesos)


def anadir(P, T, clase, peso):
    P = np.array(P, float); T = np.array(T, int); a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    if np.einsum('ij,ij->', a - P.mean(0), np.cross(b - P.mean(0), c - P.mean(0))) < 0: T = T[:, ::-1]
    piezas.append((P, T, clase, peso))


def par(f, *a, **k):
    """La misma pieza a los dos lados: f(..., s) con s = 1 (izquierda) y -1 (derecha)."""
    for s, l in ((1, 'i'), (-1, 'd')): f(*a, s=s, l=l, **k)


def aro(y, cx, rx, cz, zf, zb, baja=0., n=16, e=.82, filo=0., atras=0.):
    """Vuelta alrededor del cuerpo. zf y zb: cuánto sale por delante y por detrás. baja: la uve del borde. filo: arista central."""
    a = np.arange(n) * 2 * np.pi / n; s, c = np.sin(a), np.cos(a); q = lambda v: np.sign(v) * np.abs(v) ** e
    z = cz + np.where(c > 0, zf, zb) * q(c); z = z + np.where(np.arange(n) == 0, filo, 0)
    return np.stack([cx + rx * q(s), y + baja * np.maximum(c, 0) ** 3 + atras * np.maximum(-c, 0) ** 3, z], 1)


def tubo(aros, clase, peso):
    n = len(aros[0]); m = len(aros); P = np.concatenate(aros + [aros[0].mean(0)[None], aros[-1].mean(0)[None]]); T = []
    for i in range(m - 1):
        for j in range(n):
            a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; T += [(a, b, c), (a, c, d)]
    for j in range(n): T += [(m * n, (j + 1) % n, j), (m * n + 1, (m - 1) * n + j, (m - 1) * n + (j + 1) % n)]
    anadir(P, T, clase, peso)


def placa(G, g, clase, peso, hacia=None):
    """Plancha con grosor a partir de una rejilla de puntos de la cara de fuera. hacia: punto de dentro."""
    G = np.array(G, float); m, n = G.shape[:2]; du = np.gradient(G, axis=0); dv = np.gradient(G, axis=1); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    if (N * (G - np.asarray(hacia if hacia is not None else (0, G[..., 1].mean(), 0)))).sum() < 0: N = -N
    P = np.concatenate([G.reshape(-1, 3), (G - N * g).reshape(-1, 3)]); k = m * n; T = []; I = lambda i, j: i * n + j
    for i in range(m - 1):
        for j in range(n - 1):
            a, b, c, d = I(i, j), I(i, j + 1), I(i + 1, j + 1), I(i + 1, j); T += [(a, b, c), (a, c, d), (a + k, c + k, b + k), (a + k, d + k, c + k)]
    borde = [I(0, j) for j in range(n)] + [I(i, n - 1) for i in range(1, m)] + [I(m - 1, j) for j in range(n - 2, -1, -1)] + [I(i, 0) for i in range(m - 2, 0, -1)]
    for a, b in zip(borde, borde[1:] + borde[:1]): T += [(b, a, a + k), (b, a + k, b + k)]
    anadir(P, T, clase, peso)


def base_de(d):
    d = d / np.linalg.norm(d); u = np.cross(d, [0, 0, 1.] if abs(d[2]) < .8 else [0, 1., 0]); u /= np.linalg.norm(u); return u, np.cross(d, u)


def pua(b, t, r, peso, n=4, clase='pua', ancho=1.):
    b, t = np.array(b, float), np.array(t, float); u, v = base_de(t - b); a = np.arange(n) * 2 * np.pi / n
    R = lambda c, k: c + (np.cos(a)[:, None] * u * ancho + np.sin(a)[:, None] * v) * k
    tubo([R(b - (t - b) * .12, r * .8), R(b + (t - b) * .05, r), R(b + (t - b) * .5, r * .52), R(t, .25)], clase, peso)


def eslabones(puntos, clase, peso, n=8, aplasta=None):
    """Tubo por una línea quebrada: (x, y, z, radio)."""
    q = np.array(puntos, float); A = []
    for i in range(len(q)):
        d = q[min(i + 1, len(q) - 1), :3] - q[max(i - 1, 0), :3]; u, v = base_de(d); a = (np.arange(n) + .5) * 2 * np.pi / n
        A.append(q[i, :3] + (np.cos(a)[:, None] * u + np.sin(a)[:, None] * v) * q[i, 3])
    tubo(A, clase, peso)


def aristas(P, T, corte=.80):
    c = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); area = np.linalg.norm(c, axis=1); ok = area > 1e-6; T, c, area = T[ok], c[ok], area[ok]; n = c / area[:, None]
    de = [[] for _ in P]
    for i, t in enumerate(T):
        for v in t: de[v].append(i)
    Q, N, U, vistos = [], [], [], {}
    for i, t in enumerate(T):
        fila = []
        for v in t:
            k = [j for j in de[v] if n[j] @ n[i] > corte]; m = c[k].sum(0); m /= np.linalg.norm(m); clave = (v, *np.round(m, 2))
            if clave not in vistos: vistos[clave] = len(Q); Q.append(P[v]); N.append(m)
            fila.append(vistos[clave])
        U.append(fila)
    return np.array(Q), np.array(N), np.array(U)
