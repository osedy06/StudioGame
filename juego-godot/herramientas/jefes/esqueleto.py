"""El esqueleto, hueso a hueso, medido sobre la lámina de Edu. Uso: python3 herramientas/jefes/esqueleto.py  (después, hornear_jefe.gd -- esqueleto)"""
from carne import *

lam = Lamina(FLOW + 'esqueleto-4-vistas.png', (40, 465, 262), (500, 702, 595), (755, 1150, 950)); SUELO = 1030.; ESCALA = 1.8 / 898
HUESOS += [('cadera', -1, (0, 585, 0)), ('vientre', 0, (0, 545, 0)), ('pecho', 1, (0, 490, -8)), ('cuello', 2, (0, 345, -12)), ('cabeza', 3, (0, 285, -2))]
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'clavicula_{l}', 'pecho', (18 * s, 352, 20)); hueso(f'brazo_{l}', f'clavicula_{l}', (117 * s, 368, -14)); hueso(f'antebrazo_{l}', f'brazo_{l}', (153 * s, 528, -24)); hueso(f'mano_{l}', f'antebrazo_{l}', (167 * s, 652, 14))
    hueso(f'dedos_{l}', f'mano_{l}', (170 * s, 694, 24)); hueso(f'puntas_{l}', f'dedos_{l}', (168 * s, 718, 26)); hueso(f'pulgar_{l}', f'mano_{l}', (150 * s, 668, 28))
    hueso(f'muslo_{l}', 'cadera', (62 * s, 612, 0)); hueso(f'pierna_{l}', f'muslo_{l}', (78 * s, 842, 8)); hueso(f'pie_{l}', f'pierna_{l}', (82 * s, 978, -10)); hueso(f'dedos_pie_{l}', f'pie_{l}', (88 * s, 1016, 48))
hueso('faldar_f', 'cadera', (0, 610, 55)); hueso('faldar_e', 'cadera', (0, 610, -55)); hueso('espada', 'mano_d', (-168, 694, 20)); hueso('escudo', 'mano_i', (185, 690, 14))
J = {h[0]: A3(*h[2]) for h in HUESOS}

# ---- cráneo
tubo([aro(y, 0, rx, 8, zf, zb, n=12, e=.9) for y, rx, zf, zb in ((132, 26, 30, 30), (142, 48, 52, 50), (165, 66, 72, 68), (200, 73, 82, 78), (235, 71, 84, 74), (258, 58, 80, 58), (272, 40, 60, 40))], 'craneo', 'cabeza')
tubo([aro(y, 0, rx, 50, zf, zb, n=10, e=.8) for y, rx, zf, zb in ((205, 60, 44, 20), (235, 66, 49, 25), (262, 60, 47, 30), (285, 52, 48, 26), (305, 50, 47, 24), (324, 42, 42, 20))], 'craneo', 'cabeza')
# ---- columna
eslabones([(0, y, z, r) for y, z, r in ((268, -8, 15), (300, -14, 17), (330, -18, 17), (365, -30, 17), (420, -36, 17), (480, -30, 17), (520, -12, 17), (545, -4, 18), (590, -2, 20))], 'hueso', lambda P: entre('cuello', 'pecho', 345, 30)(P) * (P[:, 1] < 440)[:, None] + entre('pecho', 'vientre', 530, 24)(P) * ((P[:, 1] >= 440) & (P[:, 1] < 560))[:, None] + fijo(len(P), 'cadera') * (P[:, 1] >= 560)[:, None], n=6)
for y, z, h in ((288, -13, 'cuello'), (316, -17, 'cuello'), (536, -8, 'vientre'), (560, -4, 'cadera')): tubo([aro(y - 5, 0, 24, z, 20, 22, n=8), aro(y + 5, 0, 24, z, 20, 22, n=8)], 'hueso', h)


# ---- costillas, clavículas y omóplatos
def torso(s, l):
    for i, (rx, yb, yf, zf) in enumerate(((66, 364, 376, 60), (84, 382, 402, 74), (94, 402, 428, 82), (98, 424, 454, 86), (98, 448, 482, 84), (92, 472, 512, 70))):
        a = np.linspace(.12, 1. if i < 4 else .86, 8); e = []
        for u in a:
            q = u * np.pi; x = rx * np.sin(q) ** .75 + (8 if u > .5 else 6); z = -np.cos(q) * (zf + 32) / 2 + (zf - 32) / 2; e.append((x * s, yb + (yf - yb) * u + 14 * np.sin(q), z, 8.2 - 1.5 * u))
        eslabones(e, 'hueso', 'pecho', n=5)
    eslabones([(14 * s, 356, 48, 8), (55 * s, 346, 34, 8), (108 * s, 352, -6, 10)], 'hueso', f'clavicula_{l}', n=5)
    placa([[(x * s, y, z) for x, z in ((26, -44), (56, -48), (86, -36))] for y in (372, 420)] + [[(x * s, 462, z) for x, z in ((40, -44), (54, -46), (66, -42))]], 7, 'hueso', 'pecho', hacia=(0, 420, 0))


