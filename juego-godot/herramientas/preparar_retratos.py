"""Hace los retratos de las conversaciones, y las caras que llevan los modelos 3D, a partir de las láminas de cuatro vistas de Edu.
Uso: python3 herramientas/preparar_retratos.py <carpeta de láminas, flow-4> [carpeta de retratos nuevos, flow-6]
Quien no tiene lámina propia sale de la de otro, con su pelo y su ropa. Si en la segunda carpeta hay un
retrato-<nombre>.jpeg o .png (fondo liso, busto), se usa ese y no hace falta tocar nada más."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANCHO, ALTO = 184, 214            # se enseña al doble
# lámina, centro de la cabeza y punto más alto
VISTAS = {
    'herrero': ('vecino-herrero', 1097, 66), 'tabernera': ('vecino-tabernera', 1022, 48), 'tabernera_f': ('vecino-tabernera', 200, 48),
    'pescador': ('vecino-pescador', 1082, 62), 'pescador_f': ('vecino-pescador', 196, 62), 'joven': ('vecino-joven', 1035, 42),
    'herrero_f': ('vecino-herrero', 210, 64), 'joven_f': ('vecino-joven', 208, 42),
    'nina': ('vecino-nina', 1095, 98), 'nina_f': ('vecino-nina', 216, 92), 'anciano': ('vecino-anciano', 1088, 50), 'anciano_f': ('vecino-anciano', 201, 52),
    'capa': ('vecino-encapuchado', 1100, 46), 'ladron': ('ladron', 1035, 94), 'reina': ('reina', 1140, 44), 'caballero': ('caballero-espejo', 1080, 50)}


ALFA = {}
CON_ROPA = {}


# de frente: ojo izquierdo, ojo derecho, altura de los ojos y altura de la boca, en la lámina
OJOS = {'herrero_f': (199, 222, 130, 158), 'tabernera_f': (186, 214, 117, 145), 'pescador_f': (197, 222, 131, 160), 'joven_f': (196, 223, 117, 146), 'nina_f': (198, 236, 185, 215), 'anciano_f': (185, 216, 127, 161)}
# lo mismo en las láminas de flow-6, que son el doble de grandes: x de los dos ojos, altura de los ojos y de la boca
OJOS6 = {'rosa': (397, 466, 264, 326), 'ines': (394, 457, 235, 295), 'tomas': (396, 460, 265, 337), 'fermin': (410, 477, 234, 306), 'ubalda': (393, 462, 234, 299), 'cosme': (456, 517, 233, 298), 'vera': (390, 491, 347, 429)}
CARA = (72, 80)                   # puntos; en el modelo, 19,2 x 21,3 cm


def rampa(*h): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in h], float)


FRIA = rampa('2a2830', '6f6a72', 'a5a2a6', 'c9c6c2', 'e6e3dc')


def recorte(carpeta, vista):
    f, x, y = VISTAS[vista]
    a = np.asarray(Image.open(os.path.join(carpeta, f + '-4-vistas.png')).convert('RGB')).astype(float)
    a = sin_fondo(a[y:y + ALTO, x - ANCHO // 2:x + ANCHO // 2]).astype(float)
    ALFA[vista] = a[..., 3]
    return a[..., :3]


def hsv(a):
    q = np.asarray(Image.fromarray(a.astype(np.uint8)).convert('HSV')).astype(float)
    return q[..., 0] * 360 / 255, q[..., 1] / 255, q[..., 2] / 255


def tenir(a, mascara, r, desde=0.06, hasta=0.95, cierra=0):
    """Cambia el color conservando luces y sombras: cada tono va a su sitio en la rampa."""
    m = Image.fromarray((mascara * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))
    if cierra: m = m.filter(ImageFilter.MaxFilter(cierra)).filter(ImageFilter.MinFilter(cierra))   # manchas sueltas de la tela
    m = m.filter(ImageFilter.GaussianBlur(.6))
    m = np.asarray(m)[..., None] / 255.0
    luz = (a @ np.array([.3, .59, .11])) / 255
    t = np.clip((luz - desde) / (hasta - desde), 0, 1) * (len(r) - 1); i = np.minimum(t.astype(int), len(r) - 2); k = (t - i)[..., None]
    return a * (1 - m) + (r[i] * (1 - k) + r[i + 1] * k) * m


def zona(*puntos):
    m = Image.new('L', (ANCHO, ALTO)); ImageDraw.Draw(m).polygon(puntos, fill=1)
    return np.asarray(m) > 0


def _piel(H, S, V): return (H > 5) & (H < 32) & (S > .16) & (S < .62) & (V > .45)


def de_tabernera(a, pelo, panuelo, corpino, piel=None, frente=False):
    H, S, V = hsv(a); y = np.mgrid[:ALTO, :ANCHO][0]
    tapa = zona((46, 62), (57, 28), (74, 12), (92, 6), (110, 10), (127, 28), (140, 62), (124, 66), (113, 38), (92, 25), (74, 34), (61, 66)) if frente else V < 0
    cara = ~tapa & _piel(H, S, V) & (y < 185) & ~((y > 125) & (S > .56))
    b = tenir(a, tapa | (y < 122) & (H > 28) & (H < 75) & (S < .34) & (V > .3) & ~cara, panuelo, cierra=11)
    b = tenir(b, ~tapa & (H < 40) & (V < .56) & (S > .30) & (y < 118), pelo, .05, .55)
    b = tenir(b, (y > 118) & (H < 26) & (S > .52), corpino, .05, .62, 13)
    return tenir(b, cara, piel) if piel is not None else b


def de_pescador(a, abrigo, barba, gorro, piel=None):
    H, S, V = hsv(a); y = np.mgrid[:ALTO, :ANCHO][0]
    b = tenir(a, (y > 85) & (H > 170) & (H < 270) & (S > .04) & (V < .62), abrigo, .05, .5, 15)
    b = tenir(b, (y > 66) & (y < 128) & (S < .20) & (V > .42) & (np.abs(np.mgrid[:ALTO, :ANCHO][1] - 92) < 42), barba, .1, .95)
    b = tenir(b, (y < 84) & (S < .24) & (V < .55), gorro, .05, .5)
    return tenir(b, (_piel(H, S, V) | ((H < 8) | (H > 335)) & (S > .2)) & (y < 118) & (y > 40), piel, cierra=7) if piel is not None else b


def de_nina(a, capa, pelo, vestido, piel):
    H, S, V = hsv(a); y = np.mgrid[:ALTO, :ANCHO][0]
    cara = _piel(H, S, V) & (y > 40) & (y < 150)
    roja = ((H < 12) | (H > 335)) & (S > .42) & (V < .72)
    b = tenir(a, cara & ~roja, piel)
    b = tenir(b, (H > 14) & (H < 50) & (S > .30) & (V < .74) & (y > 30), pelo, .08, .75)
    b = tenir(b, (H > 150) & (H < 260) & (y > 140), vestido)
    return tenir(b, roja, capa, .05, .5)


def de_anciano(a, camisa, chaleco):
    H, S, V = hsv(a); y = np.mgrid[:ALTO, :ANCHO][0]
    c = zona((18, 126), (58, 104), (74, 112), (56, 150), (54, 214), (24, 214)) | zona((112, 108), (130, 104), (168, 126), (166, 214), (132, 214), (126, 150))
    tela = (y > 104) & ~((y < 142) & zona((58, 90), (126, 90), (120, 128), (98, 142), (74, 130))) & (S > .12) & ~((y < 150) & (H < 24) & (V > .5) & (S > .3))
    b = tenir(a, tela & ~c, camisa, .05, .75)
    return tenir(b, tela & c, chaleco, .05, .62)


def de_joven(a, tunica, bufanda):
    H, S, V = hsv(a); y, x = np.mgrid[:ALTO, :ANCHO]
    bufa = zona((8, 160), (34, 112), (56, 100), (66, 104), (88, 128), (124, 118), (144, 146), (140, 160), (128, 168), (134, 206), (120, 200), (112, 172), (56, 180))
    b = tenir(a, (y > 104) & bufa & ~(_piel(H, S, V) & (H < 25) & (V > .62)), bufanda, .05, .75)
    b = tenir(b, (y > 130) & ~bufa, tunica, .05, .62)
    k = 4; g = Image.new('RGBA', (ANCHO * k, ALTO * k)); d = ImageDraw.Draw(g); P = lambda *q: [(px * k, py * k) for px, py in q]
    linea = (30, 26, 32, 255)
    copa = [(42, 62), (43, 40), (52, 20), (70, 8), (92, 5), (114, 9), (132, 22), (140, 42), (141, 62)]
    d.polygon(P(*copa), fill=(96, 106, 120, 255)); d.polygon(P((48, 60), (50, 40), (60, 22), (76, 12), (92, 9), (74, 26), (66, 60)), fill=(70, 78, 92, 255))
    d.polygon(P((100, 12), (118, 18), (128, 32), (131, 58), (112, 58), (110, 30)), fill=(140, 152, 166, 255)); d.polygon(P((112, 20), (120, 26), (124, 44), (117, 44)), fill=(186, 197, 208, 255))
    d.line(P(*copa), fill=linea, width=9, joint='curve'); d.line(P((92, 6), (96, 60)), fill=(62, 68, 80, 255), width=5)
    ala = [(20, 72), (34, 58), (64, 50), (98, 49), (132, 54), (158, 66), (164, 76), (140, 70), (104, 64), (66, 66), (36, 76)]
    d.polygon(P(*ala), fill=(116, 127, 141, 255)); d.polygon(P((20, 72), (36, 66), (66, 59), (104, 57), (140, 63), (164, 76), (140, 70), (104, 64), (66, 66), (36, 76)), fill=(74, 82, 96, 255))
    d.line(P(*ala, ala[0]), fill=linea, width=9, joint='curve')
    for q in ((52, 58), (76, 54), (102, 53), (126, 57)): d.ellipse([(q[0] - 1.7) * k, (q[1] - 1.7) * k, (q[0] + 1.7) * k, (q[1] + 1.7) * k], fill=(196, 204, 212, 255))
    g = np.asarray(g.resize((ANCHO, ALTO), Image.LANCZOS)).astype(float); m = g[..., 3:] / 255
    pelo_fuera = (y < 60) & ~zona(*copa, (164, 76), (20, 72))
    ALFA['joven_casco'] = np.maximum(np.where(pelo_fuera, 0, ALFA['joven']), g[..., 3])
    return b * (1 - m) + g[..., :3] * m


def arrugas(a, lineas, fuerza=.30):
    g = Image.new('L', (ANCHO * 4, ALTO * 4)); d = ImageDraw.Draw(g)
    for l in lineas: d.line([(x * 4, y * 4) for x, y in l], fill=255, width=5, joint='curve')
    m = np.asarray(g.resize((ANCHO, ALTO), Image.LANCZOS)).astype(float)[..., None] / 255 * fuerza
    return a * (1 - m) + a * np.array([.45, .32, .32]) * m


def sin_fondo(a, margen=30):
    """El fondo es lo gris liso que se toca con el borde; el contorno dibujado lo cierra."""
    fondo = np.median(np.concatenate([a[:6].reshape(-1, 3), a[:40, :6].reshape(-1, 3)]), 0)
    d = np.abs(a - fondo).max(-1); liso = d < margen
    q = np.pad(liso, 1, constant_values=True); q[-1] = False                       # por abajo no entra: ahí se corta el busto
    im = Image.fromarray((q * 128).astype(np.uint8)).copy(); ImageDraw.floodfill(im, (0, 0), 255)
    for x in range(0, q.shape[1], 3):
        if im.getpixel((x, 0)) == 128: ImageDraw.floodfill(im, (x, 0), 255)
    for y in range(0, q.shape[0] - 1, 3):
        for x in (0, q.shape[1] - 1):
            if im.getpixel((x, y)) == 128: ImageDraw.floodfill(im, (x, y), 255)
    fuera = np.asarray(im)[1:-1, 1:-1] == 255
    solo = Image.fromarray((~fuera * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))   # el primer borde es mezcla con el gris
    alfa = np.asarray(solo.filter(ImageFilter.GaussianBlur(.7))).astype(float) / 255
    cerca = np.asarray(solo.filter(ImageFilter.MinFilter(3))) < 255               # el borde guarda algo del gris: se le quita
    alfa = np.where(cerca, np.minimum(alfa, np.clip(d / 90, 0, 1)), alfa)
    k = np.clip(alfa, .25, 1)[..., None]
    b = np.where(cerca[..., None], np.clip((a - fondo * (1 - k)) / k, 0, 255), a)
    return np.dstack([b, alfa * 255]).clip(0, 255).astype(np.uint8)


def hacer(L):
    v = lambda n: recorte(L, n)
    gris = rampa('2b2a2c', '5d5b5c', '8f8c8a', 'bdb9b3', 'e4e0d8')
    surcos = [[(78, 87), (74, 92), (73, 97)], [(106, 87), (110, 92), (111, 97)], [(63, 70), (69, 74), (77, 74)], [(120, 70), (114, 74), (106, 74)], [(79, 47), (91, 45), (104, 47)]]
    todos = {n: (v(q), q, False) for n, q in {'bruno': 'herrero', 'marta': 'tabernera', 'nico': 'pescador', 'emi': 'joven', 'lia': 'nina', 'tobias': 'anciano',
        'capa': 'capa', 'ladron': 'ladron', 'reina': 'reina', 'caballero': 'caballero'}.items()}
    todos['rosa'] = (arrugas(de_tabernera(v('tabernera_f'), gris, rampa('0e2420', '1f4a42', '35705f', '5a9a84', '8cc2a8'), rampa('10231a', '1f4a30', '2f6b45', '4d8f62'), frente=True), surcos, .4), 'tabernera_f', True)
    todos['ines'] = (de_tabernera(v('tabernera'), rampa('2a0f08', '6a2812', 'a3481f', 'cf7038'), rampa('2a1428', '4f2a48', '7c4a70', 'a87798', 'd0a8c2'), rampa('1c1828', '3c3550', '5d5478', '857ba0')), 'tabernera', True)
    todos['ubalda'] = (arrugas(de_tabernera(v('tabernera_f'), rampa('1c2126', '474f55', '7d868b', 'a9b2b4'), rampa('0c161c', '1d2f3a', '34505e', '557684', '86a4ae'), rampa('17111f', '32263f', '54446a', '7b6a92'), FRIA, True), surcos[:4], .4), 'tabernera_f', False)
    todos['cosme'] = (de_pescador(v('pescador_f'), rampa('0c140e', '1f2e20', '38503a', '5a785a'), rampa('17130f', '3a322a', '665a4c', '94856f'), rampa('17130a', '3a3220', '64583c', '8e8058'), FRIA), 'pescador_f', True)
    todos['vera'] = (de_nina(v('nina'), rampa('0b151b', '1b303c', '34525f', '587c8a'), rampa('17151d', '383444', '605a70', '8d869c'), rampa('26282a', '55585a', '868a86', 'b0b4ac'), FRIA), 'nina', True)
    todos['fermin'] = (de_anciano(v('anciano_f'), rampa('2a140c', '6a3822', 'a0603e', 'cc9068'), rampa('12180e', '2f3e24', '536a3e', '7d9660')), 'anciano_f', True)
    todos['tomas'] = (de_joven(v('joven'), rampa('1c080a', '4a171c', '7c2a30', 'aa4a4a'), rampa('16191e', '3c434c', '68727e', '98a3ae')), 'joven_casco', True)
    CON_ROPA.update(todos)
    return {n: np.dstack([a, ALFA[q]])[:, ::-1 if gira else 1] for n, (a, q, gira) in todos.items()}


def caras(L, nuevas=''):
    """La cara de frente, recortada en óvalo y con los ojos y la boca donde los tiene el modelo."""
    v = lambda n: recorte(L, n)
    nada = rampa('2b2a2c', 'e4e0d8')
    de = {'bruno': ('herrero_f', v('herrero_f')), 'marta': ('tabernera_f', v('tabernera_f')), 'nico': ('pescador_f', v('pescador_f')), 'emi': ('joven_f', v('joven_f')), 'lia': ('nina_f', v('nina_f')), 'tobias': ('anciano_f', v('anciano_f'))}
    de['tomas'] = de['emi']; de['fermin'] = de['tobias']
    todos = CON_ROPA
    for n, q in (('rosa', 'tabernera_f'), ('ubalda', 'tabernera_f'), ('cosme', 'pescador_f')): de[n] = (q, todos[n][0])
    de['ines'] = ('tabernera_f', de_tabernera(v('tabernera_f'), rampa('2a0f08', '6a2812', 'a3481f', 'cf7038'), nada, nada, None, True))
    de['vera'] = ('nina_f', de_nina(v('nina_f'), nada, rampa('17151d', '383444', '605a70', '8d869c'), nada, FRIA))
    w, h = CARA; y, x = np.mgrid[:h, :w]; r = (np.abs((x - w / 2 + .5) / (w * .43)) ** 3 + np.abs((y - h * .52) / (h * .49)) ** 3) ** (1 / 3)
    ovalo = np.clip((1 - r) / .16, 0, 1) * 255
    for n, (q, a) in de.items():
        f, cx, cy = VISTAS[q]; i, d, oy, by = OJOS[q]
        k = (by - oy) / 29.0; ex = (d - i) / (32.0 if q == 'nina_f' else 27.6)       # puntos de lámina por punto de cara
        x0 = (i + d) / 2 - (cx - ANCHO // 2) - ex * w / 2; y0 = oy - cy - k * 26
        im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); suya = os.path.join(nuevas, 'vecino-%s-4-vistas.jpeg' % n)
        if n in OJOS6 and os.path.exists(suya):
            i, d, oy, by = OJOS6[n]; k = (by - oy) / 29.0; ex = (d - i) / (32.0 if n == 'vera' else 27.6); x0 = (i + d) / 2 - ex * w / 2; y0 = oy - k * 26
            im = Image.open(suya).convert('RGB').filter(ImageFilter.GaussianBlur(max(k, ex) * .35))
        im = im.transform((w, h), Image.AFFINE, (ex, 0, x0, 0, k, y0), Image.BICUBIC)
        os.makedirs(os.path.join(RAIZ, 'arte', 'caras'), exist_ok=True)
        Image.fromarray(np.dstack([np.asarray(im), ovalo]).astype(np.uint8)).save(os.path.join(RAIZ, 'arte', 'caras', n + '.png'))


def encuadre(im):
    """Del pelo al pecho, con la figura centrada. El busto acaba en óvalo: se corta antes de que se estreche."""
    a = np.asarray(im).astype(int); fuera = np.abs(a - np.median(a[:20].reshape(-1, 3), 0)).max(-1) > 40
    filas = np.flatnonzero(fuera.mean(1) > .02); columnas = np.flatnonzero(fuera.mean(0) > .02)
    arriba, abajo = filas[0], filas[-1]; h = (abajo - arriba) * (.96 if abajo > im.height - 30 else .90)
    y = arriba - h * .03; h *= 1.03; w = h * ANCHO / ALTO; x = (columnas[0] + columnas[-1] - w) / 2
    return sin_fondo(np.asarray(im.resize((ANCHO, ALTO), Image.LANCZOS, (max(x, 0), max(y, 0), min(x + w, im.width), y + h))).astype(float), 13)


# los viajeros, de la vista de tres cuartos de su lámina: centro de la cabeza y punto más alto
VIAJEROS = {'herborista': ('viajera-herborista', 1163, 62), 'peregrina': ('viajera-peregrina', 1165, 70), 'rastreadora': ('viajera-rastreadora', 1153, 52), 'bardo': ('viajero-bardo', 1134, 57),
    'forastero': ('viajero-herrero', 1164, 86), 'mensajero': ('viajero-mensajero', 1141, 60), 'mercader': ('viajero-mercader', 1158, 62), 'enviado': ('viajero-enviado-noble', 1145, 61)}


def viajeros(carpeta):
    """Solo sus retratos: python3 herramientas/preparar_retratos.py viajeros <carpeta flow-6>/viajeros"""
    for n, (f, x, y) in VIAJEROS.items():
        a = np.asarray(Image.open(os.path.join(carpeta, f + '-4-vistas.png')).convert('RGB')).astype(float)[y - 14:y - 14 + ALTO, x - ANCHO // 2:x + ANCHO // 2]
        Image.fromarray(np.ascontiguousarray(sin_fondo(a).clip(0, 255).astype(np.uint8))).save(os.path.join(RAIZ, 'arte', 'retratos', n + '.png'))


if __name__ == '__main__':
    if sys.argv[1] == 'viajeros': viajeros(sys.argv[2]); sys.exit()
    todos = hacer(sys.argv[1]); nuevos = sys.argv[2] if len(sys.argv) > 2 else ''
    for n, a in todos.items():
        for f in ('jpeg', 'png'):
            suyo = os.path.join(nuevos, 'retrato-%s.%s' % (n, f))
            if nuevos and os.path.exists(suyo): a = encuadre(Image.open(suyo).convert('RGB'))
        Image.fromarray(np.ascontiguousarray(a.clip(0, 255).astype(np.uint8))).save(os.path.join(RAIZ, 'arte', 'retratos', n + '.png'))
    caras(sys.argv[1], nuevos)
    print(len(todos), 'retratos')
