"""El tocón: quieto (el mismo que los de adorno; lo usa Muebles) y vivo. Uso: python3 herramientas/jefes/tocon.py [vivo]  (después, hornear_jefe.gd -- tocon | tocon_vivo)"""
import sys
from carne import *

VIVO = 'vivo' in sys.argv; SUELO = 1000.; ESCALA = .0025; rng = np.random.default_rng(8)
if VIVO: bipedo((0, 800, 0), (0, 730, 0), (0, 640, 0), (0, 480, 0), (0, 440, 0), (92, 590, 0), (178, 640, 18), (196, 752, 62), (44, 800, 0), (84, 872, 26), (88, 962, 0), 26)
else: HUESOS.append(('cuerpo', -1, (0, 1000, 0)))
N = 22; ang = np.arange(N) * 6.283 / N; surco = 1 + .05 * np.where(np.arange(N) % 2, 1, -1) + rng.normal(0, .025, N)


def tronco(filas, peso):
    tubo([np.stack([np.sin(ang) * r * surco, np.full(N, float(y)) + (rng.uniform(-7, 7, N) if i == len(filas) - 1 else 0), np.cos(ang) * r * .94 * surco], 1) for i, (y, r) in enumerate(filas)], 'corteza', peso)


def tapa(y, r, peso):
    tubo([np.stack([np.sin(ang) * k, np.full(N, float(h)), np.cos(ang) * k * .94], 1) for h, k in ((y + 14, r * .9), (y - 5, r * .92), (y - 8, r * .5))], 'corte', peso)


def corte(S, M, r):
    d = np.hypot(S[:, 0], S[:, 2] / .94); return tinte(np.clip(.55 + .4 * np.sin(d * .42 + ruido(S, (90, 90, 90), 6)) - .5 * (d > 84), 0, 1), '8a5c30', 'b98647', 'd3a45e', 'e6c07c')


def hoja(b, t, peso, w=17):
    b, t = A3(*b), A3(*t); u, _ = base_de(t - b); placa([[b + (t - b) * k - u * w * q, b + (t - b) * k + A3(0, 0, 5), b + (t - b) * k + u * w * q] for k, q in ((0, .1), (.35, 1), (.7, .75), (1, .05))], 4, 'hoja', peso, hacia=tuple(b - (0, 0, 400)))


if not VIVO:
    tronco([(1004, 168), (965, 138), (915, 116), (830, 104), (728, 100)], 'cuerpo'); tapa(728, 100, 'cuerpo')
    for i, (l, r) in enumerate(((205, 34), (170, 26), (215, 32), (180, 28), (222, 34), (165, 26), (200, 30))):
        a = i * 6.283 / 7 + .25; u = A3(np.sin(a), 0, np.cos(a)); v = A3(np.cos(a), 0, -np.sin(a)) * rng.uniform(-26, 26)
        eslabones([(*(u * 72 + (0, 895, 0)), r * .8), (*(u * 122 + (0, 958, 0)), r), (*(u * (l * .82) + v + (0, 988, 0)), r * .6), (*(u * l + v * 1.6 + (0, 1000, 0)), 3)], 'corteza', 'cuerpo', n=7)
    for b, t in (((104, 985, 92), (140, 905, 110)), ((112, 985, 88), (170, 940, 104)), ((-60, 990, 128), (-84, 920, 150))): hoja(b, t, 'cuerpo', 11)
