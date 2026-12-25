"""Dibuja los iconos del inventario que no existían como objeto del mundo: espadas, hachas, picos, habilidades y encargos.
Uso: python3 juego-godot/herramientas/crear_inventario.py"""
import os
import numpy as np
from PIL import Image, ImageDraw

SALIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'arte', 'interfaz', 'inventario')
K = 8               # se dibuja a lo grande y se reduce a 44 puntos
LADO = 44
BORDE = (30, 18, 22)
MADERA = [(158, 98, 52), (118, 70, 36), (78, 44, 24)]
# claro, medio, oscuro y brillo de cada metal
VIEJO = [(172, 146, 128), (128, 100, 86), (84, 62, 56), (214, 190, 168)]
HIERRO = [(186, 196, 210), (134, 146, 164), (84, 94, 114), (236, 242, 250)]
PLATA = [(214, 238, 255), (150, 194, 232), (88, 128, 182), (255, 255, 255)]
ORO = [(250, 204, 96), (204, 144, 48), (138, 86, 28), (255, 240, 176)]


# estos salen de las láminas pintadas de Edu (preparar_flow6.py) y no se pisan
PINTADOS = {'espada_vieja', 'espada_templada', 'hacha1', 'hacha2', 'hacha3', 'pico1', 'pico2', 'pico3', 'diapason', 'ojo', 'traje_viaje', 'traje_montero', 'traje_luto', 'traje_guarda'}


class Lienzo:
    """Medidas en puntos del icono, con el centro en (0, 0)."""
    def __init__(self, dx=0, dy=0, escala=1.0):
        self.dx, self.dy, self.escala = dx, dy, escala
        self.im = Image.new('RGBA', (LADO * K, LADO * K))
        self.d = ImageDraw.Draw(self.im)

    def _p(self, puntos):
        return [((x * self.escala + self.dx + LADO / 2) * K, (y * self.escala + self.dy + LADO / 2) * K) for x, y in puntos]

    def cara(self, puntos, color):
        self.d.polygon(self._p(puntos), fill=color + (255,))

    def raya(self, puntos, color, grueso=1.0):
        self.d.line(self._p(puntos), fill=color + (255,), width=int(grueso * K), joint='curve')

    def bola(self, x, y, rx, ry, color):
        a, b = self._p([(x - rx, y - ry), (x + rx, y + ry)])
        self.d.ellipse(a + b, fill=color + (255,))

    def barra(self, x, y0, y1, medio, colores):
        """Palo vertical en tres tonos: la luz viene de la izquierda."""
        c, m, o = colores[:3]
        self.cara([(x - medio, y0), (x + medio, y0), (x + medio, y1), (x - medio, y1)], m)
        self.cara([(x - medio, y0), (x - medio * .3, y0), (x - medio * .3, y1), (x - medio, y1)], c)
        self.cara([(x + medio * .4, y0), (x + medio, y0), (x + medio, y1), (x + medio * .4, y1)], o)

    def guardar(self, nombre, giro=0.0, grano=0.0):
        if nombre in PINTADOS: return
        im = self.im.rotate(giro, Image.BICUBIC)
        a = np.asarray(im).astype(np.float32)
        al = a[..., 3:] / 255
        def junta(v):
            return v.reshape(LADO, K, LADO, K, -1).mean((1, 3))
        suma = junta(al)
        rgb = junta(a[..., :3] * al) / np.maximum(suma, 1e-3)
        dentro = suma[..., 0] > .45
        if grano:
            rgb *= 1 + np.random.default_rng(7).uniform(-grano, grano, (LADO, LADO, 1))
        # contorno oscuro de un punto
        dentro[[0, -1]] = False
        dentro[:, [0, -1]] = False
        fuera = np.zeros_like(dentro)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            fuera |= np.roll(dentro, (dy, dx), (0, 1))
        fuera &= ~dentro
        out = np.zeros((LADO, LADO, 4), np.uint8)
        out[dentro, :3] = rgb[dentro].clip(0, 255)
        out[fuera, :3] = BORDE
        out[dentro | fuera, 3] = 255
        Image.fromarray(out).save(os.path.join(SALIDA, nombre + '.png'))


