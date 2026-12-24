"""El Ladrón: encapuchado flaco de cuatro brazos, con su ropa remendada y sus sacos, medido sobre la lámina de Edu.
Uso: python3 herramientas/jefes/ladron.py [lámina.png]   (deja herramientas/jefes/salida/)
después: xvfb-run -a godot --path . -s res://codigo/jefes/hornear_jefe.gd -- ladron"""
import sys
from scipy.spatial import cKDTree
from placas import *

LAMINA = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/arte/flow-4/ladron-4-vistas.png'
SUELO = 696.; ESCALA = 2.6 / 590.            # 2,6 m hasta la punta de la capucha
CX, CL, CE = 206, 465, 712                   # centros de cada vista en la lámina
lam = Lamina(LAMINA, (30, 380, CX), (382, 562, CL), (545, 878, CE))
rng = np.random.default_rng(9)

# ---------------------------------------------------------------- huesos
HUESOS += [('cadera', -1, (0, 378, 6)), ('vientre', 0, (0, 340, 6)), ('pecho', 1, (0, 292, 2)), ('cuello', 2, (0, 212, 2)), ('cabeza', 3, (0, 196, 24)), ('mandibula', 4, (0, 196, 46))]
BRAZOS = {'': ((86, 243, -12), (124, 326, -24), (148, 390, 2)), '2': ((62, 268, -24), (89, 347, -50), (110, 424, -26))}
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'muslo_{l}', 'cadera', (32 * s, 390, 4)); hueso(f'pierna_{l}', f'muslo_{l}', (50 * s, 512, 12)); hueso(f'pie_{l}', f'pierna_{l}', (60 * s, 656, -14)); hueso(f'dedos_pie_{l}', f'pie_{l}', (84 * s, 688, 20))
    for k, (h, c, m) in BRAZOS.items():
        h, c, m = [A3(*q) * [s, 1, 1] for q in (h, c, m)]
        hueso(f'clavicula{k}_{l}', 'pecho', (28 * s, h[1] - 8, -8)); hueso(f'brazo{k}_{l}', f'clavicula{k}_{l}', h); hueso(f'antebrazo{k}_{l}', f'brazo{k}_{l}', c); hueso(f'mano{k}_{l}', f'antebrazo{k}_{l}', m)
        hueso(f'dedos{k}_{l}', f'mano{k}_{l}', m + [7 * s, 32, 6]); hueso(f'puntas{k}_{l}', f'dedos{k}_{l}', m + [7 * s, 49, 6]); hueso(f'pulgar{k}_{l}', f'mano{k}_{l}', m + [-7 * s, 14, 14])
        hueso(f'arma{k}_{l}', f'mano{k}_{l}', m + [1 * s, 33, 6])
for l, x, z in (('f', 0, 48), ('e', 0, -46), ('d', -58, 0), ('i', 58, 0)): hueso(f'falda1_{l}', 'cadera', (x, 392, z)); hueso(f'falda2_{l}', f'falda1_{l}', (x * 1.4, 500, z * 1.35))
hueso('saco_d', 'cadera', (-66, 380, 10)); hueso('saco_i', 'cadera', (56, 380, 34)); hueso('saco_e', 'cadera', (-52, 380, -48)); hueso('cuerda', 'cadera', (12, 372, 54)); hueso('joya', 'cadera', (-34, 368, 50))
J = {h[0]: np.array(h[2]) for h in HUESOS}


def mezcla(*q):
    """Reparto entre varios huesos: (hueso, peso en cada punto)."""
    return lambda P: (lambda W: W / np.maximum(W.sum(1, keepdims=True), 1e-6))(sum(fijo(len(P), h) * np.broadcast_to(f(P), len(P))[:, None] for h, f in q))


def roto(n, y, alto, semilla, picos=1.):
    """Borde de tela desgarrada: cuánto cuelga cada columna."""
    r = np.random.default_rng(semilla); q = np.where(np.arange(n) % 2 == 0, r.uniform(.45, 1., n), -r.uniform(.2, .8, n)) * picos; q[-1] = q[0]
    return y + q * alto


# ---------------------------------------------------------------- tronco y ropa
tubo([aro(y, 0, rx, 0, zf, zb, n=20) for y, rx, zf, zb in ((205, 34, 30, 44), (228, 58, 44, 56), (262, 60, 47, 52), (300, 58, 47, 42), (326, 56, 46, 36), (344, 60, 48, 36), (356, 55, 45, 32), (384, 57, 46, 38))], 'tela', lambda P: entre('pecho', 'vientre', 312, 40)(P) * (1 - paso(P[:, 1], 352, 30))[:, None] + fijo(len(P), 'cadera') * paso(P[:, 1], 352, 30)[:, None])


