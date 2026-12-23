"""Recorta las láminas de Edu (Google Flow) y deja las texturas del proyecto de Godot en arte/.

Uso: python3 juego-godot/herramientas/recortar_arte.py [carpeta de láminas]
Todo se guarda en PNG sin pérdida. Cada textura lleva al lado su relieve (_relieve.png), que usa la luz.
Los fotogramas del héroe y de los vecinos salen del juego web, que ya los tenía recortados a 3x.
"""
import glob, os, shutil, sys
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
WEB = os.path.join(RAIZ, '../prototypes/nada-es-lo-que-parece')
LAMINAS = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/arte/flow/'
B = Image.open(glob.glob(LAMINAS + 'Medieval_pixel*')[0]).convert('RGB')
T = Image.open(glob.glob(LAMINAS + 'Pixel_art_RPG_tileset*')[0]).convert('RGB')
ARRIBA, ABAJO, LOSAS = (250, 60), (250, 1300), (30, 220)  # origen de las coordenadas de cada dibujo


def rect(im, o, x0, y0, x1, y1):
    return im.crop((o[0] + x0, o[1] + y0, o[0] + x1, o[1] + y1))


def enderezar(im, o, tl, tr, br, bl, w, h):
    p = [c + d for q in (tl, bl, br, tr) for c, d in zip(q, o)]
    return im.transform((w, h), Image.QUAD, p, Image.BICUBIC)


def relieve(rgb, fuerza=1.6, repite=True):
    """Lo claro del dibujo sobresale y las juntas oscuras se hunden."""
    a = np.asarray(rgb.convert('RGB')).astype(np.float32)
    L = np.minimum(150, a @ np.array([.3, .59, .11], np.float32)) / 255 * fuerza
    modo = 'wrap' if repite else 'nearest'
    nx = ndimage.correlate1d(L, [1, 0, -1], axis=1, mode=modo)
    ny = ndimage.correlate1d(L, [-1, 0, 1], axis=0, mode=modo)
    k = 1 / np.sqrt(nx * nx + ny * ny + 1)
    return Image.fromarray((127.5 + np.dstack([nx * k, ny * k, k]) * 127.5).clip(0, 255).astype(np.uint8))


def abombado(rgba):
    """Un dibujo plano recibe luz como si tuviera volumen: cada fila se curva del centro a los lados."""
    al = np.asarray(rgba)[..., 3] > 128
    h, w = al.shape
    out = np.zeros((h, w, 3), np.float32)
    for j in range(h):
        i = np.flatnonzero(al[j])
        a, b = (i[0], i[-1]) if len(i) else (0, w - 1)
        u = np.clip((np.arange(w) - (a + b) / 2) / ((b - a) / 2 + 1), -1, 1) * .75
        z = np.sqrt(1 - u * u)
        k = 1 / np.sqrt(u * u + .09 + z * z)
        out[j] = np.stack([u * k, .3 * k, z * k], 1)
    return Image.fromarray((127.5 + out * 127.5).astype(np.uint8))


def guardar(ruta, im, repite=True):
    ruta = os.path.join(RAIZ, 'arte', ruta)
    im.convert('RGB').save(ruta + '.png')
    relieve(im, repite=repite).save(ruta + '_relieve.png')


def figura(ruta, im):
    """Dibujo con transparencia: margen de 1 pixel y color corrido bajo el borde, para que no salga halo."""
    a = np.asarray(ImageOps.expand(im.convert('RGBA'), 1, (0, 0, 0, 0))).copy()
    ok = a[..., 3] > 128
    i = ndimage.distance_transform_edt(~ok, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][i[0], i[1]]
    a[..., 3] = ok * np.uint8(255)
    ruta = os.path.join(RAIZ, 'arte', ruta)
    im = Image.fromarray(a, 'RGBA')
    im.save(ruta + '.png')
    abombado(im).save(ruta + '_relieve.png')