def espada(nombre, hoja, guarda, gema=None, grano=0.0):
    l = Lienzo()
    c, m, o, b = hoja
    l.cara([(-3.4, 9), (-3.0, -21), (0, -26), (0, 9)], c)
    l.cara([(3.4, 9), (3.0, -21), (0, -26), (0, 9)], o)
    l.cara([(-.9, 9), (-.9, -17), (.9, -17), (.9, 9)], m)
    l.raya([(-2.6, 7), (-2.3, -20)], b, .8)
    l.barra(0, 11, 21, 1.9, MADERA)
    for y in (13, 16, 19):
        l.raya([(-1.9, y + .8), (1.9, y - .8)], MADERA[2], .8)
    l.cara([(-9.5, 7.6), (9.5, 7.6), (8.2, 11.4), (-8.2, 11.4)], guarda[1])
    l.cara([(-9.5, 7.6), (9.5, 7.6), (9.0, 9.0), (-9.0, 9.0)], guarda[0])
    l.bola(0, 22.6, 2.9, 2.9, guarda[1])
    l.bola(-.7, 21.9, 1.3, 1.3, guarda[3])
    if gema:
        l.bola(0, 9.5, 2.4, 2.4, gema)
        l.bola(-.6, 8.9, .9, .9, (255, 255, 255))
    l.guardar(nombre, -45, grano)


def mango(l, metal, nivel):
    l.barra(0, -19, 25, 1.9, MADERA)
    if nivel > 1:
        l.barra(0, 20, 24, 2.4, metal)


def hacha(nivel, metal, grano):
    l = Lienzo(-4, 0, .9); c, m, o, b = metal
    mango(l, metal, nivel)
    l.cara([(-3.4, -16), (3.2, -16), (3.2, -6), (-3.4, -6)], o)
    l.cara([(2.5, -15.5), (9, -19), (15, -22), (17.5, -11), (15, 0.5), (9, -3), (2.5, -6.5)], m)
    l.cara([(2.5, -15.5), (9, -19), (15, -22), (16.6, -14), (9, -13), (2.5, -12)], c)
    l.cara([(15, -22), (17.5, -11), (15, .5), (12.8, -1), (14.6, -11), (12.8, -20.8)], b)
    l.guardar('hacha%d' % nivel, 32, grano)


def pico(nivel, metal, grano):
    l = Lienzo(); c, m, o, b = metal
    mango(l, metal, nivel)
    arriba = [(-20, -5), (-13, -13), (-5, -17), (0, -18), (5, -17), (13, -13), (20, -5)]
    abajo = [(12, -8.6), (5, -11), (0, -11.6), (-5, -11), (-12, -8.6)]
    l.cara(arriba + abajo, m)
    l.cara([(0, -18), (5, -17), (13, -13), (20, -5), (12.4, -10.4), (5, -14), (0, -14.8)], c)
    l.cara([(0, -18), (-5, -17), (-13, -13), (-20, -5), (-12.4, -10.4), (-5, -14), (0, -14.8)], b)
    l.cara([(-3, -18.6), (3, -18.6), (3, -10.6), (-3, -10.6)], o)
    l.cara([(-3, -18.6), (3, -18.6), (3, -17), (-3, -17)], c)
    l.guardar('pico%d' % nivel, 32, grano)


def dash(nombre='dash', rastro=((60, 120, 214), (96, 168, 250), (160, 216, 255)), cuero=((186, 118, 66), (142, 84, 46), (92, 52, 32))):
    """Una bota y el rastro azul que deja; la de la Reina es de humo."""
    l = Lienzo()
    for y, x, t in ((-13, -12, 1), (-7, -19, 2), (-1, -14, 0), (5, -20, 1), (11, -15, 2)):
        c = rastro[t]
        l.cara([(x, y + .9), (x + 7, y - .9), (3, y - 1.7), (3, y + 1.7), (x + 7, y + 1.5)], c)
    c, m, o = cuero
    l.cara([(0, -17), (11, -17), (11, 3), (19, 8), (20, 15), (0, 15)], m)
    l.cara([(0, -17), (4, -17), (4, 14), (0, 14)], c)
    l.cara([(8.5, -13), (11, -13), (11, 3), (8.5, 5)], o)
    l.cara([(-.6, -19), (12, -19), (12, -14), (-.6, -14)], (214, 178, 132))
    l.cara([(-.6, 13.5), (20.4, 13.5), (20.4, 17), (-.6, 17)], (54, 32, 26))
    l.cara([(0, 0), (11, 0), (11, 3), (0, 3)], o)
    l.bola(5.5, 1.5, 1.9, 1.9, ORO[0])
    l.guardar(nombre)