def esquinas(P): a = np.arctan2(P[:, 0], P[:, 2] - 2); return [np.maximum(np.cos(a - b), 0) ** 2 for b in (0, np.pi, -np.pi / 2, np.pi / 2)]
def peso_falda(P):
    W = np.zeros((len(P), len(HUESOS))); t1, t2 = paso(P[:, 1], 402, 44), paso(P[:, 1], 508, 90)
    for l, q in zip('fedi', esquinas(P)): W[:, ID_de(f'falda1_{l}')] += q * t1 * (1 - t2); W[:, ID_de(f'falda2_{l}')] += q * t1 * t2
    W[:, ID_de('cadera')] += 1 - t1; return W / W.sum(1, keepdims=True)


FALDA = [(362, 55, 46, 34), (390, 62, 48, 44), (440, 76, 51, 56), (500, 88, 54, 67), (560, 99, 57, 74), (605, 108, 60, 80)]
def vuelo(y, a, fuera=0.):
    rx, zf, zb = [np.interp(y, [f[0] for f in FALDA], [f[k] for f in FALDA]) + fuera for k in (1, 2, 3)]
    ondas = 1 + .05 * np.sin(a * 9 + 1.3) * np.clip((y - 400) / 160, 0, 1); t = lambda v: np.sign(v) * abs(v) ** .9
    return (t(np.sin(a)) * rx * ondas, y, 2 + t(np.cos(a)) * (zf if np.cos(a) > 0 else zb) * ondas)


N_ = 57; B = roto(N_, 606, 24, 4); A_ = np.linspace(-.17, 2 * np.pi - .20, N_)     # se abre por delante, un poco a su derecha
filas = [362, 385, 415, 450, 490, 530, 565]
raja = lambda y, j: (.05 if j == N_ - 1 else 0) * (y < 470) - .36 * np.clip((y - 455) / 110, 0, 1) * np.clip((j - N_ + 8) / 7, 0, 1)
placa([[vuelo(y, a + raja(y, j)) for j, a in enumerate(A_)] for y in filas] + [[vuelo(b, a + raja(b, j)) for j, (a, b) in enumerate(zip(A_, B))]], 3.5, 'tela', peso_falda, hacia=(0, 470, 0))
tubo([aro(y, 0, rx, 2, zf, zb, n=20) for y, rx, zf, zb in ((380, 46, 36, 34), (470, 66, 40, 50), (585, 86, 46, 66), (590, 40, 30, 40))], 'negro', peso_falda)
# el paño de atrás, montado encima y acabado en punta
Q = np.linspace(-1, 1, 13); r = np.random.default_rng(3).uniform(-7, 7, 13)
placa([[vuelo(368 + ((524 - 62 * abs(q) ** .9 + d) - 368) * u, np.pi + q * (.55 + .12 * u), 4.5 + 2 * u) for q, d in zip(Q, r)] for u in (0, .25, .5, .75, 1)], 4, 'tela', peso_falda, hacia=(0, 440, 0))

# esclavina: cae de los hombros
def manto(u, a):
    s, c = np.sin(a), np.cos(a); t = lambda v, e: np.sign(v) * abs(v) ** e
    rx = np.interp(u, [0, .3, .62, 1], [40, 74, 101, 117]); zf = np.interp(u, [0, .3, .62, 1], [34, 44, 51, 55]); zb = np.interp(u, [0, .3, .62, 1], [36, 58, 65, 68])
    bajo = 262 + (24 if c > 0 else 34) * abs(c) ** 1.4; y = np.interp(u, [0, .3, .62, 1], [198, 213, 236, 0]) if u < 1 else bajo
    if u >= 1: y = bajo
    elif u > .62: y = np.interp(u, [.62, 1], [236, bajo])
    y += (1 - abs(s)) * 6 * u; return np.array([t(s, 1.15) * rx, y, t(c, .85) * (zf if c > 0 else zb)])


n = 49; d = roto(n, 0, 12, 12); A_ = np.linspace(0, 2 * np.pi, n)
def peso_manto(P):
    lado = np.clip((np.abs(P[:, 0]) - 52) / 60, 0, 1) * .75; W = fijo(len(P), 'pecho') * (1 - lado)[:, None]
    for s, l in ((-1, 'd'), (1, 'i')): W += fijo(len(P), f'clavicula_{l}') * (lado * (P[:, 0] * s > 0) * .5)[:, None] + fijo(len(P), f'brazo_{l}') * (lado * (P[:, 0] * s > 0) * .5)[:, None]
    return W
placa([[manto(u, a) + [0, e if u == 1 else 0, 0] for a, e in zip(A_, d)] for u in (0, .15, .3, .46, .62, .8, 1)], 4, 'tela', peso_manto, hacia=(0, 250, 0))
# la correa y la cuerda que le cruzan el pecho y la espalda, apoyadas en la ropa
SUP = np.concatenate([np.concatenate([P[T].mean(1), P[T[:, [0, 1]]].mean(1), P[T[:, [1, 2]]].mean(1), P]) for P, T, c, _ in piezas if c == 'tela'])
def apoyado(x, y, sg, d):
    m = (np.hypot(SUP[:, 0] - x, SUP[:, 1] - y) < 11) & (SUP[:, 2] * sg > 0); return (SUP[m, 2] * sg).max() * sg + d * sg if m.any() else 50. * sg
