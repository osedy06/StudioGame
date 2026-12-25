"""Medidas de Inés, en puntos de su lámina."""
import numpy as np
from esculpir_vecino import HUESOS, Pieza, curva, torneado
CX, CZ, CXA, SUELA, K = 425.5, 1010.0, 1656.0, 1443.0, 825.0
m = lambda x, y, z: ((x - CX) / K, (SUELA - y) / K, (z - CZ) / K)
BRAZO = [m(553, 402, 1005), m(584, 625, 1001), m(614, 785, 1048)]                  # hombro, codo y muñeca de su izquierda


def huesos():
    q = np.array(BRAZO); a, b = np.linalg.norm(q[1] - q[0]), np.linalg.norm(q[2] - q[1]); hx, hy = q[0][:2]; o = {'cadera': (0, .876, 0), 'pecho': (0, .981, 0), 'cabeza': (0, 1.331, .02)}
    for l, s in (('d', -1), ('i', 1)): o.update({'brazo_' + l: (s * hx, hy, 0), 'antebrazo_' + l: (s * (hx + a), hy, 0), 'mano_' + l: (s * (hx + a + b), hy, 0), 'muslo_' + l: (s * .088, .832, 0), 'pierna_' + l: (s * .092, .455, .008), 'pie_' + l: (s * .094, .088, -.006)})
    return o


PAN = {109: (398, 452, 1010, 1080), 114: (380, 470, 995, 1098), 125: (362, 488, 980, 1113), 140: (351, 499, 968, 1121), 150: (348, 502, 963, 1100), 165: (342, 507, 955, 1080), 182: (336, 514, 946, 1064), 200: (329, 520, 938, 1050), 215: (323, 526, 929, 1041),
       235: (316, 533, 918, 1028), 246: (322, 528, 922, 1020), 262: (342, 509, 930, 1012), 288: (395, 455, 925, 960)}
PELO = {134: (385, 465, 1000, 1122), 145: (370, 480, 990, 1130), 160: (357, 494, 975, 1130), 180: (349, 503, 965, 1120), 200: (343, 508, 958, 1106), 225: (340, 512, 950, 1090), 250: (342, 510, 944, 1076), 280: (346, 507, 942, 1064), 300: (350, 502, 950, 1052), 316: (364, 492, 968, 1040), 330: (384, 470, 990, 1030)}
CARA = {138: (385, 465, 1040, 1116), 160: (367, 483, 1035, 1133), 190: (361, 489, 1035, 1138), 212: (362, 488, 1035, 1139), 230: (364, 486, 1035, 1132), 250: (366, 484, 1035, 1133), 268: (370, 480, 1036, 1135), 285: (377, 473, 1042, 1134), 300: (386, 464, 1056, 1132), 312: (397, 453, 1070, 1127), 322: (409, 441, 1080, 1121), 327: (418, 432, 1088, 1112)}
CUELLO = {285: (394, 456, 1018, 1085), 330: (390, 460, 1000, 1070), 350: (386, 465, 985, 1069), 368: (368, 482, 972, 1075), 390: (345, 505, 965, 1088)}
TORSO = {355: (350, 500, 985, 1062), 361: (322, 528, 970, 1066), 380: (317, 533, 957, 1080), 410: (317, 533, 949, 1100), 440: (318, 532, 948, 1121), 470: (317, 533, 949, 1140), 500: (315, 535, 951, 1149), 530: (318, 532, 954, 1147), 560: (326, 525, 959, 1138), 600: (337, 514, 965, 1133),
         614: (335, 516, 964, 1133), 640: (322, 529, 956, 1135), 660: (312, 538, 951, 1141), 680: (311, 539, 950, 1147), 700: (318, 532, 954, 1149)}
