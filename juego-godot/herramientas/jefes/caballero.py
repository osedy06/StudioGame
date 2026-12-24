"""El Caballero del Espejo: armadura de placas con aristas, pieza a pieza, medida sobre la lámina de cuatro vistas de Edu.
Uso: python3 herramientas/jefes/caballero.py [lámina.png]   (deja herramientas/jefes/salida/)
después: xvfb-run -a godot --path . -s res://codigo/jefes/hornear_jefe.gd -- caballero"""
import sys
from scipy.spatial import cKDTree
from modelado import *

LAMINA = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/arte/flow-4/caballero-espejo-4-vistas.png'
SUELO = 712.; ESCALA = 2.4 / 652.            # 2,4 m hasta las púas del yelmo
CX, CL, CE = 202.5, 456, 727.5               # centros de cada vista en la lámina
lam = Lamina(LAMINA, (20, 385, CX), (386, 552, CL), (556, 900, CE))
rng = np.random.default_rng(5)
A3 = lambda *p: np.array(p, float)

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


# ---------------------------------------------------------------- huesos
HUESOS = [('cadera', -1, (0, 372, 4)), ('vientre', 0, (0, 334, 8)), ('pecho', 1, (0, 290, 6)), ('cuello', 2, (0, 172, 4)), ('cabeza', 3, (0, 148, 8))]
def ID_de(n): return next(i for i, h in enumerate(HUESOS) if h[0] == n)
def hueso(n, padre, j): HUESOS.append((n, ID_de(padre), tuple(map(float, j))))
MANO = A3(124, 397, 7)
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'clavicula_{l}', 'pecho', (30 * s, 188, -4)); hueso(f'brazo_{l}', f'clavicula_{l}', (84 * s, 196, -14)); hueso(f'antebrazo_{l}', f'brazo_{l}', (103 * s, 292, -24)); hueso(f'mano_{l}', f'antebrazo_{l}', MANO * [s, 1, 1])
    hueso(f'dedos_{l}', f'mano_{l}', (131 * s, 424, 14)); hueso(f'puntas_{l}', f'dedos_{l}', (130 * s, 440, 14)); hueso(f'pulgar_{l}', f'mano_{l}', (117 * s, 410, 20))
    hueso(f'muslo_{l}', 'cadera', (44 * s, 398, 6)); hueso(f'pierna_{l}', f'muslo_{l}', (60 * s, 528, 12)); hueso(f'pie_{l}', f'pierna_{l}', (66 * s, 676, -8)); hueso(f'dedos_pie_{l}', f'pie_{l}', (72 * s, 702, 34))
    hueso(f'faldar_{l}', 'cadera', (58 * s, 345, 6))
hueso('faldar_f', 'cadera', (0, 352, 54)); hueso('faldar_e', 'cadera', (0, 350, -38)); hueso('espada', 'mano_d', (-122, 431, 14))
NH = len(HUESOS); H = ID_de; J = {h[0]: np.array(h[2]) for h in HUESOS}


def paso(v, c, k): t = np.clip((v - c) / k + .5, 0, 1); return t * t * (3 - 2 * t)
def fijo(n, h): W = np.zeros((n, NH)); W[:, H(h)] = 1; return W


def entre(a, b, corte, k, eje=1):
    """Pasa de un hueso a otro según la altura."""
    def f(P): t = paso(P[:, eje], corte, k)[:, None]; return fijo(len(P), a) * (1 - t) + fijo(len(P), b) * t
    return f


