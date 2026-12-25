"""Medidas del protagonista, en puntos de la lámina del uniforme azul. La protagonista (heroina.py) cambia las tablas.
Los huesos son los de siempre: animaciones, espada, capa y trajes valen para los dos. El juego tiñe las zonas (ver lamina.gdshaderinc)."""
from fichas.comun import Ficha, Pieza, curva, cv2, dentro, distancia, ndimage, np, pintada, torneado
from modelar_vecinos import cap, rampa
AZUL = lambda t: (t[..., 0] > 94) & (t[..., 0] < 122) & (t[..., 1] > 95) & (t[..., 2] > 55)
ORO = lambda t: (t[..., 0] > 15) & (t[..., 0] < 34) & (t[..., 1] > 85) & (t[..., 2] > 125)
PIEL = lambda t: (t[..., 0] < 19) & (t[..., 1] > 35) & (t[..., 1] < 150) & (t[..., 2] > 150)
NEGRO = lambda t: t[..., 2] < 60
CUERO = lambda t: (t[..., 0] < 15) & (t[..., 1] > 85) & (t[..., 2] < 170)
COLOR = {'piel': (255, 0, 0), 'pantalon': (0, 255, 0), 'botas': (0, 0, 255), 'camisa': (255, 255, 0), 'ribete': (255, 0, 255)}


def zona(**que):
    """Qué puntos de la lámina son de cada zona; las líneas finas de tinta entran en la que las rodea."""
    def f(t):
        o = np.zeros(t.shape, np.uint8)
        for n, v in que.items(): o[ndimage.binary_closing(v(t), iterations=4) if v else np.ones(t.shape[:2], bool)] = COLOR[n]
        return o
    return f


ROPA, CARNE = zona(camisa=AZUL, ribete=ORO), zona(piel=PIEL)


def espada(q):
    """La espada, en la mano derecha: hoja hacia abajo, filos a +z y -z. (material, distancia) con la mano en el origen."""
    x, y, z = q[..., 0], -q[..., 1], q[..., 2]; v = np.stack([x, y, z], -1); a = np.abs(z); L = .95
    ancho = np.where(y < .20, .034 + .010 * np.abs(np.sin((y - .08) * 26)), np.where(y < L - .16, .036, np.clip((L - y) / .16, 0, 1) * .036))
    mella = sum(.010 * np.clip(1 - np.abs(y - c) / .013, 0, 1) * (np.sign(z) == s) for c, s in ((.34, 1), (.47, -1), (.55, 1), (.70, -1)))
    hoja = np.maximum((np.abs(x) / .013 + a / np.maximum(ancho - mella, 1e-3) - 1) * .012, np.maximum(.085 - y, y - L))
    hoja = np.maximum(hoja, -np.maximum(np.maximum(a - .006, .0065 - np.abs(x)), np.maximum(.2 - y, y - .75)))
    guarda = np.maximum(np.abs(x) - .015, np.maximum(np.abs(y - .075 + a * .10) - .016 - .006 * np.cos(a * 60), a - .115)) - .003
    punta = (np.abs(x) / .016 + np.abs(y - .063) / .024 + np.abs(a - .125) / .034 - 1) * .014
    pomo = (np.abs(x) / .020 + np.abs(y + .150) / .045 + a / .032 - 1) * .018
    gema = np.minimum((np.abs(x) / .024 + np.abs(y - .075) / .022 + a / .014 - 1) * .012, (np.abs(x) / .024 + np.abs(y + .15) / .022 + a / .014 - 1) * .012)
    return [('acero', hoja), ('hierro', np.minimum(np.minimum(guarda, punta), pomo)), ('cinto', cap(v, (0, -.13, 0), (0, .07, 0), .015, .015)), ('gema', gema)]


ACERO = {'cinto': rampa('27160f', '40281a', '5b3a24', '74502f'), 'hierro': rampa('3d424c', '5f6671', '99a2ac'), 'acero': rampa('8793a0', '9fadb9', 'cdd8de', 'f2f7f8'), 'gema': rampa('0e5a60', '1f9c9e', '7be8dc')}


