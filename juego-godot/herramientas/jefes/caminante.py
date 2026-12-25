"""El Que Camina, el sapo del pantano con un islote en el lomo, medido sobre la lámina de Edu. Uso: python3 herramientas/jefes/caminante.py  (después, hornear_jefe.gd -- caminante)"""
import carne as _carne, modelado as _modelado
from carne import *

_carne.CUBO = _modelado.CUBO = 1 / float(os.environ.get('CUBOS', 30))     # es enorme: con puntos más pequeños el color ocuparía demasiada memoria
lam = Lamina('/mnt/project-files/arte/flow-6/jefe-pantano-4-vistas.png', (25, 345, 170), (980, 1322, 1170), (702, 962, 831)); SUELO = 538.; ESCALA = .026
HUESOS += [('cuerpo', -1, (0, 440, -30)), ('cabeza', 0, (0, 405, 30)), ('boca', 1, (0, 418, 42)), ('papada', 0, (0, 455, 70)), ('cola1', 0, (0, 440, -115)), ('cola2', 4, (-10, 495, -158)), ('cola3', 5, (-48, 522, -168)), ('arbol', 0, (45, 352, -45))]
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'parpado_{l}', 'cabeza', (*(A3(38 * s, 361, 78) + A3(.46 * s, -.02, .89) * 24),))
    hueso(f'brazo_{l}', 'cuerpo', (80 * s, 425, 30)); hueso(f'antebrazo_{l}', f'brazo_{l}', (98 * s, 474, 8)); hueso(f'mano_{l}', f'antebrazo_{l}', (72 * s, 522, 45))
    hueso(f'muslo_{l}', 'cuerpo', (62 * s, 448, -88)); hueso(f'pierna_{l}', f'muslo_{l}', (106 * s, 462, -62)); hueso(f'pie_{l}', f'pierna_{l}', (98 * s, 518, -104))

# ---- cuerpo y cabeza de una pieza; la mandíbula aparte, para que se abra
P_ = [('cuerpo', (0, 420, 8), (94, 84, 84)), ('cuerpo', (0, 446, -58), (92, 64, 74)), ('papada', (0, 452, 52), (74, 41, 51)), ('cabeza', (0, 385, 78), (72, 30, 66)),
      ('cola1', [(0, 436, -98, 38), (-4, 475, -145, 28)]), ('cola2', [(-6, 482, -150, 26), (-40, 518, -168, 17)]), ('cola3', [(-44, 520, -168, 16), (-78, 529, -156, 9), (-108, 532, -132, 4)])]
for s, l in ((-1, 'd'), (1, 'i')):
    P_ += [('cabeza', (38 * s, 363, 76), (23, 21, 23)), ('cabeza', (16 * s, 378, 128), (16, 12, 14))]