# ---------------------------------------------------------------- tronco
tubo([aro(140, 0, 25, 10, 26, 20), aro(160, 0, 27, 8, 28, 24), aro(186, 0, 32, 4, 32, 32)], 'malla', entre('cabeza', 'pecho', 160, 22))
tubo([aro(151, 0, 36, 4, 30, 32, 14), aro(163, 0, 41, 2, 42, 38, 14, filo=3), aro(180, 0, 53, 0, 48, 44, 18, filo=4, atras=6), aro(187, 0, 54, 0, 50, 46, 20, filo=4, atras=12)], 'acero', 'pecho')
PETO = [(172, 42, 38, 40, 0), (184, 62, 48, 50, 0), (205, 71, 57, 56, 3), (228, 72, 63, 57, 8), (246, 69, 67, 55, 13), (268, 62, 63, 50, 8), (290, 55, 58, 43, 5)]
tubo([aro(y, 0, rx, 0, zf, zb, 0 if y < 280 else 14, filo=f, atras=0 if y < 280 else 10) for y, rx, zf, zb, f in PETO], 'acero', entre('pecho', 'pecho', 0, 1))
tubo([aro(268, 0, 54, 2, 52, 42), aro(290, 0, 51, 4, 58, 40, filo=4), aro(310, 0, 50, 5, 57, 38, filo=4), aro(334, 0, 53, 6, 56, 38, filo=3)], 'acero', entre('pecho', 'vientre', 296, 22))
tubo([aro(314, 0, 57, 6, 60, 42, 18, filo=4, atras=10), aro(319, 0, 61, 6, 64, 45, 18, filo=5, atras=10), aro(334, 0, 63, 6, 65, 46, 20, filo=5, atras=11), aro(341, 0, 59, 6, 61, 43, 21, filo=5, atras=12)], 'acero', entre('vientre', 'cadera', 330, 50))
tubo([aro(330, 0, 54, 4, 48, 38), aro(370, 0, 54, 4, 46, 38), aro(400, 0, 46, 4, 40, 36), aro(432, 0, 26, 4, 30, 28), aro(442, 0, 12, 4, 18, 16)], 'malla', 'cadera')
def uve(yt, yb, cae, sale, a0, a1, hueso, detras=False):
    """Plancha acabada en uve, montada sobre el tronco. a0..a1: cuánto abarca, en radianes desde el centro."""
    PER = [(172, 42, 38, 40), (184, 62, 48, 50), (205, 71, 58, 56), (228, 72, 66, 57), (246, 69, 71, 55), (268, 62, 66, 50), (290, 55, 60, 43), (310, 51, 57, 38), (334, 53, 56, 38)]; f = []
    for u in (0, .5, 1):
        fila = []
        for q in np.linspace(a0, a1, 7):
            y = yt + (yb - yt) * u + cae * max(0, 1 - abs(q) / a1) * (.35 + .65 * u); rx, zf, zb = [np.interp(y, [v[0] for v in PER], [v[k] for v in PER]) for k in (1, 2, 3)]
            g = sale + 2.5 * u; t = lambda v: np.sign(v) * abs(v) ** .82; fila.append((t(np.sin(q)) * (rx + g), y, t(np.cos(q)) * (-(zb + g) if detras else zf + g) + ((-4 if detras else 5) if abs(q) < .01 else 0)))
        f.append(fila)
    placa(f, 5, 'acero', hueso, hacia=(0, 0, 0))


uve(180, 196, 28, 3.5, -.95, .95, 'pecho', True); uve(205, 232, 36, 2.5, -1.15, 1.15, 'pecho', True); uve(238, 272, 24, 1.5, -1.25, 1.25, 'pecho', True); uve(286, 300, 18, 2.5, -1.1, 1.1, 'vientre', True)
uve(278, 292, 16, 2.5, -1.15, 1.15, 'pecho')
# faldar del centro, delante y detrás, en dos escamas
for h, sg, z0, z1, B in (('faldar_f', 1, 66, 60, 426), ('faldar_e', -1, -40, -50, 428)):
    for y0, y1, k, dz in ((388, B, .92, -1.), (346, 398, 1.05, 3.)):
        an = lambda y: np.interp(y, [340, 372, 392, B], [24, 28, 24, 0]) * k; f = []
        for u in np.linspace(0, 1, 5):
            y = y0 + (y1 - y0) * u; a = max(an(y), .6) if y1 == B else np.interp(u, [0, .55, 1], [24, 29, 1]); z = np.interp(y, [345, B], [z0, z1]) + dz * sg
            f.append([(a * q, y - (4 * abs(q) if u < 1 else 0), z - sg * (abs(q) ** 1.3 * 9)) for q in (-1, -.5, 0, .5, 1)])
        placa(f, 6, 'acero', h, hacia=(0, 380, 0))


