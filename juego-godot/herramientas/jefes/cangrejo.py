"""El cangrejo de cristal, medido sobre la lámina de Edu. Uso: python3 herramientas/jefes/cangrejo.py  (después, hornear_jefe.gd -- cangrejo)"""
from carne import *

lam = Lamina(FLOW + 'cangrejo-cristal-4-vistas.png', (25, 490, 257), (518, 1032, 700), (1050, 1508, 1279)); SUELO = 775.; ESCALA = .0030
HUESOS += [('cuerpo', -1, (0, 620, 0)), ('ojo_d', 0, (-64, 570, 165)), ('ojo_i', 0, (64, 570, 165)), ('cristales', 0, (0, 550, -35))]
for s, l in ((-1, 'd'), (1, 'i')):
    hueso(f'brazo_{l}', 'cuerpo', (112 * s, 640, 95)); hueso(f'pinza_{l}', f'brazo_{l}', (138 * s, 665, 165)); hueso(f'dedo_{l}', f'pinza_{l}', (112 * s, 700, 235))
    for i, (z, x, zf) in enumerate(((60, 178, 82), (-25, 212, -40), (-105, 186, -168))): hueso(f'pata{i}_{l}', 'cuerpo', (118 * s, 640, z)); hueso(f'garra{i}_{l}', f'pata{i}_{l}', ((x - 14) * s, 668, z * .5 + zf * .5))
# ---- caparazón: arriba, roca a bultos; abajo, la panza
g = np.random.default_rng(2); n = 22
CAP = [(503, 40, 40, 95), (512, 92, 90, 118), (535, 130, 130, 142), (565, 168, 165, 162), (590, 190, 182, 178), (606, 193, 184, 184), (618, 178, 168, 172), (640, 128, 120, 135), (690, 92, 75, 95), (700, 50, 40, 50)]
A = []
for y, rx, zf, zb in CAP:
    q = aro(y, 0, rx, 0, zf, zb, n=n, e=1.); k = 1 + (g.uniform(-.055, .055, n) if y < 620 else 0); q[:, 0] *= k; q[:, 2] *= k; q[:, 1] += (g.uniform(-7, 7, n) if 505 < y < 600 else 0) + np.clip(-q[:, 2], 0, 200) * .10 * (y < 620); A.append(q)
tubo(A, 'roca', 'cuerpo')