def sin_magenta(im):
    a = np.asarray(im).copy().astype(int)
    mal = (a[..., 0] > 130) & (a[..., 2] > 120) & (a[..., 1] < 95)
    mal = ndimage.binary_dilation(mal, iterations=2)
    if mal.any() and not mal.all():
        i = ndimage.distance_transform_edt(mal, return_distances=False, return_indices=True)
        a = a[i[0], i[1]]
    return Image.fromarray(a.astype(np.uint8))


def sin_costura(im, m):
    a = np.asarray(im).astype(float)
    H, W = a.shape[:2]
    w = np.arange(m) / m
    c = (w > np.random.default_rng(3).random((H, m)) * .6 + .2)[..., None]
    a[:, :m] = np.where(c, a[:, :m], a[:, W - m:])
    a = a[:, :W - m]
    c = (w[:, None] > np.random.default_rng(4).random((m, a.shape[1])) * .6 + .2)[..., None]
    a[:m] = np.where(c, a[:m], a[H - m:])
    return Image.fromarray(a[:H - m].astype(np.uint8))


def casas():
    m = rect(B, ARRIBA, 520, 878, 742, 1216)  # se quitan los barriles pintados: en el juego son de verdad
    yeso = m.crop((132, 262, 196, 298))
    m.paste(m.crop((0, 206, 31, 298 - 262 + 206)), (0, 262))
    for n, x in enumerate((31, 95)):
        m.paste(yeso if n % 2 else ImageOps.mirror(yeso), (x, 262))
    piedra = m.crop((128, 298, 222, 338))
    m.paste(piedra, (40, 298))
    m.paste(piedra.crop((0, 0, 40, 40)), (0, 298))
    paredes = {
        'taberna_frente': m,
        'taberna_ala': rect(B, ARRIBA, 180, 712, 474, 1236),
        'taberna_lado': enderezar(B, ARRIBA, (754, 866), (878, 812), (864, 1142), (742, 1222), 170, 350),
        'cabana_frente': rect(B, ARRIBA, 484, 326, 704, 508),
        'cabana_ala': rect(B, ARRIBA, 206, 228, 452, 516),
        'cabana_lado': enderezar(B, ARRIBA, (712, 304), (832, 254), (832, 440), (710, 512), 160, 200),
        'ruina_frente': rect(B, ABAJO, 512, 982, 722, 1312),
        'ruina_ala': rect(B, ABAJO, 180, 812, 440, 1342),
        'pizarra': enderezar(B, ABAJO, (432, 186), (790, 182), (706, 370), (348, 372), 358, 230),
        'paja': rect(B, ARRIBA, 492, 142, 690, 316),
    }
    for n, im in paredes.items():
        guardar('casas/' + n, sin_magenta(im), repite=n in ('pizarra', 'paja'))
    # ventanas encendidas: solo brilla el cristal del dibujo
    luces = {'taberna_ala': [(96, 178, 184, 262)], 'taberna_frente': [(74, 10, 134, 76), (74, 186, 134, 262)],
             'cabana_frente': [(56, 30, 116, 102)]}
    for n, cajas in luces.items():
        a = np.asarray(Image.open(os.path.join(RAIZ, 'arte/casas', n + '.png'))).astype(int)
        q = np.zeros(a.shape, np.uint8)
        for x0, y0, x1, y1 in cajas:
            s = (slice(y0, y1), slice(x0, x1))
            L = (.55 + .45 * (1 - np.arange(y1 - y0) / (y1 - y0)))[:, None, None]
            q[s] = np.where((a[s][..., 2] >= a[s][..., 0] - 6)[..., None], np.array([255, 168, 70]) * L, 0)
        Image.fromarray(q).save(os.path.join(RAIZ, 'arte/casas', n + '_luz.png'))


