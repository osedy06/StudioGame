"""La Reina Sin Vida: modelo hecho con fórmulas y medido sobre la lámina de cuatro vistas de Edu.
Uso: python3 herramientas/jefes/reina.py [lámina.png]   (deja herramientas/jefes/salida/)
después: xvfb-run -a godot --path . -s res://codigo/jefes/hornear_jefe.gd -- reina"""
import sys
from scipy.spatial import cKDTree
from modelado import *

LAMINA = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/arte/flow-4/reina-4-vistas.png'
SUELO = 712.; ESCALA = 3.1 / 660.            # 3,1 m hasta la punta de la corona; flota: las volutas rozan el suelo
CX, CL, CE = 193, 545, 826                   # centros de cada vista en la lámina
lam = Lamina(LAMINA, (20, 356, CX), (358, 628, CL), (664, 992, CE))
rng = np.random.default_rng(3)
espejo = lambda p: np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)


def paso(v, c, k):
    t = np.clip((v - c) / k + .5, 0, 1); return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- cuerpo
TORSO = Tubo([(203, 0, 26, -14, 20), (210, 0, 41, -16, 25), (222, 0, 46, -14, 32), (240, 0, 47, -8, 38), (262, 0, 45, 0, 38), (275, 0, 42, 2, 36), (290, 0, 38.5, 2, 33), (310, 0, 34.5, 5, 29),
              (322, 0, 37, 4, 31), (335, 0, 46, 2, 36), (352, 0, 55, 1, 41)], 2.15)
FALDA = Tubo([(322, 0, 35, 4, 30), (335, 0, 47.5, 2, 37), (360, 0, 62, 0, 44), (400, 0, 77, -7, 63), (440, 0, 93, -15, 76), (480, 0, 107, -25, 87), (520, 0, 117, -32, 94), (560, 0, 123, -35, 98), (600, 0, 124, -34, 97), (640, 0, 122, -32, 95)])
MANGA = Tubo([(246, 62, 20, -39, 23), (258, 66, 17, -42, 18), (264, 67.5, 17.5, -42, 18.5), (280, 73, 16.5, -44, 17.5), (300, 80, 15.5, -47, 18), (320, 89, 20, -48, 21), (334, 97, 24, -48, 24), (347, 104, 26, -48, 26)])


def torso(p):
    m = espejo(p); d = TORSO(p)
    d = smin(d, eli(m, (20, 261, 25), (20.5, 21, 20.5)), 9)
    d = smin(d, eli(m, (42, 216, -28), (22, 14, 20)), 12)
    d = smin(d, cap(p, (0, 176, -5), (0, 212, -8), 13.5, 16), 9)                             # cuello
    return smin(d, cap(m, (6, 219, 6), (38, 213, -8), 2.6, 2.6), 5)                           # clavículas


def cabeza(p):
    m = espejo(p)
    d = smin(eli(p, (0, 136, -5), (31, 38, 39)), eli(p, (0, 153, 8), (26.5, 35, 26)), 8)
    d = smin(d, eli(p, (0, 178, 19), (12, 11, 14)), 9)                                       # barbilla
    d = smin(d, eli(m, (16, 161, 19), (9, 8, 10)), 6)                                        # pómulos
    d = smin(d, cap(m, (6, 139, 32), (19, 140, 25), 2.6, 2.2), 5)                             # cejas
    d = smax(d, -eli(m, (12.5, 148.5, 36), (8, 5.5, 6.5)), 4)                                 # cuencas
    d = smin(d, eli(m, (12.5, 148, 25.5), (6, 4.5, 5)), 1.5)                                  # ojos
    d = smin(d, cap(p, (0, 143, 32.5), (0, 160, 37), 1.8, 3.2), 4)                            # nariz
    d = smin(d, eli(p, (0, 172, 31), (7.5, 2.3, 3.2)), 2)                                     # labios
    return smin(d, eli(p, (0, 176.5, 30.5), (6, 2.3, 3)), 2)


def raya(y): return np.interp(y, [110, 116, 126, 136, 150, 165, 185, 205], [0, 2, 13, 22, 26, 28.5, 30, 32])


PELO = Tubo([(116, 0, 37, -7, 40), (130, 0, 42, -11, 44), (150, 0, 48, -22, 44), (170, 0, 57, -35, 43), (190, 0, 66, -48, 40), (212, 0, 72, -60, 34), (240, 0, 66, -71, 27), (268, 0, 52, -78, 21), (295, 0, 35, -81, 15), (318, 0, 15, -82, 8)], 2.2)