def faldar(s, l):
    def P(f, y, g):   # f: rumbo alrededor de la cadera, 0 delante y 1 detrás
        a = np.interp(f, [0, .5, 1], [.42, 1.62, 2.72]); k = np.interp(y, [333, 365, 420, 460], [0, 8, 17, 22]) + g
        return (s * (12 + (58 + k) * np.sin(a) ** .8), y, 5 + (50 + k * .5 if np.cos(a) > 0 else 40 + k * .4) * np.cos(a))
    F = np.linspace(0, 1, 7)
    bajo = np.interp(F, [0, .17, .5, .83, 1], [404, 428, 461, 432, 408])
    placa([[P(f, 352 + (b - 352) * u, -1) for f, b in zip(F, bajo)] for u in (0, .3, .6, .85, 1)], 6, 'acero', f'faldar_{l}', hacia=(30 * s, 390, 4))
    bajo = np.interp(F, [0, .2, .5, .8, 1], [372, 382, 366, 382, 372])
    placa([[P(f, 331 + (b - 331) * u, 5 + 4 * u) for f, b in zip(F, bajo)] for u in (0, .5, 1)], 6, 'acero', f'faldar_{l}', hacia=(30 * s, 350, 4))


par(faldar)

# ---------------------------------------------------------------- yelmo
tubo([aro(63, 0, 5, 16, 7, 7, n=12), aro(67, 0, 16, 15, 20, 18, n=12, filo=2), aro(76, 0, 26, 14, 30, 29, n=12, filo=3), aro(92, 0, 31, 14, 34, 35, n=12, filo=3), aro(118, 0, 32, 14, 32, 37, n=12), aro(136, 0, 31, 12, 28, 35, n=12), aro(147, 0, 34, 12, 26, 37, n=12)], 'acero', 'cabeza')
f = []
for u, y0, yb, xb, zc, zm, zb in ((0, 82, 95, 29, 55, 47, 27), (.25, 100, 106, 32, 62, 51, 26), (.5, 122, 122, 32, 63, 51, 25), (.78, 146, 137, 30, 58, 46, 23), (1, 167, 149, 24, 51, 42, 24)):
    f.append([(-xb, yb, zb), (-xb * .52, (y0 * .55 + yb * .45), zm), (0, y0, zc), (xb * .52, (y0 * .55 + yb * .45), zm), (xb, yb, zb)])
placa(f, 7, 'visera', 'cabeza', hacia=(0, 120, 0))


def puas_yelmo(s, l):
    pua((24 * s, 92, 18), (33 * s, 58, -10), 8, 'cabeza'); pua((30 * s, 113, 19), (43 * s, 89, -3), 7.5, 'cabeza')
    pua((18 * s, 82, -6), (21 * s, 62, -20), 5, 'cabeza'); pua((30 * s, 136, 16), (36 * s, 146, 8), 5, 'cabeza')


par(puas_yelmo)