def ligero():
    """Una pluma que apenas toca el agua."""
    l = Lienzo()
    for r, t in ((19, (44, 116, 132)), (13.5, (84, 186, 190)), (7.5, (170, 242, 226))):
        l.bola(0, 15, r, r * .3, t)
        l.bola(0, 15, r - 1.8, (r - 1.8) * .26, (26, 70, 92))
    eje = [(-4, 14), (-2, 4), (3, -8), (12, -20)]
    l.cara([(-4, 9), (-9, 0), (-7, -9), (0, -17), (12, -20), (3, -8), (-2, 4)], (240, 250, 246))
    l.cara([(-2, 8), (6, 3), (12, -6), (12, -20), (3, -8), (-2, 4)], (166, 212, 214))
    for a, b in (((-8, -3), (-3, -1)), ((-4, -12), (1, -7)), ((9, -1), (3, -3))):
        l.raya([a, b], (96, 148, 160), .9)
    l.raya(eje, (92, 132, 140), 1.2)
    l.guardar('ligero')


def balanza():
    l = Lienzo(); c, m, o, b = ORO
    l.barra(0, -15, 14, 1.7, ORO)
    l.cara([(-9, 13), (9, 13), (11, 18), (-11, 18)], m)
    l.cara([(-9, 13), (9, 13), (9.6, 14.6), (-9.6, 14.6)], c)
    l.raya([(-15, -9), (0, -13), (15, -13)], m, 2.4)
    l.raya([(-15, -9.6), (0, -13.8), (15, -13.8)], b, .9)
    l.bola(0, -16, 2.6, 2.6, c)
    for x, y in ((-14, -9), (14, -13)):
        l.raya([(x, y), (x - 5, y + 13)], o, .9)
        l.raya([(x, y), (x + 5, y + 13)], o, .9)
        l.cara([(x - 7, y + 12), (x + 7, y + 12), (x + 4, y + 17), (x - 4, y + 17)], m)
        l.cara([(x - 7, y + 12), (x + 7, y + 12), (x + 6.4, y + 13.6), (x - 6.4, y + 13.6)], b)
    l.guardar('balanza')


def cascabel():
    l = Lienzo(); c, m, o, b = ORO
    l.raya([(-5, -12), (-4, -18), (4, -18), (5, -12)], (170, 48, 52), 2.6)
    l.bola(0, 3, 15, 15, o)
    l.bola(-.8, 2, 13.6, 13.6, m)
    l.bola(-2.6, -1.4, 9.8, 9.4, c)
    l.bola(-6, -5, 3, 2.4, b)
    l.raya([(-14.4, 4), (14.4, 4)], o, 1.6)
    l.raya([(0, 7), (0, 16)], (52, 28, 20), 2.4)
    l.bola(0, 8, 2.8, 2.8, (52, 28, 20))
    l.guardar('cascabel')


def doble():
    l = Lienzo(); c, m, o, b = ORO
    for k, (y, r) in enumerate(((15, 15), (8, 10))):  # dos anillos de aire, uno sobre otro
        l.bola(0, y, r, r * .34, (o, m)[k])
        l.bola(0, y, r - 2.6, r * .34 - 1.6, (62, 40, 40))
    for lado in (-1, 1):  # bota con alas
        l.cara([(lado * 5, -7), (lado * 19, -19), (lado * 17, -11), (lado * 14, -8), (lado * 12, -4), (lado * 6, -1)], (236, 226, 206) if lado < 0 else (198, 184, 168))
    l.cara([(-5, -17), (4, -17), (4, -6), (11, -2), (11, 3), (-6, 3)], (150, 92, 50))
    l.cara([(-5, -17), (-2, -17), (-3, 3), (-6, 3)], (190, 126, 72))
    l.cara([(-6, 3), (11, 3), (11, 5.4), (-6, 5.4)], (74, 44, 28))
    l.cara([(-5.6, -18.4), (4.6, -18.4), (4.6, -14.6), (-5.6, -14.6)], m)
    l.guardar('doble')


