"""Dibuja por código lo que falta para el pantano (raíz, fuego fatuo, silueta de la capital) y saca
el reflejo del ahogado de la lámina del morador. Uso: python3 juego-godot/herramientas/crear_pantano.py"""
import math, os
import numpy as np
from PIL import Image, ImageDraw
from crear_recursos import abombado

ARTE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'arte')
BORDE = (22, 20, 18, 255)


def guardar(im, nombre):
    im.save(os.path.join(ARTE, nombre + '.png')); abombado(im).save(os.path.join(ARTE, nombre + '_relieve.png'))


def contorno(im):
    a = np.asarray(im).copy(); s = a[..., 3] > 0; v = np.zeros_like(s)
    v[1:] |= s[:-1]; v[:-1] |= s[1:]; v[:, 1:] |= s[:, :-1]; v[:, :-1] |= s[:, 1:]
    a[v & ~s] = BORDE; return Image.fromarray(a)


def raiz():
    rng = np.random.default_rng(2); W, H = 90, 250; im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im)
    for n, (g, c, l) in enumerate(((15, (62, 50, 46), (104, 86, 74)), (10, (76, 62, 54), (122, 102, 86)), (7, (58, 48, 42), (96, 80, 66)))):
        p = [(W / 2 + math.sin(k / 12 * 7 + n * 2.1) * (10 + n * 8) * (.6 + k / 26), H - k * H / 24) for k in range(25)]
        d.line(p, fill=c + (255,), width=g, joint='curve'); d.line([(x - g * .25, y) for x, y in p], fill=l + (255,), width=max(1, g // 4))
    for k in range(9): y = 24 + k * 25; x = W / 2 + rng.uniform(-6, 6); d.line([(x - 17, y), (x + 17, y + rng.uniform(-5, 5))], fill=(90, 74, 62, 255), width=6)
    return contorno(im)


def ahogado():
    """El reflejo del morador: su vista de frente, recortada de la lámina de Edu."""
    a = np.asarray(Image.open('/mnt/project-files/arte/flow-5/morador-pantano-4-vistas.png').convert('RGB'))[:, 40:580].astype(int)
    al = np.abs(a - a[5, 5]).max(-1) > 26; y, x = np.flatnonzero(al.sum(1) > 3), np.flatnonzero(al.sum(0) > 3)
    im = Image.fromarray(np.dstack([a, al * 255]).astype(np.uint8)[y[0]:y[-1] + 1, x[0]:x[-1] + 1])
    b = np.asarray(im.resize((round(im.width * 128 / im.height), 128), Image.LANCZOS)).copy(); b[..., 3] = (b[..., 3] > 128) * 255
    b[..., :3] = np.clip((b[..., :3] / 255.) ** .62 * 330, 0, 255)      # el agua lo oscurece: se aclara para que se vea
    return Image.fromarray(b)


def fatuo():
    n = 64; y, x = np.mgrid[0:n, 0:n] + .5; u = (x - n / 2) / (n / 2); v = (y - n * .62) / (n / 2)
    r = np.hypot(u * (1.25 + .5 * np.clip(-v, 0, 1)), v * np.where(v < 0, .72, 1.25)); k = np.clip(1 - r / .78, 0, 1); k = np.floor(k * 7) / 7
    c = np.stack([np.interp(k, [0, .4, 1], q) for q in ([40, 120, 245], [150, 235, 255], [140, 210, 240])], -1)
    return Image.fromarray(np.dstack([c, k ** 1.3 * 255]).astype(np.uint8))


def capital():
    """La capital, muy lejos: murallas, torres y unas pocas ventanas encendidas."""
    rng = np.random.default_rng(21); W, H = 520, 210; im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im)
    for cap, (c, c2, n) in enumerate((((92, 88, 128), (110, 104, 146), 26), ((66, 62, 100), (84, 78, 120), 22), ((44, 42, 74), (60, 56, 92), 18))):
        for i in range(n):
            u = (i + .5) / n; x = W * (.04 + .92 * u) + rng.uniform(-6, 6); centro = math.exp(-((u - .5) / .2) ** 2); w = rng.uniform(8, 20); h = (28 + 120 * centro * (1 - .22 * cap)) * rng.uniform(.6, 1.05)
            y = H - 14 - h; d.rectangle((x - w / 2, y, x + w / 2, H), fill=c + (255,)); d.rectangle((x - w / 2, y, x - w / 2 + 2, H), fill=c2 + (255,))
            if rng.random() < .62: d.polygon([(x - w / 2 - 2, y), (x + w / 2 + 2, y), (x, y - w * rng.uniform(1.1, 2.2))], fill=c + (255,))
            else:
                for q in range(int(-w / 2), int(w / 2), 5): d.rectangle((x + q, y - 3, x + q + 2, y), fill=c + (255,))
            for _ in range(3 if cap else 1):
                if rng.random() < .5: wx, wy = x + rng.uniform(-w / 3, w / 3), y + rng.uniform(5, max(6, h * .7)); d.rectangle((wx, wy, wx + 1, wy + 2), fill=(250, 206, 122, 255))
    x = W / 2; d.rectangle((x - 13, 40, x + 13, H), fill=(44, 42, 74, 255)); d.rectangle((x - 13, 40, x - 10, H), fill=(72, 66, 106, 255)); d.polygon([(x - 17, 40), (x + 17, 40), (x, 2)], fill=(44, 42, 74, 255)); d.rectangle((x - 2, 52, x + 2, 60), fill=(255, 224, 150, 255))
    d.rectangle((6, H - 26, W - 6, H), fill=(36, 34, 62, 255))
    for q in range(6, W - 6, 9): d.rectangle((q, H - 30, q + 4, H - 26), fill=(36, 34, 62, 255))
    return im


if __name__ == '__main__':
    # juncos, nenúfares y árbol seco salen ahora de la lámina de Edu: preparar_flow6.py
    guardar(raiz(), 'objetos/raiz'); guardar(ahogado(), 'criaturas/ahogado')
    fatuo().save(os.path.join(ARTE, 'objetos/fatuo.png')); capital().save(os.path.join(ARTE, 'cielo/capital.png'))