# ---------------------------------------------------------------- brazos
def brazo(s, l):
    c, b, a = f'clavicula_{l}', f'brazo_{l}', f'antebrazo_{l}'
    hombro = lambda P: fijo(len(P), b) * .72 + fijo(len(P), c) * .28
    S = lambda aros: [q * [s, 1, 1] for q in aros]
    # cota de malla bajo las placas
    eslabones([(66 * s, 200, -8, 24), (84 * s, 222, -14, 22), (96 * s, 262, -20, 17), (103 * s, 292, -24, 17), (108 * s, 318, -20, 17), (113 * s, 338, -14, 16)], 'malla', entre(b, a, 292, 26))
    # hombrera: cúpula facetada, con el borde vuelto
    tubo(S([aro(149, 80, 10, -12, 14, 14, n=12), aro(155, 82, 25, -12, 27, 28, n=12), aro(168, 85, 34, -12, 38, 40, n=12), aro(190, 88, 38, -12, 44, 45, n=12), aro(210, 89, 39, -12, 45, 46, n=12), aro(222, 90, 45, -12, 50, 50, n=12), aro(226, 90, 42, -12, 47, 47, n=12)]), 'acero', hombro)
    # guarda que sube junto al cuello
    placa([[((62 - 10 * u + 9 * abs(q)) * s, 186 - (46 - 20 * abs(q) ** 1.5) * u, -12 + 40 * q * (1 - .25 * u)) for q in (-1, -.5, 0, .5, 1)] for u in (0, .5, 1)], 6, 'acero', hombro, hacia=(0, 170, -12))
    for z, sg in ((36, 1), (-58, -1)):    # las dos rodelas
        r = [A3((58 + 16.5 * k * np.cos(q)) * s, 209 + 16.5 * k * np.sin(q), z + sg * dz - 3 * sg * np.cos(q)) for k, dz in ((1, 0), (1, 5), (.78, 9), (.1, 11)) for q in np.arange(10) * np.pi / 5]
        tubo([np.array(r[i:i + 10]) for i in range(0, 40, 10)], 'acero', hombro)
    pua((92 * s, 172, 14), (128 * s, 151, 32), 13, hombro); pua((92 * s, 172, -38), (128 * s, 151, -66), 13, hombro); pua((86 * s, 162, -12), (99 * s, 122, -17), 12, hombro)
    pua((114 * s, 196, -12), (130 * s, 189, -13), 8, hombro); pua((112 * s, 206, 16), (124 * s, 207, 24), 6, hombro)
    # lamas del brazo
    for i, (y, x, r) in enumerate(((218, 95, 25), (232, 97, 24), (245, 98, 23))):
        tubo(S([aro(y, x, r - 3, -18, r - 1, r, n=12), aro(y + 15, x + 1, r, -19, r + 2, r + 3, 4, n=12), aro(y + 18, x + 1, r - 4, -19, r - 2, r - 1, 4, n=12)]), 'acero', b)
    tubo(S([aro(250, 98, 19, -19, 21, 22, n=10), aro(276, 101, 17.5, -21, 20, 20, -6, n=10)]), 'acero', b)
    # codera en estrella
    med = lambda P: fijo(len(P), b) * .5 + fijo(len(P), a) * .5
    tubo(S([aro(278, 106, 20, -26, 20, 27, n=8), aro(293, 109, 28, -27, 24, 32, n=8, e=1.), aro(308, 108, 23, -26, 22, 27, n=8)]), 'acero', med)
    for t in ((129, 265, -30), (144, 318, -30), (110, 268, -56), (112, 330, -52), (118, 297, -65)): pua(A3(112 * s, 293, -30) * .82 + A3(t[0] * s, *t[1:]) * .18, (t[0] * s, *t[1:]), 13, med)
    # antebrazo
    tubo(S([aro(326, 113, 21, -15, 24, 25, -5, n=10), aro(345, 116, 21.5, -11, 23, 25, n=10, filo=2), aro(372, 121, 18, -2, 18, 20, n=10, filo=2), aro(390, 125, 17, 5, 17, 18, n=10), aro(396, 125, 19, 6, 19, 19, 4, n=10)]), 'acero', a)
    pua((134 * s, 372, -4), (149 * s, 327, -8), 9, a); pua((122 * s, 392, 20), (117 * s, 362, 24), 9, a)
    # guantelete
    m = f'mano_{l}'; tubo(S([aro(392, 125, 13, 8, 14, 14, n=8), aro(406, 128, 13, 11, 18, 17, n=8), aro(424, 131, 10, 14, 20, 20, n=8), aro(429, 131, 7, 14, 18, 18, n=8)]), 'guante', m)
    for i, z in enumerate((-1, 9.5, 20, 29.5)):
        r = (5.4, 5.8, 5.6, 5)[i]; o = (0, 2, 1, -3)[i]
        eslabones([(132 * s, 420, z, r * .9), (133 * s, 425, z, r * 1.15), (133 * s, 432, z, r), (132 * s, 440, z, r * .95)], 'guante', f'dedos_{l}', n=6)
        eslabones([(132 * s, 438, z, r * 1.02), (129.5 * s, 446 + o * .6, z, r * .95), (126 * s, 454 + o, z, r * .8), (124 * s, 458 + o, z, 1.5)], 'guante', f'puntas_{l}', n=6)
    eslabones([(121 * s, 402, 17, 6), (113 * s, 414, 25, 6.4), (110 * s, 427, 28, 5.6), (111 * s, 436, 27, 1.5)], 'guante', f'pulgar_{l}', n=6)


par(brazo)


