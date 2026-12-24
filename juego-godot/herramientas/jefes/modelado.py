"""Piezas comunes para modelar a los jefes con fórmulas, midiendo sobre las láminas de cuatro vistas de Edu.
Coordenadas de trabajo: pixeles de la lámina. x = hacia la izquierda de la criatura, y = hacia ABAJO, z = hacia delante."""
import json, os
import cv2
import numpy as np
from scipy import ndimage
from scipy.interpolate import PchipInterpolator

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CUBO = 1 / 80.0     # lado en metros de cada pixel de color; el mismo que el héroe


# ---------------------------------------------------------------- formas (distancia con signo)
def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def smax(a, b, k): return -smin(-a, -b, k)


def eli(p, c, r):
    q = p - np.asarray(c, np.float32); r = np.asarray(r, np.float32)
    k0 = np.linalg.norm(q / r, axis=-1); k1 = np.linalg.norm(q / (r * r), axis=-1)
    return np.where(k0 < 1e-3, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-6))


def cap(p, a, b, ra, rb):
    a, b = np.asarray(a, np.float32), np.asarray(b, np.float32); d = b - a
    t = np.clip(((p - a) @ d) / max(d @ d, 1e-6), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def cadena(p, puntos, k=2.0):
    """Cápsulas seguidas: puntos = [(x, y, z, radio), ...]"""
    d = None
    for a, b in zip(puntos, puntos[1:]):
        e = cap(p, a[:3], b[:3], a[3], b[3]); d = e if d is None else smin(d, e, k)
    return d


class Tubo:
    """Forma casi vertical medida en la lámina: en cada altura, centro y medio ancho de frente y de lado."""

    def __init__(self, filas, n=2.0):
        f = np.array(sorted(filas), float); self.y0, self.y1 = f[0, 0], f[-1, 0]; self.n = n
        self.f = [PchipInterpolator(f[:, 0], f[:, i]) for i in range(1, 5)]
        self.t = np.arange(self.y0, self.y1 + .5, .5); self.tab = np.stack([g(np.clip(self.t, self.y0, self.y1)) for g in self.f]).astype(np.float32)

    def en(self, y): return [np.interp(y, self.t, c).astype(np.float32) for c in self.tab]

    def __call__(self, p):
        y = p[..., 1]; cx, rx, cz, rz = self.en(np.clip(y, self.y0, self.y1)); n = self.n
        u, w = np.abs(p[..., 0] - cx) / rx, np.abs(p[..., 2] - cz) / rz
        k = np.maximum((u ** n + w ** n) ** (1 / n), 1e-3)
        g = np.hypot((u / k) ** (n - 1) / rx, (w / k) ** (n - 1) / rz)
        d = np.maximum((k - 1) / np.maximum(g, 1e-4), -np.minimum(rx, rz))
        s = np.maximum(np.maximum(self.y0 - y, y - self.y1), 0)
        return np.where(s > 0, np.hypot(np.maximum(d, 0), s), d)

    def anillo(self, y0, lado=0., frente=0., n=40, fuera=0., fase=0.):
        """Vuelta de cuerda alrededor del tubo, inclinada: baja `lado` hacia +x y `frente` hacia +z."""
        a = np.linspace(0, 2 * np.pi, n + 1) + fase; y = y0 + lado * np.cos(a) + frente * np.sin(a)
        cx, rx, cz, rz = self.en(y)
        return np.stack([cx + (rx + fuera) * np.cos(a), y, cz + (rz + fuera) * np.sin(a)], 1)


def campo(partes, p):
    return np.min(np.stack([d for _, d in partes(p)]), 0)


# ---------------------------------------------------------------- malla
def muestrear(f, lo, hi, h, bloque=24):
    """Evalúa f en una rejilla, saltándose los bloques lejos de la superficie."""
    lo = np.asarray(lo, np.float32); n = np.ceil((np.asarray(hi) - lo) / h).astype(int) + 1
    V = np.full(tuple(n), 1e3, np.float32)
    B = [range(0, m, bloque) for m in n]
    orig = np.array([(i, j, k) for i in B[0] for j in B[1] for k in B[2]])
    d = f((lo + (orig + bloque / 2) * h).astype(np.float32)); r = bloque * h * .87
    V_signo = np.sign(d)
    for o, dd, s in zip(orig, d, V_signo):
        sl = tuple(slice(o[i], min(o[i] + bloque, n[i])) for i in range(3))
        if abs(dd) > r * 2.2: V[sl] = s * 1e3; continue
        g = np.stack(np.meshgrid(*[lo[i] + np.arange(sl[i].start, sl[i].stop, dtype=np.float32) * h for i in range(3)], indexing='ij'), -1)
        V[sl] = f(g)
    return V, lo


def gradiente(f, P, e=.6):
    N = np.stack([f((P + e * d).astype(np.float32)) - f((P - e * d).astype(np.float32)) for d in np.eye(3)], -1)
    return N / np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9)