def cruza(a, b, sg, d, n=11):
    q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in np.linspace(0, 1, n)]; z = ndimage.gaussian_filter1d([apoyado(*p, sg, d) for p in q], .8, mode='nearest'); return [np.array([*p, h]) for p, h in zip(q, z)]
tronco = entre('pecho', 'vientre', 312, 40)
for a, b, sg in (((-62, 208), (46, 336), 1), ((-60, 206), (54, 338), -1)):
    L_ = cruza(a, b, sg, 1.5); w_ = A3(.76, -.64, 0) * 6; placa([[p - w_, p + w_] for p in L_], 5, 'correa', tronco, hacia=(0, 270, 0))
for a, b, sg in (((60, 208), (-52, 306), 1), ((54, 206), (-56, 336), -1)): eslabones([(*p, 3.6) for p in cruza(a, b, sg, 2.5)], 'cuerda', tronco, n=6)
eslabones([(-20, 257, apoyado(-20, 257, 1, 1), 8), (-20, 257, apoyado(-20, 257, 1, 6), 8)], 'oro', 'pecho', n=4)
# jirones negros por debajo, junto a los brazos
for s in (-1, 1): tubo([aro(y, 66 * s, rx, -14, 20, 20, n=10) for y, rx in ((240, 26), (278, 27), (302, 16), (322, 2))], 'negro', mezcla(('pecho', lambda P: .6), (f"brazo2_{'i' if s > 0 else 'd'}", lambda P: .4)))

# ---------------------------------------------------------------- capucha y cara
CAPU = [(38, 146, 238, 86, 46), (47, 128, 243, 74, 41), (53, 112, 240, 46, 30), (55, 106, 232, 18, 14), (53, 111, 226, -4, -6), (42, 124, 218, -17, -22), (24, 142, 206, -24, -30), (4, 168, 186, -27, -31)]
G = []
for w, y0, y1, z0, z1 in CAPU:
    f = []
    for a in np.linspace(0, 2 * np.pi, 33):
        c, s = np.cos(a), np.sin(a); v = (1 - c) / 2                                    # 0 arriba, 1 abajo
        ancho = np.interp(v, [0, .12, .35, .62, .82, 1], [0, .42, .78, 1.03, .92, 0]); f.append((np.sign(s) * ancho * w if abs(s) > 1e-6 else 0, y0 + (y1 - y0) * v, z0 + (z1 - z0) * v ** .8))
    G.append(f)
placa(G, 9, 'capucha', lambda P: fijo(len(P), 'cabeza') * (1 - .75 * paso(P[:, 1], 226, 34))[:, None] + fijo(len(P), 'pecho') * (.75 * paso(P[:, 1], 226, 34))[:, None], hacia=(0, 178, 20))
eslabones([(6, 124, 0, 17), (20, 122, -13, 11), (33, 129, -24, 6.5), (40, 142, -30, 1.2)], 'capucha', 'cabeza', n=10)
def oval(y, w, zf, zb, n=18, cx=-4., nariz=0.):
    a = np.arange(n) * 2 * np.pi / n; return np.stack([cx + w * np.sin(a), np.full(n, float(y)), np.where(np.cos(a) > 0, 44 + (zf - 44) * np.maximum(np.cos(a), 0) ** .75, 44 + (44 - zb) * np.minimum(np.cos(a), 0)) + nariz * (np.arange(n) == 0)], 1)


tubo([oval(150, 18, 60, 30), oval(160, 25, 68, 26), oval(172, 28, 72, 24), oval(180, 29, 74, 24, nariz=3), oval(188, 29, 74, 26, nariz=6), oval(192, 28, 73, 28, nariz=1), oval(202, 23, 72, 32)], 'cara', 'cabeza')
tubo([oval(202.4, 23, 71.5, 32), oval(208, 18, 71, 36), oval(215, 11, 70, 42), oval(222, 4, 67, 50)], 'cara', 'mandibula')
tubo([aro(y, 0, rx, cz, 20, 20, n=12) for y, rx, cz in ((186, 20, 24), (214, 22, 14), (240, 26, 8))], 'negro', entre('cabeza', 'pecho', 214, 24))