# ---------------------------------------------------------------- piernas
def pierna(s, l):
    u, k, p, d = f'muslo_{l}', f'pierna_{l}', f'pie_{l}', f'dedos_pie_{l}'; S = lambda aros: [q * [s, 1, 1] for q in aros]
    eslabones([(40 * s, 392, 6, 33), (46 * s, 430, 8, 32), (56 * s, 500, 10, 25), (60 * s, 528, 10, 23), (60 * s, 556, 0, 22), (62 * s, 580, -6, 22)], 'malla', entre(u, k, 528, 34), n=10)
    tubo(S([aro(424, 46, 35, 9, 40, 36, 8, n=12), aro(440, 47, 36, 10, 42, 38, n=12, filo=2), aro(470, 52, 32, 10, 36, 34, n=12, filo=3), aro(502, 57, 28, 11, 28, 29, n=12, filo=2), aro(510, 58, 26, 11, 26, 26, n=12)]), 'acero', u)
    # rodillera: escudo con arista, y debajo otra escama
    med = lambda P: fijo(len(P), u) * .45 + fijo(len(P), k) * .55
    for (yt, ys, yb, w, zc) in ((488, 512, 556, 27, 44), (528, 542, 570, 25, 36)):
        placa([[((61 + w * q * an) * s, y0 + (12 * abs(q) if i == 0 else -10 * abs(q) if i == 3 else 0), zc - dz - 24 * abs(q) ** 1.4) for q in (-1, -.5, 0, .5, 1)] for i, (y0, an, dz) in enumerate(((yt, .62, 12), (ys, 1, 0), ((ys + yb) / 2, 1, 1), (yb, .35, 12)))], 7, 'acero', med, hacia=(61 * s, 520, 0))
    pua((86 * s, 518, 10), (91 * s, 484, -22), 11, med, ancho=.6); pua((86 * s, 526, 8), (92 * s, 548, -26), 11, med, ancho=.6)
    # greba y pantorrilla
    tubo(S([aro(549, 58, 26, -8, 26, 28, 6, n=12), aro(560, 58, 29, -9, 29, 31, 8, n=12, filo=3), aro(588, 59, 29, -9, 29, 30, n=12, filo=3), aro(620, 62, 24, -9, 26, 25, n=12, filo=3), aro(650, 64, 19, -8, 24, 22, n=12, filo=3), aro(664, 66, 24, -8, 27, 27, 4, n=12, filo=3), aro(671, 66, 22, -8, 25, 25, 5, n=12, filo=3)]), 'acero', k)
    # escarpe: láminas que acaban en punta
    def corte(z, x, w, h, y=711): return np.array([(x - w, y, z), (x - w * .95, y - h * .45, z), (x - w * .5, y - h * .86, z), (x, y - h, z), (x + w * .5, y - h * .86, z), (x + w * .95, y - h * .45, z), (x + w, y, z)]) * [s, 1, 1]
    tubo([corte(-36, 66, 10, 24), corte(-31, 66, 17, 40), corte(-8, 67, 20, 46), corte(14, 69, 21, 40)], 'acero', p)
    tubo([corte(8, 68, 22, 42), corte(26, 71, 22.5, 32), corte(29, 71, 20, 28)], 'acero', p)
    tubo([corte(24, 71, 21, 31), corte(42, 74, 21, 25), corte(45, 74, 18, 21)], 'acero', d)
    tubo([corte(40, 74, 19.5, 23), corte(58, 77, 15, 18), corte(80, 81, 1, 5)], 'acero', d)


par(pierna)

# ---------------------------------------------------------------- la espada, tendida hacia delante desde la mano derecha
E0 = J['espada']; KE = 486. / 530.; EJE = 1248.; PUNO = 210.         # columna de la lámina y altura por la que se agarra
def hoja(y, w, g):    # sección en rombo a la altura y de la lámina
    z = (y - PUNO) * KE; return E0 + np.array([(0, -w * KE, z), (-g, 0, z), (0, w * KE, z), (g, 0, z)])


