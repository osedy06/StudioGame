"""Dibuja por código lo que falta para el pantano (juncos, nenúfares, árbol seco, raíz, fuego fatuo, silueta de la capital) y saca
al ahogado del esqueleto que ya hay en el juego. Uso: python3 juego-godot/herramientas/crear_pantano.py"""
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


def juncos():
    rng = np.random.default_rng(4); W, H = 88, 112; im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im)
    for n in range(26):
        x0 = W / 2 + rng.normal(0, 13); alto = rng.uniform(48, 102); cae = rng.uniform(-.22, .22) * alto; tono = rng.integers(0, 4)
        c = [(44, 58, 34), (66, 82, 42), (92, 106, 52), (122, 128, 66)][tono]; ant = None
        for k in range(24):
            u = k / 23; p = (x0 + cae * u * u, H - 3 - alto * u); g = 3 if u < .45 else 2 if u < .85 else 1
            if ant: d.line([ant, p], fill=c + (255,), width=g)
            ant = p
        if n % 4 == 0:          # espadaña
            x, y = p; d.line([(x, y), (x, y - 5)], fill=(92, 106, 52, 255)); d.rounded_rectangle((x - 2, y, x + 2, y + 15), 2, fill=(92, 56, 32, 255)); d.line([(x - 1, y + 2), (x - 1, y + 12)], fill=(140, 90, 52, 255))
    return contorno(im)


def nenufar():
    im = Image.new('RGBA', (96, 52)); d = ImageDraw.Draw(im)
    for x, y, r, flor in ((26, 30, 22, 0), (66, 20, 17, 1), (70, 40, 13, 0)):
        d.pieslice((x - r, y - r * .5, x + r, y + r * .5), 20, 340, fill=(48, 84, 48, 255), outline=BORDE)
        d.pieslice((x - r + 3, y - r * .5 + 2, x + r - 5, y + r * .5 - 3), 24, 336, fill=(76, 116, 58, 255))
        for a in range(40, 330, 36): d.line([(x, y), (x + math.cos(math.radians(a)) * (r - 5), y + math.sin(math.radians(a)) * (r * .5 - 3))], fill=(58, 96, 52, 255))
        if flor:
            for a in range(0, 360, 45): q = math.radians(a); d.ellipse((x + math.cos(q) * 5 - 3, y - 4 + math.sin(q) * 3 - 3, x + math.cos(q) * 5 + 3, y - 4 + math.sin(q) * 3 + 3), fill=(222, 206, 226, 255))
            d.ellipse((x - 2, y - 6, x + 2, y - 2), fill=(236, 196, 92, 255))
    return im


def arbol_seco(sem=7):
    rng = np.random.default_rng(sem); W, H = 360, 330; im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im); luz = []; musgo = []
    def rama(x, y, a, l, g):
        n = max(3, int(l / 5))
        for i in range(n):
            a += rng.uniform(-.16, .16); x2, y2 = x + math.cos(a) * l / n, y - math.sin(a) * l / n; w = max(1, g * (1 - .45 * i / n))
            d.line([(x, y), (x2, y2)], fill=(74, 62, 56, 255), width=int(round(w)) + 1); d.ellipse((x2 - w / 2, y2 - w / 2, x2 + w / 2, y2 + w / 2), fill=(74, 62, 56, 255))
            luz.append((x2, y2, w)); x, y = x2, y2
            if g < 9 and rng.random() < .18: musgo.append((x, y))
        if g > 2:
            for s in ([-1, 1] if g < 14 else [-1, 1, .1]): rama(x, y, a + s * rng.uniform(.35, .75), l * rng.uniform(.62, .8), g * .6)
    for s in (-1, 1):
        for r in (18, 36, 50): d.line([(W / 2, H - 38), (W / 2 + s * r * .5, H - 18), (W / 2 + s * r, H - 4)], fill=(66, 55, 50, 255), width=7, joint='curve')
    rama(W / 2, H - 12, math.pi / 2, 92, 24)
    for x, y, w in luz:
        if w > 2: d.line([(x - w * .28, y - 2), (x - w * .28, y + 3)], fill=(118, 102, 90, 255), width=max(1, int(w * .22)))
        if w > 7: d.line([(x + w * .3, y - 2), (x + w * .3, y + 3)], fill=(46, 38, 38, 255), width=max(1, int(w * .2)))
    for x, y in musgo:
        for k in range(-3, 4): h = rng.integers(8, 24); d.line([(x + k, y), (x + k, y + h)], fill=[(84, 100, 62, 255), (108, 122, 74, 255), (62, 78, 52, 255)][k % 3])
    return contorno(im)


def raiz():
    rng = np.random.default_rng(2); W, H = 90, 250; im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im)
    for n, (g, c, l) in enumerate(((15, (62, 50, 46), (104, 86, 74)), (10, (76, 62, 54), (122, 102, 86)), (7, (58, 48, 42), (96, 80, 66)))):
        p = [(W / 2 + math.sin(k / 12 * 7 + n * 2.1) * (10 + n * 8) * (.6 + k / 26), H - k * H / 24) for k in range(25)]
        d.line(p, fill=c + (255,), width=g, joint='curve'); d.line([(x - g * .25, y) for x, y in p], fill=l + (255,), width=max(1, g // 4))
    for k in range(9): y = 24 + k * 25; x = W / 2 + rng.uniform(-6, 6); d.line([(x - 17, y), (x + 17, y + rng.uniform(-5, 5))], fill=(90, 74, 62, 255), width=6)
    return contorno(im)


def ahogado():
    a = np.asarray(Image.open(os.path.join(ARTE, 'criaturas/esqueleto.png')).convert('RGBA')).astype(float); al = a[..., 3] > 128
    L = a[..., :3] @ np.array([.3, .59, .11]); T = np.stack([np.interp(L, [0, 60, 130, 200, 255], v) for v in ([8, 22, 62, 132, 214], [14, 48, 104, 172, 232], [20, 54, 92, 136, 190])], -1)
    b = np.dstack([T, al * 255]).clip(0, 255).astype(np.uint8); im = Image.fromarray(b); rng = np.random.default_rng(9); h, w = al.shape
    for i in range(3, w - 3, 3):               # algas que le cuelgan
        j = np.flatnonzero(al[:, i])
        if len(j) and rng.random() < .65:
            y = int(rng.choice(j[:max(1, len(j) // 2)]))
            for k in range(int(rng.integers(5, 15))):
                if y + k < h and al[y + k, i]: im.putpixel((i, y + k), (46, 78, 38, 255) if k % 3 else (84, 118, 52, 255))
    return im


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
    guardar(juncos(), 'objetos/juncos'); guardar(nenufar(), 'objetos/nenufar'); guardar(arbol_seco(), 'objetos/arbol_seco'); guardar(raiz(), 'objetos/raiz'); guardar(ahogado(), 'criaturas/ahogado')
    fatuo().save(os.path.join(ARTE, 'objetos/fatuo.png')); capital().save(os.path.join(ARTE, 'cielo/capital.png'))