# ---------------------------------------------------------------- brazos: flacos, con vendas en las muñecas
def brazo(s, l, k, g):
    h, c, m = [A3(*q) * [s, 1, 1] for q in BRAZOS[k]]; b, a, w = f'brazo{k}_{l}', f'antebrazo{k}_{l}', f'mano{k}_{l}'; e = lambda p, q, t, r: (*(p + (q - p) * t), r * g)
    fuera = A3(2.5 * s, 0, 0)
    eslabones([e(h, c, -.12, 13), e(h, c, .08, 15), (*(h + (c - h) * .38 + fuera), 13.5 * g), e(h, c, .75, 10.5), e(h, c, 1, 11.5), (*(c + (m - c) * .22 + fuera), 12 * g), e(c, m, .55, 10), e(c, m, 1.02, 8)], 'piel', lambda P: (lambda t: fijo(len(P), b) * (1 - t) + fijo(len(P), a) * t)(paso((P - c) @ ((m - h) / np.linalg.norm(m - h)), 0, 24)[:, None]), n=12)
    for i in range(5): eslabones([e(c, m, .50 + .1 * i, 11.5 - .3 * i), e(c, m, .53 + .1 * i, 13 - .4 * i), e(c, m, .585 + .1 * i, 12.8 - .4 * i), e(c, m, .61 + .1 * i, 11.2 - .4 * i)], 'venda', a, n=12)
    p = lambda x, y, z: m + A3(x * s, y, z)
    tubo([np.array([p(x0 + rx * np.cos(q), y, 6 + rz * np.sin(q)) for q in np.arange(10) * np.pi / 5]) for y, x0, rx, rz in ((-3, 0, 6, 7), (8, 1, 7.5, 11), (22, 4, 7.5, 14), (31, 6, 5.5, 14), (34, 6, 3, 11))], 'piel', w)
    for i, z in enumerate((-4.5, 2.5, 9.5, 16)):
        r = (3.5, 3.9, 3.8, 3.3)[i]; o = (-3, 2, 1, -5)[i]
        eslabones([(*p(7, 27, z), r), (*p(9, 36, z), r * 1.02), (*p(8.5, 49 + o * .5, z), r)], 'piel', f'dedos{k}_{l}', n=7)
        eslabones([(*p(8.5, 47 + o * .5, z), r), (*p(6, 57 + o, z), r * .82), (*p(2.5, 64 + o, z), r * .6), (*p(-3, 71 + o, z), .4)], 'piel', f'puntas{k}_{l}', n=7)
    eslabones([(*p(-3, 6, 12), 4.5), (*p(-10, 20, 18), 4.2), (*p(-13, 34, 18), 3.4), (*p(-10, 46, 16), .5)], 'piel', f'pulgar{k}_{l}', n=7)


for k, g in (('', 1.), ('2', .95)): par(brazo, k=k, g=g)


# ---------------------------------------------------------------- piernas y botas de punta vuelta
def pierna(s, l):
    u, k, p, d = f'muslo_{l}', f'pierna_{l}', f'pie_{l}', f'dedos_pie_{l}'
    eslabones([(30 * s, 386, 4, 24), (40 * s, 440, 8, 18), (50 * s, 510, 12, 12), (56 * s, 570, 2, 11), (60 * s, 648, -13, 9)], 'piel', entre(u, k, 512, 30), n=10)
    f = lambda y, r, z=-13: aro(y, 60 * s, r, z, r * 1.02, r * 1.02, n=14, e=1.)
    tubo([f(662, 15), f(652, 14.5), f(645, 16.5), (f(633, 20) + [0, 1, 0]) + np.stack([np.zeros(14), 3.5 * (np.arange(14) % 2), np.zeros(14)], 1), f(637, 15), f(648, 9)], 'bota', p)
    eslabones([(55 * s, 678, -34, 9), (57 * s, 676, -26, 17), (60 * s, 672, -13, 19), (67 * s, 678, 2, 18), (76 * s, 683, 16, 13.5)], 'bota', p, n=12)
    eslabones([(72 * s, 681, 10, 15), (84 * s, 686, 26, 10.5), (95 * s, 689, 40, 7.5), (103 * s, 686, 49, 5.5), (107 * s, 679, 53, 3.4), (105 * s, 672, 51, .6)], 'bota', d, n=12)


par(pierna)

# ---------------------------------------------------------------- cuerdas y botín
def cordon(puntos, r, peso, clase='cuerda'): eslabones([(*q, r) for q in puntos], clase, peso, n=6)
def cintura(y0, incl, fuera): return [np.array(vuelo(y0, a, fuera)) + [0, incl * np.sin(a), 0] for a in np.linspace(0, 2 * np.pi, 33)]
cordon(cintura(356, -1, 5), 3.6, 'cadera'); cordon(cintura(374, 11, 3), 3.4, 'cadera'); cordon(cintura(378, -12, 2), 3.2, 'cadera')
cordon([(14, 364, 53), (13, 400, 57), (12, 440, 60), (13, 464, 61)], 3.6, 'cuerda'); eslabones([(13, 460, 61, 4), (13, 466, 61, 5.5), (13, 472, 61, 3.5), (13, 490, 61, 6)], 'cuerda', 'cuerda', n=8)
cordon([(-34, 362, 50), (-34, 384, 54), (-34, 402, 56)], 2., 'joya', 'oro'); eslabones([(-34, 402, 57, 2.5), (-34, 408, 57, 5), (-34, 416, 57, 2.5)], 'oro', 'joya', n=8)