tubo([hoja(270, 16, 6), hoja(300, 22, 6), hoja(322, 27, 5), hoja(334, 20, 5), hoja(480, 20, 5), hoja(612, 20, 4.5), hoja(670, .5, .5)], 'espada', 'espada')
for sg in (-1, 1): pua(E0 + [0, sg * 18 * KE, (312 - PUNO) * KE], E0 + [0, sg * 28 * KE, (292 + 22 - PUNO) * KE], 5, 'espada', clase='espada')
tubo([E0 + np.array([(0, w * KE, (y0 - PUNO) * KE), (-5, w * KE, (y - PUNO) * KE), (0, w * KE, (y1 - PUNO) * KE), (5, w * KE, (y - PUNO) * KE)]) for w, y0, y, y1 in ((-65, 262, 268, 275), (-55, 256, 266, 280), (-30, 256, 264, 272), (0, 250, 264, 282), (30, 256, 264, 272), (55, 256, 266, 280), (65, 262, 268, 275))], 'espada', 'espada')
eslabones([(*(E0 + [0, 0, (y - PUNO) * KE]), r) for y, r in ((168, 6), (190, 6.6), (225, 7.2), (254, 7.5))], 'cuero', 'espada')
tubo([hoja(140, .5, .5), hoja(153, 14, 10), hoja(159, 14, 10), hoja(172, 7, 6)], 'espada', 'espada')

# ---------------------------------------------------------------- unir: normales con aristas vivas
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


BORDE = {'acero': .85, 'visera': .8, 'malla': .6, 'pua': .6, 'guante': .5, 'espada': .7, 'cuero': .5}
Ps, Ns, Ts, Ws, Bs, Zs, tot = [], [], [], [], [], [], 0; planos = []
for P, T, clase, peso in piezas:
    Q, N, U = aristas(P, T, {'malla': .3, 'guante': .6}.get(clase, .935)); w = fijo(len(Q), peso) if isinstance(peso, str) else peso(Q)
    Ps.append(Q); Ns.append(N); Ts.append(U + tot); Ws.append(w); Bs.append(np.full(len(Q), BORDE[clase])); Zs.append(np.full(len(Q), 255 if peso == 'espada' else len(Zs))); planos.append((Q, U, clase)); tot += len(Q)
P, N, T, W, BORDES = np.concatenate(Ps), np.concatenate(Ns), np.concatenate(Ts), np.concatenate(Ws), np.concatenate(Bs)
orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= np.maximum(w4.sum(1, keepdims=True), 1e-6); print('total', len(P), 'puntos', len(T), 'triángulos', NH, 'huesos', len(piezas), 'piezas')

# ---------------------------------------------------------------- color, en cubos: se siembran puntos por todas las caras
C = CUBO / ESCALA; lo = np.floor(P.min(0) / C).astype(int) - 2; n = np.ceil(P.max(0) / C).astype(int) + 2 - lo
vol = np.zeros(tuple(n) + (3,), np.uint8); lleno = np.zeros(tuple(n), bool)
S_, M_, K_ = [], [], []
for Q, U, clase in planos:
    a, b, c = Q[U[:, 0]], Q[U[:, 1]], Q[U[:, 2]]; nn = np.cross(b - a, c - a); ar = np.linalg.norm(nn, axis=1); nn /= ar[:, None] + 1e-9
    m = np.ceil(ar / 2 / (C * C) * 14).astype(int) + 6; i = np.repeat(np.arange(len(U)), m); r1, r2 = np.sqrt(rng.random(len(i))), rng.random(len(i))
    S_.append(a[i] * (1 - r1)[:, None] + b[i] * (r1 * (1 - r2))[:, None] + c[i] * (r1 * r2)[:, None]); M_.append(nn[i]); K_ += [clase] * len(i)
