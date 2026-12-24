"""Modela a los siete vecinos con fórmulas, a partir de las láminas de cuatro vistas de Edu. Mismo método y huesos que modelar_heroe.py.
Uso: python3 herramientas/modelar_vecinos.py [nombre...]
después: xvfb-run -a godot --path . -s res://codigo/nucleo/hornear_vecinos.gd
Postura base: brazos en cruz, mirando a +z, su mano derecha en -x. Se modela a 1,85 m y se reduce a la altura de cada uno."""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIXEL = 1 / 80.0                    # tamaño real de cada punto de color
CELDA = .0190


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
    nombre = 'rosa'; alto = 1.64; ancho, fondo = 1.14, 1.24
    R = {**Tabernera.R, 'pelo': rampa('4a4642', '6e6963', '938d85', 'b5afa6'), 'tela': rampa('203a3a', '2f5553', '43716c', '5f8f88'), 'corpino': rampa('1c3020', '2c4a30', '416843', '5b8558'), 'falda': rampa('2c2634', '40384c', '584d66', '706480')}
    def cosa(s, p):                 # una cesta con manzanas
        q = s.en_mano(p) - np.array([-.02, -.17, 0]); r = np.hypot(q[..., 0], q[..., 2] * .8); y = q[..., 1]
        asa = np.maximum(np.abs(np.hypot(q[..., 0], y + .05) - .125) - .010, np.maximum(np.abs(q[..., 2]) - .014, -.04 - y))
        fr = np.minimum(np.minimum(eli(q, (.045, -.02, .03), (.045,) * 3), eli(q, (-.05, -.02, .02), (.045,) * 3)), np.minimum(eli(q, (0, -.02, -.06), (.045,) * 3), eli(q, (0, -.01, .08), (.042,) * 3)))
        return [('madera', np.minimum(np.maximum(r - .125 - y * .25, np.abs(y + .085) - .060) - .004, asa)), ('fruta', fr)]
Rosa.R['fruta'] = rampa('7a1a16', 'b02f22', 'd8543a')


class Ines(Tabernera):
    nombre = 'ines'; alto = 1.62; ancho, fondo = .90, .98; cabeza = 1.05
    R = {**Tabernera.R, 'pelo': rampa('3b1a0c', '652c14', '8e4320', 'b0602f'), 'tela': rampa('4a2440', '6c385c', '8e517b', 'ad6f98'), 'corpino': rampa('2b2438', '423852', '5d5070', '796b8c'), 'falda': rampa('20303c', '304655', '466173', '5f7d8f')}
    def cosa(s, p): return []


class Tomas(Joven):
    nombre = 'tomas'; alto = 1.86; ancho, fondo = 1.14, 1.12; hx = .195; brazo = 1.18; pierna = 1.1; sep = .11
    R = {**Joven.R, 'pelo': rampa('1a120d', '2f211a', '463326', '5f4836'), 'tunica': rampa('2c1014', '49191f', '69272c', '8a3a3b'), 'bufanda': rampa('23262b', '3a3f46', '555c65', '737b85'), 'zapato': rampa('21140e', '38241a', '503527', '6a4833'),
         'acero': rampa('2a2f36', '474f59', '6c7682', '98a3ae'), 'palo': rampa('4a3421', '6f5135', '94714c')}
    def cuerpo(s, p):
        q = s.hp(p); h = q[..., 1]; r = np.hypot(q[..., 0], q[..., 2] + .01)
        casco = np.maximum(smin(eli(q, (0, 1.76, -.01), (.146, .135, .152)), cap(q, (0, 1.88, -.01), (0, 1.93, -.01), .018, .008), .02), 1.735 - h)
        ala = np.maximum(np.abs(h - 1.742 + np.maximum(r - .14, 0) * .35) - .012, np.maximum(r - .188, .11 - r)) - .004
        nasal = caja(q, (0, 1.70, .142), (.012, .05, .010), .005)
        return Joven.cuerpo(s, p) + [('acero', np.minimum(np.minimum(casco, ala), nasal) * s.cabeza)]
    def cosa(s, p):
        q = s.en_mano(p); y = q[..., 1]
        punta = np.maximum(np.abs(q[..., 0]) / .012 + np.abs(q[..., 2]) / np.maximum(.040 * np.clip((y + 1.36) / .16, 0, 1) * np.clip((-1.10 - y) / .04, 0, 1), 1e-3) - 1, 0 * y) * .010 - .002
        return [('palo', cap(q, (0, .42, 0), (0, -1.12, 0), .015, .015)), ('acero', np.maximum(punta, np.maximum(-1.35 - y, y + 1.08)))]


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
    nombre = 'ubalda'; alto = 1.76; ancho, fondo = 1.06, 1.10
    R = {**Tabernera.R, 'piel': FRIA, 'pelo': rampa('3a3d42', '5a5f64', '80868a', 'a6abad'), 'tela': rampa('1d2a33', '2c3f4a', '415a66', '5b7783'), 'corpino': rampa('231c2b', '372d44', '4f4260', '6b5b7e'), 'falda': rampa('16211f', '22332f', '334a43', '48635a')}
    def cosa(s, p): return []