par(torso)
placa([[(x, y, z + 3) for x in (-w, 0, w)] for y, w, z in ((358, 20, 52), (385, 17, 68), (430, 14, 82), (462, 9, 86))], 10, 'hueso', 'pecho', hacia=(0, 400, 0))


# ---- brazos
def brazo(s, l):
    b, a, m = f'brazo_{l}', f'antebrazo_{l}', f'mano_{l}'; h, c, w = J[b], J[a], J[m]; E = lambda t, r, p, q: (*(p + (q - p) * t), r)
    eslabones([E(-.05, 12, h, c), E(.03, 22, h, c), E(.13, 19, h, c), E(.22, 12, h, c), E(.75, 11.5, h, c), E(.9, 18, h, c), E(1.02, 18, h, c)], 'hueso', b, n=6)
    if s < 0: eslabones([E(.02, 17, c, w), E(.1, 25, c, w), E(.5, 25, c, w), E(.9, 21, c, w), E(1., 14, c, w)], 'venda', a, n=8)
    else:
        for dx, r in ((-9, 8), (9, 7)): eslabones([(*(c + (w - c) * t + [dx * (.4 if t in (0, 1) else 1), 0, 0]), q) for t, q in ((0, r + 6), (.12, r + 3), (.25, r), (.8, r), (1, r + 4))], 'hueso', a, n=5)
    eslabones([(*(w + [0, -6, 0]), 12), (*(w + [1 * s, 18, 5]), 19), (*(w + [2 * s, 40, 10]), 17)], 'hueso', m, n=6)
    for i, z in enumerate((-2, 13, 28, 41)):
        r = 6.2; y = (0, 4, 3, -6)[i]
        eslabones([(170 * s, 688, z, r), (171 * s, 706, z + 1, r * .8), (168 * s, 720 + y * .5, z + 1, r)], 'hueso', f'dedos_{l}', n=5); eslabones([(168 * s, 718 + y * .5, z + 1, r * .95), (163 * s, 734 + y, z + 1, r * .8), (157 * s, 745 + y, z + 1, 2)], 'hueso', f'puntas_{l}', n=5)
    eslabones([(158 * s, 666, 24, 7), (144 * s, 684, 38, 6), (139 * s, 704, 40, 3)], 'hueso', f'pulgar_{l}', n=5)


par(brazo)
# hombrera del lado izquierdo, y su correa
hombro = lambda P: fijo(len(P), 'brazo_i') * .55 + fijo(len(P), 'clavicula_i') * .45
tubo([aro(y, cx, rx, -14, rz, rz, n=12) for y, cx, rx, rz in ((312, 104, 12, 14), (320, 106, 32, 36), (342, 112, 48, 54), (372, 118, 54, 62), (402, 122, 56, 65), (408, 126, 63, 70), (434, 130, 60, 66), (430, 128, 50, 56))], 'metal', hombro)
placa([[((70 - 8 * u + 10 * abs(q)) * 1., 398 - (104 - 60 * abs(q) ** 1.4) * u, -14 + 56 * q * (1 - .2 * u)) for q in (-1, -.5, 0, .5, 1)] for u in (0, .5, 1)], 8, 'metal', hombro, hacia=(-60, 350, -14))
eslabones([(64, 384, 62, 9), (10, 402, 92, 9), (-50, 432, 92, 9), (-104, 452, 20, 9), (-70, 440, -62, 9), (0, 410, -66, 9), (62, 382, -58, 9)], 'cuero', 'pecho', n=4)


# ---- pelvis, faldón y piernas
def pierna(s, l):
    eslabones([(14 * s, 590, -46, 13), (62 * s, 570, -42, 16), (92 * s, 570, 0, 15), (70 * s, 588, 40, 13), (20 * s, 604, 52, 10)], 'hueso', 'cadera', n=6)
    u, k, p, d = f'muslo_{l}', f'pierna_{l}', f'pie_{l}', f'dedos_pie_{l}'; a, b, c = J[u], J[k], J[p]
    eslabones([(*(a + (b - a) * t), r) for t, r in ((0, 22), (.1, 20), (.2, 15), (.78, 15), (.88, 24), (.97, 29), (1.03, 22))], 'hueso', u, n=7)
    eslabones([(78 * s, 836, 34, 4), (78 * s, 842, 38, 12), (78 * s, 852, 34, 4)], 'hueso', k, n=6)
    for dx, r in ((-7, 12), (13, 7)): eslabones([(b[0] + (dx * q) * s + (c - b)[0] * t, b[1] + 12 + (c - b)[1] * .9 * t, b[2] + (c - b)[2] * t, r * g) for t, q, g in ((0, .4, 1.7), (.12, .8, 1.4), (.25, 1, 1), (.8, 1, 1), (1, .5, 1.6))], 'hueso', k, n=6)
    eslabones([(82 * s, 966, -10, 18), (82 * s, 984, -10, 24), (84 * s, 1000, 10, 18), (87 * s, 1012, 44, 14)], 'hueso', p, n=6); eslabones([(82 * s, 992, -20, 14), (82 * s, 1014, -34, 15), (82 * s, 1016, -46, 8)], 'hueso', p, n=6)
    for i in range(4): x = 66 + i * 14; eslabones([((x + 2) * s, 1012, 40, 8), ((x + i * 2) * s, 1018, 62, 7), ((x + 2 + i * 3) * s, 1023, 84 - i * 5, 3)], 'hueso', d, n=5)


