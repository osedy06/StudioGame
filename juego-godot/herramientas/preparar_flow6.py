"""Pasa al juego las láminas pintadas de Edu del 25 de diciembre: fondo, casilla e iconos del inventario, y plantas y restos del pantano.
Uso: python3 herramientas/preparar_flow6.py <carpeta flow-6>"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
from crear_recursos import abombado

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INV = os.path.join(RAIZ, 'arte', 'interfaz', 'inventario')
TAM = 220                         # 44 x 5: el tamaño al que se enseña en la ficha


def sin_fucsia(im):
    """Quita el fondo fucsia y la luz que deja en los bordes. Devuelve RGBA."""
    a = np.asarray(im.convert('RGB')).astype(float); exceso = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    alfa = np.clip((205 - exceso) / 130, 0, 1); nucleo = ndimage.binary_erosion(alfa > .98, iterations=2)
    borde = (alfa > 0) & ~nucleo; i = ndimage.distance_transform_edt(~nucleo, return_distances=False, return_indices=True)
    b = np.where(borde[..., None], a[tuple(i)], a)
    return Image.fromarray(np.dstack([b, alfa * 255]).astype(np.uint8))


def celda(im, col, fila, cols, filas):
    w, h = im.width / cols, im.height / filas; c = sin_fucsia(im.crop((int(col * w) + 6, int(fila * h) + 6, int((col + 1) * w) - 6, int((fila + 1) * h) - 6)))
    e, n = ndimage.label(np.asarray(c)[..., 3] > 60); t = ndimage.sum(e > 0, e, range(1, n + 1)); a = np.asarray(c).copy(); a[~np.isin(e, 1 + np.flatnonzero(np.array(t) > 400)), 3] = 0
    y, x = np.nonzero(a[..., 3] > 40); c = Image.fromarray(a).crop((x.min(), y.min(), x.max() + 1, y.max() + 1))
    k = (TAM - 12) / max(c.size); c = c.resize((round(c.width * k), round(c.height * k)), Image.LANCZOS); s = Image.new('RGBA', (TAM, TAM)); s.paste(c, ((TAM - c.width) // 2, (TAM - c.height) // 2)); return s


def metal(im, tono, luz):
    """La misma herramienta con otro metal: solo cambia lo gris."""
    a = np.asarray(im).astype(float); c = a[..., :3]; g = c.max(-1) - c.min(-1); m = np.clip((46 - g) / 18, 0, 1) * (c.mean(-1) > 40)
    m = ndimage.gaussian_filter(m, 1)[..., None]; n = np.clip(c.mean(-1, keepdims=True) * luz * np.array(tono), 0, 255); return Image.fromarray(np.dstack([c * (1 - m) + n * m, a[..., 3]]).astype(np.uint8))


# nombre: [recuadro en la lámina, entre cuánto se divide]
PANTANO = {'juncos': [(40, 80, 250, 385), 2], 'pasto': [(255, 215, 445, 385), 2], 'nenufar': [(470, 270, 680, 385), 2], 'arbol_seco': [(660, 40, 970, 390), 1],
    'mangle': [(980, 40, 1310, 390), 1], 'tronco_hueco': [(45, 445, 275, 715), 2], 'barca': [(280, 560, 575, 710), 2], 'amarre': [(590, 530, 760, 710), 2],
    'palafito': [(780, 395, 1090, 725), 1], 'farol_pantano': [(1135, 440, 1275, 710), 2]}


def pantano(im):
    """Las ramas y las hojas son tan finas que casi todo es borde: se le resta a cada punto el fucsia que tenga mezclado."""
    a = np.asarray(im.convert('RGB')).astype(float); k = np.clip(1 - (np.minimum(a[..., 0], a[..., 2]) - a[..., 1]) / 250, 0, 1)[..., None]
    todo = np.dstack([np.clip((a - (1 - k) * np.array([255, 0, 255])) / np.maximum(k, .2), 0, 255), k])
    morado = np.maximum(todo[..., 2] - todo[..., 1] * .88, 0); todo[..., 0] -= morado; todo[..., 2] -= morado          # nada de la lámina es morado: es fondo corrido
    for n, ((x0, y0, x1, y1), entre) in PANTANO.items():
        c = todo[y0:y1, x0:x1].copy(); e, _ = ndimage.label(c[..., 3] > .5)
        if n == 'arbol_seco': c[e != np.bincount(e[e > 0]).argmax()] = 0       # al lado asoman los nenúfares
        if n in ('juncos', 'pasto'): v = c[(130 if n == 'juncos' else 0):]; v[..., 0] = np.minimum(v[..., 0], v[..., 1] * 1.12)   # las briznas, verdes
        y, x = np.nonzero(c[..., 3] > .5); c = c[y.min():y.max() + 1, x.min():x.max() + 1]
        h, w = c.shape[0] // entre, c.shape[1] // entre; c = c[:h * entre, :w * entre]; c[..., :3] *= c[..., 3:]
        c = c.reshape(h, entre, w, entre, 4).mean((1, 3)); c[..., :3] /= np.maximum(c[..., 3:], .2); c[..., 3] = (c[..., 3] > .42) * 255; c[c[..., 3] == 0] = 0
        c = Image.fromarray(c.astype(np.uint8)); r = os.path.join(RAIZ, 'arte', 'objetos', n); c.save(r + '.png'); abombado(c).save(r + '_relieve.png')


if __name__ == '__main__':
    L = lambda n: Image.open(os.path.join(sys.argv[1], n + '.jpeg')).convert('RGB'); G = lambda im, n: im.save(os.path.join(INV, n + '.png'))
    q = L('iconos-equipo')
    for i, n in enumerate(('espada_vieja', 'espada_templada', 'escudo', 'hacha', 'pico', 'farol', 'diapason', 'ojo')):
        c = celda(q, i % 4, i // 4, 4, 2)
        if n in ('hacha', 'pico'): G(metal(c, (1.0, .84, .70), .72), n + '1'); G(c, n + '2'); G(metal(c, (.92, 1.0, 1.12), 1.4), n + '3')
        else: G(c, n)
    q = L('iconos-trajes')
    for i, n in enumerate(('viaje', 'montero', 'luto', 'guarda')): G(celda(q, i, 0, 4, 1), 'traje_' + n)
    c = sin_fucsia(L('inventario-casilla')); y, x = np.nonzero(np.asarray(c)[..., 3] > 128); G(c.crop((x.min(), y.min(), x.max() + 1, y.max() + 1)).resize((236, 236), Image.LANCZOS), 'casilla')
    L('inventario-fondo').resize((1792, 1008), Image.LANCZOS).save(os.path.join(INV, 'fondo.jpg'), quality=90)
    pantano(Image.open(os.path.join(sys.argv[1], 'pantano-plantas-y-restos.png')))