class Cosme(Pescador):
    nombre = 'cosme'; alto = 1.80; ancho, fondo = 1.06, 1.06
    R = {**Pescador.R, 'piel': FRIA, 'pelo': rampa('2a2622', '453f38', '655d52', '877d6f'), 'sombrero': rampa('2a2418', '423a28', '5e533a', '7b6e4f'), 'abrigo': rampa('182018', '253226', '374a38', '4d644d', '66805f')}


class Vera(Nina):
    nombre = 'vera'; alto = 1.30
    R = {**Nina.R, 'piel': FRIA, 'pelo': rampa('1c1a22', '2e2b38', '454152', '5f5a6e'), 'capa': rampa('16232c', '233743', '35505e', '4b6b7a'), 'vestido': rampa('383a38', '535651', '71746c', '8f9288')}


class Fermin(Anciano):
    nombre = 'fermin'; alto = 1.70; ancho, fondo = 1.0, 1.0
    R = {**Anciano.R, 'lino': rampa('5a3020', '7f4830', 'a36446', 'c08462'), 'chaleco': rampa('26301e', '3b4a2e', '536640', '6d8256'), 'pantalon': rampa('2a2a2e', '414147', '5b5b62', '75757c')}
    def cosa(s, p):                 # un remo
        q = s.en_mano(p); y = q[..., 1]
        pala = np.maximum(np.hypot(q[..., 0] / .070, np.maximum(np.abs(y + .86) - .16, 0) / .06) * .07 - .07, np.abs(q[..., 2]) - .012)
        return [('palo', np.minimum(cap(q, (0, .62, 0), (0, -.74, 0), .017, .019), pala))]


Ubalda.ojos = lambda s: dict(iris='7f9aa0', ceja='5a5f64', boca='7a6a72', arruga=True)
Cosme.ojos = lambda s: dict(iris='7f9aa0', ceja='453f38', boca='7a6a72', arruga=True)
Vera.ojos = lambda s: dict(iris='8fb0b8', ceja='2e2b38', boca='7a6a72', arruga=False)
Fermin.ojos = lambda s: dict(iris='5a4426', ceja='e4e2da', boca='985c4c', arruga=True)


def hacer(cls):
    s = cls(); rng = np.random.default_rng(5); esc = s.alto / 1.85; pix = PIXEL / esc; Ps, Ns, Ts, Ws = [], [], [], []; base = 0
    x1 = s.mx + .16; zonas = {'cuerpo': ((-x1, -.02, -.36), (x1, 2.0, .30)), 'ropa': ((-.42, .2, -.36), (.42, 1.5, .36)), 'cosa': ((-x1 - .14, .0, -.24), (-s.mx + .14, 1.95, .28))}
    lo, hi = np.array([-x1 - .02, -.03, -.36]), np.array([x1, 2.0, .36])
    for que, (a, b) in zonas.items():
        fs = getattr(s, que)
        if que == 'cosa' and not fs(np.zeros((2, 3))): continue
        f = lambda p: np.min(np.stack([d for _, d in fs(p)]), 0)
        P, N, T = redes(f, a, b, CELDA / esc if que != 'cosa' else .009 / esc)
        Ps.append(P); Ns.append(N); Ts.append(T + base); Ws.append(pesos(s, P, que)); base += len(P)
        lo = np.minimum(lo, P.min(0) - .02); hi = np.maximum(hi, P.max(0) + .02)
    P, N, T, W = np.concatenate(Ps), np.concatenate(Ns), np.concatenate(Ts), np.concatenate(Ws)
    orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= np.maximum(w4.sum(1, keepdims=True), 1e-6)
    n = np.ceil((hi - lo) / pix).astype(int)
    g = np.stack(np.meshgrid(*[(np.floor(lo[i] / pix) + np.arange(n[i]) + .5 * (i == 2)) * pix for i in range(3)], indexing='ij'), -1)
    col = np.concatenate([np.clip(pintar(s, s.cuerpo(t) + s.ropa(t) + s.cosa(t), t, rng), 0, 255).astype(np.uint8) for t in np.array_split(g, 6)])
    ini = [float(np.floor(lo[0] / pix) - .5), float(np.floor(lo[1] / pix) - .5), float(np.floor(lo[2] / pix))]
    sal = os.path.join(RAIZ, 'herramientas', 'vecino_' + s.nombre)
    json.dump({'p': np.round(P * esc, 4).ravel().tolist(), 'n': np.round(N, 3).ravel().tolist(), 'i': T.ravel().tolist(), 'h': orden.ravel().tolist(), 'w': np.round(w4, 3).ravel().tolist(),
               'huesos': [[a, b, [v * esc for v in c]] for a, b, c in s.huesos()], 'tam': n.tolist(), 'origen': ini, 'pixel': PIXEL}, open(sal + '.json', 'w'))
    open(sal + '.bin', 'wb').write(col.transpose(2, 1, 0, 3).tobytes())
    return '%s: %d puntos, %d caras, color %s' % (s.nombre, len(P), len(T), n)


if __name__ == '__main__':
    todos = [Herrero, Tabernera, Pescador, Joven, Nina, Anciano, Encapuchado, Rosa, Ines, Tomas, Ubalda, Cosme, Vera, Fermin]
    quiero = [c for c in todos if len(sys.argv) < 2 or c.nombre in sys.argv[1:]]
    with ProcessPoolExecutor(4) as e: print('\n'.join(e.map(hacer, quiero)))
