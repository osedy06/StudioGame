"""El murciélago, medido sobre la lámina de Edu. Uso: python3 herramientas/jefes/murcielago.py  (después, hornear_jefe.gd -- murcielago)"""
from carne import *

lam = Lamina(FLOW + 'murcielago-4-vistas.png', (4, 590, 309), (700, 905, 815), (922, 1502, 1216)); SUELO = 760.; ESCALA = .0020
HUESOS += [('cuerpo', -1, (0, 640, -10)), ('cabeza', 0, (0, 585, 5)), ('oreja_d', 1, (-52, 480, 0)), ('oreja_i', 1, (52, 480, 0))]
for s, l in ((-1, 'd'), (1, 'i')): hueso(f'ala_{l}', 'cuerpo', (78 * s, 585, -14)); hueso(f'punta_{l}', f'ala_{l}', (140 * s, 520, -14)); hueso(f'pata_{l}', 'cuerpo', (42 * s, 715, 5))
carne([('cuerpo', (0, 655, -12), (88, 82, 74)), ('cuerpo', (0, 610, 10), (66, 40, 60)), ('cabeza', (0, 535, 8), (78, 66, 70)), ('cabeza', (0, 552, 66), (24, 20, 22)), ('cola', (0, 700, -78), (30, 26, 20)) if 0 else ('cuerpo', (0, 700, -78), (32, 24, 26))], 9, k=22, kp=9)
def lados(s, l):
    placa([[(x0 * s, y0, z0), (x1 * s, y0 + 4, z0 - 14), (x2 * s, y0 + 10, z0)] for x0, x1, x2, y0, z0 in ((30, 58, 90, 512, 4), (28, 66, 102, 475, 0), (48, 76, 103, 435, -6), (74, 88, 98, 405, -10), (86, 89, 92, 394, -12))], 11, 'piel', f'oreja_{l}', hacia=(60 * s, 450, -200))
    for b, t in (((66, 560, 6), (96, 585, 6)), ((70, 530, 0), (92, 545, -4)), ((58, 580, 30), (74, 606, 34))): pua((b[0] * s, *b[1:]), (t[0] * s, *t[1:]), 15, 'cabeza', clase='piel')
    pua((14 * s, 578, 78), (15 * s, 594, 78), 5, 'cabeza', clase='hueso')
    # ala: la membrana sale entera de la lámina, y los dedos van encima
    arriba = np.array([(76, 582), (112, 580), (139, 492), (180, 488), (236, 508), (290, 548)], float); abajo = np.array([(80, 712), (112, 690), (150, 645), (182, 672), (232, 604), (292, 552)], float)
    w = lambda P: (lambda t: fijo(len(P), 'cuerpo') * t[0] + fijo(len(P), f'ala_{l}') * (1 - t[0]) * (1 - t[1]) + fijo(len(P), f'punta_{l}') * t[1])((1 - paso(np.abs(P[:, 0]), 84, 18)[:, None], paso(np.abs(P[:, 0]), 146, 40)[:, None]))
    placa([[(p[0] * s, p[1], -14 - 16 * np.sin(u * np.pi) * (i > 0) - 6 * (i % 2)) for i, p in enumerate(arriba + (abajo - arriba) * u)] for u in (0, .33, .66, 1)], 4, 'ala', w, hacia=(150 * s, 580, -200))
    for q in ([(74, 588, 10), (128, 578, 9), (139, 500, 8), (138, 470, 3)], [(140, 492, 7), (190, 487, 6), (290, 546, 2)], [(142, 496, 6), (176, 580, 5), (183, 668, 2)], [(142, 494, 6), (205, 540, 5), (232, 602, 2)]): eslabones([(x * s, y, -12, r) for x, y, r in q], 'ala', w, n=5)
    p = f'pata_{l}'; eslabones([(40 * s, 712, 0, 18), (42 * s, 742, 8, 16), (44 * s, 750, 30, 11)], 'piel', p, n=6)
    for i in range(3): pua(((30 + i * 14) * s, 750, 34), ((28 + i * 16) * s, 759, 52), 6, p, clase='hueso')


par(lados)
for x in (-14, 0, 14): pua((x, 474, 8), (x * 1.4, 452 - (6 if x == 0 else 0), 14), 10, 'cabeza', clase='piel')
L, a, b = [lam.lab[..., i] for i in range(3)]; lado = np.mgrid[:L.shape[0], :L.shape[1]][1]; lado = (lado > 700) & (lado < 905)
B = lam.capa(~(lado & ((b > 126) | (L > 120)) & (lam.im[..., 0] > 90)) , 4)     # los ojos salen solo de la vista de frente
V = lam.capa((L > 50) & (b < 122) & ~((L > 95) & (a > 150) & (b > 128)), 3)
terminar('murcielago', lam, ESCALA, SUELO, {'carne': B, 'piel': B, 'ala': (V, 'fe'), 'hueso': lambda S, M, r: np.tile(hexa('e9dfe2'), (len(S), 1))}, borde={'ala': .5, 'hueso': .3})
