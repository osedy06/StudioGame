"""Modela a los siete vecinos con fórmulas, a partir de las láminas de cuatro vistas de Edu. Mismo método y huesos que modelar_heroe.py.
Uso: python3 herramientas/modelar_vecinos.py [nombre...]      (los siete con lámina propia necesitan LAMINAS=<carpeta flow-6>)
después: xvfb-run -a godot --path . -s res://codigo/nucleo/hornear_vecinos.gd
Postura base: brazos en cruz, mirando a +z, su mano derecha en -x. Se modela a 1,85 m y se reduce a la altura de cada uno."""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from scipy import ndimage
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIXEL = 1 / 80.0                    # tamaño real de cada punto de color
CELDA = .0190
LAMINAS = os.environ.get('LAMINAS', '/mnt/project-files/arte/flow-6')


def rampa(*h): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in h], float)


# ---- Formas (distancias) ------------------------------------------------------------------------------------------
def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def eli(p, c, r):
    q = (p - np.array(c)) / np.array(r)
    return (np.linalg.norm(q, axis=-1) - 1) * min(r)


def cap(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def aro(p, y, rx, rz, g, alto):
    k = np.hypot(p[..., 0] / rx, p[..., 2] / rz); q = (k - 1) * min(rx, rz)
    return np.hypot(q / g, (p[..., 1] - y) / alto) * min(g, alto) - min(g, alto)


def caja(p, c, r, red=.006):
    q = np.abs(p - np.array(c)) - np.array(r) + red
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - red


def espejo(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q


def campana(p, y0, y1, r0, r1, fondo=1.2, pliegues=0, hondo=.03, roto=0.0):
    """Tela que cae en redondo: de radio r0 arriba (y0) a r1 abajo (y1)."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; ang = np.arctan2(x, z); k = np.clip((y0 - y) / (y0 - y1), 0, 1)
    r = r0 + (r1 - r0) * k ** .8
    if pliegues: r = r * (1 + hondo * k * np.sin(ang * pliegues + 1.3 * np.sin(ang * 3)))
    y1 = y1 + roto * np.sign(np.sin(ang * 17)) * np.abs(np.sin(ang * 17)) ** .5
    return np.maximum(np.hypot(x, z * fondo) - r, np.maximum(y - y0, y1 - y) * .9)


def capa_de(d, g):                 # cáscara fina
    return np.abs(d) - g


# ---- Cuerpo común ----------------------------------------------------------------------------------------------------
class Cuerpo:
    cad, pec, cue, hom = 1.0, 1.12, 1.52, 1.42
    hx, cx, mx = .19, .485, .72    # hombro, codo y muñeca
    pier, rod, tob = .95, .52, .10
    sep = .10                      # separación de los pies
    cabeza = 1.0
    ancho = fondo = 1.0            # torso
    barriga = 0.0
    brazo, pierna = 1.0, 1.0       # grosor
    alto = 1.80
    lamina = None                  # con lámina propia: columna de la nariz, y filas de ojos, suelas, hombros y puntas de los dedos
    pecho = 0.0                    # medio ancho del pecho en la lámina, donde las mangas lo tapan
    def huesos(s):
        H = [('cadera', -1, (0, s.cad, 0)), ('pecho', 0, (0, s.pec, 0)), ('cabeza', 1, (0, s.cue, 0))]
        for n, l in (('d', -1), ('i', 1)): H += [('brazo_' + n, 1, (l * s.hx, s.hom, 0)), ('antebrazo_' + n, 0, (l * s.cx, s.hom, 0)), ('mano_' + n, 0, (l * s.mx, s.hom, 0))]
        for n, l in (('d', -1), ('i', 1)): H += [('muslo_' + n, 0, (l * s.sep * .95, s.pier, 0)), ('pierna_' + n, 0, (l * s.sep, s.rod, .01)), ('pie_' + n, 0, (l * s.sep * 1.02, s.tob, -.01))]
        return H

    def hp(s, p):                  # coordenadas de la cabeza del héroe
        return (p - np.array([0, s.cue, 0])) / s.cabeza + np.array([0, 1.52, 0])

    def cara(s, p, nariz=1.0, orejas=True, menton=1.0):
        q = s.hp(p); m = espejo(q)
        c = smin(eli(q, (0, 1.71, -.005), (.108, .125, .118)), eli(q, (0, 1.615, .032), (.080, .092, .086)), .06)
        c = smin(c, eli(q, (0, 1.545, .072), (.030 * menton, .024, .030)), .03)
        c = smin(c, cap(q, (0, 1.680, .112), (0, 1.622, .135 + .012 * (nariz - 1)), .009 * nariz, .014 * nariz), .02)
        if orejas: c = smin(c, eli(m, (.112, 1.645, -.01), (.014, .032, .022)), .01)
        c = smin(c, cap(q, (0, 1.42, -.01), (0, 1.58, .0), .058, .054), .02)
        return c * s.cabeza

    def pelo(s, p, mechones, largo=0.0):
        q = s.hp(p); z = q[..., 2]
        c = smin(eli(q, (0, 1.745, -.018), (.126, .118, .130)), eli(q, (0, 1.665 - largo * .3, -.05), (.115, .100 + largo, .098)), .04)
        c = np.maximum(c, -np.maximum(eli(q, (0, 1.63, .125), (.108, .118, .125)), -(z - .015)))
        for a, b, r in mechones: c = smin(c, cap(q, a, b, r, .004), .03)
        return c * s.cabeza

    def torso(s, p):
        m = espejo(p); a, f = s.ancho, s.fondo
        t = smin(eli(p, (0, s.hom - .12, 0), (.186 * a, .185, .110 * f)), eli(p, (0, s.cad + .13, s.barriga * .5), (.152 * a, .165, .102 * f + s.barriga)), .14)
        t = smin(t, eli(p, (0, s.cad - .02, 0), (.148 * a, .10, .102 * f)), .06)
        return smin(t, eli(m, (.155 * a, s.hom - .015, -.005), (.078, .058, .070)), .04)

    def manga(s, p, x0, x1, r0, r1, z=0.0):
        k = s.brazo; return cap(espejo(p), (x0, s.hom, z), (x1, s.hom, z), r0 * k, r1 * k)

    def puno(s, p, x, r, g=.018):
        m = espejo(p); return np.maximum(np.abs(m[..., 0] - x) - g, np.hypot(m[..., 1] - s.hom, m[..., 2]) - r * s.brazo) - .005

    def mano(s, p, k=1.0):
        m = espejo(p); x = s.mx; d = k * s.brazo ** .5
        g = smin(eli(m, (x + .035, s.hom, 0), (.050 * d, .038 * d, .040 * d)), cap(m, (x - .03, s.hom, 0), (x + .02, s.hom, 0), .034 * d, .036 * d), .02)
        g = smin(g, eli(m, (x + .080, s.hom - .008, .005), (.034 * d, .034 * d, .038 * d)), .02)
        return smin(g, cap(m, (x + .035, s.hom + .015, .035), (x + .08, s.hom + .005, .045), .014 * d, .011 * d), .008)

    def pierna_(s, p, y1, r0=.088, r1=.063, r2=.055):
        m = espejo(p); k = s.pierna; q = s.sep
        t = smin(cap(m, (q * .92, s.pier, 0), (q, s.rod, .01), r0 * k, r1 * k), eli(p, (0, s.pier + .02, 0), (.140 * s.ancho, .085, .100 * s.fondo)), .04)
        return np.maximum(smin(t, cap(m, (q, s.rod, .01), (q * 1.02, s.tob + .05, -.012), r1 * k, r2 * k), .02), y1 - p[..., 1])

    def zapato(s, p, alto, r=.054, punta=.125, vuelta=0.0):
        m = espejo(p); q = s.sep * 1.02
        b = cap(m, (q, alto, -.012), (q, s.tob, -.012), r * 1.1, r)
        b = np.maximum(b, p[..., 1] - alto - .02)
        b = smin(b, eli(m, (q + .004, .052, .045), (.056, .056, punta)), .035)
        if vuelta: b = np.minimum(b, np.maximum(np.abs(np.hypot(m[..., 0] - q, p[..., 2] + .012) - r * 1.35 - (p[..., 1] - alto) * .15) - .013, np.abs(p[..., 1] - alto) - vuelta) - .003)
        return np.maximum(b, -p[..., 1])

    def bota(s, p, alto, r=.060, punta=.135, vuelta=.0):
        """Bota ancha con el pantalón remetido por encima."""
        m = espejo(p); q = s.sep * 1.02; b = s.zapato(p, alto, r, punta)
        if vuelta: b = np.minimum(b, np.maximum(np.hypot(m[..., 0] - q, p[..., 2] + .012) - r * 1.32, np.abs(p[..., 1] - alto - .02) - vuelta) - .004)
        return b

    def cruzada(s, p, a, b, ancho, sale):
        """Lo que se lleva terciado, del hombro derecho a la cadera izquierda, igual por delante que por detrás."""
        a, b = np.array(a), np.array(b); d = (b - a) / np.linalg.norm(b - a); u = p[..., :2] - a
        return np.maximum(s.torso(p) - sale, np.maximum(np.abs(u[..., 0] * d[1] - u[..., 1] * d[0]) - ancho, np.maximum(-(u @ d) - .03, u @ d - np.linalg.norm(b - a) - .02)))

    def cinto(s, p, y, g=.017, alto=.028, dy=0.0):
        q = p.copy(); q[..., 1] = p[..., 1] - p[..., 0] * dy
        return aro(q, y, .152 * s.ancho + .006, .106 * s.fondo + s.barriga * .9 + .010, g, alto)

    # la mano que lleva algo: la cosa cuelga hacia abajo desde el puño
    def en_mano(s, p): return p - np.array([-(s.mx + .06), s.hom, 0])
    def cosa(s, p): return []
    def ojos(s): return dict(iris='4a2a1c', ceja='2b1b18', boca='a85f4e', arruga=False)


class Herrero(Cuerpo):
    nombre = 'bruno'; alto = 1.90; ancho, fondo = 1.32, 1.28; barriga = .018; brazo = 1.42; pierna = 1.28; sep = .125; hx = .225; cabeza = .98
    R = {'piel': rampa('8a5038', 'b87556', 'd6946f', 'e8b08a'), 'pelo': rampa('1c120d', '33221a', '4a3224', '624531'), 'lino': rampa('7a6c52', 'a4947a', 'c4b596', 'd9ccae'),
         'mandil': rampa('24150f', '3a241a', '523426', '6b4632', '84583c'), 'correa': rampa('28170f', '482b1c', '66402a', '855636'), 'pantalon': rampa('28251d', '3d392d', '524c3c', '68604c'),
         'bota': rampa('21140e', '38241a', '503527', '6a4833'), 'venda': rampa('5a4f3e', '7d6f58', '9b8c70', 'b3a486'), 'hierro': rampa('1d2126', '383f47', '59626b', '8d979f'), 'mango': rampa('4a2f1a', '6e4a2a', '94683c')}

    def cuerpo(s, p):
        q = s.hp(p); m = espejo(q); T = s.torso(p); y, x = p[..., 1], p[..., 0]
        barba = smin(eli(q, (0, 1.575, .062), (.088, .070, .072)), cap(q, (0, 1.53, .095), (0, 1.44, .115), .050, .018), .04)
        barba = smin(barba, cap(q, (0, 1.45, .115), (.004, 1.375, .125), .018, .010), .012)
        barba = smin(barba, cap(m, (.085, 1.66, .02), (.060, 1.58, .07), .024, .030), .03)
        barba = np.maximum(barba, -eli(q, (0, 1.70, .10), (.075, .085, .08)))
        mech = [((-.03, 1.84, .06), (-.10, 1.76, .10), .034), ((.03, 1.84, .06), (.10, 1.76, .10), .034), ((0, 1.85, .05), (.02, 1.865, -.08), .036), ((-.10, 1.70, -.03), (-.145, 1.57, -.04), .036), ((.10, 1.70, -.03), (.145, 1.57, -.04), .036),
                ((-.05, 1.6, -.09), (-.08, 1.47, -.12), .04), ((.05, 1.6, -.09), (.08, 1.47, -.12), .04), ((0, 1.6, -.1), (.0, 1.46, -.13), .04)]
        o = [('piel', s.cara(p, 1.25)), ('pelo', s.pelo(p, mech, .03)), ('pelo', barba * s.cabeza), ('lino', T - .006), ('lino', s.manga(p, .2, .40, .066, .064)), ('lino', s.puno(p, .405, .072)),
             ('piel', s.manga(p, .36, s.cx + .02, .052, .046)), ('piel', s.manga(p, s.cx, s.mx - .05, .050, .040)), ('venda', s.manga(p, s.cx + .07, s.mx - .07, .050, .044)),
             ('correa', s.manga(p, s.mx - .10, s.mx - .02, .056, .045)), ('correa', s.puno(p, s.mx - .105, .062, .012)), ('correa', s.mano(p, 1.15)),
             ('pantalon', s.pierna_(p, .30)), ('bota', s.zapato(p, .33, .062, .135, .042))]
        peto = np.maximum(T - .020, np.maximum(np.abs(x) - .118 - np.clip(1.30 - y, 0, .2) * .5, np.maximum(y - 1.335, -p[..., 2] - .01)))
        tir = np.maximum(T - .022, np.maximum(np.abs(np.abs(x) - .105) - .020, np.where(p[..., 2] > 0, 1.30 - y, .9)))
        tir = np.minimum(tir, np.maximum(T - .022, np.maximum(np.abs(np.abs(x) - .06 - (y - 1.1) * .16) - .018, np.where(p[..., 2] < 0, 1.04 - y, .9))))
        o += [('mandil', peto), ('correa', tir), ('correa', s.cinto(p, 1.07, .018, .032))]
        o += [('correa', caja(p, (-.215, .975, .055), (.045, .06, .035), .012)), ('hierro', eli(p, (.0, 1.07, .165), (.034, .028, .012))),
              ('hierro', cap(p, (.215, 1.06, .07), (.235, .84, .06), .010, .008)), ('hierro', cap(p, (.235, 1.05, .05), (.20, .85, .09), .010, .008))]
        return o

    def ropa(s, p):
        d = campana(p, 1.09, .60, .205, .235, 1.05, 5, .02, .01); ang = np.abs(np.arctan2(p[..., 0], p[..., 2]))
        return [('mandil', np.maximum(capa_de(d + .012, .012), np.maximum((ang - 1.45) * .2, np.maximum(p[..., 1] - 1.09, .60 - p[..., 1])))),
                ('lino', np.maximum(campana(p, 1.07, .915, .192, .205, 1.12, 7, .03, .01), -p[..., 2] * 0 - 9))]

    def cosa(s, p):
        q = s.en_mano(p)
        return [('mango', cap(q, (0, .13, 0), (0, -.40, 0), .015, .017)), ('hierro', np.minimum(caja(q, (0, -.42, .045), (.034, .036, .075), .010), cap(q, (0, -.42, -.01), (0, -.42, -.12), .034, .008)))]


class Tabernera(Cuerpo):
    nombre = 'marta'; alto = 1.70; ancho, fondo = 1.03, 1.12; hx = .172; brazo = 1.08; cabeza = 1.04
    R = {'piel': rampa('b06f54', 'dc9f7e', 'f3bf9b', 'fdd8b8'), 'pelo': rampa('2a1810', '47291a', '633c26', '7e5236'), 'tela': rampa('938770', 'baae94', 'd9cfb6', 'efe7d2'), 'blusa': rampa('a39b89', 'c9c2b0', 'e6e0cf', 'f8f4e6'),
         'corpino': rampa('521a10', '7a2c1b', '9f4128', 'b95838'), 'falda': rampa('33211a', '4d3326', '674635', '805b45'), 'delantal': rampa('8f8367', 'b5a98a', 'd4c9aa', 'e9e0c6'), 'cuero': rampa('2a190f', '46291a', '65402a', '835838'),
         'madera': rampa('5a3516', '835122', 'aa7236', 'c8914c'), 'hierro': rampa('22262b', '444b53', '6d767e'), 'espuma': rampa('d8cba6', 'f0e6c8', 'fffbea')}

    def cuerpo(s, p):
        q = s.hp(p); m = espejo(q); T = s.torso(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]
        T = smin(T, eli(espejo(p), (.072, 1.285, .085), (.074, .070, .062)), .045)
        T = np.maximum(T, 0) + np.minimum(T, 0)
        pan = smin(eli(q, (0, 1.755, -.025), (.134, .118, .135)), eli(q, (0, 1.66, -.075), (.105, .085, .080)), .04)
        pan = np.maximum(pan, (1.715 + q[..., 2] * 1.05 - q[..., 1]) * .69)
        mono = [((-.05, 1.80, .085), (-.112, 1.66, .075), .026), ((.05, 1.80, .085), (.112, 1.66, .075), .026), ((-.11, 1.68, .04), (-.122, 1.55, .05), .015), ((.11, 1.68, .04), (.122, 1.55, .05), .015), ((0, 1.62, -.12), (0, 1.60, -.155), .056)]
        nudo = np.minimum(cap(q, (0, 1.59, -.14), (-.05, 1.50, -.16), .018, .012), cap(q, (0, 1.59, -.14), (.05, 1.49, -.155), .018, .012))
        escote = eli(p, (0, 1.40, .085), (.085, .075, .10))
        o = [('piel', smin(s.cara(p, .85, True, .85), np.maximum(T + .004, 1.30 - y), .02)), ('pelo', s.pelo(p, mono)), ('tela', pan * s.cabeza), ('tela', nudo * s.cabeza),
             ('blusa', np.maximum(np.maximum(T - .004, -escote), 1.24 - y)), ('corpino', np.maximum(np.maximum(T - .012, -(escote - .022)), np.maximum(.98 - y, np.abs(x) - .150 - np.clip(1.36 - y, 0, 1) * 2))),
             ('blusa', s.manga(p, .175, .37, .070, .064)), ('blusa', s.manga(p, .36, s.cx + .01, .064, .058)), ('blusa', s.puno(p, s.cx + .012, .064)),
             ('piel', s.manga(p, s.cx, s.mx, .043, .032)), ('piel', s.mano(p, .88)), ('tela', s.pierna_(p, .14, .07, .055, .046)), ('cuero', s.zapato(p, .17, .050, .115)),
             ('delantal', s.cinto(p, 1.065, .014, .022))]
        for k in range(5): o.append(('cuero', np.maximum(T - .020, np.minimum(np.abs((x) * .8 + (y - 1.09 - k * .038) * .6), np.abs(x * .8 - (y - 1.09 - k * .038) * .6)) - .004 + np.maximum(np.abs(x) - .022, 0) + np.maximum(-z, 0))))
        return o

    def ropa(s, p):
        f = campana(p, 1.05, .235, .150, .335, 1.12, 13, .035, .004); ang = np.abs(np.arctan2(p[..., 0], p[..., 2])); y = p[..., 1]
        pa = np.minimum(caja(p, (-.115, .97, .165), (.034, .10, .018), .012), cap(p, (-.13, .92, .18), (-.10, .78, .235), .032, .022))
        q = p - np.array([.10, .95, .175])
        lla = np.minimum(np.abs(np.hypot(q[..., 0], q[..., 1]) - .024) + np.abs(q[..., 2] - .01) - .007, np.minimum(cap(p, (.095, .92, .20), (.085, .84, .222), .008, .008), cap(p, (.11, .92, .20), (.12, .84, .222), .008, .008)))
        lazo = np.minimum(np.minimum(cap(p, (0, 1.065, -.14), (-.06, 1.03, -.17), .020, .014), cap(p, (0, 1.065, -.14), (.06, 1.03, -.17), .020, .014)), np.minimum(cap(p, (0, 1.06, -.15), (-.04, .80, -.225), .014, .016), cap(p, (0, 1.06, -.15), (.045, .82, -.22), .014, .016)))
        return [('falda', f), ('corpino', campana(p, 1.05, .955, .158, .190, 1.12, 11, .05)), ('delantal', np.maximum(np.maximum(campana(p, 1.055, .37, .166, .322, 1.12, 13, .030), (ang - .95) * .2), -p[..., 2])), ('tela', pa), ('hierro', lla), ('delantal', lazo)]

    def cosa(s, p):
        q = s.en_mano(p) - np.array([-.085, 0, 0]); r = np.hypot(q[..., 0], q[..., 2])
        j = np.maximum(r - .062 + q[..., 1] * .08, np.abs(q[..., 1]) - .085)
        asa = np.maximum(np.abs(np.hypot((q[..., 0] - .062), q[..., 1] * .85) - .042) - .010, np.abs(q[..., 2]) - .012)
        return [('madera', np.minimum(j, asa)), ('hierro', np.maximum(np.abs(r - .064 + q[..., 1] * .08) - .005, np.minimum(np.abs(q[..., 1] - .05), np.abs(q[..., 1] + .055)) - .010)),
                ('espuma', smin(eli(q, (0, .088, 0), (.060, .026, .060)), eli(q, (-.025, .105, .015), (.028, .022, .028)), .02))]


class Pescador(Cuerpo):
    nombre = 'nico'; alto = 1.78; ancho, fondo = 1.18, 1.18; barriga = .012; brazo = 1.22; pierna = 1.15; sep = .115; hx = .205; cabeza = .98
    R = {'piel': rampa('8c5140', 'b87862', 'd69a80', 'e9b79c'), 'pelo': rampa('8d8a84', 'b5b2aa', 'd6d4cc', 'f0efe8'), 'sombrero': rampa('1e211d', '32362f', '474c42', '5e6455'), 'abrigo': rampa('171e2c', '253044', '34425b', '475873', '5d6f89'),
         'lana': rampa('564a37', '78694f', '988768', 'b3a382'), 'cinto': rampa('2a190f', '46291a', '65402a', '835838'), 'pantalon': rampa('24251f', '38392f', '4d4d40', '625f4e'), 'remiendo': rampa('3a2b20', '57412f', '715741'),
         'bota': rampa('17130f', '2a241d', '3e362c', '564b3d'), 'cana': rampa('4a3218', '74522a', '9c7440'), 'hilo': rampa('9a9a90', 'd0d0c4')}

    def cuerpo(s, p):
        q = s.hp(p); m = espejo(q); T = s.torso(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]
        barba = smin(eli(q, (0, 1.57, .060), (.088, .068, .075)), cap(q, (0, 1.55, .09), (0, 1.475, .105), .050, .026), .04)
        barba = smin(barba, cap(m, (.092, 1.68, .02), (.060, 1.58, .06), .022, .030), .03)
        barba = np.maximum(barba, -eli(q, (0, 1.70, .10), (.075, .080, .08)))
        r = np.hypot(q[..., 0], q[..., 2] + .01); h = q[..., 1]
        copa = np.maximum(r - .140 + (h - 1.74) * .20, np.abs(h - 1.80) - .075) - .008
        ala = np.maximum(np.abs(h - 1.750 + np.maximum(r - .12, 0) * .62) - .015, np.maximum(r - .200, .10 - r)) - .004
        o = [('piel', s.cara(p, 1.35)), ('pelo', np.maximum(s.pelo(p, [((-.1, 1.68, -.02), (-.14, 1.61, .0), .03), ((.1, 1.68, -.02), (.14, 1.61, .0), .03)]), (h - 1.735))), ('pelo', barba * s.cabeza), ('sombrero', np.minimum(copa, ala) * s.cabeza),
             ('lana', np.maximum(np.abs(np.hypot(x, z * 1.05 + .008) - .080) - .020, np.abs(y - 1.50) - .045)), ('lana', T - .004)]
        abre = np.where(z > 0, .060 - np.abs(x) - np.clip(y - 1.25, 0, 1) * .12, -1)
        o += [('abrigo', np.maximum(T - .020, abre)), ('abrigo', s.manga(p, .2, s.cx, .076, .068)), ('abrigo', s.manga(p, s.cx, s.mx - .05, .068, .060)), ('abrigo', s.puno(p, s.mx - .055, .070, .030)), ('lana', s.manga(p, s.mx - .05, s.mx - .015, .042, .040)),
              ('piel', s.mano(p, 1.05)), ('pantalon', s.pierna_(p, .26)), ('bota', s.zapato(p, .34, .058, .135)), ('remiendo', np.maximum(np.abs(np.hypot(espejo(p)[..., 0] - s.sep * 1.02, z + .008) - .078) - .012, np.abs(y - .37) - .045)),
              ('cinto', s.cinto(p, 1.07, .018, .026)), ('hilo', eli(p, (0, 1.07, .160), (.028, .024, .012)))]
        sol = np.minimum(cap(espejo(p), (.075, 1.49, .055), (.105, 1.40, .118), .028, .026), cap(espejo(p), (.105, 1.40, .118), (.060, 1.28, .150), .026, .008))
        cuello = np.maximum(aro(p, 1.485, .098, .092, .022, .038), z - .05)
        return o + [('abrigo', sol), ('abrigo', cuello)]

    def ropa(s, p):
        d = campana(p, 1.08, .70, .196, .232, 1.08, 6, .025, .004); ang = np.abs(np.arctan2(p[..., 0], p[..., 2]))
        return [('abrigo', np.maximum(capa_de(d + .014, .014), np.maximum((.32 - ang) * .2, np.maximum(p[..., 1] - 1.08, .70 - p[..., 1])))),
                ('cinto', np.minimum(caja(p, (.215, .99, .09), (.040, .05, .030), .012), cap(p, (-.165, 1.06, .150), (-.170, .86, .165), .022, .012)))]

    def cosa(s, p):
        q = s.en_mano(p)
        return [('cana', np.minimum(cap(q, (0, .26, 0), (0, -.55, 0), .016, .011), cap(q, (0, -.55, 0), (0, -1.30, .055), .011, .007))), ('cinto', cap(q, (0, .20, 0), (0, -.05, 0), .021, .021))]


class Joven(Cuerpo):
    nombre = 'emi'; alto = 1.72; ancho, fondo = .98, 1.0; hx = .172; cabeza = 1.02; brazo = .98
    R = {'piel': rampa('ad7257', 'd59f7e', 'edbd99', 'f9d6b6'), 'pelo': rampa('24160e', '3e281a', '593b27', '745138'), 'bufanda': rampa('4d4132', '6e5f4a', '8f7e65', 'a99a80'), 'tunica': rampa('2b2f1c', '42472c', '5a5f3d', '727651'),
         'lino': rampa('6f6552', '938873', 'b2a78f', 'cabfa7'), 'cuerda': rampa('3b2516', '5e3e25', '81593a'), 'pantalon': rampa('2c241c', '43382c', '5a4c3d', '70604e'), 'venda': rampa('756b58', '988c75', 'b7ab92'), 'remiendo': rampa('4a332c', '684840', '80604f'),
         'zapato': rampa('2c1c12', '4a301f', '68462f', '835c40'), 'hierro': rampa('1d2126', '383f47')}

    def cuerpo(s, p):
        T = s.torso(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]
        mech = [((-.02, 1.84, .07), (-.07, 1.70, .148), .034), ((.0, 1.84, .07), (.02, 1.715, .155), .030), ((.04, 1.84, .07), (.095, 1.70, .135), .034), ((-.06, 1.83, .05), (-.125, 1.68, .10), .034), ((-.10, 1.72, .0), (-.155, 1.62, .02), .036), ((.10, 1.72, .0), (.155, 1.62, .02), .036),
                ((-.08, 1.83, -.02), (-.165, 1.80, .0), .036), ((.08, 1.83, -.02), (.165, 1.82, -.02), .036), ((.0, 1.85, -.02), (.06, 1.905, -.03), .032), ((-.02, 1.85, -.05), (-.07, 1.895, -.09), .032), ((-.06, 1.62, -.09), (-.09, 1.52, -.12), .036), ((.06, 1.62, -.09), (.09, 1.52, -.12), .036), ((0, 1.62, -.1), (0, 1.50, -.13), .038)]
        q = p.copy(); q[..., 1] = y - np.clip(z, -.2, .2) * -.18
        buf = smin(aro(q, 1.46, .125, .118, .036, .042), aro(q, 1.415, .165, .138, .034, .034), .02)
        buf = smin(buf, cap(p, (.09, 1.42, .13), (.115, 1.20, .135), .034, .030), .02)
        return [('piel', s.cara(p, 1.0)), ('pelo', s.pelo(p, mech)), ('bufanda', buf), ('tunica', T - .008), ('tunica', s.manga(p, .175, .34, .072, .074)), ('tunica', s.puno(p, .345, .080, .014)), ('lino', s.manga(p, .32, s.cx, .056, .050)), ('lino', s.manga(p, s.cx, s.mx - .02, .050, .042)),
                ('lino', s.puno(p, s.mx - .025, .044, .012)), ('piel', s.mano(p, .95)), ('pantalon', s.pierna_(p, .27, .085, .068, .070)), ('venda', s.pierna_(p, .12, .06, .045, .046)), ('zapato', s.zapato(p, .15, .054, .125)), ('cuerda', s.cinto(p, 1.05, .016, .022)), ('cuerda', s.cinto(p, 1.03, .014, .012, .16))]

    def ropa(s, p):
        c = np.minimum(cap(p, (.05, 1.04, .115), (.055, .80, .165), .009, .010), cap(p, (.075, 1.04, .11), (.09, .84, .155), .009, .010))
        return [('tunica', campana(p, 1.05, .72, .150, .200, 1.2, 8, .035, .014)), ('cuerda', c), ('zapato', caja(p, (-.165, .96, .075), (.048, .055, .035), .014))]


class Nina(Cuerpo):
    nombre = 'lia'; alto = 1.27; cad, pec, cue, hom = .86, .98, 1.355, 1.275; hx, cx, mx = .155, .39, .575; pier, rod, tob = .80, .44, .10; sep = .095; cabeza = 1.30; ancho, fondo = .90, 1.02; brazo = 1.08; pierna = 1.0
    R = {'piel': rampa('b77a62', 'e2a98c', 'f8cbae', 'ffe2c9'), 'pelo': rampa('4a2e18', '6f4a28', '94683c', 'b58a56'), 'capa': rampa('45101a', '6b1c27', '8e2c36', 'a94148'), 'vestido': rampa('2e3c46', '465863', '60747f', '7d919a'),
         'delantal': rampa('8f8367', 'b5a98a', 'd4c9aa', 'ebe2c9'), 'media': rampa('847b68', 'aaa08b', 'c9c0aa'), 'zapato': rampa('2c1810', '4c2c1c', '6e432b', '8a5a3b'), 'laton': rampa('5b3d14', '8f6722', 'c09640', 'e8c670'), 'luz': rampa('ffd070', 'ffeaa8', 'fffbe0'), 'remiendo': rampa('55483a', '75654f', '8f7d64')}

    def cuerpo(s, p):
        q = s.hp(p); m = espejo(q); T = s.torso(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]
        cap_ = smin(eli(q, (0, 1.735, -.035), (.150, .155, .160)), eli(q, (0, 1.62, -.04), (.140, .120, .135)), .05)
        cap_ = smin(cap_, cap(q, (0, 1.82, -.10), (0, 1.80, -.225), .06, .012), .06)
        cap_ = np.maximum(cap_, -np.minimum(eli(q, (0, 1.665, .13), (.103, .150, .150)), eli(q, (0, 1.70, .0), (.122, .128, .128))))
        flequillo = [((-.01, 1.825, .06), (-.095, 1.70, .098), .030), ((.01, 1.825, .06), (.095, 1.70, .098), .030)]
        tr = 9.0
        for k in range(5): tr = np.minimum(tr, eli(m, (.098 - k * .004, 1.575 - k * .040, .085 + k * .012), (.022, .026, .022)))
        tr = np.minimum(tr, cap(m, (.082, 1.40, .135), (.080, 1.355, .140), .018, .006))
        return [('piel', s.cara(p, .72, False, .8)), ('pelo', s.pelo(p, flequillo)), ('capa', cap_ * s.cabeza), ('pelo', tr * s.cabeza), ('vestido', T - .004), ('vestido', s.manga(p, .16, s.cx, .062, .060)), ('vestido', s.manga(p, s.cx, s.mx - .05, .060, .056)),
                ('vestido', s.puno(p, s.mx - .04, .046, .014)), ('piel', s.mano(p, .9)), ('media', s.pierna_(p, .10, .07, .052, .048)), ('zapato', s.zapato(p, .095, .052, .115)), ('zapato', np.maximum(cap(espejo(p), (s.sep, .30, .0), (s.sep, .06, .02), .06, .062), np.abs(y - .135 + z * .4) - .012)), ('delantal', s.cinto(p, .985, .014, .020))]

    def ropa(s, p):
        ang = np.abs(np.arctan2(p[..., 0], p[..., 2])); x, y, z = p[..., 0], p[..., 1], p[..., 2]
        esc = campana(p, 1.40, 1.07, .10, .300, 1.22, 9, .03); esc = np.maximum(esc, np.maximum(-(esc + .055), np.where(z > 0, .012 - np.abs(x) + (1.36 - y) * .12, -1)))
        lazo = np.minimum(np.minimum(cap(p, (0, 1.335, .13), (-.045, 1.36, .14), .013, .012), cap(p, (0, 1.335, .13), (.045, 1.36, .14), .013, .012)), np.minimum(cap(p, (0, 1.335, .13), (-.03, 1.23, .175), .008, .009), cap(p, (0, 1.335, .13), (.03, 1.22, .175), .008, .009)))
        return [('vestido', campana(p, .99, .325, .135, .300, 1.1, 11, .04)), ('delantal', np.maximum(np.maximum(campana(p, .995, .44, .152, .292, 1.1, 11, .034), (ang - .85) * .2), -z)), ('capa', esc), ('capa', lazo)]

    def cosa(s, p):
        q = s.en_mano(p); r = np.hypot(q[..., 0], q[..., 2]); y = q[..., 1]
        base = np.maximum(r - .058, np.abs(y + .315) - .020) - .004
        techo = np.maximum(r - .052 - (-.145 - y) * .5, np.abs(y + .155) - .024) - .003
        asa = np.maximum(np.abs(np.hypot(q[..., 0], (y + .11) * .75) - .070) - .006, np.maximum(np.abs(q[..., 2]) - .007, -.14 - y))
        lados = np.minimum(cap(espejo(q), (.062, -.16, 0), (.062, -.31, 0), .008, .008), cap(q[..., [2, 1, 0]] * np.array([1, 1, 1]), (.0, -.12, 0), (0, -.15, 0), .02, .02))
        return [('laton', np.minimum(np.minimum(base, techo), np.minimum(asa, lados))), ('luz', eli(q, (0, -.235, 0), (.046, .066, .046)))]


class Anciano(Cuerpo):
    nombre = 'tobias'; alto = 1.74; ancho, fondo = 1.06, 1.02; hx = .182; brazo = 1.0; cabeza = 1.0
    R = {'piel': rampa('9a6350', 'c08a72', 'dbab91', 'edc8af'), 'pelo': rampa('9a9890', 'c0beb6', 'dddbd3', 'f5f4ee'), 'lino': rampa('5c5140', '7d705b', '9b8d76', 'b4a78f'), 'chaleco': rampa('2f281c', '4a402d', '655942', '7e7156'),
         'cuerda': rampa('43321c', '6a5231', '917550'), 'pantalon': rampa('2f261d', '483b2f', '61513f', '776650'), 'zapato': rampa('2c1e13', '493322', '674a34', '806148'), 'hierro': rampa('22262b', '444b53', '6d767e'), 'palo': rampa('4a3421', '6f5135', '94714c'), 'paja': rampa('6b4f22', '977437', 'c09b52', 'dcbd74')}

    def cuerpo(s, p):
        q = s.hp(p); m = espejo(q); T = s.torso(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]
        barba = smin(cap(m, (.090, 1.66, .02), (.055, 1.57, .06), .020, .026), cap(q, (0, 1.555, .085), (0, 1.455, .110), .044, .012), .04)
        barba = smin(barba, cap(m, (.012, 1.605, .125), (.045, 1.575, .108), .014, .010), .015)
        lados = smin(eli(q, (0, 1.68, -.06), (.122, .105, .088)), eli(m, (.095, 1.70, -.01), (.032, .060, .050)), .03)
        for a, b, r in (((-.10, 1.72, -.02), (-.165, 1.70, .0), .034), ((.10, 1.72, -.02), (.165, 1.71, -.01), .034), ((-.10, 1.65, -.05), (-.15, 1.57, -.05), .034), ((.10, 1.65, -.05), (.15, 1.58, -.05), .034), ((-.04, 1.62, -.11), (-.05, 1.52, -.14), .036), ((.04, 1.62, -.11), (.05, 1.52, -.14), .036), ((0, 1.62, -.11), (0, 1.53, -.15), .036), ((-.03, 1.83, .01), (.03, 1.852, .03), .010)):
            lados = smin(lados, cap(q, a, b, r, .004), .02)
        abre = np.where(z > 0, .075 - np.abs(x) - np.clip(y - 1.30, 0, 1) * .10, -1)
        o = [('piel', s.cara(p, 1.35)), ('pelo', lados * s.cabeza), ('pelo', barba * s.cabeza), ('lino', T - .005), ('chaleco', np.maximum(np.maximum(T - .018, abre), np.maximum(1.075 - y, np.abs(x) - .175 * s.ancho))),
             ('lino', s.manga(p, .18, s.cx, .066, .058)), ('lino', s.puno(p, s.cx + .02, .064, .024)), ('piel', s.manga(p, s.cx, s.mx, .038, .030)), ('piel', s.mano(p, 1.0)), ('pantalon', s.pierna_(p, .30, .086, .070, .072)), ('piel', s.pierna_(p, .1, .05, .040, .038)), ('zapato', s.zapato(p, .12, .054, .130)), ('cuerda', s.cinto(p, 1.05, .014, .020))]
        return o

    def ropa(s, p):
        q = p - np.array([.125, .975, .150])
        lla = np.minimum(np.abs(np.hypot(q[..., 0], q[..., 1]) - .022) + np.abs(q[..., 2]) - .007, np.minimum(cap(p, (.12, .95, .16), (.11, .87, .175), .007, .007), cap(p, (.13, .95, .16), (.14, .88, .172), .007, .007)))
        return [('lino', campana(p, 1.05, .755, .158, .196, 1.18, 8, .03, .008)), ('cuerda', np.minimum(cap(p, (.06, 1.04, .12), (.075, .74, .17), .009, .010), cap(p, (.08, 1.04, .115), (.095, .84, .16), .009, .009))), ('lino', cap(p, (-.10, 1.03, .13), (-.085, .82, .175), .026, .030)), ('hierro', lla)]

    def cosa(s, p):
        q = s.en_mano(p); y = q[..., 1]; r = np.hypot(q[..., 0] * 1.25, q[..., 2]); k = np.clip((-.62 - y) / .42, 0, 1); ang = np.arctan2(q[..., 0], q[..., 2])
        esc = np.maximum(r - (.024 + .070 * k ** .8) * (1 + .10 * np.sin(ang * 11)), np.maximum(y + .60, -1.05 + .03 * np.sin(ang * 11) - y))
        return [('palo', cap(q, (0, .42, 0), (0, -.66, 0), .014, .017)), ('paja', esc), ('cuerda', np.maximum(np.abs(r - .030 - .07 * k ** .8) - .008, np.minimum(np.abs(y + .635), np.abs(y + .70)) - .010))]


class Encapuchado(Cuerpo):
    nombre = 'capa'; alto = 1.84; ancho, fondo = 1.16, 1.14; hx = .20; brazo = 1.18; pierna = 1.12; sep = .115; cabeza = 1.0
    R = {'piel': rampa('0b0a0c', '151216', '201b1f'), 'mano': rampa('6d5040', '92705a', 'b08c72'), 'tela': rampa('0e0e11', '1a1a1e', '28282c', '39383b', '4b4a4c'), 'capa': rampa('0d0d10', '18181c', '252529', '343438', '464548'),
         'cuero': rampa('160f0b', '281b14', '3d2a1f', '533b2c'), 'venda': rampa('17171a', '26262a', '38373a', '4a484a'), 'bota': rampa('100c0a', '1f1813', '30251d', '443529'), 'hierro': rampa('33302c', '5c564c', '8a8172')}

    def cuerpo(s, p):
        q = s.hp(p); T = s.torso(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]
        cap_ = smin(eli(q, (0, 1.735, -.02), (.148, .150, .160)), eli(q, (0, 1.61, -.03), (.145, .120, .140)), .05)
        cap_ = smin(cap_, cap(q, (0, 1.85, .02), (0, 1.83, .125), .040, .020), .05)
        cap_ = np.maximum(cap_, -np.minimum(eli(q, (0, 1.665, .150), (.094, .145, .150)), eli(q, (0, 1.70, .0), (.118, .128, .128))))
        esc = smin(aro(p, 1.46, .135, .125, .040, .045), aro(p, 1.40, .185, .150, .040, .045), .03)
        corr = np.maximum(T - .022, np.abs((x + .0) * .66 + (y - 1.27) * .75) - .020)
        return [('piel', s.cara(p, 1.0, False)), ('capa', cap_ * s.cabeza), ('capa', esc), ('tela', T - .010), ('cuero', corr), ('hierro', eli(p, (.02, 1.255, .150), (.022, .024, .012))), ('capa', s.manga(p, .2, .36, .074, .070)), ('capa', s.puno(p, .365, .078, .014)), ('venda', s.manga(p, .34, s.cx, .056, .052)), ('venda', s.manga(p, s.cx, s.mx - .02, .054, .044)),
                ('cuero', s.puno(p, s.mx - .05, .050, .010)), ('cuero', s.puno(p, s.cx + .07, .058, .010)), ('cuero', s.mano(p, .98)), ('tela', s.pierna_(p, .26, .088, .068, .064)), ('bota', s.zapato(p, .36, .060, .130, .030)),
                ('cuero', s.cinto(p, 1.08, .018, .026)), ('cuero', s.cinto(p, 1.05, .016, .020, .20)), ('hierro', eli(p, (0, 1.08, .150), (.026, .024, .012)))]

    def ropa(s, p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]; ang = np.abs(np.arctan2(x, z))
        man = campana(p, 1.47, .40, .13, .36, 1.18, 9, .05, .035); man = np.maximum(np.maximum(man, -(man + .030)), (1.75 - ang) * .22)
        return [('tela', campana(p, 1.07, .72, .172, .215, 1.12, 7, .035, .022)), ('capa', man), ('cuero', np.minimum(caja(p, (-.205, .98, .075), (.042, .05, .032), .012), caja(p, (.205, .98, .075), (.042, .05, .032), .012)))]


# ---- Otros tres vecinos, con el cuerpo de los anteriores y su propia ropa ------------------------------------------------
class Rosa(Tabernera):
    nombre = 'rosa'; alto = 1.64; cabeza = 1.12; ancho, fondo = 1.30, 1.36; hx = .19; brazo = 1.30; sep = .115; lamina = (431, 264, 1413, 454, 928); pecho = .185
    def cuerpo(s, p):
        c = [(.0, 1.44, .125), (.03, 1.435, .125), (-.03, 1.435, .125), (.058, 1.45, .115), (-.058, 1.45, .115), (.08, 1.475, .10), (-.08, 1.475, .10)]
        return Tabernera.cuerpo(s, p) + [('cuero', s.bota(p, .22, .062, .135)), ('madera', np.min([eli(p, (x, y - .03, z + .02), (.020,) * 3) for x, y, z in c], 0))]
    def ropa(s, p): return falda_de(p, .22, .355, .185, .195, .39)
    R = {**Tabernera.R, 'pelo': rampa('4a4642', '6e6963', '938d85', 'b5afa6'), 'tela': rampa('203a3a', '2f5553', '43716c', '5f8f88'), 'corpino': rampa('1c3020', '2c4a30', '416843', '5b8558'), 'falda': rampa('2c2634', '40384c', '584d66', '706480')}
    def cosa(s, p):                 # una cesta con manzanas
        q = s.en_mano(p) - np.array([-.02, -.17, 0]); r = np.hypot(q[..., 0], q[..., 2] * .8); y = q[..., 1]
        asa = np.maximum(np.abs(np.hypot(q[..., 0], y + .05) - .125) - .010, np.maximum(np.abs(q[..., 2]) - .014, -.04 - y))
        fr = np.minimum(np.minimum(eli(q, (.045, -.02, .03), (.045,) * 3), eli(q, (-.05, -.02, .02), (.045,) * 3)), np.minimum(eli(q, (0, -.02, -.06), (.045,) * 3), eli(q, (0, -.01, .08), (.042,) * 3)))
        return [('madera', np.minimum(np.maximum(r - .125 - y * .25, np.abs(y + .085) - .060) - .004, asa)), ('fruta', fr)]
Rosa.R['fruta'] = rampa('7a1a16', 'b02f22', 'd8543a')


class Ines(Tabernera):
    nombre = 'ines'; alto = 1.62; ancho, fondo = .94, 1.0; cabeza = 1.12; brazo = 1.12; sep = .105; lamina = (425, 235, 1446, 440, 901); pecho = .125
    def cuerpo(s, p):
        tr = np.min([eli(p, (.105 + .006 * k * (k < 4), 1.56 - k * .046, .035 + .085 * min(k / 3, 1)), (.036 - .002 * k, .034, .032)) for k in range(7)], 0)
        return Tabernera.cuerpo(s, p) + [('cuero', s.bota(p, .23, .056, .130)), ('pelo', tr), ('espuma', eli(p, (-.085, 1.33, .135), (.040, .032, .020)))]
    def ropa(s, p): return falda_de(p, .285, .305, .145, .155, .375)
    R = {**Tabernera.R, 'pelo': rampa('4a1c0c', '84381a', 'b05427', 'cf733c'), 'tela': rampa('4a2440', '6c385c', '8e517b', 'ad6f98'), 'corpino': rampa('2b2438', '423852', '5d5070', '796b8c'), 'falda': rampa('20303c', '304655', '466173', '5f7d8f')}
    def cosa(s, p): return []


class Tomas(Joven):
    nombre = 'tomas'; alto = 1.86; cabeza = 1.08; ancho, fondo = 1.22, 1.18; hx = .195; brazo = 1.28; pierna = 1.18; sep = .13; lamina = (429, 265, 1436, 470, 953); pecho = .185
    R = {**Joven.R, 'pelo': rampa('1a120d', '2f211a', '463326', '5f4836'), 'tunica': rampa('2c1014', '49191f', '69272c', '8a3a3b'), 'bufanda': rampa('23262b', '3a3f46', '555c65', '737b85'), 'zapato': rampa('21140e', '38241a', '503527', '6a4833'),
         'acero': rampa('2a2f36', '474f59', '6c7682', '98a3ae'), 'palo': rampa('4a3421', '6f5135', '94714c')}
    def cuerpo(s, p):
        q = s.hp(p); h = q[..., 1]; r = np.hypot(q[..., 0], q[..., 2] + .01)
        casco = np.maximum(smin(eli(q, (0, 1.76, -.01), (.146, .135, .152)), cap(q, (0, 1.88, -.01), (0, 1.93, -.01), .018, .008), .02), 1.735 - h)
        ala = np.maximum(np.abs(h - 1.742 + np.maximum(r - .14, 0) * .55) - .012, np.maximum(r - .192, .11 - r)) - .004
        orejera = cap(espejo(q), (.112, 1.70, .01), (.095, 1.58, .03), .026, .020)
        return [(m, np.maximum(d, h - 1.745) if m == 'pelo' else d) for m, d in Joven.cuerpo(s, p)] + [('acero', np.minimum(casco, ala) * s.cabeza), ('zapato', orejera * s.cabeza), ('zapato', s.bota(p, .30, .064, .140, .035)), ('pantalon', s.pierna_(p, .34, .092, .080, .076))]
    def ropa(s, p):
        m = espejo(p); f = campana(p, 1.05, .70, .182, .225, 1.12, 7, .025, .006)
        return [('tunica', f), ('zapato', s.cinto(p, 1.0, .030, .026) - .006), ('zapato', caja(m, (.165, .93, .125), (.050, .055, .034), .016)), ('zapato', cap(p, (.0, 1.0, .175), (.015, .82, .205), .014, .012))]
    def cosa(s, p):
        q = s.en_mano(p); y = q[..., 1]
        punta = np.maximum(np.abs(q[..., 0]) / .012 + np.abs(q[..., 2]) / np.maximum(.040 * np.clip((y + 1.36) / .16, 0, 1) * np.clip((-1.10 - y) / .04, 0, 1), 1e-3) - 1, 0 * y) * .010 - .002
        return [('palo', cap(q, (0, .42, 0), (0, -1.12, 0), .015, .015)), ('acero', np.maximum(punta, np.maximum(-1.35 - y, y + 1.08)))]


def falda_de(p, bajo, vuelo, talle, peto, mandil=0.0):
    """Falda con el faldón del corpiño y, si lleva, el mandil y su lazo por detrás."""
    ang = np.abs(np.arctan2(p[..., 0], p[..., 2])); y = p[..., 1]
    o = [('falda', campana(p, 1.05, bajo, talle, vuelo, 1.10, 13, .035, .004)), ('corpino', campana(p, 1.07, .955, peto, peto + .030, 1.10, 11, .03))]
    if mandil:
        z = -talle / 1.10
        lazo = np.minimum(np.minimum(cap(p, (0, 1.03, z), (-.07, 1.045, z - .03), .016, .022), cap(p, (0, 1.03, z), (.07, 1.045, z - .03), .016, .022)), np.minimum(cap(p, (0, 1.03, z - .01), (-.03, .83, z - .07), .013, .016), cap(p, (0, 1.03, z - .01), (.035, .85, z - .065), .013, .016)))
        o += [('delantal', np.maximum(np.maximum(campana(p, 1.04, mandil, talle + .014, talle + (vuelo - talle) * ((1.05 - mandil) / (1.05 - bajo)) ** .8 + .012, 1.10, 13, .030), (ang - 1.05) * .2), -p[..., 2])), ('delantal', lazo)]
    return o


Rosa.ojos = lambda s: dict(iris='4a3a2a', ceja='6e6963', boca='a85a4c', arruga=True)
Ines.ojos = lambda s: dict(iris='3f5f4a', ceja='652c14', boca='b85a4c', arruga=False)
Tomas.ojos = lambda s: dict(iris='3a3a30', ceja='2f211a', boca='8a4c3e', arruga=False)


# ---- Malla ------------------------------------------------------------------------------------------------------------
def redes(f, lo, hi, h):
    lo = np.array(lo, float); n = np.ceil((np.array(hi) - lo) / h).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * h for i in range(3)], indexing='ij'), -1)
    V = f(g); S = V < 0; c = np.zeros(tuple(n - 1) + (3,)); k = np.zeros(tuple(n - 1)); s = [slice(None, -1), slice(1, None)]
    for e in range(3):
        o = [a for a in range(3) if a != e]
        for u in range(2):
            for v in range(2):
                i0 = [0] * 3; i1 = [0] * 3; i0[e], i1[e] = s[0], s[1]; i0[o[0]] = i1[o[0]] = s[u]; i0[o[1]] = i1[o[1]] = s[v]
                A, B = V[tuple(i0)], V[tuple(i1)]; cr = (A < 0) != (B < 0); t = np.where(cr, A / np.where(cr, A - B, 1), 0)
                c[..., e] += t; c[..., o[0]] += cr * u; c[..., o[1]] += cr * v; k += cr
    act = k > 0; idx = -np.ones(act.shape, int); idx[act] = np.arange(act.sum()); P = lo + (np.argwhere(act) + c[act] / k[act][:, None]) * h; T = []
    for e in range(3):
        o = [(e + 1) % 3, (e + 2) % 3]; i0 = [slice(1, -1)] * 3; i1 = [slice(1, -1)] * 3; i0[e], i1[e] = slice(0, -1), slice(1, None)
        A, B = S[tuple(i0)], S[tuple(i1)]; q = np.argwhere(A != B); base = q.copy(); base[:, o[0]] += 1; base[:, o[1]] += 1; dentro = A[tuple(q.T)]
        def en(a, b):
            w = base.copy(); w[:, o[0]] -= a; w[:, o[1]] -= b; return idx[tuple(w.T)]
        a, b, cc, d = en(1, 1), en(0, 1), en(0, 0), en(1, 0)
        for x_, y_, z_ in ((a, b, cc), (a, cc, d)): T.append(np.where(dentro[:, None], np.stack([x_, z_, y_], -1), np.stack([x_, y_, z_], -1)))
    T = np.concatenate(T); e = .003; N = np.stack([f(P + e * d) - f(P - e * d) for d in np.eye(3)], -1)
    return P, N / np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None], T[(T >= 0).all(1)]


def pesos(s, P, que):
    W = np.zeros((len(P), 15)); x, y, z = P.T; ax = np.abs(x); e = lambda v, c, k: np.clip((v - c) / k + .5, 0, 1)
    if que == 'cosa': W[:, 5] = 1; return W
    if que == 'ropa':                 # la tela cuelga de la cadera o de los hombros y abajo acompaña a los muslos
        t = e(y, s.pec + .02, .12); k = np.clip((s.cad - y) / (s.cad - s.rod), 0, 1) * .62; lado = e(x, 0, .26)
        W[:, 1] = t; W[:, 0] = (1 - t) * (1 - k); W[:, 9] = (1 - t) * k * (1 - lado); W[:, 12] = (1 - t) * k * lado
        return W
    for d, (br, mu) in (((x < 0), (3, 9)), ((x >= 0), (6, 12))):
        b = e(y, s.hom - .10, .05) * e(ax, s.hx + .01, .10) * (y < s.hom + .13) * d; c = e(ax, s.cx, .06); w = e(ax, s.mx, .03)
        W[:, br] += b * (1 - c); W[:, br + 1] += b * c * (1 - w); W[:, br + 2] += b * c * w
        l = e(-y, -(s.pier - .02), .09) * d; r = e(-y, -s.rod, .08); f = e(-y, -(s.tob + .02), .05)
        W[:, mu] += l * (1 - r); W[:, mu + 1] += l * r * (1 - f); W[:, mu + 2] += l * r * f
    cab = e(y, s.cue + .015, .05) * (np.hypot(x, z) < .30); cab = np.maximum(cab, ((z > .10 * s.fondo + s.barriga + .02) & (y > s.cue - .20 * s.cabeza) & (ax < .16) & (y > s.hom - .06)) * .9)
    W *= (1 - cab)[:, None]; queda = 1 - W.sum(1); W[:, 2] += cab; queda -= cab; t = e(y, s.pec - .02, .12)
    W[:, 1] += queda * t; W[:, 0] += queda * (1 - t)
    return W


def pintar(s, ps, c, rng):
    D = np.stack([d for _, d in ps]); cual = D.argmin(0); forma = c.shape[:-1]; x, y, z = c[..., 0], c[..., 1], c[..., 2]; ax = np.abs(x); ang = np.arctan2(x, z)
    ruido = rng.random(forma); g = np.floor(c / .055).astype(int); mancha = np.sin(g[..., 0] * 12.9 + g[..., 1] * 78.2 + g[..., 2] * 37.7) * 43758.5; mancha = mancha - np.floor(mancha)
    col = np.zeros(forma + (3,)); D2 = np.sort(D, 0)[:2]; junta = np.clip(1 - (D2[1] - D2[0]) / .016, 0, 1)
    for i, (mat, _) in enumerate(ps):
        R = s.R[mat]; q = cual == i; n = len(R); t = np.full(forma, (n - 1) * .62) + (ruido - .5) * .5
        if mat == 'pelo': t = (n - 1) * .55 + .8 * np.sin(ang * 14 + y * 26) + (ruido - .5) * .4
        elif mat in ('falda', 'vestido', 'delantal', 'capa', 'tunica', 'abrigo', 'tela'):
            t = (n - 1) * .56 + np.sin(ang * 13 + 1.3 * np.sin(ang * 3)) * .75 * np.clip((s.cad + .1 - y) * 3, .3, 1) + (ruido - .5) * .4 + (mancha - .5) * .7
        elif mat in ('lino', 'blusa', 'pantalon', 'chaleco'): t = (n - 1) * .58 + np.sin(ang * 9 + y * 11) * .5 + (ruido - .5) * .4 + (mancha - .5) * .5
        elif mat == 'mandil': t = 2.1 + (mancha - .5) * 1.8 + (ruido - .5) * .8
        elif mat in ('lana', 'cuerda'): t = (n - 1) * .5 + np.sin(y * 190 + np.sin(ang * 40) * .8) * .9 + (ruido - .5) * .4
        elif mat in ('venda', 'bufanda', 'media'): t = (n - 1) * .55 + np.sin(y * 95 + z * 20 + ax * 95) * .9
        elif mat in ('madera', 'palo', 'mango', 'cana', 'paja'): t = (n - 1) * .55 + np.sin(ang * 60 + z * 300 + x * 260) * .9 + (ruido - .5) * .4
        elif mat in ('bota', 'zapato'): t = t + (z > .05) * .4 - (y < .024) * 1.8
        elif mat == 'piel' and n > 3: t = 2.15 + (ruido - .5) * .15
        elif mat == 'luz': t = 1.6 + (ruido - .5) - 0 * t
        t = t - junta * (1.2 if mat not in ('hierro', 'laton', 'luz', 'hilo') else .3)
        col[q] = R[np.clip(np.round(t), 0, n - 1).astype(int)][q]
        if mat in ('falda', 'vestido', 'delantal', 'tunica', 'pantalon', 'lino', 'abrigo') and 'remiendo' in s.R or mat in ('falda', 'pantalon'):   # parches cosidos
            RR = s.R.get('remiendo', s.R[mat] * [1.18, 1.12, 1.0])
            for px, py, w in ((.13, .62, .035), (-.11, .55, .032), (.10, .84, .03), (-.15, .42, .035)):
                b = np.maximum(np.abs(x - px) - w, np.abs(y - py) - w); d = q & (z > 0) & (b < 0)
                col[d] = np.clip(RR[1 if len(RR) < 4 else 2], 0, 255); col[d & (b > -.012) & ((np.floor(x * 80) + np.floor(y * 80)) % 2 < 1)] = s.R[mat][0]
    h = s.hp(c); ix = np.floor(h[..., 0] * 80 + .5).astype(int); iy = np.floor(h[..., 1] * 80 + .5).astype(int); a = np.abs(ix); o = int(round(1.660 * 80)); v = s.ojos()
    if len(s.R['piel']) > 3:
        q = (cual == 0) & (h[..., 2] > .045) & (h[..., 1] > 1.53); f = lambda m, k: col.__setitem__(q & m, rampa(k)[0]); som = '%02x%02x%02x' % tuple(s.R['piel'][1].astype(int))
        f((a >= 2) & (a <= 6) & (iy == o + 1), '1d1212'); f((a >= 2) & (a <= 5) & ((iy == o) | (iy == o - 1)), 'efe6da'); f((a >= 3) & (a <= 4) & (iy <= o) & (iy >= o - 1), v['iris']); f((a == 3) & (iy == o), '180d0c')
        f((a >= 2) & (a <= 6) & (iy == o + 4), v['ceja']); f((((a >= 2) & (a <= 3)) if v['arruga'] else (a == 6)) & (iy == o + 3), v['ceja'])
        if v['arruga']: f((a >= 2) & (a <= 5) & (iy == o - 3), som); f((a <= 4) & (iy == o + 7), som); f((a == 7) & (iy <= o) & (iy >= o - 1), som)
        else: f((a >= 2) & (a <= 5) & (iy == o - 2), som)
        f((a <= 1) & (iy == int(round(1.612 * 80))), som); f((a <= 2) & (iy == int(round(1.580 * 80))), v['boca'])
    return col


Herrero.ojos = lambda s: dict(iris='3a2a20', ceja='241610', boca='7a4236', arruga=True)
Tabernera.ojos = lambda s: dict(iris='4a5a30', ceja='54331f', boca='b85a4c', arruga=False)
Pescador.ojos = lambda s: dict(iris='3f5a6a', ceja='cfcdc4', boca='8a5146', arruga=True)
Joven.ojos = lambda s: dict(iris='5a4426', ceja='3e281a', boca='a8604e', arruga=False)
Nina.ojos = lambda s: dict(iris='5b4630', ceja='7a5230', boca='c0655a', arruga=False)
Anciano.ojos = lambda s: dict(iris='5a5548', ceja='e4e2da', boca='985c4c', arruga=True)


# ---- La gente del pantano: mismos cuerpos, ropa húmeda y colores fríos --------------------------------------------------
FRIA = rampa('6f6a72', '9a9698', 'bdb8b4', 'd8d3cb')


class Ubalda(Tabernera):
    nombre = 'ubalda'; alto = 1.76; ancho, fondo = 1.02, 1.08; brazo = 1.12; lamina = (431, 234, 1450, 430, 907); pecho = .150
    def cuerpo(s, p):
        q = s.hp(p); m = espejo(q); T = s.torso(p); y, z = p[..., 1], p[..., 2]
        T = smin(T, eli(espejo(p), (.070, 1.285, .080), (.070, .070, .058)), .045)
        velo = smin(eli(q, (0, 1.745, -.03), (.138, .130, .142)), cap(q, (0, 1.68, -.07), (0, 1.36, -.115), .125, .150), .06)
        velo = np.maximum(velo, z - np.clip((q[..., 1] - 1.66) * .55, -.035, .10)); velo = np.maximum(velo, 1.315 - y + .02 * np.cos(p[..., 0] * 14))
        pelo = s.pelo(p, [((-.02, 1.82, .075), (-.108, 1.69, .070), .028), ((.02, 1.82, .075), (.108, 1.69, .070), .028)])
        campana_ = np.minimum(cap(p, (0, 1.425, .118), (0, 1.385, .132), .014, .026), eli(p, (0, 1.365, .135), (.010, .010, .010)))
        return [('piel', s.cara(p, .95, True, .9)), ('pelo', pelo), ('tela', velo), ('corpino', T - .010), ('corpino', cap(p, (0, 1.42, -.005), (0, 1.525, .0), .074, .064)), ('corpino', smin(s.manga(p, .165, .24, .078, .062), s.manga(p, .24, s.cx, .060, .054), .03)),
                ('corpino', smin(s.manga(p, s.cx, s.mx - .12, .054, .060), s.manga(p, s.mx - .12, s.mx - .08, .060, .046), .02)), ('hierro', s.puno(p, s.mx - .055, .043, .026)), ('piel', s.mano(p, .9)), ('cuero', s.bota(p, .26, .058, .130)), ('hierro', campana_)]
    def ropa(s, p): return falda_de(p, .24, .325, .152, .150)
    R = {**Tabernera.R, 'piel': FRIA, 'pelo': rampa('3a3d42', '5a5f64', '80868a', 'a6abad'), 'tela': rampa('1d2a33', '2c3f4a', '415a66', '5b7783'), 'corpino': rampa('231c2b', '372d44', '4f4260', '6b5b7e'), 'falda': rampa('16211f', '22332f', '334a43', '48635a')}
    def cosa(s, p): return []


class Cosme(Pescador):
    nombre = 'cosme'; alto = 1.80; ancho, fondo = 1.12, 1.10; brazo = 1.25; pierna = 1.18; sep = .13; lamina = (485, 233, 1441, 440, 931); pecho = .190
    def cuerpo(s, p):
        nudo = eli(p, (-.115, 1.475, .085), (.035, .032, .028))
        q = s.hp(p) + np.array([0, .018, 0]); r = np.hypot(q[..., 0], q[..., 2] + .01); h = q[..., 1]
        copa = np.maximum(r - .142 + (h - 1.74) * .20, np.abs(h - 1.80) - .075) - .008
        ala = np.maximum(np.abs(h - 1.750 + np.maximum(r - .12, 0) * .45) - .015, np.maximum(r - .215, .10 - r)) - .004
        return [(m, d) for m, d in Pescador.cuerpo(s, p) if m != 'sombrero'] + [('sombrero', np.minimum(copa, ala) * s.cabeza), ('bota', s.bota(p, .31, .066, .145, .035)), ('hilo', s.cruzada(p, (-.16, 1.49), (.18, 1.15), .058, .052)), ('hilo', nudo)]
    def ropa(s, p): return [('abrigo', campana(p, 1.08, .713, .186, .222, 1.10, 6, .02, .004)), ('abrigo', caja(espejo(p), (.115, .86, .185), (.055, .055, .014), .012))]
    R = {**Pescador.R, 'piel': FRIA, 'pelo': rampa('2a2622', '453f38', '655d52', '877d6f'), 'sombrero': rampa('2a2418', '423a28', '5e533a', '7b6e4f'), 'abrigo': rampa('182018', '253226', '374a38', '4d644d', '66805f')}


class Vera(Nina):
    nombre = 'vera'; alto = 1.30; lamina = (441, 347, 1408, 575, 983)
    def cuerpo(s, p):
        q = s.hp(p); capucha = smin(eli(q, (0, 1.730, -.025), (.182, .160, .165)), eli(q, (0, 1.60, -.03), (.165, .120, .150)), .05)
        capucha = smin(capucha, cap(q, (0, 1.83, -.09), (0, 1.80, -.20), .06, .015), .06)
        capucha = np.maximum(capucha, -np.minimum(eli(q, (0, 1.665, .14), (.118, .155, .150)), eli(q, (0, 1.70, .0), (.128, .130, .130))))
        return Nina.cuerpo(s, p) + [('capa', capucha * s.cabeza), ('zapato', s.bota(p, .21, .058, .125))]
    def ropa(s, p):
        _, _, esc, lazo = Nina.ropa(s, p); z = p[..., 2]; x, y = p[..., 0], p[..., 1]
        esc = campana(p, 1.36, .975, .11, .315, 1.20, 9, .02); esc = np.maximum(esc, np.maximum(-(esc + .055), np.where(z > 0, .010 - np.abs(x) + (1.30 - y) * .10, -1)))
        return [('vestido', campana(p, .99, .41, .140, .275, 1.1, 11, .03)), ('capa', esc), lazo]
    R = {**Nina.R, 'piel': FRIA, 'pelo': rampa('1c1a22', '2e2b38', '454152', '5f5a6e'), 'capa': rampa('16232c', '233743', '35505e', '4b6b7a'), 'vestido': rampa('383a38', '535651', '71746c', '8f9288')}


class Fermin(Anciano):
    nombre = 'fermin'; alto = 1.70; cabeza = 1.08; ancho, fondo = 1.10, 1.06; brazo = 1.18; pierna = 1.12; sep = .13; lamina = (443, 234, 1431, 454, 943); pecho = .195
    def cuerpo(s, p):
        c = Anciano.cuerpo(s, p); c = [(m, d) for m, d in c if m not in ('zapato', 'pantalon', 'cuerda')]
        return c + [('pantalon', s.pierna_(p, .27, .090, .076, .072)), ('zapato', s.bota(p, .25, .064, .140, .035)), ('cuerda', s.cruzada(p, (-.128, 1.46), (.20, 1.09), .030, .042)), ('cuerda', eli(p, (-.085, 1.41, .135), (.040, .036, .026))), ('zapato', s.cinto(p, .955, .012, .020))]
    def ropa(s, p):
        abre = np.where(p[..., 2] > 0, .052 - np.abs(p[..., 0]) + (1.05 - p[..., 1]) * .05, -1)
        d = campana(p, 1.10, .872, .182, .208, 1.14, 6, .015, .004)
        return [('chaleco', np.maximum(d, abre))]
    R = {**Anciano.R, 'lino': rampa('5a3020', '7f4830', 'a36446', 'c08462'), 'chaleco': rampa('26301e', '3b4a2e', '536640', '6d8256'), 'pantalon': rampa('2a2a2e', '414147', '5b5b62', '75757c')}
    def cosa(s, p):                 # un remo
        q = s.en_mano(p); y = q[..., 1]
        pala = np.maximum(np.hypot(q[..., 0] / .070, np.maximum(np.abs(y + .86) - .16, 0) / .06) * .07 - .07, np.abs(q[..., 2]) - .012)
        return [('palo', np.minimum(cap(q, (0, .62, 0), (0, -.74, 0), .017, .019), pala))]


Ubalda.ojos = lambda s: dict(iris='7f9aa0', ceja='5a5f64', boca='7a6a72', arruga=True)
Cosme.ojos = lambda s: dict(iris='7f9aa0', ceja='453f38', boca='7a6a72', arruga=True)
Vera.ojos = lambda s: dict(iris='8fb0b8', ceja='2e2b38', boca='7a6a72', arruga=False)
Fermin.ojos = lambda s: dict(iris='5a4426', ceja='e4e2da', boca='985c4c', arruga=True)


# ---- El color de la lámina: cada punto del modelo lo coge del dibujo ------------------------------------------------------
class Lamina:
    """Vistas de frente, de lado (mirando a la derecha) y de espalda, reducidas a un punto de dibujo por cubito."""
    def __init__(l, s, pix):
        im = Image.open(os.path.join(LAMINAS, 'vecino-%s-4-vistas.jpeg' % s.nombre)).convert('RGB'); cx, ojos, suela, hombro, dedos = s.lamina
        l.y_ojos = s.cue + (1.66 - 1.52) * s.cabeza; l.pecho = s.pecho; l.k = (suela - ojos) / l.y_ojos      # puntos de lámina por metro de modelo
        r = 1 / (l.k * pix); im = im.resize((round(im.width * r), round(im.height * r)), Image.LANCZOS); l.a = np.asarray(im).astype(float); l.k *= r
        l.suela, l.hombro, l.dedos, cx = suela * r, hombro * r, dedos * r, cx * r
        g = np.abs(l.a - np.median(l.a[:8].reshape(-1, 3), 0)).max(-1) > 34; g = ndimage.binary_opening(g); l.g = g
        e, n = ndimage.label(np.convolve(g.any(0), np.ones(5), 'same') > 0); v = [q[0] for q in ndimage.find_objects(e) if q[0].stop - q[0].start > 30][:3]
        dentro = ndimage.binary_erosion(g, iterations=3); i = ndimage.distance_transform_edt(~dentro, return_distances=False, return_indices=True); l.a = l.a[tuple(i)]     # sin contorno ni fondo
        pies = g[int(l.suela - 25 * r * 4):int(l.suela)][:, v[2]].any(0); q = np.flatnonzero(pies)
        l.vistas = [(v[0], cx), (v[1], 0), (v[2], v[2].start + (q[0] + q[-1]) / 2)]
        l.torso, l.brazo = zip(*[l.medir(*l.vistas[j]) for j in (0, 2)])
        F = np.arange(g.shape[0]); b = g[:, v[1]]; hay = b.any(1)
        l.lado = np.stack([np.interp(F, F[hay], v[1].start + b[hay].argmax(1)), np.interp(F, F[hay], v[1].stop - 1 - b[hay][:, ::-1].argmax(1))], 1)

    def medir(l, v, cx):
        """Por filas: medio ancho del cuerpo sin los brazos, y centro y medio grosor de cada brazo."""
        n = l.g.shape[0]; W = np.full(n, np.nan); B = np.full((2, n, 2), np.nan); primera = None
        for y in range(n):
            e, k = ndimage.label(l.g[y, v]); t = [(q[0].start + v.start, q[0].stop + v.start) for q in ndimage.find_objects(e) if q[0].stop - q[0].start > 2]
            if not t: continue
            if l.hombro < y < l.dedos:
                if len(t) >= 3 and t[0][1] < cx and t[-1][0] > cx:
                    for j, q in ((0, t[0]), (1, t[-1])): B[j, y] = ((q[0] + q[1]) / 2, (q[1] - q[0]) / 2)
                    W[y] = (t[-2][1] - t[1][0]) / 2
                elif not l.pecho and y < l.dedos - .25 * l.k: W[y] = (t[-1][1] - t[0][0]) / 2
                elif l.pecho and l.hombro + .04 * l.k < y < l.hombro + .16 * l.k: W[y] = l.pecho * l.k
            elif y <= l.hombro - .08 * l.k or y >= l.dedos + .06 * l.k: W[y] = (t[-1][1] - t[0][0]) / 2
        F = np.arange(n); ok = ~np.isnan(W); W = ndimage.median_filter(np.interp(F, F[ok], W[ok]), 9); W[int(l.hombro):int(l.dedos + .06 * l.k)] *= .88      # lejos de la manga
        W[int(l.hombro):] = ndimage.gaussian_filter1d(W[int(l.hombro):], 3)
        for j in (0, 1):
            ok = np.flatnonzero(~np.isnan(B[j, :, 0])); y0 = ok[0]; g = np.median(B[j, ok[:12], 1]) * 1.08
            for y in range(int(l.hombro - .06 * l.k), y0):       # pegado al cuerpo: del borde de fuera hacia dentro
                q = np.flatnonzero(l.g[y, v]) + v.start; B[j, y] = ((q[0] + g) if j == 0 else (q[-1] - g), g)
            for c in (0, 1): ok = ~np.isnan(B[j, :, c]); B[j, :, c] = ndimage.gaussian_filter1d(np.interp(F, F[ok], B[j, ok, c]), 1.5)
        return W, B

    def color(l, y, x): return l.a[np.clip(y, 0, l.a.shape[0] - 1).astype(int), np.clip(x, 0, l.a.shape[1] - 1).astype(int)]


def proyectar(s, l, c, col, D, nc, nr, med, mats=()):
    """Sustituye el color de la rampa por el de la lámina en todo lo que no se lleva en la mano. med: medidas del modelo por alturas."""
    x, y, z = c[..., 0], c[..., 1], c[..., 2]; cual = D.argmin(0); fila = l.suela - y * l.k; n = len(l.torso[0]); fi = np.clip(fila, 0, n - 1).astype(int)
    j = np.clip(((y - med['y0']) / med['h']).astype(int), 0, len(med['w']) - 1); W, z0, z1 = med['w'][j], med['z0'][j], med['z1'][j]
    zr = (z - (z0 + z1) / 2) / np.maximum((z1 - z0) / 2, .02); sale = col.copy(); detras = zr < 0
    es_brazo = (np.abs(x) > s.hx + .012) & (np.abs(y - s.hom) < .135) & (cual < nc)
    for v, atras in ((0, False), (1, True)):
        sig = -1 if atras else 1; cx = l.vistas[0 if v == 0 else 2][1]; T = l.torso[v][fi]
        k = np.clip(T / np.maximum(W * l.k, 1), .6, 1.6) * l.k; q = (detras == atras) & ~es_brazo
        sale[q] = l.color(fila, cx + sig * np.clip(x, -W, W) * k * .93)[q]
        t = (np.abs(x) - s.hx) / (s.mx + .115 - s.hx); fb = l.hombro + t * (l.dedos - l.hombro); fbi = np.clip(fb, 0, n - 1).astype(int)
        for lado in (-1, 1):
            B = l.brazo[v][0 if lado * sig < 0 else 1][fbi]; q = es_brazo & (detras_brazo(z) == atras) & (np.sign(x) == lado)
            jx = np.clip((np.abs(x) / med['h']).astype(int), 0, len(med['r']) - 1); cruz = np.clip((y - s.hom) / np.maximum(med['r'][jx], .02), -1, 1)     # arriba, en cruz, es fuera con el brazo bajado
            sale[q] = l.color(fb, B[..., 0] + sig * lado * cruz * B[..., 1] * .85)[q]
    cab = y > s.cue - .01; vale = cab & ~es_brazo
    q = vale & (np.abs(x) / np.maximum(W, .02) > np.abs(zr) * 1.05 + .10); L = l.lado[fi]
    sale[q] = l.color(fila, (L[..., 0] + L[..., 1]) / 2 + zr * (L[..., 1] - L[..., 0]) / 2 * .97)[q]
    for i, m in enumerate(mats[:nc + nr]):                      # en la cabeza y en los costados no vale el color de lo de al lado
        if m in s.R:
            q = (cual == i) & (cab | (es_brazo & (m != 'piel')) | ((np.abs(x) > W * .55) & ~es_brazo & (y > .9 * s.cad)))
            if m in ('piel', 'pelo'): lejos = q & cab
            else: lejos = q; lejos[q] = np.abs(sale[q][:, None] - s.R[m][None]).max(-1).min(-1) > 34
            sale[lejos] = col[lejos]
    q = cual < nc + nr; col[q] = sale[q]
    return col


def tonos(s, l, g, med):
    """Saca de la lámina los colores de cada material: lo que más se repite donde toca, de lo oscuro a lo claro."""
    P = g[::2, ::2, ::2].reshape(-1, 3); C, R = s.cuerpo(P), s.ropa(P); D = np.stack([d for _, d in C + R]); q = np.abs(D.min(0)) < .012; P, D = P[q], D[:, q]
    col = proyectar(s, l, P, np.zeros((len(P), 3)), D, len(C), len(R), med); mats = np.array([m for m, _ in C + R])[D.argmin(0)]; s.R = dict(s.R)
    y, x, e = l.suela - l.y_ojos * l.k, l.vistas[0][1], .055 * s.cabeza * l.k; piel = l.a[int(y + .25 * e):int(y + 1.1 * e), int(x - e):int(x + e)].reshape(-1, 3); col = np.concatenate([col, piel])
    mats[mats == 'piel'] = ''; mats = np.concatenate([mats, np.full(len(piel), 'piel', mats.dtype if mats.dtype.itemsize > 16 else 'U12')])      # la piel, de las mejillas
    for m in set(mats) - {'', 'pelo'} - {m for m, _ in s.cosa(P[:2])}:        # el pelo y lo que lleva en la mano, con los suyos
        c = col[mats == m]
        if len(c) < 40: continue
        for _ in range(6): med_ = np.median(c, 0); c = c[np.abs(c - med_).max(1) < 60]
        c = c[np.argsort(c @ [.3, .59, .11])]; n = len(s.R[m]); s.R[m] = np.array([c[int(f * (len(c) - 1))] for f in np.linspace(.06, .92, n)])


def detras_brazo(z): return z < -.004


def medidas(s, g):
    """Cuánto ocupa el modelo a cada altura (sin brazos) y cuánto abulta el brazo a lo largo."""
    h = .02; n = 105; m = dict(y0=-.03, h=h, w=np.full(n, .02), z0=np.full(n, -.02), z1=np.full(n, .02), r=np.full(60, .03))
    P = g[::2, ::2, ::2].reshape(-1, 3); C = np.min([d for _, d in s.cuerpo(P)], 0); R = np.min([d for _, d in s.ropa(P)], 0); x = np.abs(P[:, 0]); brazo = (x > s.hx + .012) & (np.abs(P[:, 1] - s.hom) < .135) & (R > 0)
    q = (np.minimum(C, R) < 0) & ~brazo; j = np.clip(((P[:, 1] + .03) / h).astype(int), 0, n - 1)
    np.maximum.at(m['w'], j[q], x[q]); np.minimum.at(m['z0'], j[q], P[q, 2]); np.maximum.at(m['z1'], j[q], P[q, 2])
    q = (C < 0) & brazo; np.maximum.at(m['r'], np.clip((x[q] / h).astype(int), 0, 59), np.abs(P[q, 1] - s.hom))
    for k in ('w', 'z0', 'z1'): m[k] = ndimage.gaussian_filter1d(m[k], 2)
    return m


def hacer(cls):
    s = cls(); rng = np.random.default_rng(5); esc = s.alto / 1.85; pixel = PIXEL if not s.lamina else 1 / 110.0; pix = pixel / esc; Ps, Ns, Ts, Ws = [], [], [], []; base = 0
    x1 = s.mx + .16; zonas = {'cuerpo': ((-x1, -.02, -.36), (x1, 2.0, .30)), 'ropa': ((-.42, .2, -.36), (.42, 1.5, .36)), 'cosa': ((-x1 - .14, .0, -.24), (-s.mx + .14, 1.95, .28))}
    lo, hi = np.array([-x1 - .02, -.03, -.36]), np.array([x1, 2.0, .36])
    for que, (a, b) in zonas.items():
        fs = getattr(s, que)
        if que == 'cosa' and not fs(np.zeros((2, 3))): continue
        f = lambda p: np.min(np.stack([d for _, d in fs(p)]), 0)
        P, N, T = redes(f, a, b, (CELDA if not s.lamina else .0155) / esc if que != 'cosa' else .009 / esc)
        Ps.append(P); Ns.append(N); Ts.append(T + base); Ws.append(pesos(s, P, que)); base += len(P)
        lo = np.minimum(lo, P.min(0) - .02); hi = np.maximum(hi, P.max(0) + .02)
    P, N, T, W = np.concatenate(Ps), np.concatenate(Ns), np.concatenate(Ts), np.concatenate(Ws)
    orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= np.maximum(w4.sum(1, keepdims=True), 1e-6)
    n = np.ceil((hi - lo) / pix).astype(int)
    g = np.stack(np.meshgrid(*[(np.floor(lo[i] / pix) + np.arange(n[i]) + .5 * (i == 2)) * pix for i in range(3)], indexing='ij'), -1)
    if s.lamina: l = Lamina(s, pix); med = medidas(s, g); tonos(s, l, g, med)
    def tinta(t):
        C, R, O = s.cuerpo(t), s.ropa(t), s.cosa(t); col = pintar(s, C + R + O, t, rng)
        return proyectar(s, l, t, col, np.stack([d for _, d in C + R + O]), len(C), len(R), med, [m for m, _ in C + R]) if s.lamina else col
    col = np.concatenate([np.clip(tinta(t), 0, 255).astype(np.uint8) for t in np.array_split(g, 12)])
    ini = [float(np.floor(lo[0] / pix) - .5), float(np.floor(lo[1] / pix) - .5), float(np.floor(lo[2] / pix))]
    sal = os.path.join(RAIZ, 'herramientas', 'vecino_' + s.nombre)
    json.dump({'p': np.round(P * esc, 4).ravel().tolist(), 'n': np.round(N, 3).ravel().tolist(), 'i': T.ravel().tolist(), 'h': orden.ravel().tolist(), 'w': np.round(w4, 3).ravel().tolist(),
               'huesos': [[a, b, [v * esc for v in c]] for a, b, c in s.huesos()], 'tam': n.tolist(), 'origen': ini, 'pixel': pixel}, open(sal + '.json', 'w'))
    open(sal + '.bin', 'wb').write(col.transpose(2, 1, 0, 3).tobytes())
    return '%s: %d puntos, %d caras, color %s' % (s.nombre, len(P), len(T), n)


if __name__ == '__main__':
    todos = [Herrero, Tabernera, Pescador, Joven, Nina, Anciano, Encapuchado]          # los demás, en esculpir_vecino.py, que de aquí solo toma lo que llevan en la mano
    quiero = [c for c in todos if len(sys.argv) < 2 or c.nombre in sys.argv[1:]]
    with ProcessPoolExecutor(4) as e: print('\n'.join(e.map(hacer, quiero)))