else:
    w = lambda P: (lambda a, b: fijo(len(P), 'cadera') * a + fijo(len(P), 'vientre') * (1 - a) * b + fijo(len(P), 'pecho') * (1 - a) * (1 - b))(paso(P[:, 1], 775, 60)[:, None], paso(P[:, 1], 690, 60)[:, None])
    tronco([(850, 60), (815, 92), (760, 104), (680, 98), (560, 96), (450, 100)], w); tapa(450, 100, 'pecho')

    def lados(s, l):
        q = lambda *p: espejo(p, s)
        # brazos de rama, con nudos y dedos
        eslabones(q((70, 580, 0, 30), (112, 588, 4, 27), (178, 640, 18, 21)), 'corteza', entre(f'clavicula_{l}', f'brazo_{l}', 100 * s, 26 * s, 0), n=8)
        eslabones(q((172, 632, 16, 20), (186, 662, 28, 25), (196, 752, 62, 17), (197, 768, 66, 21)), 'corteza', f'antebrazo_{l}', n=8)
        eslabones(q((197, 748, 60, 19), (198, 784, 70, 22), (198, 796, 74, 12)), 'corteza', f'mano_{l}', n=7)
        for x, z in ((176, 96), (200, 112), (224, 90)):
            eslabones(q(((x + 198) / 2, 784, 74, 10), (x, 818, z, 8)), 'corteza', f'dedos_{l}', n=5); eslabones(q((x, 814, z, 8), ((x - 198) * 1.1 + 196, 862, z - 6, 2)), 'corteza', f'puntas_{l}', n=5)
        eslabones(q((182, 776, 78, 9), (160, 800, 104, 7), (158, 830, 108, 2)), 'corteza', f'pulgar_{l}', n=5)
        # piernas de raíz
        eslabones(q((40, 790, 0, 42), (62, 830, 14, 40), (84, 872, 26, 34)), 'corteza', f'muslo_{l}', n=9); eslabones(q((82, 862, 25, 33), (90, 915, 12, 30), (88, 968, 0, 36), (88, 985, 0, 30)), 'corteza', f'pierna_{l}', n=9)
        for x, z in ((40, 74), (92, 104), (150, 62), (160, -30), (70, -88)): eslabones(q((88, 962, 0, 24), ((88 + x) / 2, 978, z / 2, 18), (x, 994, z, 3)), 'corteza', f'dedos_pie_{l}' if z > 50 else f'pie_{l}', n=6)
        # cara: cuencas hondas, cejas de corteza
        carne([('pecho', (38 * s, 560, 86), (19, 27, 14))], 7, 'negro'); pua((14 * s, 540, 92), (76 * s, 512, 84), 13, 'pecho', n=5, clase='corteza'); pua((62 * s, 588, 82), (28 * s, 604, 96), 8, 'pecho', clase='corteza')
        # ramas de arriba con hojas
        e = (1, .82)[s < 0]; eslabones(q((74, 480, -14, 15), (118 * e, 430, -18, 10), (140 * e, 372 * (2 - e), -14, 4)), 'corteza', 'pecho', n=6); eslabones(q((112 * e, 438, -18, 8), (166 * e, 420, -8, 3)), 'corteza', 'pecho', n=5)
        for t in ((168, 332, 0), (118, 326, -8), (190, 372, 4)): hoja((140 * e * s, 374 * (2 - e), -14), (t[0] * e * s, t[1] * (2 - e), t[2]), 'pecho')
        for t in ((212, 398, 4), (204, 446, 10)): hoja((166 * e * s, 420, -8), (t[0] * e * s, t[1], t[2]), 'pecho')

    par(lados)
    carne([('pecho', (0, 655, 90), (30, 40, 16)), ('pecho', (-16, 676, 88), (17, 32, 14)), ('pecho', (17, 672, 88), (15, 28, 14))], 7, 'negro', k=6)
    for x, y, t in ((-18, 616, 640), (6, 612, 634), (22, 618, 642), (-4, 698, 676)): pua((x, y, 100), (x + 2, t, 101), 8, 'pecho', clase='corteza')
    pua((0, 585, 86), (0, 604, 112), 13, 'pecho', n=5, clase='corteza'); eslabones([(-88, 700, 20, 14), (-104, 704, 24, 12), (-110, 706, 26, 5)], 'corteza', w, n=7)
musgo = lambda S, M, r: np.where(((M[:, 1] < -.2) & (ruido(S, (70, 50, 70), 9) > .62))[:, None], tinte(r.random(len(S)), '5d7a34', '7a9644'), corteza(S, M, r))
terminar('tocon_vivo' if VIVO else 'tocon', None, ESCALA, SUELO, {'corteza': musgo, 'corte': corte, 'negro': liso('150d08', '1c120b'), 'hoja': lambda S, M, r: tinte(np.clip(.5 + .5 * ruido(S, (18, 18, 18), 2), 0, 1), '3f7a2c', '62a53c', '8cc858')}, corte={'corteza': .55, 'hoja': .8}, borde={'hoja': .4, 'negro': .2, 'corte': .4}, tonos=18)