def pelo(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    d = smin(eli(p, (0, 127, -7), (40.5, 43, 43)), PELO(p), 8)
    a = np.arctan2(x, z + 45); d = d + 1.5 * np.sin(a * 11 + np.sin(y * .035) * 1.6) * np.clip((y - 118) / 40, 0, 1) + .7 * np.sin(a * 23 + y * .03)
    cara = np.minimum((raya(y) - np.abs(x)) * .8, np.minimum(z + 4, y - 113))                # abertura de la cara
    d = smax(d, cara, 3)
    return np.maximum(d, -(cabeza(p) + 2) * np.where(y > 200, 0, 1) - np.where(y > 200, 99, 0))


def codo(p):   # hombro abullonado y manga
    m = espejo(p); a = np.arctan2(m[..., 0] - 62, m[..., 2] + 37)
    b = eli(m, (62, 234, -37), (25, 32, 29.5)) + 1.5 * np.sin(a * 9) * np.clip(1 - np.abs(m[..., 1] - 240) / 26, 0, 1)
    d = smin(b, MANGA(m), 3)
    return np.maximum(smin(d, np.hypot(np.maximum(np.abs(m[..., 1] - 263 - (67 - m[..., 0]) * .2) - 3, 0), np.maximum(np.abs(np.hypot((m[..., 0] - 67.5) / 18, (m[..., 2] + 42) / 19) - 1) * 18, 0)) - 1.6, 1), m[..., 1] - 344 - 4 * np.sin(a * 5))


DEDOS = [[(136, 402, z, 4.6), (145 + 3 * q, 413, z * 1.05, 3.9), (148 + 4 * q, 425, z, 3.2), (145 + 6 * q, 437 + 3 * q, z * .95, 2.3), (143 + 6 * q, 446 + 2 * q, z * .95, 1.0)] for z, q in ((-28, .1), (-20.5, 1), (-13, 1), (-6, .5))]
PULGAR = [(127, 396, -5, 4.8), (124.5, 407, 1, 3.9), (126, 417, 3, 2.8), (128, 424, 3, 1.1)]


def mano(p):
    m = espejo(p)
    d = smin(cap(m, (93, 326, -46), (121, 364, -32), 11, 8.6), cap(m, (121, 364, -32), (131, 390, -22), 8.6, 7), 4)
    d = smin(d, eli(m, (133, 398, -17), (7, 11, 14)), 7)
    for f in DEDOS: d = smin(d, cadena(m, f, 1.5), 2.5)
    return smin(d, cadena(m, PULGAR, 2), 4)


# ---------------------------------------------------------------- telas que cuelgan
def corona(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2] + 7; a = np.arctan2(x, z); v = 121 - z * .14 - y       # v: altura sobre la base, que cae hacia atrás
    r = 41 + np.clip(v, 0, 70) * .24 + .7 * np.exp(-((v - 2.5) / 2.5) ** 2) * 2; d = np.abs(np.hypot(x, z * .97) - r) - 1.7
    f = np.maximum(-v, v - 18)
    for i, (H, W) in enumerate(((66, 1.25), (47, .95), (53, 1.05), (45, .95), (58, 1.2), (45, .95), (53, 1.05), (47, .95))):
        s = np.abs((a - i * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi) * r; u = v / H
        w = np.interp(u, [.1, .24, .36, .52, .66, .72, .78, 1.], np.array([17, 11, 6.5, 4.6, 4.8, 8.2, 7.4, .3]) * W)
        f = np.minimum(f, np.maximum((s - w) * .8, np.maximum(-v, v - H)))
    return smax(d, f, 1.5)


GEMAS = []
for i in range(16):
    a = i * np.pi / 8; gr = i % 4 == 0; v = 15 if gr else 11
    if i % 2 and i % 4 == 1: v = 9
    R = 43.2 + v * .24; z = R * np.cos(a)
    if i % 2 == 0: GEMAS.append((np.array([R * np.sin(a), 121 - z * .14 - v, z - 7.]), a, (4.2, 6.) if gr else (2.6, 3.4)))


def gemas(p):
    d = None
    for c, a, (w, h) in GEMAS:
        q = p - c; s = q[..., 0] * np.cos(a) - q[..., 2] * np.sin(a); n = q[..., 0] * np.sin(a) + q[..., 2] * np.cos(a)
        e = eli(np.stack([s, q[..., 1], n], -1), (0, 0, 0), (w, h, 3.2)); d = e if d is None else np.minimum(d, e)
    return d


def puntas(a, lista):
    """Picos en el borde de una tela: lista de (ángulo, medio ancho, cuánto baja)."""
    b = np.zeros_like(a)
    for c, w, h in lista: b = np.maximum(b, h * np.clip(1 - np.abs((a - c + np.pi) % (2 * np.pi) - np.pi) / w, 0, 1) ** .8)
    return b


def cascaron(p, fuera, grosor, ondas):
    y = np.clip(p[..., 1], 322, 640); _, rx, cz, rz = FALDA.en(y); a = np.arctan2(p[..., 0] / rx, (p[..., 2] - cz) / rz)
    k = np.hypot(p[..., 0] / rx, (p[..., 2] - cz) / rz); am = np.clip((y - 335) / 180, 0, 1)
    pl = 1 + am * (.030 * np.sin(a * 13 + .6 * np.sin(a * 3) + y * .006) + .022 * np.sin(a * 7 + 1.3 - y * .008)) * ondas
    return (k / pl - 1) * np.minimum(rx, rz) * .93 - fuera, a, y


B1 = [(a, w, h) for a, w, h in ((0, .3, 40), (.55, .22, 26), (1.0, .25, 36), (1.5, .24, 28), (1.95, .22, 34), (2.45, .26, 30), (2.95, .24, 38), (-.5, .24, 34), (-.95, .22, 24), (-1.4, .26, 36), (-1.9, .24, 26), (-2.4, .26, 36), (-2.8, .2, 24))]
B2 = [(1.05, .24, 62), (.72, .13, 60), (1.5, .3, 40), (1.95, .2, 58), (2.35, .25, 44), (2.8, .22, 64), (-3.05, .2, 50), (-2.6, .24, 62), (-2.1, .24, 44), (-1.6, .28, 52), (-1.1, .22, 60), (-.78, .15, 34)]


def falda(p):
    d, a, y = cascaron(p, 0, 0, 1.); hueco = np.maximum(d, -d - 4.5); macizo = np.where(p[..., 1] < 350, d, hueco)
    return np.maximum(np.maximum(macizo, 322 - p[..., 1]), (p[..., 1] - 578 - puntas(a, B1)) * .7)


def sobrefalda(p):
    d, a, y = cascaron(p, 6.4, 0, 1.15); d = np.abs(d) - 2.7; x = p[..., 0]; yy = p[..., 1]
    pico = 358 - np.abs(x) * .75                                                                # la uve de la cintura
    abre = np.minimum(np.minimum(x - np.interp(yy, [362, 372, 440, 500], [8, -5, -43, -88]), np.interp(yy, [362, 372, 475, 530], [-8, 6, 42, 78]) - x), p[..., 2] - 5) * .8
    return np.maximum(np.maximum(d, abre), np.maximum(np.where(p[..., 2] > 0, np.maximum(pico, 334), 334) - 6 - yy, (yy - 436 - puntas(a, B2)) * .7))


def cinta(p, q, W, grosor):
    """Tira plana que se estrecha: q = puntos (x, y, z, medio ancho); W = hacia dónde es ancha."""
    d = None
    for A, B in zip(q, q[1:]):
        a, e = A[:3], B[:3] - A[:3]; L = np.linalg.norm(e); e = e / max(L, 1e-6); w = W - e * (W @ e); w /= np.linalg.norm(w) + 1e-6; n = np.cross(e, w)
        r = p - a; s = np.clip(r @ e, 0, L); ancho = A[3] + (B[3] - A[3]) * s / max(L, 1e-6); g = np.minimum(grosor, ancho)
        f = np.sqrt((r @ w / ancho) ** 2 + (r @ n / g) ** 2 + ((r @ e - s) / g) ** 2); v = (f - 1) * g; d = v if d is None else np.minimum(d, v)
    return d


tiras = []      # (puntos suavizados, dirección del ancho, grosor, clase, hueso, hueso de la punta)
def tira(pts, W, g, clase, h, h2, n=12):
    if clase == 'pelo': pts = [(*pts[0][:3], pts[0][3] * .35), *pts[1:]]        # nace fino, dentro de la melena
    tiras.append((suavizar(pts, n), np.array(W, float), g, clase, h, h2))


# mechones: medidos de frente (los de los lados), de lado (los de atrás) y el largo que cae sobre el pecho
for s, l in ((-1, 'd'), (1, 'i')):
    k = 1 if s < 0 else 1.03
    for q, g in ((((24, 128, -14, 6), (42, 141, -22, 7), (58, 147, -26, 6), (74, 141, -30, 4.2), (86, 143, -32, 2.8), (91, 150, -32, .8)), 3.4),
                 (((38, 148, -14, 13), (54, 165, -30, 11), (72, 167, -36, 8), (90, 162, -40, 6), (101, 168, -42, 5), (105, 181, -43, 4), (114, 189, -44, 3), (124, 181, -44, .8)), 4.2),
                 (((46, 170, -28, 13), (62, 184, -40, 11), (80, 188, -46, 9), (95, 196, -50, 7), (101, 214, -52, 5.4), (111, 226, -53, 3.8), (125, 218, -54, .8)), 4.2),
                 (((56, 196, -46, 12), (74, 210, -56, 10), (88, 222, -60, 7), (96, 242, -62, 5), (105, 252, -62, 3.4), (113, 241, -62, .8)), 4.),
                 (((60, 220, -60, 11), (76, 240, -68, 8), (85, 258, -70, 5), (92, 270, -70, 3.4), (100, 267, -70, .8)), 3.6),
                 (((40, 250, -72, 11), (50, 274, -74, 9), (48, 296, -72, 6), (57, 312, -70, .9)), 3.6)):
        tira([(x * s * (k if x > 60 else 1), y + (3 if s > 0 and x > 60 else 0), z, w) for x, y, z, w in q], (0, 1, .25), g, 'pelo', 'pelo', f'mechon_{l}')
    # cortina que enmarca la cara y cae por delante del hombro
    tira([(5 * s, 112, 33, 3), (20 * s, 121, 30, 6), (30 * s, 138, 20, 7), (35 * s, 158, 8, 8), (40 * s, 178, -3, 8), (47 * s, 196, -10, 6), (58 * s, 212, -13, 1)], (1 * s, .2, -.6), 3.2, 'pelo', 'cabeza', 'cabeza', 14)
tira([(27, 150, 20, 5), (37, 168, 13, 6.5), (36, 186, 11, 6.5), (27, 203, 12, 6), (22, 220, 22, 5.6), (30, 238, 39, 5), (30, 252, 47, 4), (24, 262, 49, .9)], (1, 0, 0), 3.4, 'pelo', 'cabeza', 'pecho', 16)
for x, q in ((16, ((160, -62, 12), (174, -82, 9), (173, -100, 6.5), (182, -112, 5), (194, -120, 3.4), (189, -131, .8))),
             (-26, ((188, -74, 13), (191, -96, 10), (195, -112, 7.5), (214, -122, 6), (226, -132, 4), (221, -144, 2.4), (230, -153, .8))), (8, ((214, -84, 13), (224, -98, 10), (240, -108, 7), (253, -120, 4), (242, -133, .8)))):
    tira([(x * (1 + i * .22), y, z, w) for i, (y, z, w) in enumerate(q)], (1, .25, 0), 3.4, 'pelo', 'pelo', 'pelo_punta')
# y los que caen por la espalda, pegados a la melena
for i, (x0, x1, y1, w) in enumerate(((0, -6, 330, 11), (-13, -24, 308, 11), (14, 20, 312, 11), (-27, -44, 292, 11), (28, 46, 288, 11), (-34, -58, 266, 9), (36, 62, 262, 9), (-20, -8, 284, 9), (22, 6, 296, 9))):
    q = []
    for u in np.linspace(0, 1, 9):
        y = 132 + (y1 - 132) * u; x = x0 + (x1 - x0) * u + (3 + 5 * u) * np.sin(u * 7.5 + i * 2.1); _, rx, cz, rz = PELO.en(np.array([min(y, 300)], np.float32))
        q.append((x, y, cz[0] - rz[0] * np.sqrt(max(0, 1 - (x / max(rx[0], abs(x) + 1)) ** 2)) - 1.5 - 7 * max(0, u - .7), max(.8, w * min(1, .35 + u * 2.2) * (1 - max(0, u - .45) / .55) ** .8)))
    tira(q, (1, 0, 0), 4.2, 'pelo', 'pelo', 'pelo_punta', 18)
# mangas rotas que cuelgan por detrás del antebrazo
for s, l in ((-1, 'd'), (1, 'i')):
    for q in (((97, 326, -54, 19), (99, 352, -68, 21), (103, 380, -82, 17), (107, 410, -98, 9), (105, 440, -110, .9)), ((94, 326, -50, 17), (92, 356, -58, 19), (89, 384, -66, 13), (91, 404, -72, 6), (88, 422, -76, .9)),
              ((104, 322, -60, 14), (108, 342, -78, 14), (112, 362, -94, 9), (113, 385, -109, .9)), ((106, 334, -46, 12), (107, 354, -52, 12), (112, 374, -56, 8), (113, 402, -58, .9))):
        tira([(x * s, y, z, w) for x, y, z, w in q], (1 * s, .1, -.5), 2.8, 'tela', f'antebrazo_{l}', f'manga_{l}')


def en_falda(a, y, fuera=0.):
    cx, rx, cz, rz = FALDA.en(np.array([y], np.float32)); return np.array([(rx[0] + fuera) * np.sin(a), y, cz[0] + (rz[0] + fuera) * np.cos(a)])


def lado_de(a):   # hueso de falda de cada rumbo
    return 'fied'[int(np.round(a / (np.pi / 2))) % 4]


# picos grandes de la sobrefalda, volando hacia fuera
for a, y0, fin, w in ((-1.45, 440, (-158, 513, -30), 22), (-1.2, 462, (-133, 521, -2), 18), (1.35, 430, (139, 482, -14), 20), (1.55, 462, (155, 521, -34), 22), (2.6, 430, (62, 478, -146), 24), (3.05, 452, (8, 520, -168), 26), (-2.7, 452, (-44, 525, -146), 24),
                     (-2.15, 440, (-108, 500, -118), 22), (2.1, 450, (112, 512, -120), 22), (.62, 440, (92, 524, 38), 16), (-.75, 440, (-84, 502, 40), 16)):
    A = en_falda(a, y0 - 26, 4.5); B = en_falda(a, y0 + 8, 6); F = np.array(fin, float); out = np.array([np.sin(a), 0, np.cos(a)]); T_ = np.array([np.cos(a), 0, -np.sin(a)])
    tira([(*A, w * .9), (*B, w), (*(B * .45 + F * .55 + [0, -5, 0]), w * .55), (*(B * .15 + F * .85 + [0, 2, 0]), w * .22), (*F, .8)], T_, 2.7, 'jiron', f'falda1_{lado_de(a)}', f'falda2_{lado_de(a)}')
# volutas del bajo: se deshace en humo
VOL = [(-.05, 632, 128, 17), (.42, 620, 78, 13), (.85, 622, 88, 15), (1.25, 600, 84, 13), (1.62, 560, 96, 13), (1.95, 606, 92, 14), (2.35, 590, 104, 14), (2.75, 612, 100, 15), (3.12, 598, 118, 16), (-2.8, 616, 84, 13), (-2.4, 588, 108, 14),
       (-1.98, 610, 82, 13), (-1.62, 566, 98, 13), (-1.3, 604, 92, 14), (-.88, 618, 90, 14), (-.45, 626, 72, 12), (2.15, 548, 84, 11), (-2.15, 540, 88, 11),
       (.2, 606, 60, 8), (.63, 610, 74, 8), (1.05, 584, 66, 8), (-.24, 610, 66, 8), (-.67, 604, 70, 8), (-1.1, 590, 68, 8), (2.95, 580, 76, 9), (-2.95, 572, 74, 9), (1.78, 582, 62, 8), (-1.8, 584, 66, 8)]
for i, (a, y0, L, w) in enumerate(VOL):
    out = np.array([np.sin(a), 0, np.cos(a)]); T_ = np.array([np.cos(a), 0, -np.sin(a)]); sg = 1 if i % 2 else -1; alto = y0 < 600; q = []; atras = max(0., -out[2]); f0 = i * 1.7
    for j in range(13):
        u = j / 12; g = 4 + 12 * u ** 1.2; s_ = (np.sin(u * 8.2 + f0) - np.sin(f0)) * sg * g; s2 = (np.cos(u * 6.4 + f0) - np.cos(f0)) * g * .55
        baja = 1.22 * L * (u - .10 * np.sin(u * 8.2 + f0) * u) * (.62 if alto else 1); sale = L * (.10 if not alto else .66) * u + 26 * atras * u + s2
        q.append((*(en_falda(a, min(y0 - 50 + baja, 640)) * [1, 0, 1] + [0, y0 - 50 + baja, 0] + out * sale + T_ * s_), max(.8, w * 1.7 * (1 - u) ** 1.35 + 2.5 * (1 - u) ** .7)))
    tira(q, T_ + out * .35 * sg, 3.0, 'humo', f'falda2_{lado_de(a)}', f'humo_{lado_de(a)}', 26)

# ---------------------------------------------------------------- huesos
HUESOS = [('cadera', -1, (0, 345, 0)), ('vientre', 0, (0, 316, 4)), ('pecho', 1, (0, 276, 0)), ('cuello', 2, (0, 206, -8)), ('cabeza', 3, (0, 178, -4)), ('mandibula', 4, (0, 168, 4)), ('pelo', 4, (0, 150, -34)), ('pelo_punta', 6, (0, 232, -72))]
def ID_de(n): return next(i for i, h in enumerate(HUESOS) if h[0] == n)
def hueso(n, padre, j): HUESOS.append((n, ID_de(padre), tuple(map(float, j))))
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'mechon_{l}', 'pelo', (74 * s, 196, -48)); hueso(f'clavicula_{l}', 'pecho', (18 * s, 214, -16)); hueso(f'brazo_{l}', f'clavicula_{l}', (54 * s, 220, -34)); hueso(f'antebrazo_{l}', f'brazo_{l}', (80 * s, 300, -47)); hueso(f'mano_{l}', f'antebrazo_{l}', (131 * s, 389, -22))
    hueso(f'dedos_{l}', f'mano_{l}', (138 * s, 405, -17)); hueso(f'puntas_{l}', f'dedos_{l}', (148 * s, 421, -17)); hueso(f'pulgar_{l}', f'mano_{l}', (126 * s, 398, -5)); hueso(f'manga_{l}', f'antebrazo_{l}', (100 * s, 352, -66))
for l, a in (('f', 0), ('i', np.pi / 2), ('e', np.pi), ('d', -np.pi / 2)):
    hueso(f'falda1_{l}', 'cadera', en_falda(a, 385) * [.8, 1, .8]); hueso(f'falda2_{l}', f'falda1_{l}', en_falda(a, 490)); hueso(f'humo_{l}', f'falda2_{l}', en_falda(a, 612))
NH = len(HUESOS); H = ID_de; J = {h[0]: np.array(h[2]) for h in HUESOS}


def eje(P, a, b): d = (b - a) / np.linalg.norm(b - a); return (P - a) @ d
def fijo(n, h): W = np.zeros((n, NH)); W[:, H(h)] = 1; return W


def pesos_tronco(P):
    W = np.zeros((len(P), NH)); x, y, z = P.T; a1, a2 = paso(-y, -334, 26), paso(-y, -298, 44); cu = paso(-y, -206, 16); ca = paso(-y, -186, 12); hom = paso(np.abs(x), 44, 34) * paso(-y, -250, 50) * .7
    W[:, 0] = 1 - a1; W[:, 1] = a1 * (1 - a2); r = a2 * (1 - cu); W[:, H('pecho')] = r * (1 - hom)
    for s, l in ((-1, 'd'), (1, 'i')): W[:, H(f'clavicula_{l}')] = r * hom * (x * s > 0)
    W[:, H('cuello')] = cu * (1 - ca); W[:, H('cabeza')] = cu * ca; return W


def pesos_brazo(P):
    W = np.zeros((len(P), NH))
    for s, l in ((-1, 'd'), (1, 'i')):
        v = (P[:, 0] * s > 0) * 1.; q = P * [s, 1, 1]; j = {n[:-2]: J[n] * [s, 1, 1] for n in J if n.endswith('_' + l) and not n.startswith(('falda', 'humo'))}
        h = 1 - paso(q[:, 1] + q[:, 0] * .25, 226, 24); e = paso(q[:, 1], 300, 30); w = paso(eje(q, j['mano'], j['dedos']), 0, 12); pul = paso(eje(q, j['pulgar'], np.array([125., 410, 2])), 4, 7) * (q[:, 2] > -5 - (q[:, 0] - 126) * .3) * (q[:, 0] < 132)
        dd = paso(eje(q, j['dedos'], j['puntas']), 2, 9) * (1 - pul); dp = paso(q[:, 1], 422, 7) * dd
        for n, f in (('clavicula', h * .55), ('brazo', (1 - h * .55) * (1 - e)), ('antebrazo', e * (1 - w)), ('mano', e * w * (1 - pul) * (1 - dd)), ('pulgar', e * w * pul), ('dedos', e * w * (dd - dp)), ('puntas', e * w * dp)): W[:, H(f'{n}_{l}')] += v * f
    return W


def pesos_falda(P):
    W = np.zeros((len(P), NH)); y = np.clip(P[:, 1], 322, 640); _, rx, cz, rz = FALDA.en(y); a = np.arctan2(P[:, 0] / rx, (P[:, 2] - cz) / rz); k1, k2, k3 = paso(P[:, 1], 395, 80), paso(P[:, 1], 495, 90), paso(P[:, 1], 612, 60)
    W[:, 0] = 1 - k1
    for l, c in (('f', 0), ('i', np.pi / 2), ('e', np.pi), ('d', -np.pi / 2)):
        r = np.maximum(np.cos((a - c + np.pi) % (2 * np.pi) - np.pi), 0) ** 2      # los cuatro suman 1
        W[:, H(f'falda1_{l}')] = r * k1 * (1 - k2); W[:, H(f'falda2_{l}')] = r * k1 * k2 * (1 - k3); W[:, H(f'humo_{l}')] = r * k1 * k2 * k3
    return W


# ---------------------------------------------------------------- mallas
def malla(f, lo, hi, h):
    P, T = redes(f, lo, hi, h); return P, gradiente(f, P), T


CAJA = {'torso': ((-70, 170, -62), (70, 356, 52)), 'cabeza': ((-36, 94, -48), (36, 194, 44)), 'pelo': ((-80, 80, -112), (80, 326, 42)), 'manga': ((-138, 196, -84), (138, 352, 2)), 'mano': ((-162, 312, -62), (162, 456, 14)), 'falda': ((-136, 318, -142), (136, 640, 74)),
        'jiron': ((-140, 320, -146), (140, 514, 82)), 'oro': ((-58, 46, -66), (58, 130, 54)), 'gema': ((-54, 90, -60), (54, 124, 46))}
F = {'torso': torso, 'cabeza': cabeza, 'pelo': pelo, 'manga': codo, 'mano': mano, 'falda': falda, 'jiron': sobrefalda, 'oro': corona, 'gema': gemas}
PASO = {'torso': 2.8, 'cabeza': 1.6, 'pelo': 3.2, 'manga': 3.1, 'mano': 2.0, 'falda': 3.2, 'jiron': 3.0, 'oro': 1.7, 'gema': 1.9}
PESO = {'torso': pesos_tronco, 'cabeza': pesos_tronco, 'manga': pesos_brazo, 'mano': pesos_brazo, 'falda': pesos_falda, 'jiron': pesos_falda, 'oro': lambda P: fijo(len(P), 'cabeza'), 'gema': lambda P: fijo(len(P), 'cabeza')}


def pesos_pelo(P):
    a, b = paso(P[:, 1], 172, 60), paso(P[:, 1], 240, 80); W = np.zeros((len(P), NH)); W[:, H('cabeza')] = 1 - a; W[:, H('pelo')] = a * (1 - b); W[:, H('pelo_punta')] = a * b; return W


PESO['pelo'] = pesos_pelo; BORDE = {'gema': .35, 'cabeza': .7, 'mano': .75, 'oro': .5, 'humo': .3, 'pelo': .4, 'tela': .7, 'jiron': .8}
trozos = []
for n in F:
    P, N, T = malla(F[n], *CAJA[n], PASO[n]); W = PESO[n](P)
    if n == 'cabeza': m = paso(P[:, 1], 173.8, 2.5) * paso(P[:, 2], 8, 20); W *= (1 - m)[:, None]; W[:, H('mandibula')] += m
    trozos.append((P, N, T, W, n)); print(n, len(P))
for q, W_, g, clase, h, h2 in tiras:
    f = lambda p, q=q, W_=W_, g=g: cinta(p, q, W_, g); r = q[:, 3].max() + 5
    P, N, T = malla(f, q[:, :3].min(0) - r, q[:, :3].max(0) + r, 2.6)
    u = cKDTree(q[:, :3]).query(P)[1] / (len(q) - 1); k = paso(u, .5, .7)
    if clase in ('jiron', 'humo'):
        W = pesos_falda(P); l = h2[-1]
        if clase == 'humo': t = paso(u, .55, .6); W *= (1 - t)[:, None]; W[:, H(h2)] += t
    elif h == 'cabeza': W = fijo(len(P), 'cabeza') * (1 - k[:, None]) + fijo(len(P), h2) * k[:, None]
    elif clase == 'pelo': W = pesos_pelo(P) * (1 - k[:, None]) + fijo(len(P), h2) * k[:, None]
    else: W = fijo(len(P), h) * (1 - k[:, None]) + fijo(len(P), h2) * k[:, None]
    if clase in ('humo', 'jiron', 'tela'): fuera = np.stack([P[:, 0], P[:, 0] * 0, P[:, 2] + 30], 1)       # luz de tela, no de tentáculo: la normal mira hacia fuera del vestido
    else: fuera = np.stack([P[:, 0], (P[:, 1] - 150) * -.3, P[:, 2] + 35], 1)
    fuera /= np.linalg.norm(fuera, axis=1, keepdims=True) + 1e-6; N = N * .45 + fuera; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-6
    trozos.append((P, N, T, W, clase))
base = np.cumsum([0] + [len(t[0]) for t in trozos]); P = np.concatenate([t[0] for t in trozos]); N = np.concatenate([t[1] for t in trozos]); W = np.concatenate([t[3] for t in trozos]); T = np.concatenate([t[2] + b for t, b in zip(trozos, base)])
W = np.maximum(W, 0); orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= np.maximum(w4.sum(1, keepdims=True), 1e-6)
BORDES = np.repeat([BORDE.get(t[4], 1.) for t in trozos], [len(t[0]) for t in trozos]); print('total', len(P), 'puntos', len(T), 'triángulos')

# ---------------------------------------------------------------- color, en cubos
C = CUBO / ESCALA; lo = np.floor(P.min(0) / C).astype(int) - 2; n = np.ceil(P.max(0) / C).astype(int) + 2 - lo
vol = np.zeros(tuple(n) + (3,), np.uint8); lleno = np.zeros(tuple(n), bool); centro = lambda q: (q + lo + .5) * C
im = lam.im.astype(int); L = lam.lab[..., 0]; sat = im.max(-1) - im.min(-1); alto, ancho = L.shape; Y, X = np.mgrid[:alto, :ancho]


def dentro(*pol):
    m = np.zeros((alto, ancho), np.uint8)
    for q in pol: cv2.fillPoly(m, [np.array(q, np.int32)], 1)
    return m > 0


cara = dentro([(193, 116), (178, 134), (167, 142), (166, 165), (176, 184), (193, 190), (210, 184), (220, 165), (219, 142), (208, 134)], [(180, 186), (206, 186), (209, 212), (196, 218), (178, 212)], [(560, 145), (553, 152), (541, 158), (541, 172), (552, 183), (572, 187), (576, 178), (583, 161), (578, 140), (574, 120), (571, 128)], [(538, 180), (551, 188), (549, 208), (536, 200)])
pecho = dentro([(162, 214), (163, 238), (180, 240), (193, 255), (212, 240), (211, 214)], [(549, 208), (533, 200), (550, 236), (577, 240)])
manos = (((X < 92) | ((X > 296) & (X < 356)) | ((X > 498) & (X < 550)) | ((X > 664) & (X < 726)) | ((X > 926) & (X < 992))) & (Y > 345) & (Y < 460) & (L > 165))
manos = ndimage.binary_opening(manos)
oro = (im[..., 0] - im[..., 2] > 25) & (Y < 132)
canoso = lam.fig & (L > 178) & (Y > 84) & (Y < 330) & ~cara & ~pecho & ~oro
canoso &= ~ndimage.binary_dilation(cara | pecho, iterations=2)
vestido = lam.fig & (Y > 196) & (L < 178) & (Y < 640) & ~cara & ~pecho & ~manos & ~oro
oscuro = vestido & (Y > 330) & (Y < 520)
CAPAS = {'pelo': (canoso, 0), 'cabeza': (cara, 0), 'mano': (manos, 1), 'torso': (vestido | pecho, 1), 'manga': (vestido, 3), 'falda': (vestido, 3), 'jiron': (oscuro, 3), 'oro': (oro, 1)}
CAPAS = {k: lam.capa(a, b) for k, (a, b) in CAPAS.items()}


def cubos(f, a, b, g=1.6):
    a, b = np.maximum(np.floor(np.array(a) / C - lo).astype(int), 0), np.minimum(np.ceil(np.array(b) / C - lo).astype(int), n); out = []
    G = np.stack(np.meshgrid(*[np.arange(a[i], b[i]) for i in range(3)], indexing='ij'), -1).reshape(-1, 3)
    for k in range(0, len(G), 400000):
        q = G[k:k + 400000]; d = f(centro(q).astype(np.float32)); out.append(q[np.abs(d) < C * g])
    return np.concatenate(out)


def poner(q, col): vol[tuple(q.T)] = np.clip(col, 0, 255); lleno[tuple(q.T)] = True


def pintar(n_, pal):
    f = F[n_]; q = cubos(f, *CAJA[n_]); p = centro(q).astype(np.float32); s = p - gradiente(f, p, 1.) * f(p)[:, None]; nn = gradiente(f, s.astype(np.float32), 1.5)
    col, ve = proyectar(lam, CAPAS[n_], s, nn, 9.)
    if (~ve).any():
        k = min(24, ve.sum()); _, i = cKDTree(s[ve][::5]).query(s[~ve], k=k); v = col[ve][::5][i]; o = np.argsort(v.sum(-1), 1)[:, k // 2:k // 2 + 6]; col[~ve] = np.take_along_axis(v, o[..., None], 1).mean(1)
    return q, s, nn, reducir(col, pal, rng)


TONO = np.array([.93, .93, .86])
for k, pal in (('falda', 16), ('jiron', 10), ('torso', 20), ('manga', 14), ('pelo', 9), ('cabeza', 14), ('mano', 7), ('oro', 9)):
    q, s, nn, col = pintar(k, pal)
    if k in ('falda', 'jiron'):       # por dentro, casi negro azulado
        d = cascaron(s, 0 if k == 'falda' else 6.4, 0, 1. if k == 'falda' else 1.15)[0]; col[d < (-3.4 if k == 'falda' else -2.1)] = (30, 36, 54)
    if k == 'falda':                   # se aclara hacia abajo, como en la lámina
        u = np.clip((s[:, 1] - 470) / 150, 0, 1)[:, None]; col = col * (1 - .25 * u) + np.array([150, 182, 190]) * .25 * u
    if k == 'jiron':                   # el ribete de la cintura
        x, y, z = s.T; tope = np.where(z > 0, np.maximum(358 - np.abs(x) * .75, 334), 334) - 6; col[(y < tope + 7) & (nn[:, 1] < .6)] = (112, 138, 148); col[np.abs(y - tope - 8.5) < 1.5] = (36, 44, 62)
    if k == 'pelo':                    # surcos entre mechones
        a = np.arctan2(s[:, 0], s[:, 2] + 45); g = np.sin(a * 23 + s[:, 1] * .03) + .6 * np.sin(a * 11 + np.sin(s[:, 1] * .035) * 1.6); col = col * [.86, .90, .93]; col[g < -.75] *= .84; col[g < -1.2] *= .86
    if k == 'manga': col[(s[:, 1] > 335) & (nn[:, 1] > .55)] = (30, 36, 54)
    if k == 'oro': d = np.hypot(s[:, 0], (s[:, 2] + 7)); col[(nn[:, 0] * s[:, 0] + nn[:, 2] * (s[:, 2] + 7)) < 0] *= .5
    if k == 'cabeza':                  # los rasgos caben en pocos cubos: se marcan aparte
        x, y, z = np.abs(s[:, 0]), s[:, 1], s[:, 2]; de = z > 12
        col[de & (x > 17) & (y > 160) & (y < 182)] *= .87                                      # mejillas hundidas
        o = np.hypot((x - 13) / 11.5, (y - 148.5) / 9.5); col[(o < 1) & de] = (118, 137, 146); col[(np.hypot((x - 13) / 9, (y - 147) / 6.2) < 1) & de] = (46, 54, 72)
        col[(np.hypot((x - 12.5) / 5.4, (y - 148.8) / 2.7) < 1) & de] = (226, 240, 244)
        col[(np.abs(y - (138 + (x - 12) * .38)) < 1.6) & (x > 5) & (x < 20) & de] = (74, 86, 102)
        col[(x < 7.5) & (np.abs(y - 172.8) < 1.9) & (z > 22)] = (58, 68, 86)
        col[(x < 4) & (np.abs(y - 163) < 1.3) & (z > 26)] = (120, 138, 148)
    if k == 'torso':
        claro = col.mean(1) > 165; col[claro] = col[claro] * .84; col[claro & (np.abs(s[:, 0]) > 33)] = (82, 104, 116)
    if k in ('cabeza', 'mano'): col = col * [.83, .92, .95]
    poner(q, col * (1.18 if k == 'oro' else TONO))
q = cubos(gemas, *CAJA['gema'], .9); p = centro(q); poner(q, hexa('2a3140', '566274', 'a3b1be')[np.clip(np.round(.9 - gradiente(gemas, p.astype(np.float32))[:, 1] * 1.2), 0, 2).astype(int)])
PAL = {'pelo': hexa('7f8fa3', 'a9b8c6', 'cdd8e0', 'e9f1f4'), 'tela': hexa('2a3246', '3d4a60', '4f6274', '64808a'), 'jiron': hexa('262e42', '35425a', '475a6e', '5a7382'), 'humo': hexa('5a7180', '7897a1', '9dbcc3', 'c2d9dd')}
for q_, W_, g, clase, h, h2 in tiras:
    f = lambda p: cinta(p, q_, W_, g); r = q_[:, 3].max() + 5; q = cubos(f, q_[:, :3].min(0) - r, q_[:, :3].max(0) + r, 1.0); p = centro(q); i = cKDTree(q_[:, :3]).query(p)[1]
    e = np.gradient(q_[:, :3], axis=0); e /= np.linalg.norm(e, axis=1, keepdims=True); w = W_ - e * (e @ W_)[:, None]; w /= np.linalg.norm(w, axis=1, keepdims=True)
    c = ((p - q_[i, :3]) * w[i]).sum(1) / np.maximum(q_[i, 3], 1.5); u = i / (len(q_) - 1)
    t = {'pelo': 2.5 + .9 * np.sin(c * 4 + .8) - 1.1 * u, 'tela': 1.6 + 1.3 * np.sin(c * 4.4) - .9 * u, 'jiron': 1.7 + 1.2 * np.sin(c * 4.4) - 1.2 * u, 'humo': 1.3 + 1.3 * np.sin(c * 3.4 + 1 + u * 3) + .7 * u}[clase]
    v = u > .3 if clase == 'jiron' else u > .22 if clase == 'humo' else u >= 0      # el arranque toma el color de la falda
    poner(q[v], PAL[clase][np.clip(np.round(t), 0, 3).astype(int)][v] * TONO)
i = ndimage.distance_transform_edt(~lleno, return_distances=False, return_indices=True); vol = vol[tuple(i)]
y0 = SUELO / C - (lo[1] + n[1]); vol = vol[:, ::-1]
guardar('reina', P, N, T, orden, w4, HUESOS, ESCALA, SUELO, vol.transpose(2, 1, 0, 3).copy(), BORDES, [float(lo[0]), float(y0), float(lo[2])]); print('color', n)