MANGA = {368: (296, 312, 990, 1020), 376: (285, 320, 976, 1034), 390: (276, 323, 966, 1042), 420: (268, 324, 957, 1051), 450: (264, 323, 953, 1057), 500: (258, 318, 954, 1053), 550: (248, 313, 952, 1043), 585: (232, 312, 947, 1041), 602: (234, 311, 946, 1041), 612: (229, 307, 953, 1043), 640: (225, 307, 957, 1046), 656: (225, 304, 962, 1048), 668: (232, 300, 970, 1044)}
ANTEBRAZO = {640: (238, 296, 978, 1040), 665: (233, 288, 985, 1041), 700: (228, 280, 994, 1045), 740: (224, 265, 1010, 1057), 780: (220, 252, 1027, 1067), 800: (219, 256, 1029, 1073)}
TRENZA = {262: (478, 508, 1010, 1040), 300: (470, 514, 1028, 1066), 325: (469, 515, 1046, 1088), 350: (469, 517, 1060, 1100), 385: (471, 517, 1072, 1110), 410: (475, 510, 1080, 1114), 430: (478, 506, 1090, 1120), 448: (483, 499, 1102, 1126), 460: (481, 500, 1106, 1132), 480: (477, 506, 1112, 1140), 502: (477, 508, 1118, 1142), 518: (483, 503, 1122, 1140), 530: (488, 494, 1124, 1134)}
CANILLA = {1190: (322, 379, 975, 1038), 1250: (323, 377, 977, 1036), 1300: (326, 374, 980, 1034)}
CANA = {1274: (315, 384, 968, 1050), 1300: (317, 381, 969, 1052), 1335: (318, 382, 972, 1054), 1365: (311, 384, 968, 1066), 1400: (308, 385, 966, 1085), 1443: (318, 385, 966, 1080)}
MANO_FRENTE = [(220, 785), (254, 785), (262, 812), (263, 842), (262, 872), (252, 874), (250, 862), (253, 880), (258, 900), (250, 904), (246, 907), (236, 898), (222, 880), (213, 852), (211, 842), (218, 810)]
HUECO = [(243, 832), (250, 850), (250, 872), (240, 852), (236, 846)]
MANO_LADO = [(1027, 785), (1068, 785), (1085, 820), (1092, 850), (1096, 872), (1089, 875), (1087, 892), (1083, 910), (1076, 913), (1069, 903), (1066, 913), (1056, 913), (1052, 900), (1046, 900), (1040, 893), (1034, 888), (1030, 860), (1028, 830)]
BRAZO_LADO = [(1000, 362), (965, 385), (950, 430), (948, 500), (940, 600), (952, 625), (950, 645), (965, 680), (985, 685), (1015, 760), (1022, 800), (1025, 880), (1055, 920), (1100, 915), (1102, 870), (1090, 810), (1062, 750), (1048, 690), (1052, 640), (1048, 560), (1062, 450), (1045, 390), (1020, 368)]
TRENZA_ATRAS = [(1575, 235), (1740, 235), (1740, 345), (1705, 350), (1700, 420), (1695, 520), (1660, 568), (1625, 520), (1610, 380)]


CLARO, OSCURO = lambda t: t[..., 2] > 128, lambda t: t[..., 2] < 165
PANA = lambda t: ((t[..., 0] > 130) | (t[..., 1] < 60)) & (t[..., 2] < 215)


def bulto(x, y):                    # nariz, labios y barbilla, que solo asoman en el centro
    d = np.abs(x - CX); n = np.interp(y, [205, 228, 246, 262, 270, 278], [0, 4, 10, 17, 13, 0]); l = np.interp(y, [280, 289, 293, 297, 303, 309], [0, 4, 2.5, 4, 0, 0])
    ojo = np.interp(y, [214, 226, 236, 248], [0, -4, -4, 0]) * np.exp(-((d - 31) / 13) ** 2)
    return n * np.exp(-(d / np.interp(y, [228, 262, 272], [6, 10, 11])) ** 2) + l * np.exp(-(d / 15) ** 2) + ojo


def distancia(poli, *huecos):
    import cv2
    from scipy import ndimage
    q = np.array(poli); o = q.min(0) - 30; t = q.max(0) - o + 30; g = np.zeros((t[1], t[0]), np.uint8); cv2.fillPoly(g, [(q - o).astype(np.int32)], 1)
    for a in huecos: cv2.fillPoly(g, [(np.array(a) - o).astype(np.int32)], 0)
    d = ndimage.gaussian_filter(ndimage.distance_transform_edt(g) - ndimage.distance_transform_edt(1 - g), .8)
    return lambda u, y: ndimage.map_coordinates(d, [np.clip(y - o[1], 0, t[1] - 1), np.clip(u - o[0], 0, t[0] - 1)], order=1)