carne(P_, 4.5, k=22, kp=9)
carne([('boca', (0, 428, 73), (64, 27, 60))], 4.5, k=8)
carne([('boca', (0, 408, 74), (48, 6, 46))], 4.5, 'dentro', k=8); carne([('cabeza', (0, 416, 62), (55, 19, 46))], 4.5, 'dentro', k=8)
for s, l in ((-1, 'd'), (1, 'i')):
    b, a, m = f'brazo_{l}', f'antebrazo_{l}', f'mano_{l}'
    D = [(m, espejo([(72, 524, 48, 10), (72 + dx, 531, 48 + dz, 5), (72 + dx * 1.25, 532, 48 + dz * 1.25, 6.5)], s)) for dx, dz in ((-30, 22), (-8, 40), (16, 38), (34, 18))]
    carne([(b, espejo([(78, 424, 26, 31), (98, 472, 8, 25)], s)), (a, espejo([(98, 474, 8, 24), (76, 514, 38, 15)], s)), (m, espejo([(74, 518, 42, 14), (72, 526, 54, 11)], s))] + D, 3.2, k=9, kp=6)
    u, q, f = f'muslo_{l}', f'pierna_{l}', f'pie_{l}'
    D = [(f, espejo([(98, 526, -96, 10), (98 + dx, 531, -96 + dz, 5), (98 + dx * 1.2, 532, -96 + dz * 1.2, 6)], s)) for dx, dz in ((2, 46), (22, 46), (40, 32), (46, 10))]
    carne([(u, espejo([(66, 450, -92, 34), (103, 464, -66, 34)], s)), (q, espejo([(105, 468, -62, 26), (98, 514, -100, 15)], s)), (f, espejo([(98, 520, -104, 13), (100, 526, -90, 11)], s))] + D, 3.2, k=10, kp=6)
    # ojo, con la rendija tumbada, y el párpado que lo cierra
    hacia = A3(.46 * s, -.02, .89); hacia /= np.linalg.norm(hacia); c = A3(38 * s, 361, 78) + hacia * 26; u_, v_ = A3(0, 1, 0), np.cross(A3(0, 1, 0), hacia); v_ /= np.linalg.norm(v_)
    def disco(r, alto, z0, z1, clase):
        an = np.arange(14) * 2 * np.pi / 14; R = lambda k, z: c + hacia * z + (np.cos(an)[:, None] * v_ * r + np.sin(an)[:, None] * u_ * alto) * k
        tubo([R(.9, z0), R(1, (z0 + z1) / 2), R(.72, z1), R(.1, z1 + (z1 - z0) * .15)], clase, 'cabeza')
    disco(17, 15.5, -10, 5, 'parpado'); disco(13, 12, 0, 11, 'ojo'); disco(8.5, 3.4, 7, 13, 'negro'); eslabones([(*(c + hacia * 11.5 + v_ * 4 * s - u_ * 6 + hacia * d), r) for d, r in ((0, 2.4), (2, 1.6))], 'brillo', 'cabeza', n=5)
    carne([(f'parpado_{l}', tuple(c + hacia * -6), (8.5, 8, 8.5))], 3.2, 'parpado', k=4)
PIEL = piezas[0][0]


def lomo(x, z): q = PIEL[np.hypot(PIEL[:, 0] - x, PIEL[:, 2] - z) < 7]; return q[:, 1].min()


# ---- el islote: árbol seco, espadañas y matas
ax, az = 45, -45; ay = lomo(ax, az); R3 = lambda *q: [(ax + x, ay + y, az + z, r) for x, y, z, r in q]
for q in (((0, 8, 0, 12), (-3, -14, 2, 9), (2, -34, 0, 8), (12, -56, -3, 7), (8, -80, -4, 4.5), (6, -100, -2, 3.4), (2, -113, 2, 1)), ((12, -54, -3, 5.5), (26, -62, 6, 4.4), (44, -66, 12, 3), (58, -73, 14, 1)), ((9, -72, -4, 4.4), (-8, -80, 8, 3.6), (-16, -92, 14, 2.8), (-34, -102, 16, 1)),
          ((-9, -80, 8, 3), (-26, -84, 12, 2), (-38, -86, 6, 1)), ((8, -82, -4, 3.6), (20, -94, -14, 2.8), (28, -104, -22, 2), (34, -116, -22, .8)), ((12, -56, -3, 4.4), (4, -66, -22, 3.4), (-4, -78, -38, 2.2), (0, -90, -48, .8)), ((44, -66, 12, 2.2), (54, -62, 4, 1.4), (62, -64, 2, .7)),
          ((-14, -90, 13, 2.2), (-14, -102, 20, 1.6), (-20, -112, 20, .7)), ((5, -96, -2, 2.4), (14, -106, 6, 1.6), (18, -118, 8, .7)), ((4, -66, -22, 2.4), (18, -74, -34, 1.6), (24, -84, -40, .7))): eslabones(R3(*q), 'tronco', 'arbol', n=7)