def suelos():
    guardar('suelo/empedrado', rect(T, LOSAS, 620, 49, 850, 279))
    guardar('suelo/hierba', sin_costura(rect(T, LOSAS, 26, 42, 180, 285), 24))
    guardar('suelo/tierra', sin_costura(rect(T, LOSAS, 376, 110, 508, 225), 16))
    guardar('suelo/muro', rect(T, LOSAS, 318, 638, 566, 772))
    guardar('suelo/borde', rect(T, LOSAS, 318, 572, 566, 610))
    guardar('suelo/losa', rect(T, LOSAS, 318, 526, 566, 566))
    guardar('suelo/agua', sin_costura(rect(T, LOSAS, 904, 42, 1152, 288), 24))
    guardar('objetos/tabla', rect(T, LOSAS, 962, 582, 1094, 606))
    mascara()


def mascara():
    """Plano de la plaza visto desde arriba, 16 pixeles por metro. Rojo empedrado, azul tierra, verde hierba.
    Se puede abrir y pintar con cualquier programa de dibujo."""
    x0, z0, an, la, e = -22, -21, 44, 38, 16
    z, x = np.mgrid[0:la * e, 0:an * e] / e
    x, z = x + x0 + .5 / e, z + z0 + .5 / e
    caja = lambda a, b, c, d: np.maximum(np.maximum(a - x, x - b), np.maximum(c - z, z - d))
    une = lambda *f: np.minimum.reduce(f)
    d = np.where(z < -3, une(caja(-13.5, 12.6, -9.6, -3), caja(-.4, 2.8, -22, -5)),
                 np.where((x < -9) & (z < 4), caja(-14.6, -9, -3, 3.2),
                          une(caja(-8.6, 9, -3, 9.6), caja(-2.2, 2.2, 6, 18), caja(6, 23, 3.4, 6.4), caja(8, 14.6, -3, 3.6))))
    j, i = np.mgrid[0:la * e, 0:an * e]
    d = d + (np.sin(x * 3.1 + z * 1.7) + np.sin(x * 1.3 - z * 4.3) + np.sin((x + z) * 9)) * .07 + ((i * 7 + j * 13) % 16 == 0) * .1
    a = np.zeros(d.shape + (3,), np.uint8)
    a[..., 1] = 255
    a[d < .32] = (0, 90, 0)
    a[d < .22] = (0, 0, 255)
    a[d < 0] = (255, 0, 0)
    Image.fromarray(a).save(os.path.join(RAIZ, 'arte/suelo/plano_plaza.png'))


def objetos():
    sys.path.insert(0, os.path.join(WEB, 'tools'))
    from seg import mask_of
    m = ndimage.binary_opening(mask_of(T), iterations=2)
    lab = ndimage.label(ndimage.binary_dilation(m, iterations=5))[0]
    foto = np.asarray(T)
    for n, x, y, w in [('arbol', 190, 1330, 300), ('arbusto', 460, 1460, 190), ('flores', 960, 1480, 110), ('setas', 1170, 1480, 90),
                       ('farol', 526, 2500, 84), ('cartel', 1262, 2480, 96), ('banco', 960, 2490, 170), ('puesto', 360, 2440, 200)]:
        l = lab[y - 20:y + 20, x - 20:x + 20].max()
        ys, xs = np.where((lab == l) & m)
        s = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
        al = ndimage.binary_erosion(m[s] & (lab[s] == l), iterations=1)
        i = ndimage.distance_transform_edt(~al, return_distances=False, return_indices=True)
        im = Image.fromarray(np.dstack([foto[s][i[0], i[1]], al * np.uint8(255)]), 'RGBA')
        figura('objetos/' + n, im.resize((w, round(im.height * w / im.width)), Image.LANCZOS))


def personajes():
    src = os.path.join(WEB, 'assets/art/')
    dirs = ['frente', 'izquierda', 'derecha', 'espalda']
    for d, nd in enumerate(dirs):
        for c in range(4):
            figura(f'heroe/andar_{nd}_{c}', Image.open(f'{src}hero_{d}_{c}.png'))
            figura(f'heroe/ataque_{nd}_{c}', Image.open(f'{src}atk_{d}_{c}.png'))
    figura('heroe/quieto', Image.open(src + 'hero_stand.png'))
    for v, n in (('v_woman', 'marta'), ('v_oldbroom', 'barrendero'), ('v_smith', 'bruno')):
        figura('vecinos/' + n, Image.open(src + v + '.png'))


