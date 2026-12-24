"""El morador del pantano, medido sobre la lámina de Edu. Uso: python3 herramientas/jefes/morador.py  (después, hornear_jefe.gd -- morador)"""
from carne import *

lam = Lamina(FLOW + 'morador-pantano-4-vistas.png', (62, 560, 314), (598, 975, 735), (1005, 1495, 1246)); SUELO = 1070.; ESCALA = 1.85 / 905
HUESOS += [('cadera', -1, (0, 610, -20)), ('vientre', 0, (0, 540, -30)), ('pecho', 1, (0, 450, -35)), ('cuello', 2, (0, 275, 40)), ('cabeza', 3, (0, 245, 110))]
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'clavicula_{l}', 'pecho', (50 * s, 310, 0)); hueso(f'brazo_{l}', f'clavicula_{l}', (122 * s, 325, 0)); hueso(f'antebrazo_{l}', f'brazo_{l}', (182 * s, 545, 42)); hueso(f'mano_{l}', f'antebrazo_{l}', (206 * s, 722, 88))
    hueso(f'dedos_{l}', f'mano_{l}', (212 * s, 790, 102)); hueso(f'puntas_{l}', f'dedos_{l}', (212 * s, 850, 108)); hueso(f'pulgar_{l}', f'mano_{l}', (188 * s, 745, 100))
    hueso(f'muslo_{l}', 'cadera', (58 * s, 630, -10)); hueso(f'pierna_{l}', f'muslo_{l}', (88 * s, 812, 14)); hueso(f'pie_{l}', f'pierna_{l}', (98 * s, 1010, -28)); hueso(f'dedos_pie_{l}', f'pie_{l}', (104 * s, 1050, 40))
hueso('pelo', 'cabeza', (0, 250, 160)); hueso('pelo_d', 'cabeza', (-50, 260, 130)); hueso('pelo_i', 'cabeza', (50, 260, 130)); hueso('juncos', 'pecho', (0, 300, -60))
P_ = [('cadera', (0, 610, -20), (86, 52, 56)), ('vientre', [(0, 590, -22, 58), (0, 510, -32, 60)]), ('pecho', (0, 400, -30), (94, 112, 84)), ('pecho', (0, 310, -15), (112, 58, 72)), ('cuello', [(0, 300, 20, 56), (0, 260, 80, 46)]), ('cabeza', (0, 240, 138), (66, 66, 64))]
for s, l in ((-1, 'd'), (1, 'i')):
    P_ += [(f'brazo_{l}', espejo([(116, 325, 0, 48), (150, 440, 22, 36), (182, 545, 42, 31)], s)), (f'antebrazo_{l}', espejo([(182, 545, 42, 31), (198, 640, 66, 27), (206, 722, 88, 26)], s)), (f'mano_{l}', (208 * s, 765, 98), (27, 50, 38)),
           (f'muslo_{l}', espejo([(56, 625, -12, 52), (88, 812, 14, 40)], s)), (f'pierna_{l}', espejo([(88, 812, 14, 38), (94, 900, -10, 32), (98, 1005, -26, 27)], s)), (f'pie_{l}', espejo([(98, 1005, -26, 28), (100, 1048, -20, 26), (104, 1052, 20, 20)], s))]
carne(P_, 16, 'barro', k=30, kp=9)