for x, z in ((-34, 12), (-24, -22), (18, 24), (22, -16), (0, 36), (-4, -34)):     # raíces pegadas al lomo
    q = [(ax + x * k + 4 * np.sin(k * 7 + x), az + z * k + 4 * np.cos(k * 6 + z), rr) for k, rr in ((.3, 7), (.5, 5.2), (.72, 3.8), (.9, 2.8), (1.08, .8))]; eslabones([(ax + x * .08, ay - 12, az + z * .08, 6)] + [(i, lomo(i, j) + 1, j, rr) for i, j, rr in q], 'tronco', 'cuerpo', n=6)
for x, y, z, h in ((40, -65, 11, 20), (30, -62, 8, 14), (-24, -83, 12, 14), (0, -72, -30, 18)): eslabones(R3((x, y, z, 1.8), (x + 1, y + h * .6, z, 1.6), (x, y + h, z, .4)), 'liquen', 'arbol', n=4)
g = np.random.default_rng(8)
for n_, (x, z, alto, puros) in enumerate(((-72, -8, 36, 1), (-36, 28, 46, 1), (70, -2, 36, 1), (28, -92, 34, 1), (-30, -90, 36, 1), (2, 40, 26, 0), (74, 22, 26, 0), (-62, 26, 24, 0))):
    y = lomo(x, z); hueso(f'juncos{n_}', 'cuerpo', (x, y, z)); an = g.uniform(0, 6.28)
    for i in range(7):
        a = an + i * .9; k = g.uniform(.6, 1.) * alto; sal = g.uniform(.25, .6) * k; d = A3(np.cos(a), 0, np.sin(a)); b = A3(x, y + 3, z) + d * 3
        eslabones([(*b, 1.9), (*(b + d * sal * .35 + A3(0, -k * .55, 0)), 1.8), (*(b + d * sal * .8 + A3(0, -k * .85, 0)), 1.4), (*(b + d * sal * 1.35 + A3(0, -k * (.8 if i % 2 else 1.), 0)), .5)], 'hoja', f'juncos{n_}', n=4)
    if puros:
        d = A3(np.cos(an), 0, np.sin(an)) * .22; q = lambda t, r: (*(A3(x, y, z) + (d + A3(0, -1, 0)) * alto * t), r)
        eslabones([q(0, 1.6), q(1.15, 1.4)], 'hoja', f'juncos{n_}', n=5); eslabones([q(1., 1.6), q(1.05, 3.6), q(1.42, 3.6), q(1.48, 1.6)], 'puro', f'juncos{n_}', n=7); eslabones([q(1.46, 1.2), q(1.62, .5)], 'hoja', f'juncos{n_}', n=4)
for i in range(70):
    a, r = g.uniform(0, 6.28), g.uniform(.15, 1) ** .6; x, z = np.sin(a) * 82 * r, -20 + np.cos(a) * (72 if np.cos(a) < 0 else 62) * r; y = lomo(x, z); d = A3(np.sin(a), 0, np.cos(a))
    for t in range(3): pua((x + t * 4 - 4, y + 2, z), A3(x + t * 6 - 6, y - g.uniform(5, 9), z) + d * 5, 2.4, 'cuerpo', n=3, clase='mata')

