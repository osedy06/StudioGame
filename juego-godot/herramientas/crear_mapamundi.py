"""Dibuja el pergamino del mapamundi: arte/mapas/mundo.webp. Lo que se explora lo pone encima mapa_dibujado.gd.
Uso: python3 herramientas/crear_mapamundi.py   (las medidas, en metros, son las mismas que MUNDO en mapa_dibujado.gd)"""
import math, random
import numpy as np
from PIL import Image, ImageDraw

X0, Z0, ANCHO, FONDO, S, K = -170, -330, 1000, 760, 0.8191915683, 3   # K: puntos por metro
W, H = ANCHO * K, int(FONDO * S * K)
rng = np.random.default_rng(7); random.seed(7)

def p(x, z): return ((x - X0) * K, (z - Z0) * S * K)

def nube(celda, w=W // 3, h=H // 3 + 1):
    """Ruido suave, a un tercio de tamaño: el pergamino va en cuadritos."""
    out, suma, amp = np.zeros((h, w), np.float32), 0, 1.0
    for _ in range(4):
        g = (rng.random((int(h / celda) + 3, int(w / celda) + 3)) * 255).astype(np.uint8)
        im = Image.fromarray(g).resize((int(g.shape[1] * celda), int(g.shape[0] * celda)), Image.BICUBIC).crop((0, 0, w, h))
        out += np.asarray(im, np.float32) / 255 * amp; suma += amp; amp *= .5; celda = max(1.5, celda / 2.2)
    return out / suma

# ---- tierra y mar: la costa es un óvalo mordido por el ruido, con un golfo al este ----
h3, w3 = H // 3 + 1, W // 3
yy, xx = np.mgrid[0:h3, 0:w3].astype(np.float32)
mx, mz = xx * 3 / K + X0, yy * 3 / K / S + Z0
n = nube(90)
d = np.sqrt(((mx - 325) / 440) ** 2 + ((mz - 45) / 345) ** 2) + (n - .5) * .62
oeste = np.sqrt((np.maximum(0, 60 - mx) / 190) ** 2 + (np.maximum(0, mx - 60) / 330) ** 2 + ((mz - 20) / 235) ** 2) + (n - .5) * .5   # Robleda y el bosque, siempre en tierra
d = np.minimum(d, oeste)
d = np.maximum(d, 1 + (np.abs(mz - (Z0 + FONDO / 2)) - (FONDO / 2 - 52) + (nube(40) - .5) * 70) / 60)   # la tierra no toca el marco
d = np.maximum(d, 1 + (np.abs(mx - (X0 + ANCHO / 2)) - (ANCHO / 2 - 52) + (nube(40) - .5) * 70) / 60)
golfo = np.sqrt(((mx - 735) / 135) ** 2 + ((mz - 60) / 105) ** 2) + (n - .5) * .5
d = np.where(golfo < 1, np.maximum(d, 1.02 + (1 - golfo) * .4), d)
tierra = d < 1
papel = np.zeros((h3, w3, 3), np.float32)
mancha = nube(160)[..., None]; grano = rng.random((h3, w3, 1)).astype(np.float32)
papel[:] = [226, 204, 160]
papel = papel * (.9 + .16 * mancha) + (grano - .5) * 7
mar = np.array([158, 178, 172], np.float32) * (.9 + .16 * mancha) + (grano - .5) * 6
papel = np.where(tierra[..., None], papel, mar)
for hasta, tono in ((1.035, .80), (1.07, .88), (1.105, .94)):       # olas de la orilla
    borde = (d >= hasta - .012) & (d < hasta); papel[borde] *= tono
cerca = (d < 1) & (d > .965); papel[cerca] *= np.array([.93, .88, .8])
orilla = tierra & ~(np.roll(tierra, 1, 0) & np.roll(tierra, -1, 0) & np.roll(tierra, 1, 1) & np.roll(tierra, -1, 1))
papel[orilla] = [74, 48, 28]
img = Image.fromarray(np.clip(papel, 0, 255).astype(np.uint8)).resize((w3 * 3, h3 * 3), Image.NEAREST).crop((0, 0, W, H))
D = ImageDraw.Draw(img)
TINTA, MEDIA, LUZ = (74, 48, 28), (148, 116, 78), (240, 224, 186)
def en_tierra(x, z, margen=.95):
    i, j = int((z - Z0) * S * K / 3), int((x - X0) * K / 3)
    return 0 <= i < h3 and 0 <= j < w3 and d[i, j] < margen

def monte(x, z, a, alto, nieve):
    cx, cy = p(x, z); a *= K; alto *= K; pico = cx + random.uniform(-.12, .12) * a
    izq = [(cx - a / 2, cy), (cx - a * .27, cy - alto * .5), (pico, cy - alto)]
    der = [(cx + a * .22, cy - alto * .55), (cx + a / 2, cy)]
    D.polygon(izq + der, fill=(214, 190, 146)); D.polygon([(pico, cy - alto)] + der + [(cx + a * .08, cy)], fill=(166, 134, 94))
    if nieve: D.polygon([(pico, cy - alto), (pico - a * .1, cy - alto * .7), (pico - a * .02, cy - alto * .76), (pico + a * .04, cy - alto * .66), (pico + a * .11, cy - alto * .74)], fill=LUZ)
    D.line(izq + der, fill=TINTA, width=5, joint="curve")
    D.line([(pico, cy - alto), (pico + a * .03, cy - alto * .5), (cx + a * .08, cy - alto * .1)], fill=TINTA, width=3)
    for i in range(4): D.line([(pico + a * (.09 + i * .08), cy - alto * (.6 - i * .13)), (pico + a * (.04 + i * .09), cy - alto * (.34 - i * .1))], fill=TINTA, width=2)

def arbol(x, z, t):
    cx, cy = p(x, z); t *= K
    D.line([(cx, cy), (cx, cy - t * .5)], fill=TINTA, width=4)
    D.ellipse([cx - t * .42, cy - t * 1.2, cx + t * .42, cy - t * .36], fill=(170, 166, 104), outline=TINTA, width=4)
    D.arc([cx - t * .1, cy - t * 1.05, cx + t * .3, cy - t * .5], -60, 80, fill=(120, 116, 66), width=4)

def loma(x, z, a):
    cx, cy = p(x, z); a *= K
    D.arc([cx - a, cy - a * .6, cx + a, cy + a * .6], 190, 350, fill=MEDIA, width=4)

def junco(x, z):
    cx, cy = p(x, z)
    for k in (-8, 0, 8): D.line([(cx + k, cy), (cx + k * 1.5, cy - 22 + abs(k))], fill=(96, 100, 58), width=3)
    D.line([(cx - 20, cy + 3), (cx + 20, cy + 3)], fill=(110, 134, 128), width=3)

def ondas(x, z, a):
    cx, cy = p(x, z)
    for k in range(3): D.arc([cx + (k * 20 - 30) * a, cy - 7 * a, cx + (k * 20 - 10) * a, cy + 7 * a], 200, 340, fill=(112, 136, 134), width=3)

def torre(cx, cy, a, alto, techo, tono=(196, 168, 122)):
    D.rectangle([cx - a / 2, cy - alto, cx + a / 2, cy], fill=tono, outline=TINTA, width=3)
    D.rectangle([cx + a * .12, cy - alto + 3, cx + a / 2 - 3, cy - 2], fill=(156, 122, 82))
    if techo: D.polygon([(cx - a * .7, cy - alto), (cx, cy - alto - a * 1.5), (cx + a * .7, cy - alto)], fill=(150, 78, 52), outline=TINTA, width=3)

cosas = []
def pon(z, f, *a): cosas.append((z, f, a))
TERRITORIOS = [(-60, -60, 78, 62), (62, -64, 236, 72), (132, -152, 268, -46), (50, 60, 150, 156), (134, 74, 286, 196)]
def libre(x, z, m=0): return not any(a - m < x < c + m and b - m < z < e + m for a, b, c, e in TERRITORIOS)
for i in range(230):                                             # la cordillera del norte
    x, z = random.uniform(-90, 640), random.uniform(-262, -165)
    f = 1 - abs(z + 228) / 75
    if en_tierra(x, z, .93) and libre(x, z, 8): pon(z, monte, x, z, random.uniform(28, 42), random.uniform(18, 26) + f * 20, f > .35)
for x, z in ((120, -150), (142, -158), (262, -150), (278, -118), (284, -90), (118, -108)): pon(z, monte, x, z, 32, 28, False)
for i in range(860):                                             # bosques: alrededor del de las campanas, y uno al sur
    x, z = (random.gauss(145, 95), random.gauss(-5, 90)) if i < 640 else (random.gauss(400, 70), random.gauss(290, 30))
    if en_tierra(x, z, .9) and libre(x, z, 5) and z > -140: pon(z, arbol, x, z, random.uniform(8, 11))
for i in range(200):
    x, z = random.gauss(215, 72), random.gauss(140, 62)
    if en_tierra(x, z, .9) and libre(x, z, 4): pon(z, junco, x, z)
for i in range(110):
    x, z = random.uniform(-120, 700), random.uniform(-130, 380)
    if en_tierra(x, z, .9) and libre(x, z, 10) and math.hypot(x - 455, z - 60) > 75: pon(z - 400, loma, x, z, random.uniform(9, 18))
for i in range(260):
    x, z = random.uniform(X0 + 20, X0 + ANCHO - 20), random.uniform(Z0 + 20, Z0 + FONDO - 20)
    if not en_tierra(x, z, 1.13): pon(z - 900, ondas, x, z, random.uniform(.8, 1.4))

def capital():
    cx, cy = p(455, 60)
    D.ellipse([cx - 210, cy - 74, cx + 210, cy + 62], fill=(208, 182, 136), outline=TINTA, width=5)
    casas = [(random.uniform(-160, 160), random.uniform(-38, 26)) for _ in range(46)]
    for a, b in sorted(casas, key=lambda q: q[1]):
        if abs(a) > 44 or b > 8:
            D.rectangle([cx + a - 9, cy + b - 13, cx + a + 9, cy + b], fill=(214, 190, 146), outline=TINTA, width=2)
            D.polygon([(cx + a - 12, cy + b - 13), (cx + a, cy + b - 25), (cx + a + 12, cy + b - 13)], fill=(150, 78, 52), outline=TINTA, width=2)
    for a, w, h in ((-46, 26, 84), (46, 26, 92), (-24, 24, 122), (25, 24, 112), (0, 34, 172)): torre(cx + a, cy + 2, w, h, True)
    for k in range(-5, 6):
        a = k / 5 * math.pi * .46
        torre(cx + math.sin(a) * 210, cy + math.cos(a) * 60 + 4, 26, 40, False)
        if k < 5:
            b = (k + 1) / 5 * math.pi * .46
            q = [(cx + math.sin(a) * 210, cy + math.cos(a) * 60), (cx + math.sin(b) * 210, cy + math.cos(b) * 60)]
            D.polygon([q[0], q[1], (q[1][0], q[1][1] - 24), (q[0][0], q[0][1] - 24)], fill=(196, 168, 122), outline=TINTA, width=3)
pon(95, capital)
def hundida():                                                   # torres que asoman del golfo
    cx, cy = p(722, 62)
    for a, b, w, h in ((-90, -20, 26, 46), (-40, 6, 34, 86), (4, -26, 24, 52), (46, 12, 30, 66), (96, -8, 24, 34)):
        torre(cx + a, cy + b, w, h, a in (-40, 46), (176, 172, 142))
        for k in range(3): D.arc([cx + a - w - k * 9, cy + b - 6 + k * 6, cx + a + w + k * 9, cy + b + 8 + k * 6], 10, 170, fill=(96, 122, 122), width=3)
pon(62, hundida)

def camino(pts):
    pts = [p(*q) for q in pts]; largo = 0
    fino = []
    for a, b in zip(pts, pts[1:]):
        m = max(1, int(math.dist(a, b) // 3)); fino += [(a[0] + (b[0] - a[0]) * i / m, a[1] + (b[1] - a[1]) * i / m) for i in range(m)]
    for i, q in enumerate(fino):
        if i // 5 % 2 == 0: D.ellipse([q[0] - 4, q[1] - 4, q[0] + 4, q[1] + 4], fill=(134, 74, 44))
camino([(264, 106), (296, 102), (326, 88), (360, 78), (390, 66)])   # la calzada del pantano a la capital
camino([(455, 0), (440, -40), (462, -90), (430, -150)])
camino([(526, 62), (570, 46), (606, 58)])
camino([(450, 86), (464, 150), (430, 215), (410, 250)])
camino([(0, -44), (6, -80), (-8, -120), (20, -160)])                  # el del norte de Robleda, a las montañas
for z, f, a in sorted(cosas, key=lambda q: q[0]): f(*a)

# ---- marco y rosa de los vientos ----
for i, (a, c) in enumerate(((18, TINTA), (30, (196, 168, 122)), (36, TINTA))): D.rectangle([a, a, W - a, H - a], outline=c, width=(6, 6, 3)[i])
cx, cy = 210, H - 230
for r, c in ((104, TINTA), (98, (214, 190, 146)), (80, TINTA), (76, (226, 204, 160))): D.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c)
for k in range(8):
    a, r = k * math.pi / 4, 150 if k % 2 == 0 else 74
    q = (cx + math.sin(a) * r, cy - math.cos(a) * r)
    for lado, c in ((-1, (240, 224, 186)), (1, (150, 78, 52) if k == 0 else (96, 66, 40))):
        b = a + lado * math.pi / 8; D.polygon([(cx, cy), q, (cx + math.sin(b) * 26, cy - math.cos(b) * 26)], fill=c, outline=TINTA, width=2)
img.save("arte/mapas/mundo.webp", quality=88)
print(img.size)