def saco(cx, cz, cuello, alto, r, peso, boca=.45, prof=.85, vista='f', n=14):
    """Bolsa atada: boca abierta, cuello estrecho y panza."""
    y = lambda t: cuello + (alto - cuello) * t; R = lambda t, k: aro(y(t), cx, r * k, cz, r * k * prof, r * k * prof, n=n, e=1.)
    pico = np.stack([np.zeros(n), 5. * (np.arange(n) % 2), np.zeros(n)], 1) * r / 20
    tubo([R(-.10, .12), R(-.26, boca) + pico, R(-.12, boca * .72), R(0, .30), R(.10, .42), R(.32, .82), R(.58, 1.), R(.80, .88), R(.94, .52), R(1., .15)], 'saco' + vista, peso)


saco(-67, 10, 381, 442, 22, 'saco_d', boca=.62); saco(-51, 42, 249, 284, 12.5, 'pecho', boca=.75); saco(26, 52, 325, 368, 17, 'vientre', boca=.65); saco(-60, -54, 382, 438, 22, 'saco_e', vista='e')
tubo([aro(y, 57, rx, 40, 13, 13, n=10) for y, rx in ((327, 13), (332, 16), (350, 16), (361, 11), (364, 5))], 'sacof', 'vientre')
# el saco grande, abierto y lleno de oro
R = lambda y, cx, r, k=.86: aro(y, cx, r, 34, r * k, r * k, n=16, e=1.)
tubo([R(398, 53, 18), R(392, 54, 22), R(385, 55, 27) + np.stack([np.zeros(16), 4. * np.sin(np.arange(16) * 1.9), np.zeros(16)], 1), R(394, 56, 27.5), R(412, 58, 28), R(434, 61, 31.5), R(454, 62, 30), R(467, 62, 21), R(473, 62, 7)], 'sacof', 'saco_i')
def copa(o, r, alto, incl, peso):
    e = A3(np.sin(incl), -np.cos(incl), .25); e /= np.linalg.norm(e); u, v = base_de(e); a = np.arange(12) * np.pi / 6; c = lambda t, k: np.array(o, float) + e * t * alto + (np.cos(a)[:, None] * u + np.sin(a)[:, None] * v) * r * k
    tubo([c(-.35, .55), c(-.25, .5), c(-.2, .18), c(-.02, .2), c(.05, .55), c(.3, .85), c(1, 1), c(.97, .84), c(.45, .66)], 'oro', peso)
copa((66, 390, 40), 13, 25, .2, 'saco_i')
def moneda(p, r, peso):
    q = rng.normal(size=3); eslabones([(*(np.array(p) - q / np.linalg.norm(q) * 1.3), r), (*(np.array(p) + q / np.linalg.norm(q) * 1.3), r)], 'oro', peso, n=9)
for x, y, z in ((40, 390, 38), (47, 385, 44), (52, 391, 50), (44, 392, 28), (58, 390, 26), (74, 391, 46), (72, 392, 28), (60, 393, 52)): moneda((x, y, z), 6.5, 'saco_i')
for i in range(15):         # el collar que asoma
    t = i / 14; x = 59 + 21 * t; y = 402 + 38 * np.sin(np.pi * t) ** .8; z = 34 + .87 * np.sqrt(max(1, 31 ** 2 - (x - 61) ** 2)) * (1 if y > 415 else .92) + 1; eslabones([(x, y - 2.4, z, 1.2), (x, y, z, 2.7), (x, y + 2.4, z, 1.2)], 'oro', 'saco_i', n=6)
eslabones([(71, 441, 62, 1), (71, 448, 63, 4), (71, 456, 62, 1)], 'verde', 'saco_i', n=6)
eslabones([(-34, 416, 57, 2), (-34, 422, 57, 6), (-34, 431, 57, 6.8), (-34, 440, 56, 1.5)], 'rubi', 'joya', n=8)
# el zurrón de la espalda, con otra copa
tubo([aro(y, 72, rx, -48, 17, 17, n=14, e=1.) for y, rx in ((196, 14), (186, 19), (179, 23), (186, 23.5), (206, 22), (228, 17), (240, 6))], 'sacof', 'pecho'); copa((82, 184, -46), 13, 25, .35, 'pecho')
for x, z in ((58, -42), (63, -52), (70, -38), (66, -58)): moneda((x, 183, z), 6.5, 'pecho')