def dibujados():
    """Cosas hechas por código a partir de la tabla: caja, barril, corazones, nube de polvo."""
    tabla = Image.open(os.path.join(RAIZ, 'arte/objetos/tabla.png'))
    from PIL import ImageDraw
    c = Image.new('RGB', (48, 48))
    d = ImageDraw.Draw(c)
    R = lambda x, y, w, h, col: d.rectangle((x, y, x + w - 1, y + h - 1), fill=col)
    for i in range(4):
        c.paste(tabla.crop((0, 0, 100, 24)).resize((48, 12), Image.LANCZOS), (0, i * 12)); R(0, i * 12, 48, 1, '#4a2c18')
    for a in ((0, 0, 48, 7), (0, 41, 48, 7), (0, 0, 7, 48), (41, 0, 7, 48)): R(*a, '#5c3a1e')
    for a in ((1, 1, 46, 4), (1, 42, 46, 4), (1, 1, 4, 46), (42, 1, 4, 46)): R(*a, '#b57c44')
    for i in range(-20, 21):
        R(24 + i - 2, 24 + i - 2, 5, 5, '#5c3a1e')
    for i in range(-18, 19):
        R(24 + i - 1, 24 + i - 1, 3, 3, '#a87038')
    guardar('objetos/caja', c)
    b = tabla.resize((96, 48), Image.LANCZOS).convert('RGB')
    velo = Image.new('RGB', b.size)
    dv = ImageDraw.Draw(velo)
    for i in range(12): dv.rectangle((i * 8, 0, i * 8 + 7, 47), fill='#8a5a2e' if i % 2 else '#a06a38')
    b = Image.blend(b, velo, .55); d = ImageDraw.Draw(b)
    for i in range(12): R(i * 8, 0, 1, 48, '#4a2c18')
    for y in (7, 36): R(0, y, 96, 6, '#3b3c46'); R(0, y, 96, 1, '#7a7c8a')
    guardar('objetos/barril', b)
    P = ['.XX.XX.', 'XrrXrrX', 'XrwrrrX', '.XrrrX.', '..XrX..', '...X...']
    for n, r, w in (('corazon', (229, 48, 60), (255, 208, 208)), ('corazon_vacio', (74, 58, 82), (74, 58, 82))):
        a = np.zeros((6, 7, 4), np.uint8)
        for j, f in enumerate(P):
            for i, q in enumerate(f):
                if q != '.': a[j, i] = (*{'X': (27, 15, 28), 'r': r, 'w': w}[q], 255)
        Image.fromarray(a).resize((42, 36), Image.NEAREST).save(os.path.join(RAIZ, f'arte/interfaz/{n}.png'))
    # nube de polvo: bolas superpuestas con cuatro tonos, a un tamaño de pixel parecido al del resto del mundo
    rng = np.random.default_rng(4); N = 56
    y, x = np.mgrid[0:N, 0:N] + .5
    a = np.zeros((N, N, 4), np.uint8); a[..., :3] = (168, 150, 143)
    for i in range(15):
        g = i * 2.4; d = 15.5 * (1 - i / 15) ** .6
        cx, cy, r = N / 2 + np.cos(g) * d, N / 2 + 3 + np.sin(g) * d * .8, rng.uniform(8, 12)
        q = np.hypot(x - cx, y - cy) + ((x.astype(int) * 7 + y.astype(int) * 13) % 5 - 2) * .22
        luz = np.hypot(x - cx + r * .35, y - cy + r * .45)
        for lim, tono in ((r, (150, 133, 132)), (r * .93, (190, 174, 164)), (r * .74, (222, 209, 198)), (r * .42, (250, 243, 234))):
            m = (q < r) & ((luz if lim < r else q) < lim * (1.25 if lim < r else 1))
            a[m] = (*tono, 255)
    Image.fromarray(a).save(os.path.join(RAIZ, 'arte/interfaz/polvo.png'))


if __name__ == '__main__':
    casas(); suelos(); objetos(); personajes(); dibujados()
