"""El sudario: una mortaja de pie sin nadie dentro, medida sobre la lámina de Edu. Uso: python3 herramientas/jefes/sudario.py  (después, hornear_jefe.gd -- sudario)"""
from carne import *

lam = Lamina(FLOW + 'sudario-4-vistas.png', (78, 562, 318), (552, 922, 790), (985, 1480, 1236)); SUELO = 1070.; ESCALA = 1.95 / 982
HUESOS += [('cadera', -1, (0, 575, -15)), ('vientre', 0, (0, 520, -20)), ('pecho', 1, (0, 430, -25)), ('cuello', 2, (0, 300, -15)), ('cabeza', 3, (0, 262, -5))]
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'clavicula_{l}', 'pecho', (40 * s, 340, -25)); hueso(f'brazo_{l}', f'clavicula_{l}', (105 * s, 352, -28)); hueso(f'antebrazo_{l}', f'brazo_{l}', (150 * s, 505, -30)); hueso(f'mano_{l}', f'antebrazo_{l}', (204 * s, 655, 22))
    hueso(f'dedos_{l}', f'mano_{l}', (222 * s, 712, 44)); hueso(f'puntas_{l}', f'dedos_{l}', (220 * s, 745, 52)); hueso(f'pulgar_{l}', f'mano_{l}', (196 * s, 690, 44)); hueso(f'manga_{l}', f'antebrazo_{l}', (160 * s, 640, -10))
for n, x, z in (('tela_f', 0, 60), ('tela_e', 0, -90), ('tela_d', -85, -15), ('tela_i', 85, -15)): hueso(n, 'cadera', (x, 610, z)); hueso(n + '2', n, (x * 1.25, 840, z * 1.2))
hueso('cabo', 'cadera', (-10, 590, 82))


def tela(P):
    """De la cintura abajo, cada parte sigue al paño de su lado, y el borde a la segunda mitad."""
    a = np.arctan2(P[:, 0], P[:, 2] + 15); W = np.zeros((len(P), len(HUESOS))); t = paso(P[:, 1], 650, 90); u = paso(P[:, 1], 840, 180)
    for n, c in (('tela_f', 0), ('tela_i', np.pi / 2), ('tela_e', np.pi), ('tela_d', -np.pi / 2)):
        w = np.maximum(np.cos(a - c), 0) ** 2; W[:, ID_de(n)] += w * t * (1 - u); W[:, ID_de(n + '2')] += w * t * u
    return W + fijo(len(P), 'cadera') * (1 - t)[:, None]


tubo([aro(y, 0, rx, 0, zf, zb, n=16, e=.9) for y, rx, zf, zb in ((300, 62, 45, 80), (318, 92, 58, 98), (345, 108, 66, 108), (400, 106, 72, 118), (470, 102, 76, 128), (535, 102, 82, 132), (562, 92, 80, 116))], 'pano', entre('pecho', 'vientre', 500, 50))
g = np.random.default_rng(3); n = 28
A = [aro(y, 0, rx, 0, zf, zb, n=n, e=.92) for y, rx, zf, zb in ((560, 92, 80, 114), (590, 97, 84, 114), (700, 110, 88, 122), (830, 124, 92, 138), (940, 142, 98, 162), (1015, 164, 106, 196), (1060, 196, 122, 228))]
for i, q in enumerate(A):     # pliegues, y el borde a jirones
    k = 1 + (.035 * i / 2) * (np.arange(n) % 2 * 2 - 1); q[:, 0] *= k; q[:, 2] *= k
A[-1][:, 1] -= np.where(np.arange(n) % 2, g.uniform(18, 60, n), 0)
tubo(A + [np.stack([A[-1][:, 0] * .8, A[-1][:, 1] - 26, A[-1][:, 2] * .8], 1)], 'pano', tela)
# ---- capucha: por delante, el hueco
tubo([aro(y, 0, rx, cz, zf, zb, n=14, e=.92) for y, rx, cz, zf, zb in ((88, 14, 20, 28, 40), (96, 40, 15, 62, 60), (125, 58, 10, 88, 78), (165, 66, 5, 88, 72), (215, 72, 0, 82, 70), (262, 78, -8, 70, 76), (300, 80, -14, 66, 74))], 'capucha', entre('cabeza', 'cuello', 285, 24))
pua((0, 130, -50), (0, 143, -92), 26, 'cabeza', clase='capucha')
borde_ = [(50 * np.sin(q), 218 - 92 * np.cos(q), 92 - 22 * (1 - np.cos(q)) / 2 - 8 * abs(np.sin(q)), 8) for q in np.linspace(.0, 2 * np.pi, 17)]
eslabones(borde_, 'filo', 'cabeza', n=5)


