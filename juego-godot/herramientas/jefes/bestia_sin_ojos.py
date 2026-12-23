"""El Que Escucha: modelo hecho con fórmulas y medido sobre la lámina de cuatro vistas de Edu.
Uso: python3 herramientas/jefes/bestia_sin_ojos.py [lámina.png]   (deja herramientas/jefes/salida/)
después: xvfb-run -a godot --path . -s res://codigo/jefes/hornear_jefe.gd -- bestia_sin_ojos"""
import sys
from modelado import *

LAMINA = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/arte/flow-4/bestia-sin-ojos-4-vistas.png'
SUELO = 660.; ESCALA = 3.3 / 539.            # 3,3 m hasta la punta de las orejas
lam = Lamina(LAMINA, (20, 400, 211), (404, 645, 490), (630, 992, 814))

# --- Medidas de la lámina: altura, centro y medio ancho de frente, centro y medio ancho de lado
TORSO = Tubo([(158, 0, 24, 30, 16), (166, 0, 40, 25, 32), (180, 0, 56, 18, 45), (200, 0, 76, 10, 57), (220, 0, 88, 4, 66), (245, 0, 90, 0, 70), (270, 0, 86, -4, 73),
              (300, 0, 78, -2, 73), (320, 0, 76, -3, 68), (340, 0, 69, -4, 61), (360, 0, 60, -10, 50), (380, 0, 60, -12, 49), (400, 0, 62, -12, 48), (425, 0, 62, -12, 44), (440, 0, 52, -12, 36)], 2.35)
BRAZO = Tubo([(270, 99, 31, 10, 40), (290, 108, 26, 7, 37), (300, 112, 27.5, 5, 36), (320, 116, 28.5, 4, 35), (335, 121, 30, 4, 34), (350, 130, 32, -2, 30), (360, 134, 30, -4, 29), (380, 136, 31, 3, 34), (400, 139, 29, 11, 33),
              (420, 142, 24.5, 20, 30), (440, 144, 21.5, 30, 26), (460, 145, 21, 45, 24), (474, 144, 22, 53, 25)])
PIERNA = Tubo([(405, 40, 32, -12, 42), (425, 46, 31, -14, 45), (440, 54, 32, -12, 43), (460, 57, 33, -10, 39), (480, 57, 35.5, -5, 34), (500, 58, 34, 1, 27.5), (515, 63, 26, 9, 21), (530, 66, 22.5, 8, 19),
              (545, 65, 26, -1, 25), (560, 64, 27, -6, 25), (575, 64, 22, -9, 21), (590, 64, 17.5, -12, 19), (605, 63.5, 16.5, -13, 18.5), (624, 63, 17, -15, 21)])
OREJA_Y = np.array([121, 130, 140, 150, 160, 170, 180, 195, 210, 222.])
OREJA = [np.array(v, float) for v in ([73.5, 76, 74.5, 73, 72, 71.5, 69, 62, 50, 39], [59, 58.5, 58, 58, 58.5, 60, 62, 68, 75, 82],     # filo de fuera: x, z
                                      [72.5, 67.5, 58, 46, 37, 32, 30, 31, 32, 34], [59.8, 70, 81, 90, 98, 104, 106, 103, 99, 92])]                 # filo de dentro
espejo = lambda p: np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
fx = lambda v: v - 211; sz = lambda v: v - 490


def oreja(m):
    y = m[..., 1]; ax, az, bx, bz = [np.interp(y, OREJA_Y, v) for v in OREJA]
    ex, ez = bx - ax, bz - az; L = np.hypot(ex, ez) + 1e-3; ex, ez = ex / L, ez / L
    s = (m[..., 0] - ax) * ex + (m[..., 2] - az) * ez; q = (m[..., 0] - ax) * ez - (m[..., 2] - az) * ex   # q > 0: hacia fuera y atrás o hacia delante
    t = np.clip(s / L, 0, 1); hondo = np.minimum(L * .32, 13) * (1 - (2 * t - 1) ** 2)                       # cuenco
    d = np.hypot(q + hondo * SENT, s - np.clip(s, 0, L)) - (2.3 + .8 * t + np.clip((y - 121) / 40, 0, 1) * .5)
    return np.maximum(d * .8, np.maximum(119 - y, y - 222) * 1.0)