def piezas(h):
    limpio = h.a.copy(); limpio[330:426, 458:532] = h.a[330:426, 2 * int(CX) - 531:2 * int(CX) - 457][:, ::-1]        # bajo la trenza, el otro hombro reflejado
    fila = np.median(h.a[424:545, 517:528], 1); limpio[424:545, 476:517] = np.stack([np.convolve(np.pad(fila[:, c], 5, 'edge'), np.ones(11) / 11, 'valid') for c in range(3)], 1)[:, None]
    o = []; T = lambda n, t, p=2.2, b=None, **k: o.append(Pieza(n, *torneado(t, p, b), **k))
    esp = lambda t: {y: (2 * CX - b, 2 * CX - a, c, d) for y, (a, b, c, d) in t.items()}
    T('pañuelo', PAN, 2.3, paso=5.5, vale=PANA, huesos='cabeza', quita=[(0, [(372, 175), (395, 143), (425, 138), (456, 143), (478, 175), (500, 230), (500, 265), (350, 265), (350, 230)])])
    T('pelo', PELO, 2.2, paso=5.5, vale=dict.fromkeys((1, 2), lambda t: (t[..., 1] > 95) | (t[..., 2] < 120)), huesos='cabeza')
    T('cara', CARA, 2.45, bulto, paso=3.5, huesos='cabeza', linea=.7, lateral=lambda y: (.62 + .22 * np.interp(np.abs(y - 235), [16, 34], [1, 0]), .86 + .12 * np.interp(np.abs(y - 235), [16, 34], [1, 0])), quita=[(0, [(350, 248), (364, 248), (372, 285), (384, 312), (384, 335), (350, 335)]), (0, [(500, 248), (486, 248), (478, 285), (466, 312), (466, 335), (500, 335)]), (2, [(1096, 214), (1130, 214), (1130, 238), (1096, 238)]), (2, [(1020, 205), (1064, 205), (1066, 255), (1058, 330), (1020, 330)])])
    for s in (-1, 1): o.append(Pieza('oreja', lambda x, y, z, s=s: (1 - np.sqrt(((x - CX - s * 65) / 7) ** 2 + ((y - 247) / 21) ** 2 + ((z - 1037) / 13) ** 2)) * 7, ((CX + s * 65 - 8, CX + s * 65 + 8), (226, 268), (1024, 1050)), paso=3, huesos='cabeza', linea=.5))
    T('cuello', CUELLO, 2.2, paso=7, dibujo=limpio, atras=0, quita=[(1, TRENZA_ATRAS)], linea=.6, lateral=(2, 3))
    T('torso', TORSO, 2.5, paso=7, vale={1: OSCURO}, dibujo=limpio, quita=[(1, TRENZA_ATRAS), (2, BRAZO_LADO)], lateral=(.8, .97))
    T('trenza', TRENZA, 2.0, paso=5.5, huesos='trenza', lateral=(2, 3), atras=0)
    # falda: las siluetas de la propia lámina, y el bajo roto
    F = {645: (336, 515, 968, 1128)}
    for y in range(672, 1226, 12): a, b = h.tramo(y, CX); za, zb = [q for q in np.flatnonzero(h.g[y, 840:1230])[[0, -1]] + 840]; F[y] = (a, b, max(za, 950 - (y - 672) * .2) if y < 690 else za, min(zb, 1147) if y < 700 else zb)
    a = F[max(F)]; F[1275] = a; campo, caja = torneado(F, 2.15)
    bajo = {0: [], 1: []}
    for v, c in ((0, CX), (1, CXA)):
        for x in range(-190, 191, 2):
            u = int(c + (x if v == 0 else -x)); q = np.flatnonzero(h.g[1190:1268, u]); bajo[v].append(1190 + (q[-1] if len(q) and abs(abs(x) - 77) > 40 else 60))
    X = np.arange(-190, 191, 2); bajo = [np.convolve(np.pad(bajo[v], 2, 'edge'), np.ones(5) / 5, 'valid') for v in (0, 1)]
    def falda(x, y, z): return np.minimum(campo(x, y, z), np.where(z > 1020, np.interp(x - CX, X, bajo[0]), np.interp(x - CX, X, bajo[1])) - y)
    o.append(Pieza('falda', falda, (caja[0], (645, 1268), caja[2]), paso=9, huesos='falda', vale=OSCURO, quita=[(2, BRAZO_LADO)], lateral=(.7, .92)))
    dF, dL = distancia(MANO_FRENTE, HUECO), distancia(MANO_LADO)
    def mano(x, y, z): a, b = dF(x, y), dL(z, y); return np.minimum(a, b) - np.maximum(4 - np.abs(a - b), 0) ** 2 / 16
    pie_x, pie_w, pie_h = curva({966: 355, 1010: 350, 1060: 340, 1110: 322, 1152: 314}), curva({964: 14, 972: 26, 1000: 30, 1060: 34, 1100: 41, 1130: 39, 1146: 28, 1153: 10}), curva({964: 1392, 1050: 1350, 1075: 1371, 1100: 1387, 1120: 1395, 1140: 1405, 1153: 1424})
    def pie(x, y, z): w, t = np.maximum(pie_w(z)[..., 0], 1), 1443 - pie_h(z)[..., 0]; r = (np.abs((x - pie_x(z)[..., 0]) / w) ** 2.6 + np.abs(np.minimum(y - 1420, 0) / np.maximum(t - 23, 3)) ** 2.6) ** (1 / 2.6); return np.minimum(np.minimum((1 - r) * np.minimum(w, 30), 1443 - y), np.minimum(z - 965, 1153 - z))
    for l, e in (('d', lambda t: t), ('i', esp)):
        g = (lambda f: f) if l == 'd' else (lambda f: lambda x, y, z: f(2 * CX - x, y, z)); c = (lambda a, b: (a, b)) if l == 'd' else (lambda a, b: (2 * CX - b, 2 * CX - a))
        T('manga', e(MANGA), 2.2, paso=7, huesos='brazo_' + l, vale=CLARO, lateral=(.6, .85)); T('antebrazo', e(ANTEBRAZO), 2.1, paso=5.5, huesos='brazo_' + l, vale=CLARO, lateral=(.6, .85))
        o.append(Pieza('mano', g(mano), (c(208, 266), (786, 916), (1024, 1099)), paso=3, huesos='brazo_' + l, linea=.5, suave=.7, quita=[(v, [(c + d * (x - CX), y) for x, y in HUECO]) for v, c in ((0, CX), (1, CXA)) for d in (1, -1)], fuera=-1 if l == 'd' else 1, lateral=(.45, .75)))
        T('canilla', e(CANILLA), 2.1, paso=7, vale=CLARO, huesos='pierna_' + l); T('caña', e(CANA), 2.3, paso=5.5, huesos='pierna_' + l, vale=lambda t: t[..., 2] > 45); o.append(Pieza('pie', g(pie), (c(270, 392), (1345, 1443), (962, 1156)), paso=5.5, huesos='pierna_' + l, vale=lambda t: t[..., 2] > 45, suave=.8))
    return o