def redes(f, lo, hi, h):
    """Superficie lisa a partir de la distancia ("surface nets"). Devuelve puntos y triángulos."""
    V, lo = muestrear(f, lo, hi, h); n = np.array(V.shape); S = V < 0
    c = np.zeros(tuple(n - 1) + (3,), np.float32); k = np.zeros(tuple(n - 1), np.float32); s = [slice(None, -1), slice(1, None)]
    for e in range(3):
        o = [a for a in range(3) if a != e]
        for u in range(2):
            for v in range(2):
                i0, i1 = [0] * 3, [0] * 3; i0[e], i1[e] = s[0], s[1]
                i0[o[0]] = i1[o[0]] = s[u]; i0[o[1]] = i1[o[1]] = s[v]
                A, B = V[tuple(i0)], V[tuple(i1)]; cr = (A < 0) != (B < 0)
                t = np.where(cr, A / np.where(cr, A - B, 1), 0)
                c[..., e] += t; c[..., o[0]] += cr * u; c[..., o[1]] += cr * v; k += cr
    act = k > 0; idx = -np.ones(act.shape, int); idx[act] = np.arange(act.sum())
    P = lo + (np.argwhere(act) + c[act] / k[act][:, None]) * h; T = []
    for e in range(3):
        o = [(e + 1) % 3, (e + 2) % 3]; i0, i1 = [slice(1, -1)] * 3, [slice(1, -1)] * 3; i0[e], i1[e] = slice(0, -1), slice(1, None)
        A, B = S[tuple(i0)], S[tuple(i1)]; q = np.argwhere(A != B); base = q.copy(); base[:, o[0]] += 1; base[:, o[1]] += 1
        dentro = A[tuple(q.T)]

        def en(a, b):
            w = base.copy(); w[:, o[0]] -= a; w[:, o[1]] -= b; return idx[tuple(w.T)]
        a, b, cc, d = en(1, 1), en(0, 1), en(0, 0), en(1, 0)
        for x_, y_, z_ in ((a, b, cc), (a, cc, d)): T.append(np.where(dentro[:, None], np.stack([x_, z_, y_], -1), np.stack([x_, y_, z_], -1)))
    T = np.concatenate(T)
    return P.astype(np.float32), T[(T >= 0).all(1)]


def pegar(f, puntos, fuera, vueltas=12):
    """Lleva puntos hasta quedar a `fuera` de la superficie (cuerdas que rodean el cuerpo)."""
    P = np.array(puntos, np.float32)
    for _ in range(vueltas): P -= gradiente(f, P, 1.) * (f(P) - fuera)[:, None] * .8
    return P


def suavizar(puntos, n):
    P = np.array(puntos, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, :3], axis=0), axis=1))]
    return np.stack([PchipInterpolator(s, P[:, i])(np.linspace(0, s[-1], n)) for i in range(P.shape[1])], 1)


# ---------------------------------------------------------------- color: se lee de la lámina
class Lamina:
    def __init__(self, ruta, frente, lado, espalda):
        """frente, lado, espalda: (caja x0, x1, centro). El centro del lado es z = 0."""
        self.im = cv2.imread(ruta)[..., ::-1]; self.v = {'f': frente, 'l': lado, 'e': espalda}
        g = cv2.GaussianBlur(self.im, (0, 0), 1).astype(int); fondo = np.median(self.im[:40].reshape(-1, 3), 0)
        m = (np.abs(g - fondo).max(-1) > 22)
        self.fig = ndimage.binary_fill_holes(m) & ~self._huecos(g, fondo)
        self.lab = cv2.cvtColor(self.im, cv2.COLOR_RGB2LAB).astype(int)

    @staticmethod
    def _huecos(g, fondo):   # fondo encerrado (entre los dedos, entre brazo y cuerpo)
        m = np.abs(g - fondo).max(-1) < 9; e, n = ndimage.label(m); t = ndimage.sum(m, e, range(1, n + 1))
        return np.isin(e, 1 + np.flatnonzero(np.array(t) > 40))

    def capa(self, sirve, borde=4):
        """Imagen donde solo cuentan los pixeles `sirve`; lo demás y la línea del contorno se rellenan con lo más cercano."""
        ok = sirve & ndimage.binary_erosion(self.fig, iterations=borde)
        i = ndimage.distance_transform_edt(~ok, return_distances=False, return_indices=True)
        r = self.im[tuple(i)]; s = cv2.GaussianBlur(r, (0, 0), 3); r = np.where(ok[..., None], r, s)
        return cv2.blur(r, (2, 2)).astype(np.float32)

    def leer(self, img, vista, u, y):
        x0, x1, c = self.v[vista]; X = np.clip(np.round(c + (-u if vista == 'e' else u)).astype(int), x0, x1)
        return img[np.clip(np.round(y).astype(int), 0, img.shape[0] - 1), X]