SENT = -1.
DIENTES = [(x, 227 + abs(x) * .14, 147 - x * x * .075, L, 1) for x, L in ((-10.5, 6), (-6.3, 8), (-2.1, 5.5), (2.1, 5.5), (6.3, 8), (10.5, 6))] + \
          [(x, 253 - abs(x) * .2, 138.5 - x * x * .075, L, -1) for x, L in ((-9.5, 5), (-5.6, 6.5), (-1.9, 4.5), (1.9, 4.5), (5.6, 6.5), (9.5, 5))]


def piel(p):
    """Devuelve por separado las zonas del cuerpo, para poder doblarlas bien: torso, cabeza, brazo, pierna."""
    m = espejo(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]
    t = TORSO(p)
    t = smin(t, eli(m, (38, 292, 48), (38, 25, 21)), 12)                                     # pecho
    t = smin(t, eli(m, (50, 262, -44), (32, 34, 24)), 12)                                    # omóplatos
    t = smin(t, eli(m, (58, 318, -26), (22, 42, 34)), 14)                                    # dorsales
    for yy in (345, 366, 387): t = smin(t, eli(m, (14, yy, 34), (14, 10, 8)), 6)               # vientre
    for i in range(2, 13):                                                                      # espinazo
        yy = 156 + i * 14.5; _, _, cz, rz = TORSO.en(np.array([yy], np.float32)); zz = float((cz - rz)[0]) if yy > 164 else 12.
        t = smin(t, eli(p, (0, yy, zz + 1), (6, 7.5, 5.5)), 7)
    c = smin(eli(p, (0, 200, 108), (34.5, 44, 41)), eli(p, (0, 214, 120), (30, 27, 30.5)), 14)      # cráneo y hocico
    c = smin(c, eli(m, (21, 196, 120), (14, 9, 12)), 14)                                     # arcos donde irían los ojos
    c = smax(c, -eli(m, (23, 212, 142), (8, 6, 5)), 12)                                       # hueco sin ojo
    q = smin(eli(p, (0, 246, 112), (21, 14, 27)), cap(p, (0, 250, 88), (0, 252, 128), 16, 10.5), 8)
    c = smin(c, q, 7)
    boca = np.maximum(eli(p, (0, 239.5, 140), (15, 14.5, 32)), 0 * x - 50)
    c = smax(c, -boca, 2.5)
    c = smin(c, cap(p, (0, 250, 110), (0, 250, 130), 6, 4), 2)                                # lengua
    cu = cap(p, (0, 236, 46), (0, 222, 92), 40, 29)
    c = smin(c, cu, 10)
    b = smin(BRAZO(m), eli(m, (96, 257, 12), (36, 45, 44)), 14)                               # deltoides
    b = smin(b, eli(m, (112, 312, 24), (17, 26, 17)), 10)                                     # bíceps
    b = smin(b, eli(m, (131, 364, -24), (10, 11, 11)), 8)                                     # codo
    b = smin(b, mano(m), 5)
    g = PIERNA(m); g = smin(g, eli(m, (65, 527, 22), (13, 12, 9)), 7)                          # rodilla
    g = smin(g, pie(m), 7)
    return [t, c, b, g]


def mano(m):
    d = smin(eli(m, (147, 488, 58), (19, 32, 28)), cap(m, (145, 462, 48), (147, 484, 57), 20, 21), 8)
    for f in DEDOS: d = smin(d, cadena(m, f, 2), 2.2)
    return smin(d, cadena(m, PULGAR, 3), 5)


DEDOS = [[(154, 498, z0, 9.4), (158, 514, z1, 8.4), (153, 531, z2, 7.2), (141, 541, z3, 5.8)] for z0, z1, z2, z3 in ((39, 37, 38, 39), (53, 54, 56, 57), (68, 72, 76, 76), (81, 89, 95, 93))]
PULGAR = [(133, 474, 42, 11), (118, 488, 36, 9), (110, 503, 34, 7.2), (107, 514, 35, 5.5)]
TOES = [((104, 648, 32), 7.5), ((92, 651, 45), 8), ((78, 652, 54), 8.4), ((61, 650, 57), 10)]