def pesos(z, M, J):
    x, y = M[:, 0], M[:, 1]; W = np.zeros((len(M), 15)); e = lambda v, c, k: np.clip((v - c) / k + .5, 0, 1); I = HUESOS.index; q = z.huesos
    if q == 'cabeza': W[:, 2] = 1
    elif q.startswith('brazo'):
        l = q[-1]; H = [np.array(p) * [1 if l == 'i' else -1, 1, 1] for p in BRAZO]
        def corte(k):              # a qué lado del codo o de la muñeca está
            a = (H[k] - H[k - 1]) / np.linalg.norm(H[k] - H[k - 1]); return (M - H[k]) @ a
        c, n = np.clip(corte(1) / .07 + .5, 0, 1), np.clip(corte(2) / .04 + .5, 0, 1); a = (H[1] - H[0]) / np.linalg.norm(H[1] - H[0]); s = np.clip(((M - H[0]) @ a + .035) / .07, 0, 1)
        W[:, 1] = 1 - s; W[:, I('brazo_' + l)] = s * (1 - c); W[:, I('antebrazo_' + l)] = s * c * (1 - n); W[:, I('mano_' + l)] = s * c * n
    elif q.startswith('pierna'):
        l = q[-1]; r = e(-y, -.455, .08); f = e(-y, -.115, .06); W[:, I('muslo_' + l)] = 1 - r; W[:, I('pierna_' + l)] = r * (1 - f); W[:, I('pie_' + l)] = r * f
    elif q == 'falda':
        t = e(y, 1.0, .10); k = np.clip((.876 - y) / .42, 0, 1) * .62; lado = e(x, 0, .26); W[:, 1] = t; W[:, 0] = (1 - t) * (1 - k); W[:, 9] = (1 - t) * k * (1 - lado); W[:, 12] = (1 - t) * k * lado
    else:
        c = e(y, 1.29 if q == 'trenza' else 1.345, .10); t = e(y, .963, .11); W[:, 2] = c; W[:, 1] = (1 - c) * t; W[:, 0] = (1 - c) * (1 - t)
    return W