def remate():
    l = Lienzo(); c, m, o, b = ORO
    for k in range(9):  # la vuelta en el aire, cada vez más ancha, y la hoja que cae
        a, g = np.radians(150 + k * 26), 1.2 + k * .32
        a2 = np.radians(150 + (k + 1) * 26 + 2)
        p = lambda t, r: (-3 + np.cos(t) * r, -3 + np.sin(t) * r)
        l.cara([p(a, 14 + g), p(a2, 14 + g + .3), p(a2, 14 - g - .3), p(a, 14 - g)], c if k > 5 else m if k > 2 else o)
    c, m, o, b = PLATA
    l.cara([(-6, -10), (-2, -14), (13, 7), (16, 16), (7, 12)], m)
    l.cara([(-6, -10), (-4, -12), (14.4, 12), (16, 16), (7, 12)], c)
    l.cara([(-10, -7), (1, -17), (3, -15), (-8, -5)], ORO[1])
    l.cara([(-11, -18), (-8, -20), (-3, -13), (-6, -11)], MADERA[1])
    l.raya([(3, 18), (9, 15.5)], ORO[3], 1.6)
    l.raya([(18, 6), (18.6, 12)], ORO[3], 1.6)
    l.guardar('remate')


def diapason():
    l = Lienzo(); c, m, o, b = PLATA
    l.barra(0, 5, 18, 1.8, PLATA)
    l.bola(0, 18, 2.8, 2.8, m)
    l.raya([(-6, -17), (-6, 0), (-4, 4), (0, 6), (4, 4), (6, 0), (6, -17)], m, 3.4)
    l.raya([(-6.8, -17), (-6.8, 0), (-4.6, 4)], b, 1.0)
    for lado in (-1, 1):
        for x, y in ((12, 6), (16, 9)):
            l.raya([(lado * x, -10 - y / 2), (lado * (x + 1.6), -10), (lado * x, -10 + y / 2)], c, 1.2)
    l.guardar('diapason')


def ojo():
    l = Lienzo()
    l.bola(0, 1, 16, 16, (28, 84, 78))
    l.bola(-.8, 0, 14.4, 14.4, (58, 146, 128))
    l.bola(-2.4, -2, 10, 10, (112, 204, 178))
    l.cara([(-13.6, 5), (13.6, 5), (9, 12.4), (0, 15.6), (-9, 12.4)], (34, 104, 104))
    l.bola(-6, -7, 3, 2.2, (232, 255, 246))
    for a in ((-15, -4, 6, -14), (-6, 15, 15, -5), (-14, 8, 4, 16), (8, -13, 14, 8)):
        l.raya([a[:2], a[2:]], (196, 168, 116), 1.4)
    l.raya([(-3, -14), (0, -19), (3, -14)], (196, 168, 116), 1.8)
    l.guardar('ojo')


def traje(nombre, tela, ribete, cuello=None, hombreras=False):
    l = Lienzo(dy=1)
    osc = lambda c, k: tuple(int(v * k) for v in c)
    for s in (-1, 1):
        l.cara([(s * 8, -14), (s * 17, -7), (s * 15, 3), (s * 10, 2), (s * 8, -4)], osc(tela, .72 if s > 0 else .9))
    l.cara([(-9, -15), (9, -15), (9, 4), (12, 17), (-12, 17), (-9, 4)], tela)
    l.cara([(2, -15), (9, -15), (9, 4), (12, 17), (4, 17)], osc(tela, .76))
    l.cara([(-9.4, 2), (9.4, 2), (9.8, 6), (-9.8, 6)], ribete)
    l.raya([(-7, -14), (0, -4), (7, -14)], ribete, 1.8)
    l.raya([(-12, 16), (12, 16)], ribete, 1.6)
    if hombreras:
        for s in (-1, 1):
            l.bola(s * 11, -12, 6, 4.6, HIERRO[1] if s > 0 else HIERRO[0])
            l.raya([(s * 6, -8.6), (s * 16, -8.6)], ORO[0], 1.4)
    if cuello:
        l.bola(0, -15, 8.4, 4.2, cuello)
        l.bola(0, -16, 4.6, 2, osc(cuello, .5))
    l.guardar('traje_' + nombre)


def pan():
    l = Lienzo(); c, m, o = (238, 184, 108), (206, 138, 66), (142, 82, 38)
    l.bola(0, 3, 19, 12.5, o)
    l.bola(0, 1.4, 18.4, 11.4, m)
    l.bola(-3, -1.6, 14, 7.4, c)
    for x in (-10, -2, 6):
        l.cara([(x - 1.4, 5), (x + 3.4, -8), (x + 6, -7.4), (x + 1.4, 6)], (250, 220, 160))
        l.raya([(x + 1.6, 6), (x + 6.2, -7.4)], o, .9)
    l.guardar('pan', 0, .05)


