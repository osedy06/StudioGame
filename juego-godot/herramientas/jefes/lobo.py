"""El lobo, de carne lisa y mechones, medido sobre la lámina de Edu. Uso: python3 herramientas/jefes/lobo.py  (después, hornear_jefe.gd -- lobo)"""
from carne import *

lam = Lamina(FLOW + 'lobo-4-vistas.png', (50, 325, 190), (326, 1110, 690), (1130, 1400, 1268)); SUELO = 975.; ESCALA = .00175
HUESOS += [('cadera', -1, (0, 520, -150)), ('vientre', 0, (0, 510, -40)), ('pecho', 1, (0, 520, 90)), ('cuello', 2, (0, 450, 165)), ('cabeza', 3, (0, 335, 255)), ('boca', 4, (0, 392, 285)), ('cola1', 0, (0, 500, -215)), ('cola2', 6, (0, 610, -270)), ('cola3', 7, (0, 710, -325))]
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'oreja_{l}', 'cabeza', (52 * s, 262, 238))
    hueso(f'brazo_{l}', 'pecho', (60 * s, 590, 128)); hueso(f'antebrazo_{l}', f'brazo_{l}', (62 * s, 705, 112)); hueso(f'mano_{l}', f'antebrazo_{l}', (60 * s, 905, 132))
    hueso(f'muslo_{l}', 'cadera', (58 * s, 575, -145)); hueso(f'pierna_{l}', f'muslo_{l}', (72 * s, 705, -95)); hueso(f'pie_{l}', f'pierna_{l}', (74 * s, 805, -205))

P_ = [('cadera', [(0, 535, -150, 82), (0, 520, -90, 78)]), ('vientre', [(0, 520, -90, 78), (0, 520, 20, 74)]), ('pecho', (0, 545, 90), (92, 112, 100)), ('pecho', (0, 600, 105), (62, 74, 70)),
      ('cuello', [(0, 495, 130, 88), (0, 400, 190, 80)]), ('cabeza', (0, 325, 240), (72, 72, 66)), ('cabeza', [(0, 350, 285, 44), (0, 362, 345, 27), (0, 372, 378, 21)])]
for s, l in ((-1, 'd'), (1, 'i')):
    P_ += [(f'brazo_{l}', espejo([(58, 570, 125, 46), (62, 705, 112, 34)], s)), (f'antebrazo_{l}', espejo([(62, 705, 112, 31), (60, 800, 124, 25), (60, 905, 130, 24)], s)), (f'mano_{l}', espejo([(60, 912, 134, 25), (60, 952, 142, 22)], s)), (f'mano_{l}', (60 * s, 955, 158), (31, 19, 36)),
           (f'muslo_{l}', espejo([(48, 560, -140, 66), (72, 705, -100, 40)], s)), (f'pierna_{l}', espejo([(72, 700, -100, 38), (74, 800, -198, 22)], s)), (f'pie_{l}', espejo([(74, 805, -203, 22), (76, 900, -182, 20), (76, 945, -165, 23)], s)), (f'pie_{l}', (76 * s, 955, -140), (32, 19, 44))]
carne(P_, 15, k=26, kp=8)
carne([('boca', [(0, 392, 290, 24), (0, 400, 335, 15), (0, 402, 358, 11)])], 8, k=8)
eslabones([(0, 350, 380, 6), (0, 352, 390, 15), (0, 366, 398, 14), (0, 376, 392, 5)], 'negro', 'cabeza', n=6)
eslabones([(0, 505, -205, 34), (0, 555, -245, 46), (0, 610, -272, 52), (0, 670, -300, 48), (0, 730, -335, 32), (0, 788, -374, 3)], 'carne', lambda P: (lambda a, b: fijo(len(P), 'cola1') * (1 - a) + fijo(len(P), 'cola2') * a * (1 - b) + fijo(len(P), 'cola3') * a * b)(paso(P[:, 1], 605, 70)[:, None], paso(P[:, 1], 705, 60)[:, None]), n=8)


def lados(s, l):
    o = A3(52 * s, 262, 238); placa([[o + [(q * w) * 1., dy, dz - 10 * abs(q)] for q in (-1, 0, 1)] for w, dy, dz in ((34, 6, 8), (28, -40, 2), (17, -72, -2), (3, -90, -2))], 12, 'carne', f'oreja_{l}', hacia=(52 * s, 230, 100))
    m = lambda b, t, r, h: pua((b[0] * s, *b[1:]), (t[0] * s, *t[1:]), r, h, n=4, clase='carne', ancho=.6)
    # mejillas, melena, pecho, codos y corvas
    for b, t, r in (((62, 330, 235), (110, 352, 205), 24), ((60, 365, 240), (106, 400, 205), 24), ((50, 390, 240), (80, 440, 215), 22)): m(b, t, r, 'cabeza')
    for b, t, r in (((30, 330, 180), (38, 285, 96), 34), ((60, 370, 170), (108, 340, 96), 34), ((62, 420, 150), (118, 420, 70), 36), ((66, 470, 140), (114, 490, 60), 36), ((30, 385, 150), (34, 365, 50), 34), ((28, 430, 120), (30, 425, 10), 32), ((40, 440, 235), (62, 520, 262), 30), ((58, 460, 200), (96, 555, 180), 34)): m(b, t, r, 'cuello')
    for b, t, r in (((26, 500, 215), (28, 600, 228), 32), ((44, 560, 190), (50, 655, 200), 30)): m(b, t, r, 'pecho')
    m((60, 680, 96), (62, 752, 66), 20, f'brazo_{l}'); m((62, 640, -165), (66, 700, -215), 28, f'muslo_{l}')
    for z, h, dz in ((0, f'mano_{l}', 178), (1, f'pie_{l}', -108)):
        for i in range(4): pua(((42 + i * 13) * s + (14 * s if z else 0), 960, dz + (0, 8, 8, 0)[i]), ((42 + i * 13) * s + (14 * s if z else 0), 972, dz + 24), 6, h, clase='negro')


par(lados)
for x, y, z, X, Y, Z in ((0, 290, 185, 0, 235, 110), (0, 335, 160, 0, 300, 70), (0, 395, 125, 0, 395, 20)): pua((x, y, z), (X, Y, Z), 36, 'cuello', clase='carne', ancho=.6)
for s in (-1, 1):
    for y, z, Y, Z, h in ((570, -255, 650, -330, 'cola2'), (640, -285, 730, -355, 'cola2'), (560, -225, 660, -215, 'cola1'), (660, -280, 760, -300, 'cola3')): pua((26 * s, y, z), (44 * s, Y, Z), 26, h, clase='carne', ancho=.6)
B = lam.capa(np.ones(lam.fig.shape, bool), 5)
terminar('lobo', lam, ESCALA, SUELO, {'carne': B, 'negro': lambda S, M, r: np.tile(hexa('23232b'), (len(S), 1))}, borde={'carne': .75, 'negro': .3})