S, M, K = np.concatenate(S_), np.concatenate(M_), np.array(K_); print('siembra', len(S))
im = lam.im.astype(int); L = lam.lab[..., 0]; Y, X = np.mgrid[:im.shape[0], :im.shape[1]]
oscuro = lam.fig & (L < 105) & ndimage.binary_opening(cv2.blur(L.astype(np.float32), (7, 7)) < 95, iterations=2)
claro = lam.fig & ~oscuro
# el dibujo trae sus propias sombras y brillos: se dejan suaves, que del volumen ya se encarga la luz del juego
CAPA = np.clip(lam.capa(claro & (L > 95), 2), 0, 255).astype(np.uint8); CAPA = cv2.bilateralFilter(cv2.medianBlur(CAPA, 9), 9, 30, 6).astype(np.float32)
CAPA = np.clip((np.minimum(CAPA, 202) - 150) * 1.0 + [113, 115, 115], 0, 255).astype(np.float32); col = np.zeros((len(S), 3), np.float32); ve = np.zeros(len(S), bool)
cuerpo = ~np.isin(K, ['espada', 'cuero', 'malla'])
col[cuerpo], ve[cuerpo] = proyectar(lam, CAPA, S[cuerpo], M[cuerpo], 9., 2.5)
no = cuerpo & ~ve; si = np.flatnonzero(cuerpo & ve)[::9]; _, i = cKDTree(S[si]).query(S[no], k=24); v = col[si][i]; o = np.argsort(v.sum(-1), 1)[:, 8:14]
col[no] = np.take_along_axis(v, o[..., None], 1).mean(1) * .86
col[K == 'visera'] = col[K == 'visera'] * 1.28 + 14      # la visera es un espejo: más clara que el resto
e = np.flatnonzero(K == 'espada'); q = (S[e] - E0) / KE; col[e] = lam.im[np.clip(np.round(q[:, 2] + PUNO).astype(int), 143, 664), np.clip(np.round(EJE + np.sign(-M[e, 0] + 1e-6) * q[:, 1] * .90).astype(int), 1186, 1310)]
col[e] = reducir(np.clip((col[e] - 128) * 1.15 + [96, 128, 142], 0, 246), 16, rng); col[cuerpo] = reducir(col[cuerpo], 30, rng); col[..., 2] = np.minimum(col[..., 2], 246)
# cada cara, un tono apenas distinto, como un cristal tallado
cara = np.round(M * 7).astype(int); k = (cara @ [73, 179, 283]) % 11; col[cuerpo] *= (1 + (k[cuerpo] - 5) * .022)[:, None]
# grietas de luz y juntas de las placas: dibujadas a mano sobre la lámina, en cada vista (x desde el centro, altura)
GRIETAS = {CX: [[(0, 240), (-22, 211), (-45, 200), (-72, 199), (-84, 191), (-98, 182), (-112, 176)], [(-84, 191), (-97, 200), (-100, 215)], [(0, 240), (20, 218), (40, 208), (72, 203), (82, 194), (96, 197), (101, 215)], [(82, 194), (84, 180), (74, 174)],
        [(0, 222), (0, 266)], [(0, 240), (-28, 264), (-45, 282)], [(-28, 264), (-17, 292), (-29, 312), (-35, 324), (-30, 342)], [(0, 240), (28, 262), (38, 275), (28, 303), (36, 322), (37, 342), (55, 360), (58, 375), (69, 392), (84, 404)], [(69, 392), (63, 412), (52, 440), (40, 455), (28, 485)], [(38, 275), (56, 262), (64, 272)], [(63, 412), (72, 432)],
        [(-36, 418), (-43, 432), (-42, 455), (-30, 480), (-25, 490)], [(-42, 455), (-58, 470)], [(-50, 350), (-60, 362), (-66, 390), (-66, 408), (-58, 425)], [(-50, 527), (-43, 545), (-46, 565), (-44, 578), (-55, 595), (-46, 620)], [(-44, 578), (-32, 575)], [(48, 540), (48, 560), (49, 575), (55, 590), (52, 600), (66, 628), (62, 645)], [(52, 600), (40, 597)],
        [(-120, 326), (-114, 352), (-122, 376)], [(118, 326), (113, 350), (121, 376)], [(17, 92), (19, 112), (20, 125), (13, 150)]],
    CL: [[(-55, 195), (-37, 184), (-22, 197), (-8, 184), (7, 192), (20, 200), (40, 212), (60, 218), (76, 248), (63, 262), (47, 274), (34, 263), (10, 270)], [(47, 274), (50, 300), (44, 320), (46, 340), (36, 365), (28, 390)], [(-25, 318), (-15, 332), (4, 345), (5, 320)], [(-35, 332), (-20, 355), (-20, 382)], [(-35, 430), (-22, 410), (-12, 396)], [(-22, 410), (-20, 440)], [(9, 525), (-16, 545), (-1, 572), (-31, 580)], [(-1, 572), (6, 610)]],
    CE: [[(-42, 180), (-28, 195), (-20, 212), (-28, 240), (-39, 258), (-56, 271)], [(-39, 258), (-28, 272)], [(38, 182), (18, 210), (25, 240), (38, 257), (56, 271)], [(38, 257), (28, 272)], [(-23, 300), (-36, 320), (-30, 338)], [(23, 300), (36, 320), (31, 338)], [(-68, 200), (-83, 192), (-102, 184)], [(-83, 192), (-92, 216)], [(68, 200), (88, 193), (99, 216)], [(88, 193), (102, 182)],
        [(70, 385), (66, 412), (59, 430)], [(-70, 385), (-64, 412), (-57, 430)], [(-18, 350), (-14, 376)], [(22, 350), (18, 376)], [(54, 562), (62, 588), (55, 625)], [(-54, 562), (-62, 588), (-55, 625)], [(62, 588), (74, 594)], [(-48, 440), (-46, 462), (-54, 490)], [(50, 440), (52, 470), (44, 495)]]}
