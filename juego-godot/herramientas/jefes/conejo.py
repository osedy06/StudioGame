"""El conejo del bosque. Uso: python3 herramientas/jefes/conejo.py  (después, hornear_jefe.gd -- conejo)"""
from carne import *

SUELO = 1000.; ESCALA = .0025
HUESOS += [('cuerpo', -1, (0, 945, -25)), ('cabeza', 0, (0, 825, 10)), ('cola', 0, (0, 945, -78))]
for s, l in ((-1, 'd'), (1, 'i')): hueso(f'oreja_{l}', 'cabeza', (25 * s, 728, 8)); hueso(f'mano_{l}', 'cuerpo', (28 * s, 868, 44)); hueso(f'pata_{l}', 'cuerpo', (50 * s, 930, -20))
P_ = [('cuerpo', (0, 922, -22), (64, 70, 68)), ('cuerpo', (0, 872, 6), (52, 62, 50)), ('cabeza', (0, 775, 20), (60, 55, 58)), ('cabeza', (0, 795, 62), (32, 25, 26))]
for s, l in ((-1, 'd'), (1, 'i')):
    P_ += [('cabeza', (22 * s, 800, 52), (24, 20, 24)), (f'pata_{l}', (52 * s, 940, -14), (32, 46, 50)), (f'pata_{l}', (50 * s, 987, 32), (20, 14, 42)), (f'mano_{l}', espejo([(27, 868, 44, 17), (24, 912, 66, 13), (23, 924, 74, 14)], s))]
carne(P_, 11, 'pelo', k=16, kp=9)
carne([('cola', (0, 940, -92), (25, 24, 22))], 9, 'pelo')
for s, l in ((-1, 'd'), (1, 'i')):
    G = [[(s * (x + q * w), y, z - 12 * abs(q)) for q in (-1, -.5, 0, .5, 1)] for x, y, z, w in ((24, 738, 12, 13), (29, 700, 10, 21), (35, 655, 6, 23), (40, 618, 2, 16), (43, 596, 0, 5))]
    placa(G, 13, 'oreja', f'oreja_{l}', hacia=(30 * s, 670, -300))
    carne([('cabeza', (42 * s, 770, 55), (15, 19, 15))], 5, 'ojo'); carne([('cabeza', (46 * s, 762, 70), (4, 5, 4))], 3, 'brillo')
carne([('cabeza', (0, 787, 87), (8, 6, 6))], 4, 'rosa')
pelo = lambda S, M, r: tinte(np.clip(.72 - .4 * M[:, 1] + .13 * ruido(S, (40, 40, 40), 2) - .25 * paso(S[:, 1], 985, 30), 0, 1), 'a79fae', 'cfc7cd', 'e2dbda', 'efeae6')
def oreja(S, M, r):
    x = np.abs(S[:, 0]); y = S[:, 1]; eje = np.interp(y, (596, 618, 655, 700, 738), (43, 40, 35, 29, 24)); w = np.interp(y, (596, 618, 655, 700, 738), (0, 8, 14, 13, 6))
    return np.where(((M[:, 2] > .2) & (abs(x - eje) < w))[:, None], tinte(r.random(len(S)), 'e79a9b', 'f0b1ae'), pelo(S, M, r))
terminar('conejo', None, ESCALA, SUELO, {'pelo': pelo, 'oreja': oreja, 'ojo': liso('241a22'), 'brillo': liso('ffffff'), 'rosa': liso('e08a8f')}, borde={'ojo': .2, 'brillo': 0., 'rosa': .2, 'oreja': .5}, tonos=14)
