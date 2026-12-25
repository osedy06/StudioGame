"""La babosa, de gelatina. Mide un metro de alto; la Madre es la misma, más grande. Uso: python3 herramientas/jefes/babosa.py  (después, hornear_jefe.gd -- babosa)"""
from carne import *

SUELO = 1000.; ESCALA = .0025
HUESOS += [('cuerpo', -1, (0, 1000, 0)), ('alto', 0, (0, 850, 0))]
P_ = [('alto', (0, 800, 0), (168, 200, 160)), ('cuerpo', (0, 905, 0), (196, 90, 186)), ('cuerpo', (0, 966, 0), (222, 34, 210))]
for i, r in enumerate((62, 50, 66, 54, 60, 48, 64)): a = i * 6.283 / 7 + .3; P_.append(('cuerpo', (200 * np.sin(a), 970, 188 * np.cos(a)), (r, 28, r)))
carne(P_, 19, 'gel', k=70, kp=45)
for s in (-1, 1):
    carne([('alto', (60 * s, 800, 148), (18, 29, 14))], 7, 'ojo'); carne([('alto', (60 * s - 5, 788, 159), (7, 9, 6))], 5, 'brillo')


def gel(S, M, r):
    x, y, z = S.T; t = .56 + .16 * ruido(S, (150, 90, 150), 2) + .14 * M[:, 1] * -1
    t -= .34 * np.exp(-((y - 905) / 26) ** 2)                                      # el pliegue sobre la falda
    t += .42 * paso(y, 968, 26) * (M[:, 1] < .5) - .5 * (M[:, 1] > .6)                 # el borde, más claro; por debajo, oscuro
    c = tinte(np.clip(t, 0, 1), '2f7f45', '49a64c', '68c653', '86dd62', 'b4f58c')
    for (a, b, d), (ra, rb), h in (((-72, 690, 95), (34, 24), 'f4ffe9'), ((-112, 742, 88), (13, 15), 'e4ffd2'), ((112, 850, 100), (14, 26), 'd2f9b4'), ((-60, 700, -110), (30, 20), 'd2f9b4')):
        c[(((x - a) / ra) ** 2 + ((y - b) / rb) ** 2 + ((z - d) / 60) ** 2) < 1] = hexa(h)[0]
    for s in (-1, 1): c[((x - 96 * s) / 19) ** 2 + ((y - 846) / 11) ** 2 + ((z - 130) / 60) ** 2 < 1] = hexa('a9ef7f')[0]
    return c


terminar('babosa', None, ESCALA, SUELO, {'gel': gel, 'ojo': liso('1c4a2c', '173f26'), 'brillo': liso('f4fff0')}, borde={'gel': .8, 'ojo': .2, 'brillo': 0.}, tonos=14)