JUNTAS = {CX: [[(-52, 294), (0, 310), (52, 294)], [(-66, 238), (-20, 246)], [(20, 246), (54, 232)], [(-45, 203), (-42, 240)], [(30, 214), (36, 236), (52, 244)], [(-42, 240), (-52, 262)], [(-29, 312), (-14, 330)], [(0, 128), (-16, 118)], [(0, 128), (18, 116)], [(-22, 372), (-12, 398)], [(20, 372), (10, 398)]], CL: [[(24, 118), (56, 126)], [(-52, 212), (-28, 206), (14, 212)]], CE: [[(-27, 104), (0, 101), (27, 104)], [(-50, 199), (0, 226), (50, 199)], [(-66, 236), (0, 270), (66, 236)], [(-62, 275), (0, 298), (62, 275)], [(-50, 302), (0, 320), (50, 302)], [(-16, 372), (-26, 404)], [(16, 372), (26, 404)]]}
def trazos(rayas, g):
    q = np.zeros(L.shape, np.uint8)
    for c, r in rayas.items():
        for t in r: cv2.polylines(q, [np.round((np.array(t) + [c, 0]) * 16).astype(int)], False, 255, g, cv2.LINE_AA, 4)
    return q
Gm = trazos(GRIETAS, 4); cv2.circle(Gm, (int(CX), 240), 7, 255, -1); Jm = trazos(JUNTAS, 3)
leer = lambda m: proyectar(lam, np.repeat(m[..., None], 3, 2).astype(np.float32), S[cuerpo], M[cuerpo], 9., 2.5)[0][:, 0] / 255 * ve[cuerpo]
luz = leer(Gm) > .4; hondo = leer(Jm) > .4; col[np.flatnonzero(cuerpo)[hondo]] *= .5
arde = np.zeros(len(S), np.float32); arde[np.flatnonzero(cuerpo)[luz]] = 1
R = hexa('14161f', '1f222e', '2d3140', '3f4454'); m = K == 'malla'; g = np.floor(S[m] / C); col[m] = R[((g.sum(1) % 2) + (rng.random(m.sum()) > .8) + (M[m, 2] > .3)).astype(int)]
m = K == 'cuero'; col[m] = hexa('2e1f1a', '4a342b', '624839')[(np.floor(S[m, 2] / 4.5 + S[m, 1] / 7) % 3).astype(int)]
for hondo in (1.2, .45):          # primero por dentro y luego la capa que se ve
    q = np.floor((S - M * C * hondo) / C - lo).astype(int); suma = np.zeros(tuple(n) + (4,), np.float32); cu = np.zeros(tuple(n), np.float32)
    np.add.at(suma, tuple(q.T), np.concatenate([col, arde[:, None]], 1)); np.add.at(cu, tuple(q.T), 1); h = cu > 0; v = suma[h] / cu[h][:, None]
    c = reducir(v[:, :3], 28, rng); c[:, 2] = np.minimum(c[:, 2], 240); g = v[:, 3] > .40; c[g] = [150, 226, 255]; c[v[:, 3] > .75] = [214, 250, 255]
    vol[h] = c; lleno |= h
i = ndimage.distance_transform_edt(~lleno, return_distances=False, return_indices=True); vol = vol[tuple(i)]
y0 = SUELO / C - (lo[1] + n[1]); vol = vol[:, ::-1]
guardar('caballero', P, N, T, orden, w4, HUESOS, ESCALA, SUELO, vol.transpose(2, 1, 0, 3).copy(), BORDES, [float(lo[0]), float(y0), float(lo[2])])
np.concatenate(Zs).astype('<f4').tofile(os.path.join(RAIZ, 'herramientas/jefes/salida/caballero_z.bin')); print('color', n)