def pie(m):
    d = smin(eli(m, (61, 640, -21), (17, 20, 23)), cap(m, (63, 620, -10), (72, 641, 28), 17, 12), 10)
    d = smin(d, eli(m, (74, 645, 22), (24, 13, 24)), 9)
    for (x, y, z), r in TOES: d = smin(d, cap(m, (x * .55 + 63 * .45, 641, z * .55), (x, y, z), r + 1, r), 2.5)
    return smax(d, m[..., 1] - SUELO, 3)


def duro(p):
    """Garras y dientes."""
    m = espejo(p); d = None
    for f, fin in zip(DEDOS, (40, 57, 75, 90)): e = cadena(m, [f[-1][:3] + (5.,), (132, 549, fin, 3.6), (123, 555, fin, .9)], 1); d = e if d is None else np.minimum(d, e)
    d = np.minimum(d, cadena(m, [(107, 514, 35, 4.6), (105, 525, 37, 3), (107, 535, 39, .6)], 1))
    for (x, y, z), r in TOES: d = np.minimum(d, cadena(m, [(x, y - 1, z + 3, 5), (x + (x - 63) * .10, y + 1, z + 11, 3.4), (x + (x - 63) * .14, y + 6, z + 17, .8)], 1))
    return d


def dientes(p):
    return np.min(np.stack([cap(p, (x, y, z), (x * .95, y + L * s, z + 1), 1.9, .7) for x, y, z, L, s in DIENTES]), 0)


# --- Tela: sigue los picos rotos dibujados, por delante y por detrás
v_g = (lam.im[..., 1].astype(int) - lam.im[..., 2]) / np.maximum(lam.im[..., 1], 1)
no_piel = ndimage.binary_dilation((v_g > .17) & lam.fig, iterations=3)
tela_px = ndimage.binary_opening((v_g > .17) & lam.fig, iterations=1)


def bajos(x0, x1, c, sg):
    xs = np.arange(x0, x1); b = []
    for x in xs:
        q = np.flatnonzero(tela_px[405:560, x]); b.append(405 + q.max() if len(q) else 405)
    u = (xs - c) * sg; o = np.argsort(u); return u[o].astype(float), ndimage.median_filter(np.array(b, float), 3)[o]


FALDA_F, FALDA_E = bajos(150, 272, 211, 1), bajos(752, 876, 814, -1)


