"""El monstruo del prado, medido sobre su lámina de frente. Uso: python3 herramientas/jefes/disfraz.py  (después, hornear_jefe.gd -- disfraz)"""
from carne import *

V = (120, 1410, 765); lam = Lamina('/mnt/project-files/arte/flow/Critter_hiding_in_monster_costume_008b23f2.jpg', V, V, V); SUELO = 2372.; ESCALA = .0016; rng = np.random.default_rng(3)
FUERA = 700     # quien va dentro se modela por delante, para que su color no manche la tela; CuerpoDisfraz lo pone en su sitio
HUESOS += [('base', -1, (0, 2372, 0)), ('torso', 0, (0, 1900, 0)), ('cabeza', 1, (0, 1330, -20)), ('boca', 2, (0, 1130, -60)), ('raton', 1, (0, 1780, 330 + FUERA)), ('rota', 1, (0, 1720, 330 + FUERA))]
for s, l in ((-1, 'd'), (1, 'i')): hueso(f'manga_{l}', 'torso', (270 * s, 1430, 0)); hueso(f'puno_{l}', f'manga_{l}', (430 * s, 1620, 60)); hueso(f'pie_{l}', 'base', (170 * s, 2330, 320))
a = np.arange(36) * 6.283 / 36
def vuelta(y, rx, rz, onda, fase=0., pico=0.): k = 1 + onda * np.cos(a * 9 + fase); return np.stack([np.sin(a) * rx * k, y + pico * np.where(np.arange(36) % 2, 1, -1) * rng.uniform(.4, 1, 36), np.cos(a) * rz * k], 1)
tubo([vuelta(1290, 170, 160, 0), vuelta(1370, 300, 230, .02), vuelta(1480, 345, 262, .03), vuelta(1650, 350, 285, .04, .3), vuelta(1850, 385, 320, .05, .6), vuelta(2080, 455, 372, .07, .9), vuelta(2300, 545, 440, .09, 1.1, 34)], 'tela', entre('torso', 'base', 1960, 300))
carne([('cabeza', (0, 880, -10), (292, 292, 262)), ('cabeza', (0, 1080, 70), (225, 150, 190))], 34, 'cara', k=60, kp=30)
carne([('boca', (0, 1270, 70), (190, 110, 180))], 30, 'cara'); carne([('cabeza', (0, 1180, 120), (165, 80, 150))], 26, 'negro')
for i, x in enumerate((-150, -98, -48, 4, 54, 104, 152)):
    z = 120 + 145 * np.sqrt(1 - (x / 200) ** 2); pua((x, 1118 + 8 * (i % 2), z), (x * .98, 1202 + 20 * (i % 2), z + 10), 21, 'cabeza', clase='hueso', n=5); pua((x + 22, 1240, z - 8), (x + 22, 1168 - 14 * (i % 2), z + 8), 18, 'boca', clase='hueso', n=5)