def lados(s, l):
    k = 1. if s < 0 else .86
    # ojos
    eslabones([(62 * s, 585, 150, 17), (64 * s, 572, 168, 18), (64 * s, 562, 176, 14)], 'junta', 'cuerpo', n=7); eslabones([(64 * s, 572, 172, 11), (64 * s, 545, 182, 14), (64 * s, 515, 184, 16), (64 * s, 500, 182, 6)], 'roca', f'ojo_{l}', n=7)
    eslabones([(65 * s, 556, 192, 5), (65 * s, 545, 194, 13), (65 * s, 520, 195, 13), (65 * s, 508, 192, 5)], 'negro', f'ojo_{l}', n=7); eslabones([(68 * s, 524, 205, 2), (68 * s, 520, 208, 5), (68 * s, 515, 206, 2)], 'brillo', f'ojo_{l}', n=5)
    # brazo y pinza
    b, p, d = f'brazo_{l}', f'pinza_{l}', f'dedo_{l}'
    eslabones([(98 * s, 640, 70, 30), (116 * s, 645, 110, 42), (130 * s, 655, 148, 38)], 'piedra', b, n=8); eslabones([(128 * s, 655, 146, 41), (133 * s, 660, 162, 41)], 'junta', b, n=8)
    O = A3(138 * s, 665, 165); e = lambda q: [(*(O + (A3(x * s, y, z) - O) * k), r * k) for x, y, z, r in q]
    eslabones(e([(138, 665, 158, 36), (140, 672, 185, 56), (138, 680, 225, 60), (130, 678, 256, 48), (124, 672, 272, 30)]), 'piedra', p, n=9)
    eslabones(e([(134, 650, 235, 34), (122, 632, 275, 30), (104, 634, 312, 20), (84, 654, 334, 4)]), 'piedra', p, n=7); eslabones(e([(126, 700, 230, 32), (112, 720, 272, 28), (94, 716, 306, 17), (80, 696, 324, 4)]), 'piedra', d, n=7)
    for z, x in ((282, 106), (298, 98), (312, 92)): (lambda q: (pua(q[0][:3], q[1][:3], 6 * k, p, clase='piedra'), pua(q[2][:3], q[3][:3], 6 * k, d, clase='piedra')))(e([(x, 652, z, 0), (x - 4, 670, z + 2, 0), (x, 706, z - 4, 0), (x - 4, 688, z, 0)]))
    # patas
    for i, (z, x, zf) in enumerate(((60, 178, 82), (-25, 212, -40), (-105, 186, -168))):
        zm = (z + zf) / 2; h, c = f'pata{i}_{l}', f'garra{i}_{l}'; sube = (642, 632, 634)[i]
        eslabones([(100 * s, 648, z, 20), (128 * s, sube, z, 27), ((x - 18) * s, 660, zm, 24)], 'piedra', h, n=7); eslabones([(104 * s, 646, z, 24), (114 * s, 641, z, 27), (122 * s, 638, z, 27)], 'junta', h, n=7)
        eslabones([((x - 20) * s, 660, zm, 25), ((x - 12) * s, 672, zm + (zf - zm) * .15, 25)], 'junta', h, n=7); eslabones([((x - 14) * s, 668, zm, 21), ((x + 2) * s, 712, zf * .7 + zm * .3, 21), (x * s, 773, zf, 3)], 'piedra', c, n=6)


par(lados)


def cristal(b, t, r):
    b, t = A3(*b), A3(*t); u, v = base_de(t - b); R = lambda q, k: b + (t - b) * q + (np.cos(np.arange(6) * np.pi / 3)[:, None] * u + np.sin(np.arange(6) * np.pi / 3)[:, None] * v) * k
    tubo([R(0, r * .8), R(.62, r), R(1, .6)], 'cristal', 'cristales')


for q in (((0, 545, -5), (3, 380, -80), 35), ((-45, 540, -15), (-92, 422, -50), 27), ((48, 540, -20), (95, 426, -62), 27), ((0, 548, -95), (0, 470, -150), 25), ((-8, 530, 35), (-14, 440, 30), 22), ((30, 525, 40), (40, 455, 45), 17), ((-80, 555, -30), (-128, 492, -62), 19), ((80, 555, -35), (128, 484, -70), 20),
          ((-50, 555, -95), (-78, 505, -145), 19), ((50, 555, -95), (82, 508, -140), 19), ((5, 520, 65), (8, 462, 92), 15), ((-35, 530, 55), (-46, 486, 74), 13), ((62, 545, 15), (84, 498, 24), 13)): cristal(*q)
L, a, b = [lam.lab[..., i] for i in range(3)]; gris = (b > 116) & (b < 138) & (a < 134) & (L > 34) & (L < 150)
def cristales(S, M, rng):
    c = hexa('4a4f9e', '6476c4', '7fa3da', '9cc8ea', 'c3e6f6'); luz = M @ [-.45, -.75, .35]; return c[np.clip(np.round((luz + .8) * 2.2 + rng.normal(0, .22, len(S))), 0, 4).astype(int)]
liso = lambda *h: (lambda S, M, r: hexa(*h)[r.integers(0, len(h), len(S))])
R_ = np.clip(lam.capa(gris, 4) * 1.15, 0, 255)
terminar('cangrejo', lam, ESCALA, SUELO, {'roca': R_, 'piedra': R_, 'cristal': cristales, 'junta': liso('a4542a', 'b9632f', '8a4323'), 'negro': liso('0a0a10'), 'brillo': liso('ffffff')}, corte={'roca': .75, 'piedra': .55, 'cristal': .95}, borde={'junta': .5, 'negro': .3, 'brillo': 0., 'cristal': .6})