def falda(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; cz, rx, rz = -12., 65.5, 53.
    abre = np.clip(y - 420, 0, 200); rx = rx + abre * .02; rz = rz + abre * .05 + 1.6 * np.sin(x * .33) * np.clip(abre / 40, 0, 1)
    k = np.hypot(x / rx, (z - cz) / rz); d = np.abs((k - 1) * np.minimum(rx, rz) / np.maximum(k, .3)) - 2.6
    b = np.where(z > cz, np.interp(x, *FALDA_F), np.interp(x, *FALDA_E)); lado = np.abs(z - cz) < 16
    b = np.where(lado, np.minimum(b, 434 + 5 * np.sin(z * .7)), b)
    alto = 391 + 7 * np.clip((z - cz) / 53, -1, 1) + 1.5 * np.sin(np.arctan2(x, z - cz) * 9)
    d = np.maximum(d, np.maximum(alto - y, y - b))
    borde = np.hypot((k - 1.03) * 58, (y - alto - 6) * .7) - 4.2                                    # cintura enrollada
    return np.minimum(d, borde)




def cuerpo(p):
    t, c, b, g = piel(p); tc = smin(smin(t, c, 12), g, 10); y = p[..., 1]
    return smin(tc, b, np.interp(y, (282, 304), (13, .6)).astype(np.float32))     # bajo la axila, brazo y cuerpo van separados


# --- Cuerdas y campanas
cuerdas, campanas = [], []        # cuerda: (puntos, radio, hueso) · campana: (punto de cuelgue, tamaño, hueso, lado)
def collar():
    p = [(0, 224, -72), (26, 220, -66), (50, 206, -50), (66, 192, -28), (70, 189, 0), (66, 193, 30), (54, 208, 56), (47, 228, 62), (46, 250, 60), (36, 272, 66), (20, 288, 72), (0, 293, 76)]
    p = suavizar(p, 70); p = np.r_[p, (p * [-1, 1, 1])[::-1][1:]]
    return pegar(lambda q: smin(piel(q)[0], np.minimum(piel(q)[2], cap(q, (0, 236, 46), (0, 222, 92), 40, 29)), 10), p, 2.6)
COLLAR = collar(); cuerdas.append((COLLAR, 3.0, 'pecho'))
def en_collar(x, y, z): i = np.linalg.norm(COLLAR - np.array([x, y, z]), axis=1).argmin(); return COLLAR[i]
campanas.append((en_collar(0, 293, 76), 12.5, 'pecho', (0, 1)))
for s in (1, -1):
    for (a, r, f) in (((25, 286, 70), 7.6, (0, 1)), ((44, 262, 62), 6.8, (0, 1)), ((52, 240, 60), 5.8, (.4, 1)), ((67, 191, 30), 5.6, (1, 0)), ((70, 189, 6), 6.2, (1, 0)), ((66, 191, -22), 8.4, (1, -.4)), ((58, 200, -40), 6.6, (.6, -1)), ((25, 221, -66), 10.5, (0, -1))):
        campanas.append((en_collar(a[0] * s, a[1], a[2]), r, 'pecho', (f[0] * s, f[1])))
for s, l in ((-1, 'd'), (1, 'i')):
    E_ = np.array([s, 1, 1])
    fb = lambda q: smin(piel(q)[2], 1e3, 1)
    for y0, la, fr, h, r in ((318, -13, 6, 'brazo', 3.2), (322, -10, 9, 'brazo', 3), (402, 3 * s, -13, 'antebrazo', 3.2), (406, 8, -9 * s, 'antebrazo', 2.8), (443, 2, 1, 'antebrazo', 3.1), (450, -4, 4, 'antebrazo', 3), (457, 3, -3, 'antebrazo', 3.1)):
        cuerdas.append((pegar(fb, BRAZO.anillo(y0, la, fr) * E_, 1.4), r * .82, f'{h}_{l}'))
    for a, r, h in (((141, 306, 5), 6.2, 'brazo'), ((168, 404, 8), 8.4, 'antebrazo'), ((150 if s < 0 else 160, 391, 42), 7.6, 'antebrazo'), ((166, 456, 40), 8.2, 'antebrazo'), ((140, 418, -10) if s < 0 else (152, 456, 20), 6.6, 'antebrazo')):
        P0 = pegar(fb, np.array([a], float) * E_, 2.)[0]; g = gradiente(fb, P0[None])[0]; campanas.append((P0, r, f'{h}_{l}', (g[0], g[2])))
fp = lambda q: falda(q)
cinto = np.stack([[68.5 * np.sin(a), 411 + 5 * np.sin(a * 2) - 5 * np.cos(a), -12 + 56 * np.cos(a)] for a in np.linspace(0, 2 * np.pi, 60)])
cuerdas.append((cinto * 1., 2.8, 'cadera')); campanas.append((np.array([40, 418, -60.]), 7.8, 'cadera', (0, -1)))
CADENA = [np.array([-86, 338 + i * 8.5, 14.]) for i in range(5)]


def cuerda_d(p, pts, r):
    from scipy.spatial import cKDTree
    q = suavizar(pts, max(60, len(pts) * 3)); d, i = cKDTree(q).query(p.reshape(-1, 3)); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))][i]
    return (d - r).reshape(p.shape[:-1]), s.reshape(p.shape[:-1])


def campana_d(p, c, r, f):
    """Campana colgada en c: anilla, copa abierta y badajo."""
    f = np.array([f[0], 0, f[1]], float); f /= np.linalg.norm(f) + 1e-6; q = p - (np.asarray(c) + f * r * .45); y = q[..., 1]; h = np.hypot(q[..., 0], q[..., 2])
    H = r * 2.1; u = np.clip(y / H, 0, 1); R = r * (.50 + .28 * u + .30 * u ** 5) * np.sqrt(np.clip(u * 7, 0, 1))
    copa = np.maximum(np.abs(h - R + r * .10) - r * .13, np.maximum(-y, y - H)); copa = np.minimum(copa, np.maximum(np.maximum(h - R, -y), y - r * .35))
    copa = np.minimum(copa, np.hypot(h - r * 1.02, y - H) - r * .15)
    anilla = np.hypot(np.hypot(q[..., 0], y + r * .1) - r * .3, q[..., 2]) - r * .14
    return np.minimum(np.minimum(copa, anilla), eli(q, (0, H, 0), (r * .24,) * 3)), u