def castanas():
    # cucurucho de papel con castañas asadas
    l = Lienzo()
    for x, y in ((-9, -8), (0, -11), (9, -8), (-4, -4), (5, -4)):
        l.bola(x, y, 6.2, 5.6, (74, 36, 24))
        l.bola(x - .6, y - .8, 5, 4.2, (130, 66, 36))
        l.bola(x - 2, y - 2.4, 1.7, 1.3, (214, 146, 92))
        l.bola(x + .4, y + 3.4, 3, 1.4, (222, 180, 128))
    l.cara([(-15, -2), (15, -2), (1.5, 20), (-1.5, 20)], (214, 196, 158))
    l.cara([(-15, -2), (-2, -2), (-.6, 20), (-1.5, 20)], (244, 232, 202))
    l.cara([(6, -2), (15, -2), (1.5, 20), (.8, 20)], (168, 146, 110))
    l.guardar('castanas')


def empanada():
    l = Lienzo(); c, m, o = (246, 196, 112), (216, 146, 66), (150, 86, 38)
    arco = [(19 * np.cos(a), 10 - 21 * np.sin(a)) for a in np.linspace(0, np.pi, 26)]
    l.cara(arco, o)
    l.cara([(x * .93, 9 + (y - 9) * .92) for x, y in arco], m)
    l.cara([(x * .72 - 2, 5 + (y - 5) * .7) for x, y in arco], c)
    for a in np.linspace(.12, np.pi - .12, 11):      # repulgue
        x, y = 17.6 * np.cos(a), 9 - 19 * np.sin(a)
        l.bola(x, y, 2.5, 2.5, o)
        l.bola(x - .4, y - .5, 1.9, 1.9, c)
    l.cara([(-19, 9), (19, 9), (17, 13.5), (-17, 13.5)], o)
    for x in (-5, 1, 7):
        l.raya([(x - 1.5, 1), (x + 1.5, -5)], o, 1.3)
    l.guardar('empanada', 0, .04)


def _al_mundo(nombre):
    """Lo que además se ve en el suelo lleva relieve y va con los objetos."""
    from crear_recursos import OBJ, abombado
    f = os.path.join(SALIDA, nombre + '.png')
    im = Image.open(f); im = im.crop(im.getbbox()); os.remove(f)
    im.save(os.path.join(OBJ, nombre + '.png')); abombado(im).save(os.path.join(OBJ, nombre + '_relieve.png'))


def vela():
    l = Lienzo(); c, m, o, b = PLATA
    l.cara([(-11, 14), (11, 14), (8, 19), (-8, 19)], m)
    l.cara([(-11, 14), (11, 14), (10.4, 15.6), (-10.4, 15.6)], b)
    l.barra(0, -4, 14, 5, [(250, 240, 220), (226, 206, 178), (170, 144, 122)])
    l.bola(0, -4, 5, 1.8, (255, 250, 236))
    l.cara([(2, -4), (5, -4), (5, 4), (3.6, 6), (2.4, 3)], (250, 240, 220))
    l.raya([(0, -4), (0, -8)], (60, 40, 40), 1.2)
    l.cara([(0, -21), (3.4, -14), (4, -10), (0, -6), (-4, -10), (-2.6, -15)], (110, 160, 250))
    l.cara([(0, -17), (2, -12), (0, -7.4), (-2, -11)], (232, 246, 255))
    l.guardar('vela'); _al_mundo('vela')


def esquirla():
    l = Lienzo(); c, m, o, b = PLATA
    l.cara([(-3, -20), (8, -9), (11, 3), (2, 20), (-7, 9), (-10, -5)], m)
    l.cara([(-3, -20), (0, -4), (-7, 9), (-10, -5)], c)
    l.cara([(8, -9), (11, 3), (2, 20), (0, -4)], o)
    l.cara([(-3, -20), (8, -9), (0, -4)], b)
    l.raya([(-6, -3), (-3, 5)], b, 1.4)
    l.bola(3.6, 3, 1.4, 1.8, (232, 72, 72))
    l.guardar('esquirla'); _al_mundo('esquirla')


