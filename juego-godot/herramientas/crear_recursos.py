"""Dibuja lo que faltaba para talar y picar: la leña, y la plata a partir del mineral de hierro que ya hay en el juego.
Uso: python3 juego-godot/herramientas/crear_recursos.py"""
import os
import numpy as np
from PIL import Image, ImageDraw

OBJ = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'arte', 'objetos')
BORDE = (38, 20, 16, 255)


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


def guardar(im, nombre):
    im.save(os.path.join(OBJ, nombre + '.png'))
    abombado(im).save(os.path.join(OBJ, nombre + '_relieve.png'))


def lena():
    """Tres troncos apilados, vistos por el corte."""
    im = Image.new('RGBA', (52, 40)); d = ImageDraw.Draw(im); rng = np.random.default_rng(3)
    for x, y in ((3, 20), (21, 21), (12, 5)):
        d.rounded_rectangle((x + 8, y, x + 27, y + 16), 4, fill=(120, 72, 38, 255), outline=BORDE)
        for j in range(2, 15):          # corteza
            for i in range(x + 14, x + 26):
                k = .72 + .45 * (1 - abs(j - 5) / 12) + rng.uniform(-.09, .09) - (.22 if (j * 3 + i // 5) % 7 == 0 else 0)
                im.putpixel((i, y + j), tuple(int(min(255, c * k)) for c in (138, 84, 45)) + (255,))
        d.ellipse((x, y, x + 15, y + 16), fill=(214, 160, 92, 255), outline=BORDE)
        d.ellipse((x + 3, y + 3, x + 12, y + 13), outline=(176, 118, 62, 255))
        d.ellipse((x + 6, y + 6, x + 9, y + 10), fill=(160, 102, 54, 255))
        d.point([(x + 4, y + 2), (x + 5, y + 2), (x + 3, y + 4)], fill=(240, 198, 134, 255))
    return im


def plata():
    """El mineral de hierro, más claro y frío, con vetas que brillan."""
    a = np.asarray(Image.open(os.path.join(OBJ, 'hierro.png')).convert('RGBA')).astype(np.float32)
    L = a[..., :3] @ np.array([.3, .59, .11]) / 255
    frio = np.stack([np.interp(L, [0, .2, .45, .7, 1], v) for v in ([18, 52, 128, 214, 255], [16, 58, 146, 230, 255], [38, 92, 184, 246, 255])], -1)
    a[..., :3] = frio
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); al = a[..., 3] > 128; h, w = al.shape
    for x, y in ((14, 12), (30, 18), (20, 29), (34, 31), (10, 25)):   # destellos en cruz
        for i, j in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            if 0 <= x + i < w and 0 <= y + j < h and al[y + j, x + i]:
                im.putpixel((x + i, y + j), (255, 255, 255, 255) if (i, j) == (0, 0) else (196, 232, 255, 255))
    return im


if __name__ == '__main__':
    guardar(lena(), 'madera')
    guardar(plata(), 'plata')