def cadena_d(p):
    d = None
    for i, c in enumerate(CADENA):
        q = p - c; a, b = (0, 2) if i % 2 else (2, 0); l = np.hypot(np.hypot(q[..., a], np.maximum(np.abs(q[..., 1]) - 2.4, 0)) - 2.9, q[..., b]) - 1.25
        d = l if d is None else np.minimum(d, l)
    return d


# --- Huesos (articulaciones medidas en la lámina)
HUESOS = [('cadera', -1, (0, 408, -12)), ('vientre', 0, (0, 372, -12)), ('pecho', 1, (0, 318, -10)), ('cuello', 2, (0, 236, 44)), ('cabeza', 3, (0, 218, 84)), ('mandibula', 4, (0, 236, 98)),
          ('oreja_d', 4, (-36, 200, 92)), ('oreja_i', 4, (36, 200, 92))]
ID = {}
def hueso(n, padre, j): HUESOS.append((n, ID_de(padre), tuple(map(float, j))))
def ID_de(n): return next(i for i, h in enumerate(HUESOS) if h[0] == n)
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'clavicula_{l}', 'pecho', (30 * s, 236, 10)); hueso(f'brazo_{l}', f'clavicula_{l}', (92 * s, 252, 8)); hueso(f'antebrazo_{l}', f'brazo_{l}', (131 * s, 360, -4)); hueso(f'mano_{l}', f'antebrazo_{l}', (145 * s, 464, 48))
    hueso(f'dedos_{l}', f'mano_{l}', (154 * s, 503, 61)); hueso(f'puntas_{l}', f'dedos_{l}', (155 * s, 526, 65)); hueso(f'pulgar_{l}', f'mano_{l}', (126 * s, 481, 39))
    hueso(f'muslo_{l}', 'cadera', (50 * s, 424, -12)); hueso(f'pierna_{l}', f'muslo_{l}', (65 * s, 522, 8)); hueso(f'pie_{l}', f'pierna_{l}', (63 * s, 622, -13)); hueso(f'dedos_pie_{l}', f'pie_{l}', (75 * s, 647, 34))
hueso('tela_f1', 'cadera', (0, 420, 41)); hueso('tela_f2', 'tela_f1', (0, 475, 44)); hueso('tela_e1', 'cadera', (0, 420, -65)); hueso('tela_e2', 'tela_e1', (0, 475, -68))
for i, (c, r, h, f) in enumerate(campanas): hueso(f'campana_{i:02d}', h, c)
hueso('cadena', 'brazo_d', CADENA[0] - [0, 5, 0])
NH = len(HUESOS); H = ID_de


def paso(v, c, k):
    t = np.clip((v - c) / k + .5, 0, 1); return t * t * (3 - 2 * t)


def eje(P, a, b):
    """Cuánto ha avanzado cada punto por la dirección a->b, en pixeles desde a."""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); return (P - a) @ d