def visibles(P, eje, signo, celda, holgura):
    """Qué puntos se ven mirando en un eje: los que no tienen otros delante."""
    o = [a for a in range(3) if a != eje]; q = np.floor(P[:, o] / celda).astype(int); q -= q.min(0)
    k = q[:, 0] * (q[:, 1].max() + 1) + q[:, 1]; h = P[:, eje] * signo
    top = np.full(k.max() + 1, -1e9); np.maximum.at(top, k, h)
    return h > top[k] - holgura


def proyectar(lam, img, P, N, holgura=7., celda=2.):
    """Color de cada punto según la vista de la lámina que mejor lo ve. Devuelve color y si alguna lo ve."""
    v = [('f', 2, 1, P[:, 0], N[:, 2]), ('e', 2, -1, P[:, 0], -N[:, 2]), ('l', 0, -1, P[:, 2], -N[:, 0]), ('l', 0, 1, P[:, 2], N[:, 0])]
    peso, col = [], []
    for vista, eje, sg, u, cara in v:
        ve = visibles(P, eje, sg, celda, holgura) & (cara > .12)
        peso.append(np.where(ve, cara * (1. if vista != 'l' else .94), 0)); col.append(lam.leer(img, vista, u, P[:, 1]))
    W = np.stack(peso); mejor = W.argmax(0); i = np.arange(len(P))
    return np.stack(col)[mejor, i], W.max(0) > 0


def reducir(col, n, rng):
    """Paleta corta, como el resto del juego."""
    m = col[rng.choice(len(col), min(len(col), 60000), replace=False)].astype(np.float32)
    lab = cv2.cvtColor((m[None] / 255), cv2.COLOR_RGB2LAB)[0]; cv2.setRNGSeed(3)
    _, _, c = cv2.kmeans(lab, n, None, (3, 40, .2), 2, cv2.KMEANS_PP_CENTERS)
    L = cv2.cvtColor((col[None].astype(np.float32) / 255), cv2.COLOR_RGB2LAB)[0]
    from scipy.spatial import cKDTree
    return np.clip(cv2.cvtColor(c[None], cv2.COLOR_LAB2RGB)[0] * 255, 0, 255)[cKDTree(c).query(L)[1]]


def hexa(*h): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in h], np.float32)


# ---------------------------------------------------------------- guardar
def guardar(nombre, P, N, T, H, W, huesos, escala, suelo, color, borde, origen):
    """Pasa a metros (y hacia arriba, pies en 0) y deja lo que lee codigo/jefes/hornear_jefe.gd."""
    M = lambda q: np.stack([q[..., 0], suelo - q[..., 1], q[..., 2]], -1) * escala
    p = M(P); n = N * np.array([1, -1, 1])
    c = np.cross(p[T[:, 1]] - p[T[:, 0]], p[T[:, 2]] - p[T[:, 0]])
    if (c * n[T[:, 0]]).sum() > 0: T = T[:, ::-1]      # Godot: caras en el sentido del reloj
    d = os.path.join(RAIZ, 'herramientas/jefes/salida'); os.makedirs(d, exist_ok=True)
    for k, a in (('p', p.astype('<f4')), ('n', n.astype('<f4')), ('i', T.astype('<i4')), ('h', H.astype('<i4')), ('w', W.astype('<f4')), ('c', color), ('b', borde.astype('<f4'))): a.tofile(f'{d}/{nombre}_{k}.bin')
    json.dump({'huesos': [[a, b, M(np.array(j, float)).tolist()] for a, b, j in huesos], 'tam': [color.shape[2], color.shape[1], color.shape[0]], 'origen': origen, 'pixel': CUBO}, open(f'{d}/{nombre}.json', 'w'))