pua((-38, 1050, 250), (0, 955, 268), 26, 'cabeza', clase='negro', n=3); pua((38, 1050, 250), (0, 955, 268), 26, 'cabeza', clase='negro', n=3)
def rama(puntos, h='cabeza', c='rama'): eslabones(puntos, c, h, n=7)
def lados(s, l):
    q = lambda *p: espejo(p, s)
    # faroles por ojos
    x = 162; carne([('cabeza', (x * s, 940, 205), (112, 128, 60))], 24, 'negro')
    eslabones([(x * s, 1005, 282, 42), (x * s, 990, 282, 60), (x * s, 965, 282, 66), (x * s, 905, 282, 60), (x * s, 885, 282, 46)], 'luz', 'cabeza', n=9)
    for y0, y1, r0, r1 in ((1000, 1032, 66, 74), (850, 892, 40, 70), (826, 852, 22, 38)): eslabones([(x * s, y0, 282, r0), (x * s, y1, 282, r1)], 'cobre', 'cabeza', n=9)
    for t in range(4): b = t * 1.571 + .785; rama([((x + 66 * np.cos(b)) * s, 1004, 282 + 66 * np.sin(b), 8), ((x + 64 * np.cos(b)) * s, 885, 282 + 64 * np.sin(b), 8)], c='cobre')
    rama([(x * s - 46, 850, 282, 6), (x * s - 34, 780, 270, 6), (x * s, 745, 252, 6), (x * s + 34, 780, 270, 6), (x * s + 46, 850, 282, 6)], c='cobre')
    # cuernos de rama
    rama(q((150, 700, 60, 52), (240, 645, 40, 44), (350, 610, 20, 36), (440, 520, 10, 27), (430, 430, 20, 17), (400, 372, 30, 4))); rama(q((432, 535, 10, 24), (500, 470, -10, 15), (530, 425, -20, 3))); rama(q((335, 618, 20, 27), (440, 640, 50, 20), (520, 628, 70, 13), (565, 585, 80, 3))); rama(q((250, 650, 40, 24), (268, 560, 90, 15), (262, 480, 110, 3))); rama(q((445, 512, 10, 14), (390, 470, -30, 3)))
    # palos y huesos clavados
    for b, t, r in (((255, 860, 60), (440, 740, 40), 17), ((270, 930, 40), (470, 960, 90), 15), ((265, 1040, 60), (420, 1130, 130), 15), ((180, 640, 130), (120, 520, 160), 14), ((230, 1180, 100), (300, 1450, 220), 20), ((180, 1240, 160), (205, 1500, 270), 15)): rama([(b[0] * s, *b[1:], r), ((b[0] + t[0]) / 2 * s + 14, (b[1] + t[1]) / 2 - 12, (b[2] + t[2]) / 2, r * .8), (t[0] * s, *t[1:], 3)])
    for b, t in ((((165, 660, 90), (205, 545, 100)) if s > 0 else ((300, 800, 40), (410, 735, 60))), ((340, 1410, 10), (480, 1170, 0))):
        h = 'cabeza' if b[1] < 1000 else f'manga_{l}'; b, t = A3(b[0] * s, *b[1:]), A3(t[0] * s, *t[1:]); rama([(*b, 15), (*t, 14)], h, 'hueso'); u, _ = base_de(t - b)
        for k in (-1, 1): carne([(h, tuple(t + u * 16 * k), (21, 21, 19))], 9, 'hueso')
    for i in range(4): y = 1330 + i * 62; rama(q((225, y - 30, 190 - i * 10, 14), (350, y - 22, 175, 17), (440 + i * 8, y + 28, 90, 15), (455 + i * 10, y + 75, 10, 4)), f'manga_{l}', 'hueso')
    # mangas, rotas por abajo
    b = np.arange(14) * 6.283 / 14; O = lambda c, r, pico=0.: np.stack([c[0] * s + np.cos(b) * r * s, c[1] + np.sin(b) * r * .45 + pico * np.where(np.arange(14) % 2, 1, -.2), c[2] + np.sin(b) * r * .85], 1)
    m = entre(f'manga_{l}', f'puno_{l}', 1620, 120); tubo([O((235, 1380, 0), 100), O((330, 1440, 15), 135), O((410, 1590, 45), 138), O((455, 1740, 70), 142), O((468, 1850, 80), 150, 60)], 'tela', m); tubo([O((466, 1820, 80), 118), O((468, 1862, 80), 112)], 'negro', f'puno_{l}')
    for x, z in ((430, 110), (470, 130), (505, 90)): rama(q((455, 1800, 80, 17), (x, 1890, z, 13), (x + 8, 1960, z + 26, 3)), f'puno_{l}')
    carne([(f'pie_{l}', (170 * s, 2340, 320), (62, 32, 90))], 16, 'pata')
    for k in (-1, 0, 1): carne([(f'pie_{l}', ((170 + 36 * k) * s, 2350, 405), (17, 17, 26))], 9, 'pata')