def pesos(P):
    W = np.zeros((len(P), NH)); x, y, z = P.T; m = espejo(P); t, c, b, g = piel(P.astype(np.float32)); J = {h[0]: np.array(h[2]) for h in HUESOS}
    # reparto entre zonas según cuál tiene la superficie más cerca
    suelto = paso(y, 294, 20); wb = paso(t - b, 2, 30) * paso(m[:, 0], 66, 34) * (1 - suelto) + (b < np.minimum(t, g)) * suelto
    wg = paso(t - g, 2, 26) * paso(y, 424, 34) * (1 - wb)
    wc = paso(t - c, 0, 26) * paso(z, 40, 40) * (1 - wb)
    resto = np.clip(1 - wb - wg - wc, 0, 1)
    # tronco
    a1, a2 = paso(-y, -388, 46), paso(-y, -335, 60); W[:, H('cadera')] += resto * (1 - a1); W[:, H('vientre')] += resto * a1 * (1 - a2)
    hom = paso(m[:, 0], 62, 50) * paso(-y, -290, 70) * .6
    for s, l in ((-1, 'd'), (1, 'i')): W[:, H(f'clavicula_{l}')] += resto * a1 * a2 * hom * (x * s > 0)
    W[:, H('pecho')] += resto * a1 * a2 * (1 - hom)
    # cabeza
    k = paso(eje(P, J['cuello'], J['cabeza']), 26, 30); mand = paso(y, 240, 5) * paso(z, 104, 22) * k * (m[:, 0] < 30)
    W[:, H('cuello')] += wc * (1 - k); W[:, H('mandibula')] += wc * mand
    W[:, H('cabeza')] += wc * k * (1 - mand)
    # extremidades
    for s, l in ((-1, 'd'), (1, 'i')):
        v = wb * (x * s > 0); q = P * [s, 1, 1]; j = {n[:-2]: J[n] * [s, 1, 1] for n in J if n.endswith('_' + l)}
        e = paso(eje(q, j['antebrazo'], j['mano']) * .5 + eje(q, j['brazo'], j['antebrazo']) * .5 - np.linalg.norm(j['antebrazo'] - j['brazo']) * .5, 0, 30)
        w = paso(eje(q, j['mano'], j['dedos']), 0, 20)
        pul = paso(130 - q[:, 0], 0, 10) * (q[:, 1] > 474) * (q[:, 1] < 540) * paso(48 - q[:, 2], 0, 6) * w
        dd = paso(q[:, 1], 505, 14) * (1 - pul); dd = np.where((q[:, 0] < 134) & (q[:, 1] < 537), 0, dd); dp = paso(q[:, 1] - (155 - q[:, 0]) * .2, 527, 10) * dd
        for n, f in (('brazo', 1 - e), ('antebrazo', e * (1 - w)), ('mano', e * w * (1 - pul) * (1 - dd)), ('pulgar', e * w * pul), ('dedos', e * w * (dd - dp)), ('puntas', e * w * dp)): W[:, H(f'{n}_{l}')] += v * f
        v = wg * (x * s > 0); r = paso(y, 523, 34); f = paso(y, 622, 18); d = paso(z, 36, 14) * f
        for n, f_ in (('muslo', 1 - r), ('pierna', r * (1 - f)), ('pie', f - d), ('dedos_pie', d)): W[:, H(f'{n}_{l}')] += v * f_
    return W


# --- Mallas: el cuerpo entero, y las piezas pequeñas más finas
def malla(f, lo, hi, h):
    P, T = redes(f, lo, hi, h); return P, gradiente(f, P), T


def pesos_tela(P):
    W = np.zeros((len(P), NH)); y, z = P[:, 1], P[:, 2]; a, b = paso(y, 432, 40), paso(y, 480, 40); fr = paso(z, -12, 30); lat = 1 - np.clip(np.abs(z + 12) / 40, 0, 1)
    a = a * (1 - lat * .7)
    W[:, 0] = 1 - a
    for l, k in (('f', fr), ('e', 1 - fr)): W[:, H(f'tela_{l}1')] += a * (1 - b) * k; W[:, H(f'tela_{l}2')] += a * b * k
    return W


def fijo(n, h): W = np.zeros((n, NH)); W[:, H(h)] = 1; return W


LO, HI = np.array([-190, 110, -92.]), np.array([190, 664, 156.])
trozos = []
P, N, T = malla(cuerpo, LO, HI, 2.6); trozos.append((P, N, T, pesos(P), 'piel')); print('cuerpo', len(P), len(T))
P, N, T = malla(lambda p: oreja(espejo(p)), (-80, 114, 52), (80, 228, 112), 1.5)      # las orejas, finas, van aparte y con más detalle
o = paso(np.abs(P[:, 0]), 38, 11); W = np.zeros((len(P), NH)); W[:, H('cabeza')] = 1 - o; W[:, H('oreja_d')] = o * (P[:, 0] < 0); W[:, H('oreja_i')] = o * (P[:, 0] > 0); trozos.append((P, N, T, W, 'oreja'))
P, N, T = malla(falda, (-80, 380, -80), (80, 562, 60), 2.4); trozos.append((P, N, T, pesos_tela(P), 'tela'))
P, N, T = malla(duro, (-175, 505, 25), (175, 664, 95), 1.3); W = pesos(P); trozos.append((P, N, T, W, 'garra'))
P, N, T = malla(dientes, (-16, 222, 126), (16, 258, 152), 1.0); W = fijo(len(P), 'cabeza'); W[P[:, 1] > 239.8] = fijo(1, 'mandibula'); trozos.append((P, N, T, W, 'diente'))
for pts, r, h in cuerdas:
    f = lambda q, pts=pts, r=r: cuerda_d(q, pts, r)[0] + .35 * np.sin(cuerda_d(q, pts, r)[1] * 1.0)
    P, N, T = malla(f, pts.min(0) - 7, pts.max(0) + 7, 2.1); W = fijo(len(P), h) if h == 'cadera' else pesos(pegar(cuerpo, P, 0., 4)); trozos.append((P, N, T, W, 'cuerda'))