def cuerda(y0, y1, rx, zf, zb, h, r=9):
    a = np.linspace(0, 2 * np.pi, 17); eslabones([(rx * np.sin(q), y0 + (y1 - y0) * (1 + np.cos(q)) / 2, (zf if np.cos(q) > 0 else zb) * np.cos(q), r) for q in a], 'cuerda', h, n=6)


cuerda(286, 336, 88, 64, 92, 'cuello'); cuerda(562, 574, 96, 86, 118, 'cadera')
eslabones([(0, 336, 62, 8), (0, 338, 72, 16), (0, 344, 78, 8)], 'cuerda', 'cuello', n=6); eslabones([(-2, 340, 76, 7), (-14, 390, 82, 6), (-22, 418, 84, 10), (-24, 432, 82, 4)], 'cuerda', 'pecho', n=5)
eslabones([(-6, 570, 82, 8), (-6, 572, 92, 16), (-6, 578, 98, 7)], 'cuerda', 'cadera', n=6); eslabones([(-8, 580, 94, 7), (-20, 650, 98, 6), (-24, 676, 98, 10), (-24, 692, 96, 4)], 'cuerda', 'cabo', n=5)


def lados(s, l):
    b, a, m = f'brazo_{l}', f'antebrazo_{l}', f'manga_{l}'; S = lambda q: q * [s, 1, 1]
    def w(P): t = paso(P[:, 1], 505, 60)[:, None]; u = paso(P[:, 1], 660, 70)[:, None]; return (fijo(len(P), b) * (1 - t) + fijo(len(P), a) * t) * (1 - u) + fijo(len(P), m) * u
    tubo([S(aro(y, cx, rx, cz, rz, rz, n=12)) for y, cx, rx, cz, rz in ((318, 82, 18, -28, 30), (335, 98, 34, -28, 48), (420, 122, 40, -30, 56), (505, 146, 46, -26, 60), (590, 164, 54, -14, 64), (645, 168, 54, -6, 66), (720, 152, 38, -14, 56), (800, 148, 24, -26, 36), (872, 152, 3, -40, 4))], 'pano', w)
    tubo([S(aro(y, cx, rx, cz, rz, rz, n=10)) for y, cx, rx, cz, rz in ((628, 188, 26, 20, 36), (640, 192, 32, 18, 44), (690, 180, 22, 6, 36), (740, 166, 6, -8, 16))], 'hueco', w)
    M = f'mano_{l}'; eslabones([(190 * s, 610, 10, 13), (204 * s, 655, 22, 13), (212 * s, 684, 34, 20), (222 * s, 712, 44, 17)], 'garra', M, n=6)
    for i, z in enumerate((26, 42, 58, 70)):
        eslabones([(221 * s, 706, z, 7.5), (228 * s, 726, z + 3, 5.5), (223 * s, 747, z + 5, 6.5)], 'garra', f'dedos_{l}', n=5); eslabones([(223 * s, 745, z + 5, 6), (212 * s, 768, z + 6, 5), (198 * s, 780 - i * 3, z + 6, 2)], 'garra', f'puntas_{l}', n=5)
    eslabones([(204 * s, 684, 46, 8), (190 * s, 706, 58, 6), (184 * s, 732, 62, 2)], 'garra', f'pulgar_{l}', n=5)


par(lados)
L, a, b = [lam.lab[..., i] for i in range(3)]; soga = (a > 131) & (b > 146) & (L < 165)
liso = lambda *h: (lambda S, M, r: hexa(*h)[r.integers(0, len(h), len(S))])
T_ = lam.capa((L > 88) & ~soga, 4)
def capucha(S, M, rng):
    v, ve = proyectar(lam, T_, S, M, 10., 4.); c = np.where(ve[:, None], v, hexa('bdb8ad'))
    c[(M[:, 2] > .05) & (S[:, 2] > 8) & ((S[:, 0] / 47) ** 2 + ((S[:, 1] - 218) / 88) ** 2 < 1)] = (6, 6, 14); return c
def soga_(S, M, rng): c = hexa('3a2413', '6e4a22', '8f662f', '5a3a1c'); return c[(np.floor((S[:, 0] + S[:, 1] * .7 + S[:, 2]) / 7) % 4).astype(int)]
terminar('sudario', lam, ESCALA, SUELO, {'pano': T_, 'capucha': capucha, 'filo': liso('d9d3c4', 'c9c4b8'), 'cuerda': soga_, 'hueco': liso('0b0c18', '141627'), 'garra': liso('8d93a0', '7a808e', 'a4a9b3')}, borde={'cuerda': .5, 'filo': .4, 'garra': .5, 'hueco': .2}, corte={'pano': .3})
