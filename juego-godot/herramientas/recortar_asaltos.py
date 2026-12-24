"""Recorta de una lámina de Edu los mini jefes que en el juego salen enormes, con más detalle que sus versiones pequeñas.

Uso: python3 juego-godot/herramientas/recortar_asaltos.py [lámina de criaturas]
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
LAMINA = sys.argv.pop(1) if len(sys.argv) > 1 else '/mnt/project-files/arte/flow-2/Pixel_art_RPG_creature_sprites_8d9db6ce.jpg'
sys.argv = sys.argv[:1]
import recortar_arte as r

im = Image.open(LAMINA).convert('RGB')
for nombre, caja in {'madre': (80, 1715, 380, 1965), 'apagaluces': (400, 1640, 770, 1895)}.items():
    c = im.crop(caja)
    c = c.resize((c.width // 2, c.height // 2), Image.BOX)
    a = np.asarray(c).astype(int)
    magenta = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    fuera = ndimage.binary_dilation(magenta > 110) & (magenta > 38)
    trozos, n = ndimage.label(~fuera)
    dentro = trozos == 1 + np.argmax(ndimage.sum(~fuera, trozos, range(1, n + 1)))
    y, x = np.nonzero(dentro)
    q = np.dstack([a, dentro * 255]).astype(np.uint8)[y.min():y.max() + 1, x.min():x.max() + 1]
    r.figura('criaturas/' + nombre, Image.fromarray(q, 'RGBA'))