# ---------------------------------------------------------------- armas: la silueta sale de la lámina y se le da grosor
ARMAS = {'arma_d': (1146, 1208, 86, 318, 290, 3.6, 'plana'), 'arma2_d': (1207, 1258, 150, 312, 285, 3.2, 'plana'), 'arma_i': (1220, 1316, 480, 688, 640, 5., 'plana'), 'arma2_i': (1249, 1324, 121, 310, 262, 30., 'bola')}
recortes = {}
g_ = cv2.GaussianBlur(lam.im, (0, 0), .8).astype(int); masc = np.abs(g_ - np.median(lam.im[:40].reshape(-1, 3), 0)).max(-1) > 26
masc[215:480, 1160:1325] &= ~((np.mgrid[215:480, 1160:1325][0] > 312))
for h, (x0, x1, y0, y1, puno, grueso, forma) in ARMAS.items():
    m = masc[y0:y1, x0:x1].copy(); e, k = ndimage.label(m); m = e == 1 + np.argmax(ndimage.sum(m, e, range(1, k + 1))); m = np.pad(m, 4); d = ndimage.distance_transform_edt(m) - ndimage.distance_transform_edt(~m); d = cv2.GaussianBlur(d.astype(np.float32), (0, 0), .7)
    eje = np.average(np.arange(m.shape[1]), weights=m[puno - y0 + 4 - 8:puno - y0 + 4 + 8].sum(0) + 1e-6); o = J[h]
    if forma == 'bola': gr = lambda d, q: np.where(q[..., 1] < 66, np.sqrt(np.maximum(0, 21. ** 2 - (q[..., 1] - 45) ** 2 - (q[..., 0] - eje) ** 2)) + np.clip(d, 0, 4), np.minimum(np.maximum(d, 0) * .95, 6.))
    else: gr = lambda d, q, grueso=grueso: np.minimum(np.maximum(d, 0) * .8, grueso)
    def campo_(p, d=d, eje=eje, puno=puno - y0 + 4, o=o, gr=gr):     # x: grosor; z: de la mano a la punta; y: ancho
        q = np.stack([eje + (p[..., 1] - o[1]), puno - (p[..., 2] - o[2])], -1); i = [np.clip(q[..., 1], 0, d.shape[0] - 1.01), np.clip(q[..., 0], 0, d.shape[1] - 1.01)]
        v = ndimage.map_coordinates(d, i, order=1); return np.maximum(-v, (np.abs(p[..., 0] - o[0]) - gr(v, q)) * .7).astype(np.float32)
    alto = (d.shape[0] - (puno - y0 + 4)); lo = o + [-(24 if forma == 'bola' else 8), -eje - 1, -alto - 1]; hi = o + [24 if forma == 'bola' else 8, d.shape[1] - eje + 1, puno - y0 + 6]
    P_, T_ = redes(campo_, lo, hi, 2.2); recortes[h] = (x0 - 4 + eje, puno, o); a, b, c = P_[T_[:, 0]], P_[T_[:, 1]], P_[T_[:, 2]]
    if np.einsum('ij,ij->', a - o, np.cross(b - o, c - o)) < 0: T_ = T_[:, ::-1]
    piezas.append((P_.astype(float), T_, h, h))

# ---------------------------------------------------------------- unir
BORDE = {'tela': .8, 'negro': .3, 'capucha': .8, 'cara': .4, 'piel': .6, 'venda': .35, 'bota': .7, 'cuerda': .45, 'oro': .4, 'rubi': .3, 'verde': .2, 'sacof': .6, 'sacoe': .6}
Ps, Ns, Ts, Ws, Bs, tot = [], [], [], [], [], 0; planos = []
for P, T, clase, peso in piezas:
    Q, N, U = aristas(P, T, .72 if clase in ('tela', 'capucha', 'bota') else .5); w = fijo(len(Q), peso) if isinstance(peso, str) else peso(Q)
    Ps.append(Q); Ns.append(N); Ts.append(U + tot); Ws.append(w); Bs.append(np.full(len(Q), BORDE.get(clase, .45))); planos.append((Q, U, clase)); tot += len(Q)
P, N, T, W, BORDES = map(np.concatenate, (Ps, Ns, Ts, Ws, Bs))
orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= np.maximum(w4.sum(1, keepdims=True), 1e-6); print('total', len(P), 'puntos', len(T), 'triángulos', len(HUESOS), 'huesos', len(piezas), 'piezas')

# ---------------------------------------------------------------- color
C = CUBO / ESCALA; lo = np.floor(P.min(0) / C).astype(int) - 2; n = np.ceil(P.max(0) / C).astype(int) + 2 - lo
S_, M_, K_ = [], [], []
for Q, U, clase in planos:
    a, b, c = Q[U[:, 0]], Q[U[:, 1]], Q[U[:, 2]]; nn = np.cross(b - a, c - a); ar = np.linalg.norm(nn, axis=1); nn /= ar[:, None] + 1e-9
    m = np.ceil(ar / 2 / (C * C) * 14).astype(int) + 5; i = np.repeat(np.arange(len(U)), m); r1, r2 = np.sqrt(rng.random(len(i))), rng.random(len(i))
    S_.append(a[i] * (1 - r1)[:, None] + b[i] * (r1 * (1 - r2))[:, None] + c[i] * (r1 * r2)[:, None]); M_.append(nn[i]); K_ += [clase] * len(i)