def agua():
    """Una huella de garza sobre tres ondas."""
    l = Lienzo()
    for r, t in ((19, (40, 92, 120)), (14, (74, 150, 176)), (8.5, (150, 218, 226))):
        l.bola(0, 11, r, r * .36, t)
        l.bola(0, 11, r - 1.8, (r - 1.8) * .32, (24, 58, 84))
    for dx, dy in ((-12, -15), (0, -20), (12, -15)):
        l.raya([(0, 8), (dx, dy)], (92, 74, 36), 5.0)
        l.raya([(0, 8), (dx, dy)], ORO[1], 2.8)
    l.raya([(0, 8), (0, 15)], ORO[1], 2.8)
    l.guardar('agua')


def espejo():
    """Una espada y, del otro lado del hilo del espejo, la misma en azul."""
    l = Lienzo()
    for d, (c, m, o) in ((1, ((206, 236, 255), (110, 176, 240), (52, 92, 176))), (-1, (PLATA[0], PLATA[1], PLATA[2]))):
        x = lambda q: d * q
        l.cara([(x(3), 9), (x(13), -17), (x(17), -19), (x(16.5), -14), (x(7), 11)], m)
        l.cara([(x(5), 10), (x(15), -16), (x(16.5), -14), (x(7), 11)], c)
        l.raya([(x(0.6), 7), (x(9.6), 12)], o if d > 0 else ORO[1], 2.6)
        l.raya([(x(4.4), 11), (x(2.4), 17)], o, 2.6)
    l.raya([(0, -19), (0, 4)], (232, 246, 255), 1.0)
    l.guardar('espejo')


def saco():
    l = Lienzo(); c, m, o = (196, 154, 98), (150, 110, 66), (98, 68, 42)
    l.bola(0, 7, 16, 12.5, o)
    l.bola(-1, 6, 15, 11.6, m)
    l.bola(-4, 3, 9, 7.4, c)
    l.cara([(-9, 0), (-5, -9), (5, -9), (9, 0)], m)
    l.cara([(-5, -9), (-10, -17), (-3, -15), (0, -19), (4, -15), (10, -17), (5, -9)], c)
    l.cara([(-3, -11), (-6, -15), (0, -14), (6, -15), (3, -11)], (28, 16, 34))
    l.raya([(-6, -8.6), (6, -8.6)], ORO[1], 2.4)
    l.cara([(4, 5), (11, 4), (11.6, 10), (5, 11)], (112, 78, 122))
    l.guardar('saco', 0, .04); _al_mundo('saco')


def moneda():
    """Con una campana acuñada. Es una cosa del mundo: lleva relieve y va con los objetos."""
    l = Lienzo(); c, m, o, b = ORO
    l.bola(1.2, 0, 17, 18, o)
    l.bola(-.8, 0, 16.4, 17.6, c)
    l.bola(-.4, .5, 13.4, 14.6, m)
    l.bola(-1, 0, 12.8, 14, (226, 168, 66))
    campana = [(-1, -10), (2.6, -7), (4, 0), (7.6, 5.4), (-9.6, 5.4), (-6, 0), (-4.6, -7)]
    l.cara([(x + .8, y + .8) for x, y in campana], o)
    l.cara(campana, b)
    l.bola(-1, 7.6, 2.2, 2.0, b)
    l.raya([(-12, -9), (-6, -14)], (255, 250, 220), 1.6)
    l.guardar('moneda'); _al_mundo('moneda')


if __name__ == '__main__':
    os.makedirs(SALIDA, exist_ok=True)
    pan(); castanas(); empanada(); moneda(); vela(); esquirla(); saco()
    espada('espada_vieja', HIERRO, VIEJO, grano=.05)
    espada('espada_templada', PLATA, ORO, (70, 190, 255))
    for n, (metal, g) in enumerate(((VIEJO, .07), (HIERRO, .02), (PLATA, 0)), 1):
        hacha(n, metal, g)
        pico(n, metal, g)
    dash(); dash('sombra', ((112, 78, 178), (164, 126, 226), (222, 206, 255)), ((206, 222, 236), (142, 164, 190), (88, 104, 136))); ligero(); balanza(); cascabel(); doble(); remate(); espejo(); agua(); diapason(); ojo()
    traje('viaje', (228, 218, 196), (163, 32, 48))
    traje('montero', (86, 128, 66), (204, 134, 44), cuello=(146, 106, 66))
    traje('luto', (76, 64, 104), (146, 92, 206), cuello=(58, 44, 84))
    traje('guarda', (72, 114, 180), (236, 190, 80), hombreras=True)
