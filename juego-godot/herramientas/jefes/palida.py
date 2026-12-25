"""La bestia pálida. Uso: python3 herramientas/jefes/palida.py  (después, hornear_jefe.gd -- palida)"""
from carne import *

SUELO = 1000.; ESCALA = .0047
bipedo((0, 815, -22), (0, 765, -20), (0, 680, -5), (0, 610, 30), (0, 585, 55), (84, 655, 0), (134, 728, 6), (146, 800, 62), (46, 835, -18), (76, 890, 34), (74, 965, -8), 22)
for s, l in ((-1, 'd'), (1, 'i')): hueso(f'oreja_{l}', 'cabeza', (34 * s, 518, 50))
hueso('cola', 'cadera', (0, 830, -90))
P_ = [('cadera', (0, 815, -25), (72, 58, 66)), ('vientre', (0, 762, -14), (78, 62, 72)), ('pecho', (0, 680, -8), (88, 62, 66)), ('cuello', [(0, 640, 14, 54), (0, 600, 40, 48)]), ('cabeza', (0, 552, 66), (66, 54, 58)), ('cabeza', (0, 580, 108), (54, 34, 34)), ('cola', (0, 835, -102), (26, 25, 24))]
for s, l in ((-1, 'd'), (1, 'i')):
    P_ += [(f'brazo_{l}', espejo([(82, 655, 0, 36), (134, 728, 6, 25)], s)), (f'antebrazo_{l}', espejo([(134, 728, 6, 25), (144, 770, 34, 27), (146, 800, 62, 21)], s)), (f'mano_{l}', (147 * s, 812, 76), (27, 22, 27)),
           (f'muslo_{l}', espejo([(46, 832, -18, 46), (76, 890, 34, 33)], s)), (f'pierna_{l}', espejo([(76, 890, 34, 31), (74, 965, -8, 22)], s)), (f'pie_{l}', (74 * s, 980, 14), (27, 19, 40)), (f'dedos_pie_{l}', (76 * s, 984, 52), (30, 16, 24))]
carne(P_, 14, 'pelo', k=20, kp=9)


def lados(s, l):
    e = s * 4        # una oreja más caída que la otra
    G = [[(s * (x + q * w), y + e, z - 14 * abs(q)) for q in (-1, -.5, 0, .5, 1)] for x, y, z, w in ((30, 524, 54, 15), (44, 480, 46, 25), (60, 430, 34, 28), (74, 385, 20, 19), (84, 352, 8, 4))]
    placa(G, 15, 'oreja', f'oreja_{l}', hacia=(60 * s, 440, -300))
    # ojos rasgados en cuencas oscuras
    eslabones([(8 * s, 556, 122, 4), (22 * s, 549, 126, 12), (42 * s, 536, 112, 14), (58 * s, 524, 92, 3)], 'negro', 'cabeza', n=7); eslabones([(14 * s, 553, 130, 3), (26 * s, 546, 133, 8), (42 * s, 536, 121, 8), (52 * s, 528, 106, 2)], 'rojo', 'cabeza', n=6)
    carne([('cabeza', (30 * s, 543, 139), (4, 4, 4))], 3, 'pupila')
    pua((4 * s, 546, 128), (66 * s, 508, 92), 11, 'cabeza', n=5, clase='pelo')
    # garras
    for i, (x, z) in enumerate(((124, 92), (141, 104), (159, 102), (174, 86))): eslabones([(x * s, 816, z - 8, 11), ((x + (x - 148) * .3) * s, 836, z + 12, 9)], 'garra', f'dedos_{l}', n=6); eslabones([((x + (x - 148) * .3) * s, 833, z + 11, 9), ((x + (x - 148) * .5) * s, 868, z + 14, 6), ((x + (x - 148) * .5) * s, 896, z - 2, 1.5)], 'garra', f'puntas_{l}', n=6)
    for i in (-1, 0, 1): pua(((76 + i * 17) * s, 986, 68), ((76 + i * 19) * s, 997, 90), 6, f'dedos_pie_{l}', clase='garra')
    for b, t, r, h in (((60, 575, 70), (104, 604, 52), 20, 'cabeza'), ((56, 598, 60), (88, 636, 44), 20, 'cabeza'), ((70, 640, -34), (110, 616, -84), 24, 'pecho'), ((120, 712, -6), (142, 736, -46), 15, f'brazo_{l}')): pua((b[0] * s, *b[1:]), (t[0] * s, *t[1:]), r, h, clase='pelo', ancho=.6)


par(lados)
for y, z, Y, Z in ((612, -20, 580, -72), (656, -62, 640, -118), (705, -68, 706, -122)): pua((0, y, z), (0, Y, Z), 26, 'pecho', clase='pelo', ancho=.6)
# la sonrisa: una raja oscura de oreja a oreja y dos filas de dientes
q = np.linspace(-1, 1, 11); arco = [(62 * v, 594 - 22 * v * v, 100 + 40 * np.sqrt(1 - .86 * v * v), 11 * (1 - .8 * v ** 4)) for v in q]
eslabones(arco, 'negro', 'cabeza', n=7)
for v in np.linspace(-.86, .86, 12):
    x, y, z = 62 * v, 594 - 22 * v * v, 107 + 40 * np.sqrt(1 - .86 * v * v); h = 13 * (1 - .5 * v * v)
    pua((x, y - 10, z), (x, y - 10 + h, z + 1), 5.5, 'cabeza', clase='diente'); pua((x + 5, y + 10, z), (x + 5, y + 10 - h, z + 1), 5, 'cabeza', clase='diente')
carne([('cabeza', (0, 566, 142), (9, 6, 6))], 4, 'rosa')
def pelo(S, M, r):
    c = tinte(np.clip(.66 - .36 * M[:, 1] + .2 * ruido(S, (26, 60, 26), 2), 0, 1), '8f8596', 'bcb2ba', 'd6cdcd', 'e8e1dd')
    m = (S[:, 1] > 610) & (S[:, 1] < 665) & (S[:, 2] > 25) & (ruido(S, (16, 60, 16), 5) > .55); c[m] = hexa('b98a86')[0]; return c     # babas viejas en el pecho
def oreja(S, M, r):
    y = S[:, 1]; eje = np.interp(y, (352, 385, 430, 480, 524), (84, 74, 60, 44, 30)); w = np.interp(y, (352, 385, 430, 480, 524), (0, 10, 17, 15, 7))
    return np.where(((M[:, 2] > .15) & (abs(np.abs(S[:, 0]) - eje) < w))[:, None], tinte(np.clip(.5 + .5 * ruido(S, (8, 60, 8), 3), 0, 1), 'a8565c', 'd98a88'), pelo(S, M, r))
terminar('palida', None, ESCALA, SUELO, {'pelo': pelo, 'oreja': oreja, 'negro': liso('1d0f14', '28131a'), 'rojo': liso('ff2a1c', 'e01a14'), 'pupila': liso('ffe9b8'), 'garra': lambda S, M, r: tinte(np.clip(.5 + .5 * ruido(S, (30, 30, 30), 3), 0, 1), '2c211f', '5d4a42'), 'diente': liso('f2e6c4', 'e3d3a8'), 'rosa': liso('c4666c')}, borde={'negro': .1, 'rojo': 0., 'pupila': 0., 'diente': .25, 'rosa': .2, 'oreja': .5}, tonos=20)