for i, (c, r, h, fr) in enumerate(campanas):
    f = lambda q, c=c, r=r, fr=fr: campana_d(q, c, r, fr)[0]
    P, N, T = malla(f, c - r * 2.4 - 2, c + r * 2.8 + 2, max(1.1, r * .17)); trozos.append((P, N, T, fijo(len(P), f'campana_{i:02d}'), 'bronce'))
P, N, T = malla(cadena_d, (-94, 330, 6), (-78, 380, 22), .8); trozos.append((P, N, T, fijo(len(P), 'cadena'), 'hierro'))
base = np.cumsum([0] + [len(t[0]) for t in trozos]); P = np.concatenate([t[0] for t in trozos]); N = np.concatenate([t[1] for t in trozos]); W = np.concatenate([t[3] for t in trozos]); T = np.concatenate([t[2] + b for t, b in zip(trozos, base)])
W = np.maximum(W, 0); orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= np.maximum(w4.sum(1, keepdims=True), 1e-6)
print('total', len(P), 'puntos', len(T), 'caras', NH, 'huesos')

BORDE = {'piel': 1., 'oreja': .55, 'tela': .8, 'garra': .5, 'diente': .2, 'cuerda': .45, 'bronce': .6, 'hierro': .3}     # grosor de la línea oscura

# --- Color de cada cubo de la superficie
C = CUBO / ESCALA; lo = np.floor((LO - 4) / C); n = np.ceil((HI + 4) / C - lo).astype(int)
rng = np.random.default_rng(4); vol = np.zeros(tuple(n) + (3,), np.uint8); lleno = np.zeros(tuple(n), bool)
realzar = lambda im: np.clip(im + (im - cv2.GaussianBlur(im, (0, 0), 5)) * .45, 0, 255)      # que las líneas del dibujo no se pierdan
centro = lambda q: (lo + q + .5) * C
def marcar_cara(im):
    """En la cara, las líneas finas del dibujo se refuerzan para que sobrevivan al tamaño del pixel."""
    fino = cv2.erode(im, np.ones((2, 2))); fuerte = np.clip(fino + (fino - cv2.GaussianBlur(im, (0, 0), 4)) * .5, 0, 255); m = np.zeros(im.shape[:2], np.float32)
    cv2.ellipse(m, (211, 205), (33, 52), 0, 0, 360, 1, -1); cv2.ellipse(m, (607, 208), (32, 52), 0, 0, 360, 1, -1); m = cv2.GaussianBlur(m, (0, 0), 3)[..., None]
    return im * (1 - m) + fuerte * m


capa_piel, capa_tela = marcar_cara(realzar(lam.capa(~no_piel & lam.fig))), realzar(lam.capa(tela_px, 2))


def cubos(f, a, b, g=1.6):
    """Cubos que tocan una superficie."""
    a, b = np.maximum(np.floor(np.array(a) / C - lo).astype(int), 0), np.minimum(np.ceil(np.array(b) / C - lo).astype(int), n); out = []
    G = np.stack(np.meshgrid(*[np.arange(a[i], b[i]) for i in range(3)], indexing='ij'), -1).reshape(-1, 3)
    for k in range(0, len(G), 400000):
        q = G[k:k + 400000]; d = f(centro(q).astype(np.float32)); out.append(q[np.abs(d) < C * g])
    return np.concatenate(out)


def poner(q, col): vol[tuple(q.T)] = np.clip(col, 0, 255); lleno[tuple(q.T)] = True