# ---- color: piel de la lámina, sin lo que crece encima ni los ojos
yy, xx = np.mgrid[:lam.im.shape[0], :lam.im.shape[1]]; ok = np.ones(lam.fig.shape, bool)
for x0, x1, y1 in ((180, 250, 354), (60, 104, 372), (238, 285, 372), (1090, 1182, 374), (1050, 1096, 372), (1040, 1062, 392), (755, 838, 372), (838, 905, 350)): ok &= ~((xx > x0) & (xx < x1) & (yy < y1))
for x, y in ((129, 371), (211, 371), (1257, 372)): ok &= np.hypot(xx - x, yy - y) > 17
for x0, x1, y0, y1 in ((772, 815, 365, 412), (835, 880, 350, 402)): ok &= ~((xx > x0) & (xx < x1) & (yy > y0) & (yy < y1))
a_ = lam.im.astype(int); fucsia = np.minimum(a_[..., 0], a_[..., 2]) - a_[..., 1] > 45; lam.fig &= ~fucsia; B = lam.capa(ok & ~ndimage.binary_dilation(fucsia, iterations=2), 2)
def tronco(S, M, r): return tinte(np.clip(.45 + .4 * ruido(S, (5, 22, 5), 3) - .22 * M[:, 1] + r.normal(0, .06, len(S)), 0, 1), '281c16', '453226', '624a38', '826750')
def hojas(S, M, r): return tinte(np.clip(.5 + .3 * ruido(S, (8, 30, 8), 5) - .25 * M[:, 1] + r.normal(0, .05, len(S)), 0, 1), '2a2f18', '454a22', '63662e', '858346')
def dentro(S, M, r): return tinte(np.clip((S[:, 2] - 40) / 95, 0, 1), '2a0f12', '5e2626', '9a4a44', 'b8655a')
def iris(S, M, r): d = np.abs(S[:, 1] - 362) / 14; return tinte(np.clip(1 - d + r.normal(0, .08, len(S)), 0, 1), '6e3512', 'b0622a', 'd69555', 'e8c08a')
colores = {'carne': B, 'parpado': liso('5d552f', '6b6238', '554c2a'), 'dentro': dentro, 'ojo': iris, 'negro': liso('0e0a08'), 'brillo': liso('fff6dc'), 'tronco': tronco, 'liquen': liso('6f7a4a', '88905e'), 'hoja': hojas, 'mata': hojas, 'puro': liso('5a3a22', '6f4a2c', '452c1a')}


def capa_verde(col, S, M):
    """Por arriba no mira ninguna vista de la lámina: ahí manda el musgo, con calvas de tierra."""
    v = ruido(S, (34, 34, 34), 9); t = np.clip(.5 + .38 * ruido(S, (9, 9, 9), 10), 0, 1); verde = np.where((v > .42)[:, None], tinte(t, '3a2a1a', '553c25', '6e5032'), tinte(t, '2b3018', '434a20', '60652a', '80803a'))
    borde = 392 + 14 * ruido(S, (22, 40, 22), 11) - np.clip(S[:, 2] - 20, 0, 40) * 1.1; arriba = (S[:, 1] < borde) & (M[:, 1] < -.25) & (S[:, 2] < 52 + 8 * v); col[arriba] = verde[arriba]; return col


_pro = _carne.proyectar
def proyectar_(lam, img, S, M, *r): c, ve = _pro(lam, img, S, M, *r); return capa_verde(c.astype(np.float32), S, M), ve | (M[:, 1] < -.25) & (S[:, 1] < 380) & (S[:, 2] < 45)
_carne.proyectar = proyectar_
if __name__ == '__main__':
    X, Z = np.meshgrid(np.linspace(-80, 80, 21), np.linspace(-85, 85, 21)); H = np.array([[lomo(x, z) if np.hypot(x / 88, (z + 5) / 95) < 1 else np.nan for x, z in zip(a, b)] for a, b in zip(X, Z)])
    cima = np.nanmin(H); m = np.isfinite(H) & (H < cima + 34); A = np.stack([np.ones(m.sum()), Z[m], X[m] ** 2, Z[m] ** 2], 1) ; q, *_ = np.linalg.lstsq(A, (SUELO - H[m]) * ESCALA, rcond=None)
    z0 = -q[1] / 2 / q[3]; print('lomo: alto %.2f, centro z %.2f, radios para 0,95 m: %.2f %.2f, error máximo %.2f' % (q[0] - q[1] ** 2 / 4 / q[3], z0 * ESCALA, (.95 / -q[2]) ** .5 * ESCALA, (.95 / -q[3]) ** .5 * ESCALA, np.abs(A @ q - (SUELO - H[m]) * ESCALA).max()))
    terminar('caminante', lam, ESCALA, SUELO, colores, corte={'carne': .2, 'tronco': .5}, borde={'carne': .75, 'ojo': .2, 'negro': 0., 'brillo': 0., 'dentro': .2, 'mata': .2, 'hoja': .35, 'liquen': .2}, tonos=34)