par(pierna)
tubo([aro(580, 0, 86, 0, 60, 60, n=16), aro(588, 0, 97, 0, 68, 68, n=16), aro(616, 0, 99, 0, 70, 70, n=16), aro(622, 0, 88, 0, 62, 62, n=16)], 'cuero', 'cadera')
def falda(a0, a1, h, muslo, sem):
    g = np.random.default_rng(sem); F = np.linspace(a0, a1, 9); bajo = np.where(np.arange(9) % 2, 1, 0) * g.uniform(30, 75, 9) + g.uniform(735, 775, 9); G = []
    for u in (0, .3, .65, 1):
        G.append([((96 + 26 * u + (4 * (-1) ** i) * u) * np.sin(q), 604 + (b - 604) * u, (67 + 14 * u) * np.cos(q)) for i, (q, b) in enumerate(zip(F, bajo))])
    def w(P):
        t = np.clip((P[:, 1] - 604) / 90, 0, 1)[:, None]; m = fijo(len(P), h) if muslo is None else fijo(len(P), muslo) * .6 + fijo(len(P), 'cadera') * .4
        return fijo(len(P), 'cadera') * (1 - t) + m * t
    placa(G, 5, 'tela', w, hacia=(0, 680, 0))


falda(-.85, .85, 'faldar_f', None, 1); falda(np.pi - .85, np.pi + .85, 'faldar_e', None, 2); falda(.75, 2.4, '', 'muslo_i', 3); falda(-2.4, -.75, '', 'muslo_d', 4)

# ---- espada (tendida hacia delante) y escudo (mira hacia la izquierda)
E0, K0 = J['espada'], J['escudo']; EJE, PUNO = 1640., 535.; KE = 1.12
def hoja(y, x0, x1, g): z = (y - PUNO) * KE; return E0 + np.array([(0, (x0 - EJE) * KE, z), (-g, (x0 + x1 - 2 * EJE) / 2 * KE, z), (0, (x1 - EJE) * KE, z), (g, (x0 + x1 - 2 * EJE) / 2 * KE, z)])
tubo([hoja(*q) for q in ((604, 1612, 1668, 6), (650, 1614, 1668, 6), (680, 1622, 1667, 6), (700, 1613, 1666, 6), (740, 1614, 1660, 6), (770, 1622, 1662, 5), (800, 1616, 1664, 5), (842, 1614, 1664, 5), (862, 1614, 1645, 4), (893, 1615, 1620, 1))], 'espada', 'espada')
tubo([hoja(582, 1576, 1700, 9), hoja(606, 1576, 1700, 9)], 'espada', 'espada'); eslabones([(*(E0 + [0, 0, (y - PUNO) * KE]), r) for y, r in ((452, 10), (470, 24), (488, 14), (500, 15), (582, 16))], 'espada', 'espada', n=6)
RE = 150.; disco = lambda r, x: K0 + np.array([(x, r * np.cos(q), r * np.sin(q)) for q in np.arange(20) * np.pi / 10])
tubo([disco(RE * .9, 4), disco(RE, 6), disco(RE, 18), disco(RE * .86, 22), disco(RE * .84, 17), disco(RE * .32, 24), disco(RE * .28, 36), disco(RE * .1, 46)], 'escudo', 'escudo')

# ---- color
L, a, b = lam.lab[..., 0], lam.lab[..., 1], lam.lab[..., 2]; claro = (L > 135) & (b > 139) & (a < 142)
def de_espada(S, M, rng): q = (S - E0) / KE; return lam.im[np.clip(q[:, 2] + PUNO, 455, 890).astype(int), np.clip(EJE + q[:, 1] * .9, 1580, 1696).astype(int)].astype(np.float32)
def de_escudo(S, M, rng):
    q = S - K0; r = np.hypot(q[:, 1], q[:, 2]); k = np.minimum(1, RE * .97 / np.maximum(r, 1)) * 153 / RE; c = lam.im[np.clip(615 + q[:, 1] * k, 0, 1151).astype(int), np.clip(1868 + q[:, 2] * k, 0, 2047).astype(int)].astype(np.float32)
    c[M[:, 0] < -.3] *= .55; return c
alto = np.mgrid[:L.shape[0], :L.shape[1]][0]; B = lam.capa((L > 130) | (alto > 200), 4)
terminar('esqueleto', lam, ESCALA, SUELO, {'craneo': B, 'hueso': lam.capa(claro, 3), 'venda': B, 'metal': (lam.capa((L > 62) & (L < 150), 7), 'fe'), 'cuero': lam.capa((L < 120) & (a > 134), 3), 'tela': lam.capa((L < 120) & (a > 134), 3), 'espada': de_espada, 'escudo': de_escudo},
    corte={'metal': .7, 'espada': .8, 'escudo': .8, 'craneo': .4, 'hueso': .2}, borde={'hueso': .55, 'craneo': .8, 'tela': .7, 'espada': .7})