def pintar(f, a, b, img, pal, tope=None):
    q = cubos(f, a, b); p = centro(q).astype(np.float32); s = p - gradiente(f, p, 1.) * f(p)[:, None]; nn = gradiente(f, s.astype(np.float32), 2.)
    col, ve = proyectar(lam, img, s, nn)
    from scipy.spatial import cKDTree
    _, i = cKDTree(s[ve][::7]).query(s[~ve], k=48); v = col[ve][::7][i]      # lo que la lámina no enseña: el tono claro de alrededor
    o = np.argsort(v.sum(-1), 1)[:, 26:40]; mancha = np.sin(s[~ve] @ [.31, .11, .23]) * np.sin(s[~ve] @ [-.13, .27, .19])
    col[~ve] = np.take_along_axis(v, o[..., None], 1).mean(1) * (.95 + .07 * mancha)[:, None]
    return q, s, nn, reducir(col, pal, rng), ve


q, s, nn, col, ve = pintar(cuerpo, LO, HI, capa_piel, 30); print('cubos piel', len(q), 'vistos', ve.mean())
boca = (eli(s, (0, 239.5, 140), (17, 16.5, 35)) < 0) & (np.abs(s[:, 0]) < 14.5) & (s[:, 2] < 143) & ((nn[:, 2] < .75) | (s[:, 2] < 126))
R = hexa('1c0b0e', '331317', '56211f', '7d3a35'); col[boca] = R[np.clip(((s[boca, 2] - 108) / 11).astype(int) + (rng.random(boca.sum()) > .6), 0, 3)]
poner(q, col * [.85, .87, .83])
q, s, nn, col, ve = pintar(lambda p: oreja(espejo(p)), (-80, 114, 52), (80, 228, 112), capa_piel, 14); poner(q, col * [.85, .87, .83])
q, s, nn, col, ve = pintar(falda, (-80, 380, -80), (80, 562, 60), capa_tela, 10); poner(q, col)
for f, a, b, R in ((duro, (-175, 505, 25), (175, 664, 95), hexa('2b2024', '43353a', '5d4b4e', '7b6765')), (dientes, (-16, 222, 126), (16, 258, 152), hexa('8c6a42', 'b9995f', 'd9c48e', 'ece0b8')), (cadena_d, (-94, 330, 6), (-78, 380, 22), hexa('2b2a2e', '48474c', '6d6b70', '918e90'))):
    q = cubos(f, a, b, 1.1); nn = gradiente(f, centro(q).astype(np.float32)); poner(q, R[np.clip(np.round(1.6 - nn[:, 1] * 1.3 + rng.random(len(q)) * .7 - .3), 0, 3).astype(int)])
for pts, r, h in cuerdas:
    f = lambda q: cuerda_d(q, pts, r)[0]; q = cubos(f, pts.min(0) - 6, pts.max(0) + 6, 1.05); s = cuerda_d(centro(q), pts, r)[1]; ny = gradiente(f, centro(q))[:, 1]
    poner(q, hexa('251c16', '42362a', '62543e', '7f6f52')[np.clip(np.round(1.5 + 1.1 * np.sin(s * .75 + centro(q)[:, 1] * .7) - ny * .7), 0, 3).astype(int)])
for c, r, h, fr in campanas:
    f = lambda q: campana_d(q, c, r, fr)[0]; q = cubos(f, c - r * 2.4 - 2, c + r * 2.8 + 2, 1.05); p = centro(q); u = campana_d(p, c, r, fr)[1]; nn = gradiente(f, p); ang = np.arctan2(nn[:, 0], nn[:, 2] + 1e-6)
    R = hexa('33241b', '5e452c', '876642', 'ab8557', 'd3b483'); t = 1.7 + 1.3 * np.cos(ang * 2 + .8) - (np.abs(u - .72) < .08) * 1.2 + (u > .9) * .5 + rng.random(len(q)) * .5 - .25
    poner(q, R[np.clip(np.round(t), 0, 4).astype(int)])
BORDES = np.repeat([BORDE[t[4]] for t in trozos], [len(t[0]) for t in trozos])
i = ndimage.distance_transform_edt(~lleno, return_distances=False, return_indices=True); vol = vol[tuple(i)]
# a metros con y hacia arriba: la rejilla se da la vuelta en y
y0 = SUELO / C - (lo[1] + n[1]); vol = vol[:, ::-1]
guardar('bestia_sin_ojos', P, N, T, orden, w4, HUESOS, ESCALA, SUELO, vol.transpose(2, 1, 0, 3).copy(), BORDES, [float(lo[0]), float(y0), float(lo[2])])