class Heroe(Ficha):
    lamina = 'heroe-uniforme-azul-hombre-4-vistas.jpeg'; carpeta = 'heroe'
    reflejo = True; agarra = (-1, .022); empuna = np.array([-.065, 0, 0]); fondo_brazo = .6
    nudillo = staticmethod(lambda largo: .068)
    PIERNA = (.065, .036)          # cuánto se juntan el tobillo y la rodilla: en la lámina están muy abiertos
    # pelo: el casco pegado a la cabeza, hasta dónde llega por delante, y los mechones que salen de él
    CASCO = {118: (355, 445, 950, 1062), 135: (320, 480, 915, 1096), 160: (298, 500, 896, 1118), 200: (290, 505, 889, 1124), 240: (289, 505, 889, 1116), 280: (291, 503, 896, 1114), 320: (294, 500, 906, 1106), 368: (300, 495, 916, 1092)}
    NUCA = ([185, 215, 262, 368], [1200, 1070, 968, 958]); CEJAS = 300; CENTRO = 1012; SIEN = ([215, 262], [1200, 1064])
    PUNTAS = [((350, 92, 976), (398, 158, 1030), 30), ((412, 104, 1048), (424, 158, 1062), 19), ((270, 122, 965), (345, 160, 995), 28), ((365, 122, 892), (385, 165, 965), 30), ((508, 147, 1020), (440, 165, 1030), 24), ((420, 168, 1145), (412, 175, 1085), 20), ((380, 252, 1158), (385, 190, 1120), 20)]
    # filas de mechones: alto y alcance (x, z) de la punta; alto, alcance y grueso de la raíz; hacia dónde (0, delante; 90, a los lados)
    FILAS = [(202, 170, 156, 172, 70, 34, (88, -88, 128, -128, 172)), (309, 211, 192, 225, 62, 50, (92, -92, 134, -134, 178)), (315, 154, 141, 262, 72, 30, (74, -74, 112, -112, 153, -153)), (350, 107, 107, 285, 78, 24, (84, -84, 106, -106, 128, -128, 150, -150)), (374, 88, 98, 300, 74, 26, (168, -168, 180))]
    MELENA = []; MECHONES = []     # los mechones no se recortan con la silueta de la lámina
    CARA = {190: (350, 446, 975, 1092), 215: (342, 454, 965, 1103), 245: (337, 458, 962, 1107), 273: (337, 458, 965, 1106), 295: (338, 457, 972, 1110), 315: (342, 453, 985, 1112), 330: (350, 445, 1005, 1111), 345: (364, 431, 1035, 1111), 357: (381, 414, 1062, 1107), 364: (390, 405, 1080, 1100)}
    RASGOS = dict(ojos=273, nariz=318, boca=332, sale=20, ancho=12, sep=33)
    OREJA = ((78, 288, 1002), (11, 25, 14))
    GARGANTA = {330: (362, 432, 995, 1064), 372: (362, 432, 985, 1072), 402: (378, 418, 990, 1086)}
    CUELLO = {345: (335, 459, 955, 1052), 365: (333, 461, 957, 1080), 385: (343, 452, 965, 1095), 408: (352, 442, 975, 1086)}
    CAPUCHA = {352: (330, 465, 915, 1000), 365: (300, 494, 895, 1040), 385: (280, 514, 888, 1072), 410: (268, 526, 888, 1094), 435: (280, 514, 900, 1109), 452: (300, 494, 915, 1111)}
    TORSO = {405: (300, 494, 930, 1080), 425: (285, 509, 916, 1100), 450: (278, 516, 908, 1114), 500: (276, 518, 904, 1128), 550: (274, 520, 904, 1134), 600: (275, 519, 906, 1134), 650: (276, 518, 909, 1138), 690: (281, 513, 912, 1137)}
    CINTO = {678: (276, 518, 907, 1141), 736: (273, 521, 904, 1141)}
    FALDON = {726: (272, 522, 907, 1138), 770: (262, 532, 903, 1141), 810: (250, 544, 900, 1144), 850: (241, 553, 897, 1148), 890: (231, 563, 892, 1152), 930: (220, 574, 884, 1155), 970: (211, 583, 876, 1156), 1015: (203, 591, 867, 1156), 1065: (196, 598, 860, 1158)}
    # por dónde acaba la tela rota, de frente, de espalda y de lado
    BAJO = ({209: 1011, 229: 976, 246: 964, 259: 976, 276: 962, 285: 976, 297: 934, 312: 957, 349: 921, 366: 856, 426: 856, 439: 903, 457: 951, 487: 981, 500: 959, 530: 994, 555: 981, 587: 1015},
            {1461: 1002, 1474: 1007, 1495: 1019, 1521: 989, 1538: 976, 1548: 1032, 1577: 1028, 1624: 1068, 1647: 994, 1669: 1067, 1719: 1032, 1736: 1028, 1749: 976, 1766: 994, 1796: 989, 1822: 1002, 1837: 1019},
            {866: 1032, 879: 1045, 892: 1024, 900: 1062, 917: 994, 947: 1007, 1008: 976, 1016: 1002, 1042: 972, 1059: 976, 1076: 942, 1115: 942, 1128: 1002, 1141: 1032, 1154: 985})
    BOLSA = ((-131, 762, 1040), (35, 60, 42))
    CADERA = {765: (268, 526, 915, 1118), 850: (258, 536, 925, 1106), 905: (264, 530, 945, 1090)}
    MANGA = {412: (255, 285, 930, 990), 430: (222, 300, 915, 1015), 460: (195, 300, 902, 1034), 520: (178, 290, 896, 1028), 580: (166, 272, 894, 1015), 609: (163, 268, 896, 1010)}
    CODO = {595: (170, 256, 900, 1005), 625: (158, 252, 897, 1000), 655: (146, 246, 897, 997), 690: (146, 230, 906, 994)}
    BRAZAL = {641: (140, 245, 892, 998), 665: (137, 242, 892, 1000), 700: (134, 232, 900, 1000), 740: (131, 218, 910, 1003), 775: (125, 202, 925, 1011), 804: (123, 194, 938, 1013)}
    PUNO = {795: (124, 194, 944, 1012), 815: (123, 184, 950, 1013), 857: (123, 166, 953, 1010)}
    HOMBRERA = {362: (236, 254, 940, 985), 378: (222, 268, 918, 1015), 400: (198, 278, 902, 1038), 430: (180, 288, 893, 1048), 460: (170, 294, 886, 1055), 485: (163, 282, 879, 1052), 500: (165, 262, 879, 1045), 525: (163, 255, 882, 1030), 550: (160, 247, 885, 1018), 579: (163, 226, 888, 1004)}
    PERNERA = {845: (268, 396, 955, 1078), 900: (258, 393, 955, 1078), 950: (250, 376, 955, 1078), 1000: (247, 367, 951, 1076), 1050: (244, 358, 950, 1070), 1100: (238, 355, 942, 1060), 1140: (231, 350, 922, 1050), 1165: (233, 349, 924, 1045), 1190: (243, 343, 942, 1034)}
    VUELTA = {1156: (226, 351, 920, 1040), 1175: (222, 351, 914, 1044), 1210: (217, 349, 907, 1040), 1234: (219, 348, 906, 1040), 1252: (232, 336, 930, 1036)}
    CANA = {1240: (233, 326, 922, 1022), 1300: (237, 316, 928, 1016), 1340: (238, 313, 929, 1014), 1390: (230, 314, 923, 1020), 1432: (240, 312, 925, 1020)}
    PIES = 922, 1122, {922: 1352, 1000: 1336, 1035: 1352, 1080: 1382, 1105: 1398, 1122: 1416}, (283, 226), 50
    DEDOS = 938, [(955, 795), (1012, 795), (1036, 835), (1048, 885), (1040, 897), (1031, 893), (1033, 930), (1026, 940), (1005, 940), (985, 925), (965, 905), (957, 880), (954, 850)]
    TAPADO = [(890, 350), (1060, 350), (1068, 470), (1040, 610), (1012, 800), (1052, 885), (1040, 945), (985, 945), (950, 860), (905, 740), (885, 600), (875, 480)]
    QUIJADA = (345, 452), (1064, 1200)      # por debajo de los ojos, donde ya no hay pelo de frente ni de lado
    OJOS = [(343, 264), (349, 249), (368, 253), (380, 262), (377, 274), (372, 290), (350, 290)], [(1072, 262), (1080, 251), (1102, 262), (1100, 276), (1094, 289), (1074, 284)]     # donde el pelo se confunde con la ceja
    VAINA = [(500, 600), (620, 600), (620, 1070), (560, 1070), (512, 790)]
    CORREA = [(432, 700), (600, 700), (600, 815), (470, 800)]
    SISA = [(255, 405), (291, 450), (287, 480), (264, 520), (255, 520)]      # lo que asoma de la hombrera sobre el pecho
    PANO = 1560, 1735, 765, 950   # un trozo de tela limpia, para la manga que tapa la hombrera

    def huesos(s):
        o = {'cadera': (0, 1.0, 0), 'pecho': (0, 1.12, 0), 'cabeza': (0, 1.52, 0)}
        for l, d in (('d', -1), ('i', 1)): o.update({'brazo_' + l: (d * .19, 1.42, 0), 'antebrazo_' + l: (d * .485, 1.42, 0), 'mano_' + l: (d * .72, 1.42, 0), 'muslo_' + l: (d * .095, .95, 0), 'pierna_' + l: (d * .1, .52, .01), 'pie_' + l: (d * .102, .10, -.01)})
        return o

    def coloca(s, z, M):
        if z.huesos.startswith('pierna'): M = M - np.outer(np.sign(M[:, 0]) * np.interp(M[:, 1], [.1, .5, .85], [*s.PIERNA, 0]), [1, 0, 0])
        return M

    def pesos(s, z, M, J):
        W = super().pesos(z, M, J)
        if z.huesos == 'falda':    # corre y pelea: la tela sigue al muslo de su lado casi del todo, para que no la atraviese
            x, y = M[:, 0], M[:, 1]; t = np.clip((y - 1.14) / .10 + .5, 0, 1); k = np.clip((1.0 - y) / .20, 0, 1) ** .8 * .93; l = np.clip(x / .13 + .5, 0, 1)
            W[:] = 0; W[:, 1] = t; W[:, 0] = (1 - t) * (1 - k); W[:, 9] = (1 - t) * k * (1 - l); W[:, 12] = (1 - t) * k * l
        return W

    @property
    def cosa(s): return lambda J: (lambda P, N, T, u, tira: (P + J['mano_d'] + s.empuna, N, T, u, tira))(*pintada(espada, ACERO, (-.05, -.98, -.19), (.05, .22, .19), .0105))

    def despeja(s, x0, x1, y1):
        """La cara que se ve entre el pelo (piel, ojos y cejas) en un trozo de la lámina."""
        t = s.h.tono; q = PIEL(t) | ((t[..., 2] > 185) & (t[..., 1] < 60)); g = np.zeros_like(q); g[170:y1, x0:x1] = q[170:y1, x0:x1] & s.h.g[170:y1, x0:x1]
        return ndimage.binary_opening(ndimage.binary_fill_holes(ndimage.binary_closing(g, iterations=5)), iterations=2)

    def pelo(s):
        h = s.h; y1 = max(s.CASCO); a, b = [s.despeja(*x, y1) | dentro(o, h.g.shape) for x, o in zip(((300, 500), (960, 1180)), s.OJOS)]; s.cara_vista = a, b; pardo = (h.tono[..., 2] < 135) & ((h.tono[..., 0] < 30) | (h.tono[..., 0] > 150) | (h.tono[..., 2] < 60)); pardo = ndimage.binary_opening(ndimage.binary_closing(pardo, iterations=2), iterations=2); alto = np.arange(len(pardo))[:, None] < s.CEJAS - 60; F = []
        for c in (a, b): m = h.g & ~c & (pardo | alto); m[y1:] = False; m[s.CEJAS:, slice(*s.QUIJADA[len(F)])] = False; F.append(distancia(m))
        g = h.g.copy(); g[y1 + 12:] = True; fuera, lado = distancia(g[:, :800]), distancia(np.where(np.arange(g.shape[1]) < 800, False, g)[:, :1330]); casco, (cx, cy, cz) = torneado(s.CASCO, 2.15); O = np.array([s.CX, 0, s.CENTRO]); C = []
        for t, r, w in s.PUNTAS: C.append((t, r, w))
        for y, rx, rz, yr, d, w, giros in s.FILAS:
            for i, k in enumerate(np.radians(giros)): u = np.array([np.sin(k), 0, np.cos(k)]); C.append((O + u * [rx * 1.1, 0, rz * 1.1] + [0, y - (i % 3) * 4 * (abs(k) > 1.7), 0], O + u * [d, 0, d] + [0, yr, 0], w))
        C += s.MELENA
        def campo(x, y, z):
            q = casco(x, y, z); v = curva(s.CASCO)(y); w = np.clip((np.abs(x - s.CX) - 44) / 12, 0, 1); dela = np.clip((z - s.CENTRO + 40) / 20, 0, 1)
            m = np.minimum(F[0](x, y), np.minimum(F[1](z, y), np.interp(y, *s.SIEN) - z) * w + 40 * (1 - w)) * dela + 40 * (1 - dela); piel = np.minimum(np.minimum(q, 24 + 26 * w - q), m); o = np.maximum(piel, np.minimum(q - 3, np.interp(y, *s.NUCA) - z)); P = np.stack([x, y, z], -1)
            def junta(o, C):
                for t, r, g in C:
                    t, r = np.array(t, float), np.array(r, float); d = t - r; k = np.clip(((P - r) @ d) / (d @ d), 0, 1); p = P - r - k[..., None] * d; e = g * (1 - k) ** .95 + 2.5 - np.linalg.norm(p, axis=-1); j = np.maximum(9 - np.abs(o - e), 0); o = np.maximum(o, e) + j * j / 60
                return o
            return junta(np.minimum(np.minimum(junta(o, C), m - .5), np.minimum(fuera(x, y), lado(z, y)) + 2), s.MECHONES)
        X = [np.array([p[i] for t, r, w in C + s.MECHONES for p in (t, r)]) for i in range(3)]; s.o.append(Pieza('pelo', campo, tuple((min(c[0], v.min() - 4), max(c[1], v.max() + 4)) for c, v in zip((cx, cy, cz), X)), paso=5.2, suave=.5, huesos='cabeza', linea=.65, parte=1, vale={0: lambda t: ~a & (pardo | alto), 1: lambda t: pardo | alto, 2: lambda t: ~b & (pardo | alto)}, lateral=(.6, .85)))

    def faldon(s):
        """Falda de la túnica: una tela con grueso, cortada por donde acaba en cada vista."""
        campo, caja = torneado(s.FALDON, 2.3); f, e, d = [lambda q, t=t: np.interp(q, sorted(t), [t[k] for k in sorted(t)]) for t in s.BAJO]; v = curva(s.FALDON)
        def tela(x, y, z):
            q = campo(x, y, z); w = v(y); k = np.clip((np.abs(x - s.CX) / ((w[..., 1] - w[..., 0]) / 2) - .78) / .14, 0, 1); b = np.where(z > s.CZ + 20, f(x), e(s.CXA - (x - s.CX))) * (1 - k) + d(z) * k
            return np.minimum(np.where(y > max(s.CINTO) + 8, np.minimum(q, 15 - q), q), (b - y) * .6)
        s.o.append(Pieza('faldón', tela, caja, paso=6.5, suave=.5, huesos='falda', relleno=AZUL, zona=zona(camisa=lambda t: ~CUERO(t), ribete=ORO), quita=[(0, s.VAINA), (0, s.CORREA), (1, [(s.CXA + s.CX - x, y) for x, y in s.VAINA]), (2, s.TAPADO)], lateral=(.72, .92), vale={**dict.fromkeys((0, 1), lambda t: AZUL(t) | ORO(t) | NEGRO(t) | (t[..., 1] < 95)), 2: lambda t: AZUL(t) | NEGRO(t)}))

    def hacer(s):
        s.pelo(); a, b = s.cara_vista
        s.cara(s.CARA, **s.RASGOS, hondo=4, zona=CARNE, parte=1, vale={0: lambda t: a, 1: lambda t: a & False, 2: lambda t: b}, atras=0)
        s.elipse('oreja', *s.OREJA, espejo=True, zona=CARNE, parte=1, lateral=(.2, .5))
        s.t('garganta', s.GARGANTA, atras=0, linea=.6, zona=CARNE, parte=1, vale=PIEL)
        s.t('cuello', s.CUELLO, paso=4.5, parte=1, zona=CARNE, huesos='pecho', vale={2: lambda t: t[..., 1] < 60, 1: lambda t: (t[..., 1] < 50) & (t[..., 2] > 100)})
        s.t('capucha', s.CAPUCHA, 2.1, paso=6, zona=ROPA, relleno=AZUL, huesos='pecho', vale={**dict.fromkeys((0, 1), lambda t: AZUL(t) | ORO(t) | NEGRO(t) | CUERO(t) | (t[..., 1] < 60) & (t[..., 2] > 150)), 2: lambda t: AZUL(t) | NEGRO(t)}, quita=[(2, s.TAPADO)])
        s.t('torso', s.TORSO, 2.4, zona=ROPA, relleno=AZUL, quita=[(2, s.TAPADO)] + [(v, [(a + d * (x - s.CX), y) for x, y in s.SISA]) for v, a in ((0, s.CX), (1, s.CXA)) for d in (1, -1)], lateral=(.8, .96), vale={**dict.fromkeys((0, 1), lambda t: AZUL(t) | ORO(t) | NEGRO(t) | (t[..., 0] < 30) | (t[..., 1] < 60) & (t[..., 2] > 150)), 2: lambda t: AZUL(t) | NEGRO(t)})
        s.t('cinto', s.CINTO, 2.5, paso=6.5, zona=zona(camisa=AZUL), quita=[(2, s.TAPADO)], vale={1: lambda t: ~AZUL(t), 2: lambda t: t[..., 0] < 30})
        s.faldon(); s.bloque('bolsa', *s.BOLSA, red=14, huesos='falda', lateral=(.7, .9), quita=[(2, s.TAPADO)])
        s.t('cadera', s.CADERA, 2.4, huesos='falda', zona=zona(pantalon=None), vale=lambda t: ~AZUL(t) & ~ORO(t) & (t[..., 2] < 110), quita=[(0, s.VAINA), (2, s.TAPADO)])
        s.dos('pernera', s.PERNERA, 'pierna', zona=zona(pantalon=None), vale=lambda t: (t[..., 2] < 108) & (t[..., 1] < 118) & (t[..., 0] > 60) | (t[..., 1] < 45))
        s.dos('vuelta', s.VUELTA, 'pierna', paso=5.5, zona=zona(botas=None)); s.dos('caña', s.CANA, 'pierna', paso=5.5, zona=zona(botas=None))
        s.pies(*s.PIES)
        for p in s.o[-2:]: p.zona = zona(botas=None)
        lienzo = s.h.a.copy(); x0, x1, y0, y1 = s.PANO; ya, yb = min(s.MANGA), max(s.MANGA); v = np.array(list(s.MANGA.values())); u0, u1 = v[:, 0].min() - 8, v[:, 1].max() + 8
        for p, q in ((u0, u1), (s.CXA + s.CX - u0, s.CXA + s.CX - u1), (v[:, 2].min() - 25, v[:, 3].max() + 25)):
            p, q = sorted((int(p), int(q))); t = cv2.resize(s.h.a[y0:y1, x0:x1], (q - p, int(yb - ya) + 20), interpolation=cv2.INTER_AREA); t[-24:-20] = (24, 20, 26); lienzo[int(ya) - 10:int(ya) - 10 + len(t), p:q] = t
        s.dos('manga', s.MANGA, 'brazo', ajusta=False, zona=zona(camisa=None), dibujo=lienzo)
        s.dos('codo', s.CODO, 'brazo', lateral=(.6, .85), vale=lambda t: t[..., 0] < 25)
        s.dos('brazal', s.BRAZAL, 'brazo', paso=5, lateral=(.6, .85), vale=lambda t: (t[..., 0] < 25) | NEGRO(t)); s.dos('puño', s.PUNO, 'brazo', paso=4, lateral=(.6, .85), vale=lambda t: (t[..., 0] < 25) & (t[..., 1] > 80) | NEGRO(t))
        s.dos('hombrera', s.HOMBRERA, 'brazo', ajusta=False, paso=6, parte=2, lateral=(.6, .85))
        s.manos(s.DEDOS[0], (0, 0), s.DEDOS[1], zona=CARNE, paso=4, vale=lambda t: ~((t[..., 0] < 25) & (t[..., 1] > 85) & (t[..., 2] < 150)))


FICHA = Heroe(1.911, 397, 1650, 995, 90, 1447, (737, 652, 368, 1078, 1376), [(252, 440, 958), (192, 650, 946), (158, 815, 978)], 71, PIEL)