S, M, K = np.concatenate(S_), np.concatenate(M_), np.array(K_); print('siembra', len(S))
L = lam.lab[..., 0]; hondo = ndimage.binary_dilation(ndimage.binary_opening(L < 34, iterations=3), iterations=2)
papel = np.abs(lam.im.astype(int) - np.median(lam.im[:40].reshape(-1, 3), 0)).max(-1) < 48; papel = ndimage.binary_dilation(papel, iterations=2)
cara_ = lam.lab[..., 2] > 150; cara_[:135] = 0; cara_[215:] = 0; cara_[:, 240:505] = 0; cara_[:, 570:] = 0; cara_ = ndimage.binary_dilation(cara_, iterations=5); cara_[140:236, 158:244] = 1; cara_[140:236, 532:565] = 1        # la cara se pinta aparte
def limpia(sirve): q = cv2.bilateralFilter(cv2.medianBlur(np.clip(lam.capa(sirve, 1), 0, 255).astype(np.uint8), 5), 7, 22, 4).astype(np.float32); return np.clip(q + (q - cv2.GaussianBlur(q, (0, 0), 6)) * .3, 0, 255)
BOTIN = limpia((L > 44) & ~papel & ~cara_); cara_ |= ndimage.binary_dilation(lam.lab[..., 1] > 158, iterations=3); cara_[366:450, 108:182] = 1; cara_[366:468, 226:282] = 1; cara_[236:290, 138:172] = 1; CAPA = limpia((L > 44) & ~papel & ~cara_)       # en la ropa no queda pintado el botín
col = np.zeros((len(S), 3), np.float32); arma = np.isin(K, list(ARMAS))