def lados(s, l):
    for i, (z0, z1, x1, y1) in enumerate(((62, 48, 202, 905), (98, 100, 226, 918), (128, 150, 214, 870))):
        eslabones([(209 * s, 780, z0 + 5, 15), (214 * s, 850, (z0 + z1) / 2, 11)], 'barro', f'dedos_{l}', n=5); eslabones([(214 * s, 846, (z0 + z1) / 2, 11), (x1 * s, y1, z1, 3)], 'barro', f'puntas_{l}', n=5)
    eslabones([(192 * s, 745, 104, 14), (158 * s, 790, 118, 10), (140 * s, 832, 118, 3)], 'barro', f'pulgar_{l}', n=5)
    placa([[(212 * s, 780, 66), (212 * s, 780, 98), (212 * s, 780, 128)], [(214 * s, 850, 58), (217 * s, 836, 98), (215 * s, 845, 138)]], 5, 'telilla', f'dedos_{l}', hacia=(0, 800, 98))
    placa([[(206 * s, 770, 100), (206 * s, 850, 100)], [(178 * s, 772, 112), (180 * s, 815, 110)], [(152 * s, 795, 118), (150 * s, 806, 118)]], 5, 'telilla', f'mano_{l}', hacia=(180 * s, 800, 0))
    for i, (x, z) in enumerate(((70, 95), (98, 130), (128, 100), (150, 55))): eslabones([((96 + i * 4) * s, 1040, 14, 17), (((96 + x) / 2 + 4) * s, 1054, (z + 20) / 2, 11), (x * s, 1066, z, 3)], 'barro', f'dedos_pie_{l}' if i < 3 else f'pie_{l}', n=5)
    # hilos de alga en brazos, cadera y piernas
    for b, t, h in (((190, 560, 40), (204, 660, 30), f'antebrazo_{l}'), ((160, 450, 10), (176, 520, -10), f'brazo_{l}'), ((78, 610, 30), (92, 735, 36), f'muslo_{l}'), ((60, 620, -60), (66, 760, -74), f'muslo_{l}'), ((100, 880, -30), (128, 980, -50), f'pierna_{l}'), ((112, 330, -40), (134, 440, -72), 'pecho')): pua((b[0] * s, *b[1:]), (t[0] * s, *t[1:]), 13, h, clase='alga', ancho=.6)
    # juncos de la espalda
    for x0, x1, y1, z1 in ((38, 128, 100, -70), (62, 176, 150, -80)):
        eslabones([(x0 * s, 330, -78, 7), ((x0 * .4 + x1 * .6) * s, y1 + 100, -88, 5), (x1 * .94 * s, y1 + 50, z1 - 6, 5)], 'alga', 'juncos', n=5); eslabones([(x1 * .90 * s, y1 + 62, z1 - 8, 5), (x1 * .92 * s, y1 + 52, z1 - 8, 14), (x1 * 1.0 * s, y1 - 6, z1, 14), (x1 * 1.02 * s, y1 - 14, z1, 5), (x1 * 1.05 * s, y1 - 30, z1, 2)], 'junco', 'juncos', n=6)
    for t in ((186, 285, -70), (150, 210, -110), (60, 150, -100)): pua((48 * s, 330, -78), (t[0] * s, *t[1:]), 15, 'juncos', clase='alga', ancho=.5)


par(lados)
# la melena de alga: hilos que caen desde la coronilla
rng = np.random.default_rng(4)
carne([('cabeza', (0, 232, 142), (78, 66, 78))], 13, 'alga')
for i, q in enumerate(np.linspace(-2.5, 2.5, 21)):
    x, z = 80 * np.sin(q), 142 + 80 * np.cos(q); fin = 400 + 130 * np.cos(q * .5) ** 2 + rng.uniform(-30, 45); h = 'pelo' if abs(q) < .8 else 'pelo_i' if q > 0 else 'pelo_d'
    eslabones([(x * .72, 205, 142 + (z - 142) * .72, 12), (x, 262, z, 19), (x * 1.02, (262 + fin) / 2, z + 4, 15), (x * .92, fin, z - 2, 2)], 'alga', lambda P, h=h: entre('cabeza', h, 285, 50)(P), n=5)
for s in (-1, 1): eslabones([(29 * s, 276, 216, 4), (29 * s, 276, 224, 14), (29 * s, 276, 232, 11), (29 * s, 276, 236, 3)], 'ojo', 'cabeza', n=8)
for x, y, z, r in ((40, 440, -112, 31), (-58, 525, -88, 31), (18, 590, -74, 20)): eslabones([(x, y, z + 14, r * .8), (x, y, z, r), (x, y, z - 12, r * .8), (x, y, z - 22, r * .3)], 'caracol', 'pecho' if y < 480 else 'vientre' if y < 560 else 'cadera', n=9)
L, a, b = [lam.lab[..., i] for i in range(3)]; verde = (a < 124) & (b > 134); marron = (a > 126) & (b > 130) & (L > 30)
liso = lambda *h: (lambda S, M, r: hexa(*h)[r.integers(0, len(h), len(S))])
aclara = lambda im, k: np.clip(im * k, 0, 255)
terminar('morador', lam, ESCALA, SUELO, {'barro': aclara(lam.capa(marron & (L < 150), 4), 1.25), 'alga': aclara(lam.capa(verde & (L > 40) & (L < 170), 2), 1.2), 'telilla': liso('5d6b4d', '55624a', '69765a'), 'junco': liso('5a3a24', '6b452a', '4c301e'), 'ojo': liso('d8f5d4', 'c4efc2'), 'caracol': liso('8d8a72', '76735c', '5f5c48')}, borde={'alga': .35, 'ojo': .2, 'telilla': .3})