par(lados)
# la rotura y quien asoma por ella
z0 = 300 + FUERA; estrella = [(0, 1500), (55, 1600), (190, 1570), (150, 1690), (255, 1720), (150, 1790), (120, 1880), (0, 1830), (-130, 1880), (-150, 1790), (-255, 1720), (-150, 1690), (-190, 1570), (-55, 1600)]
tubo([np.array([(x * k, 1720 + (y - 1720) * k, z0 + dz - abs(x * k) * .22) for x, y in estrella], float) for k, dz in ((.9, -30), (1., 26), (.55, 34))], 'negro', 'rota')
carne([('raton', (0, 1715, 370 + FUERA), (112, 96, 96)), ('raton', (0, 1755, 440 + FUERA), (56, 42, 44))] + [('raton', (62 * s, 1755, 410 + FUERA), (46, 40, 46)) for s in (-1, 1)], 15, 'raton', k=24)
for s in (-1, 1):
    carne([('raton', (90 * s, 1632, 362 + FUERA), (48, 50, 18))], 10, 'raton'); carne([('raton', (90 * s, 1636, 376 + FUERA), (30, 32, 13))], 8, 'orejita'); carne([('raton', (42 * s, 1700, 452 + FUERA), (15, 19, 13))], 7, 'negro'); carne([('raton', (45 * s, 1692, 464 + FUERA), (5, 6, 5))], 4, 'blanco')
    carne([('raton', (82 * s, 1828, 408 + FUERA), (30, 22, 26))], 10, 'pata')
    for k in (-1, 1): pua((50 * s, 1755, 462 + FUERA), (165 * s, 1740 + 24 * k, 450 + FUERA), 3, 'raton', clase='blanco')
carne([('raton', (0, 1738, 484 + FUERA), (12, 8, 8))], 5, 'pata')
L, A, B = [lam.lab[..., i] for i in range(3)]; yy, xx = np.mgrid[:L.shape[0], :L.shape[1]]
raton = (np.abs(xx - 765) < 270) & (yy > 1440) & (yy < 1900); limpio = (A < 145) & (B > 126)
tela = lam.capa(limpio & (yy > 1500) & ~raton & (L > 45) & (L < 118) & (A < 136), 5); faroles = (np.abs(np.abs(xx - 768) - 160) < 95) & (yy > 720) & (yy < 1110)
boca = (np.abs(xx - 765) < 190) & (yy > 1130) & (yy < 1330); cara = lam.capa(limpio & ~faroles & ~boca & (L > 40) & (yy > 640) & (yy < 1420) & (np.abs(xx - 765) < 300), 6)
nuca = lambda S, M, r: tinte(np.clip(.5 + .45 * ruido(S, (90, 90, 90), 7), 0, 1), '4a4030', '6d6148', '8c7f60')
def craneo(S, M, r):
    c = lam.leer(cara, 'f', S[:, 0], S[:, 1]); return np.where((S[:, 2] > 20)[:, None], c * (.75 + .25 * np.clip(M[:, 2:3], 0, 1)) * 1.1, nuca(S, M, r))
terminar('disfraz', lam, ESCALA, SUELO, {'tela': (np.clip(tela * 1.2, 0, 255), 'fe'), 'cara': craneo, 'negro': liso('17110c', '1e160f'), 'hueso': liso('d9cda4', 'c7b98d', 'b8a97d'), 'luz': lambda S, M, r: tinte(np.clip(np.abs(S[:, 1] - 945) / 60 + .15 * ruido(S, (30, 30, 30), 2), 0, 1), 'fff6b0', 'ffd850', 'ff9f26'), 'cobre': liso('8a5230', 'a5673a', '6b3d24'),
    'rama': lambda S, M, r: tinte(np.clip(.5 + .5 * ruido(S, (30, 90, 30), 4), 0, 1), '4a2f1e', '6d472c', '8f6340'), 'raton': lambda S, M, r: np.where(((S[:, 1] > 1738) & (S[:, 2] > 400 + FUERA))[:, None], hexa('f4e6cd')[0], tinte(np.clip(.6 - .3 * M[:, 1] + .2 * ruido(S, (40, 40, 40), 3), 0, 1), 'a8672f', 'cf8b45', 'e8ab62')), 'orejita': liso('e7a48c', 'd98f7a'), 'pata': liso('e9a890', 'dc957f'), 'blanco': liso('f8f4ea')},
    corte={'tela': .45, 'rama': .3}, borde={'luz': .1, 'negro': .15, 'hueso': .45, 'rama': .5, 'raton': .3, 'blanco': 0.}, tonos=30)