def parche(x0, x1, y0, y1, vista, *tonos):
    u, cara = {'f': (S[:, 0], M[:, 2]), 'e': (S[:, 0], -M[:, 2]), 'l': (S[:, 2], np.abs(M[:, 0]))}[vista]; m = np.flatnonzero(np.isin(K, ('tela', 'capucha')) & (cara > .2) & ((vista == 'l') | (S[:, 2] * (1 if vista == 'f' else -1) > 0)) & ((vista != 'l') | (S[:, 0] * M[:, 0] > 0)) & (u > x0) & (u < x1) & (S[:, 1] > y0) & (S[:, 1] < y1))
    X, Y = np.floor(u[m] / C).astype(int), np.floor(S[m, 1] / C).astype(int); t = hexa(*tonos)[(((X + Y * 2) // 5) % 2)]; X -= int(np.floor(x0 / C)); Y -= int(np.floor(y0 / C)); w, h = int(np.floor(x1 / C) - np.floor(x0 / C)), int(np.floor(y1 / C) - np.floor(y0 / C))
    borde = (X <= 0) | (Y <= 0) | (X >= w) | (Y >= h); t[borde] = hexa('231a17')[0]; punto = ((X == 1) | (X == w - 1)) & (Y % 3 == 1) | ((Y == 1) | (Y == h - 1)) & (X % 3 == 1); t[punto] = hexa('b39a72')[0]; col[m] = t


fijos = {'correa': '6b4630', 'negro': '100e12', 'rubi': 'b3182c', 'verde': '3f9a5c'}
sacof, sacoe, oro = K == 'sacof', K == 'sacoe', K == 'oro'; suelto = sacof | sacoe | oro | np.isin(K, list(fijos)) | (K == 'cuerda') | (K == 'venda'); normal = ~arma & ~suelto
# lo que no es botín se lee de las tres vistas; el botín delante tapa lo que tiene detrás
visto = ~arma; c, ve = proyectar(lam, CAPA, S[visto], M[visto], 7., 2.); col[visto] = c; vis = np.zeros(len(S), bool); vis[visto] = ve
for grupo in (K == 'tela', K == 'capucha', K == 'cara', K == 'piel', K == 'bota', K == 'venda', K == 'cuerda'):
    no, si = grupo & ~vis, np.flatnonzero(grupo & vis)[::7]
    if no.any() and len(si) > 30:
        _, i = cKDTree(S[si]).query(S[no], k=24); v = col[si][i]; o = np.argsort(v.sum(-1), 1)[:, 9:15]; col[no] = np.take_along_axis(v, o[..., None], 1).mean(1) * .85
frente = lambda q, vista: lam.leer(BOTIN, vista, S[q, 0], S[q, 1])
col[sacof] = frente(sacof, 'f'); col[sacoe] = frente(sacoe, 'e')
tono = lambda q, c: hexa(*c)[np.clip((M[q] @ A3(.35, -.75, .55) * 1.6 + 1.6 + rng.uniform(-.35, .35, q.sum())).astype(int), 0, 3)]
col[oro] = tono(oro, ('7a4a10', 'b87a1c', 'e0a92e', 'ffe07a'))
for k, h in fijos.items():
    if k != 'correa': m = K == k; col[m] = hexa(h)[0]
m = K == 'cuerda'; g = (np.floor((S[m, 0] + S[m, 1] * .8 + S[m, 2]) / 4.5) % 3).astype(int); col[m] = hexa('5d432a', '8a6a42', 'a98654')[g]
m = K == 'capucha'; dentro = m & (((S - A3(0, 178, 20)) * M).sum(1) < 0) & (S[:, 2] > -10); col[dentro] = hexa('0e0c11')[0]
m = K == 'piel'; g = np.clip((col[m] @ A3(.3, .59, .11) - 62) / 105, 0, .999) * 4; col[m] = hexa('4c4030', '6b5c45', '87775a', '9d8c6b')[g.astype(int)]
m = K == 'correa'; col[m] = hexa('4e3324', '6b4630', '835a3c')[np.clip(((np.floor(S[m, 0] / C) * 7 + np.floor(S[m, 1] / C) * 13) % 5 > 3).astype(int) + (M[m, 1] < -.1), 0, 2)]
# la cara: huesuda, negra por arriba, con la sonrisa de colmillos
VERDE, MORADO, PARDO = ('6d7248', '5f6540'), ('6a4857', '5f414e'), ('77502f', '694628')
for q in ((-86, -52, 487, 540, 'f', *VERDE), (38, 74, 490, 545, 'f', *MORADO), (-97, -70, 214, 243, 'f', '4f6147', '45563f'), (62, 88, 212, 242, 'f', *PARDO), (8, 42, 125, 160, 'l', *MORADO), (62, 90, 497, 552, 'e', *MORADO), (28, 58, 540, 577, 'e', *MORADO), (-46, -16, 428, 466, 'e', *VERDE), (-84, -60, 468, 522, 'e', *PARDO), (60, 88, 212, 242, 'e', *PARDO)): parche(*q)
m = np.flatnonzero(K == 'cara'); X, Y = (np.floor(S[m, 0] / C) + .5) * C + 4, (np.floor(S[m, 1] / C) + .5) * C; k = np.abs(X) / 28
c = hexa('b3a58c')[0] * (1.02 - .30 * k + .10 * (Y > 208))[:, None]; c[(np.abs(X) > 17) & (Y > 196)] *= .8
c[(np.abs(X) < 5) & (np.abs(X) > 1.5) & (Y > 185) & (Y < 189)] *= .55
labio, barba = 194.5 - 11 * k ** 1.6, 214 - 28 * k ** 1.8; boca = (Y > labio) & (Y < barba) & (k < .93); c[((Y > labio - 2) & (Y < barba + 2)) & (k < .97)] *= .62; c[boca] = hexa('2a0b0c')[0]
col_ = np.floor(S[m, 0] / C).astype(int) // 2; lleno_ = np.floor(S[m, 0] / C).astype(int) % 2 == 0; largo = np.where(col_ % 2 == 0, 7.4, 4.6) * (1 - .55 * k)
c[boca & lleno_ & ((Y < labio + largo) | (Y > barba - largo * .78))] = hexa('f1e6bd')[0]
c[Y < 181.5 - 3.5 * k] = hexa('100d10')[0]; c[M[m, 2] < .05] = hexa('100d10')[0]; col[m] = c
for h, (cx, puno, o) in recortes.items():
    m = K == h; col[m] = lam.im[np.clip(np.round(puno - (S[m, 2] - o[2])).astype(int), 0, 755), np.clip(np.round(cx + S[m, 1] - o[1]).astype(int), 0, 1343)]
cuerpo = ~arma; col[cuerpo] = reducir(col[cuerpo], 44, rng); col[arma] = reducir(col[arma], 20, rng); col[..., 2] = np.minimum(col[..., 2], 240)
ojo = (K == 'cara') & (S[:, 1] > 163) & (S[:, 1] < 184) & (M[:, 2] > .05)
for s in (-1, 1): x, y = (S[:, 0] + 4) * s - 15.5, S[:, 1] - 174 + ((S[:, 0] + 4) * s - 15.5) * .42; col[ojo & ((x / 7.5) ** 2 + (y / 4.2) ** 2 < 1)] = [255, 226, 96]
arde = ojo & (col == [255, 226, 96]).all(1)
vol = np.zeros(tuple(n) + (3,), np.uint8); lleno = np.zeros(tuple(n), bool)
for h_ in (1.2, .45):
    q = np.floor((S - M * C * h_) / C - lo).astype(int); suma = np.zeros(tuple(n) + (4,), np.float32); cu = np.zeros(tuple(n), np.float32)
    np.add.at(suma, tuple(q.T), np.concatenate([col, arde[:, None]], 1)); np.add.at(cu, tuple(q.T), 1); h = cu > 0; v = suma[h] / cu[h][:, None]
    c = v[:, :3].copy(); c[:, 2] = np.minimum(c[:, 2], 240); c[v[:, 3] > .4] = [255, 230, 255]; vol[h] = np.clip(c, 0, 255); lleno |= h
i = ndimage.distance_transform_edt(~lleno, return_distances=False, return_indices=True); vol = vol[tuple(i)]
y0 = SUELO / C - (lo[1] + n[1]); vol = vol[:, ::-1]
guardar('ladron', P, N, T, orden, w4, HUESOS, ESCALA, SUELO, vol.transpose(2, 1, 0, 3).copy(), BORDES, [float(lo[0]), float(y0), float(lo[2])]); print('color', n)
