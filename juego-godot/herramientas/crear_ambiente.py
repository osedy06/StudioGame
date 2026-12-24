"""Crea los sonidos de fondo (día, noche y uno para cada territorio) con fórmulas; no hay grabaciones de terceros.
Uso: python3 juego-godot/herramientas/crear_ambiente.py
Edu oyó los primeros como un ruido molesto: el viento era ruido blanco sin parar. Regla: nada suena todo el rato.
Hay brisa grave que viene y se va, silencio, y de vez en cuando un animal o una gota, con eco."""
import os, subprocess
import numpy as np
SAL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'sonidos')
F, DUR = 32000, 48
N = F * DUR
rng = np.random.default_rng(11)
HZ = np.fft.rfftfreq(N, 1 / F)


def filtrar(x, curva): return np.fft.irfft(np.fft.rfft(x, axis=-1) * curva, N)


def brisa(grave, agudo, golpes, fuerza):
    """Aire suave en rachas: sube y baja despacio, y entre racha y racha no hay nada."""
    x = filtrar(rng.normal(size=(2, N)), 1 / (1 + (HZ / agudo) ** 4) * (HZ / grave) ** 2 / (1 + (HZ / grave) ** 2))
    x /= x.std()
    t = np.arange(N) / F; e = np.zeros(N)
    for centro, ancho, k in golpes:
        d = np.abs((t - centro + DUR / 2) % DUR - DUR / 2)
        e += k * np.where(d < ancho, .5 + .5 * np.cos(np.pi * d / ancho), 0)
    return x * e * fuerza


def nota(frec, dur, sube=.012, baja=None, armonicos=(1, .12)):
    """Un silbido limpio. "frec" son las alturas por las que pasa."""
    n = int(dur * F); f = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(frec)), frec); p = 2 * np.pi * np.cumsum(f) / F
    s = sum(a * np.sin(p * (i + 1)) for i, a in enumerate(armonicos)); t = np.arange(n) / F
    return s * np.minimum(1, t / sube) * (np.minimum(1, (dur - t) / (dur * .5)) if baja is None else np.exp(-t / baja) * np.minimum(1, (dur - t) / .01))


def poner(pista, s, cuando, lado, vol):
    i = (int(cuando * F) + np.arange(len(s))) % N
    pista[0, i] += s * vol * np.cos((lado + 1) * np.pi / 4); pista[1, i] += s * vol * np.sin((lado + 1) * np.pi / 4)


def eco(x, largo, cuanto, brillo):
    n = int(largo * 4 * F); ir = np.zeros((2, N)); ir[:, :n] = rng.normal(size=(2, n)) * np.exp(-np.arange(n) / F / largo)
    ir = filtrar(ir, 1 / (1 + (HZ / brillo) ** 2)); ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
    return x + cuanto * np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir), N)


def guardar(nombre, s, pico):
    s = filtrar(s, HZ > 45); s = s / np.abs(s).max() * pico
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(F), '-ac', '2', '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '4', os.path.join(SAL, nombre + '.ogg')], input=s.T.astype('<f4').tobytes(), check=True)


def trino(p, t, lado, vol):  # tres o cuatro silbidos que bajan
    b = rng.uniform(2300, 2900)
    for k in range(rng.integers(3, 5)): poner(p, nota([b * 1.18, b, b * .94], .13), t + k * .21, lado, vol * (1 - .12 * k)); b *= .95
def dos_notas(p, t, lado, vol):  # «pi-puu»
    b = rng.uniform(1700, 2000); poner(p, nota([b * 1.3, b * 1.28], .2, .03), t, lado, vol); poner(p, nota([b * 1.03, b], .36, .04), t + .26, lado, vol)
def gorjeo(p, t, lado, vol):
    for k in range(rng.integers(5, 8)): b = rng.uniform(2500, 3300); poner(p, nota([b, b * 1.15, b * .92], .07), t + k * .1, lado, vol * .6)
def paloma(p, t, lado, vol):
    for d, f, l in [(0, 460, .3), (.42, 520, .55), (1.15, 455, .35)]: poner(p, nota([f * .96, f, f * .95], l, .08, None, (1, .2, .05)), t + d, lado, vol)
def buho(p, t, lado, vol):
    for d, l in [(0, .28), (.5, .16), (.75, .55)]: poner(p, nota([335, 350, 325], l, .06, None, (1, .15)), t + d, lado, vol)
def grillo(p, t, lado, vol, f):
    for k in range(3): poner(p, nota([f, f * .99], .045, .012, None, (1,)), t + k * .062, lado, vol)
def gota(p, t, lado, vol):
    f = rng.uniform(620, 1150); poner(p, nota([f, f * 1.5], .12, .002, .035, (1, .08)), t, lado, vol)


p = np.zeros((2, N))
for t, que, lado, v in [(2.5, trino, -.6, .5), (7.8, dos_notas, .5, .55), (11.6, gorjeo, -.2, .35), (17.0, paloma, .8, .5), (22.4, trino, .3, .32), (27.5, dos_notas, -.8, .4), (31.0, gorjeo, .6, .4), (36.6, trino, -.4, .5), (41.5, paloma, -.7, .4)]: que(p, t, lado, v)
guardar('fondo_dia', eco(p, .28, .45, 2500) + brisa(120, 330, [(5, 6, 1), (20, 7, .8), (34, 6, 1)], .05), .13)
p = np.zeros((2, N))
for lado, f, v, cada, ini in [(-.7, 3050, .10, 1.9, 1.), (.6, 2780, .08, 2.7, 9.)]:  # dos grillos lejanos que se callan a ratos
    t = ini
    while t < ini + 34:
        if (t - ini) % 13 < 7.5: grillo(p, t, lado, v * rng.uniform(.6, 1), f)
        t += cada * rng.uniform(.85, 1.2)
for t, lado, v in [(6, .7, .5), (28.5, -.6, .38)]: buho(p, t, lado, v)
guardar('fondo_noche', eco(p, .5, .5, 1800) + brisa(100, 260, [(12, 8, 1), (38, 8, .9)], .012), .1)
p = np.zeros((2, N))
for t in [1.5, 6.2, 6.9, 13.4, 19.8, 24.1, 24.5, 32.2, 38.0, 44.6]: gota(p, t, rng.uniform(-.9, .9), rng.uniform(.3, .6))
guardar('fondo_cueva', eco(p, 1.1, .9, 1500) + brisa(60, 150, [(10, 9, 1), (33, 10, 1)], .06), .12)


# ---- Cada territorio, lo suyo. Los mismos principios: ratos de silencio y cosas sueltas a lo lejos. ----
def seco(p, t, lado, vol, tono, dur=.05):  # una rama, una piedra, una viga
    n = int(dur * 4 * F); u = np.arange(n) / F; poner(p, sum(np.sin(2 * np.pi * tono * k * u + k) / k for k in (1, 2.3, 4.1)) * np.exp(-u / dur) * np.minimum(1, u / .001), t, lado, vol)
def picamaderos(p, t, lado, vol):
    for k in range(11): seco(p, t + k * .055, lado, vol * (.6 + .4 * np.sin(k / 10 * np.pi)), 780, .012)
def cuco(p, t, lado, vol):
    for k in range(3): poner(p, nota([660, 655], .2, .03, None, (1, .1)), t + k * 1.15, lado, vol); poner(p, nota([524, 520], .3, .04, None, (1, .1)), t + k * 1.15 + .3, lado, vol)
def rana(p, t, lado, vol, f):
    for k in range(rng.integers(2, 5)):
        n = int(.16 * F); u = np.arange(n) / F; poner(p, sum(np.sin(2 * np.pi * f * h * u) / h for h in (1, 2, 3, 4)) * (.5 + .5 * np.sin(2 * np.pi * 46 * u)) * np.hanning(n), t + k * .3, lado, vol)
def burbuja(p, t, lado, vol):
    for k in range(rng.integers(1, 4)): f = rng.uniform(170, 340); poner(p, nota([f, f * 1.9], .07, .006, .04, (1,)), t + k * rng.uniform(.09, .2), lado, vol)
def cadena(p, t, lado, vol):
    for k in range(6): seco(p, t + k * .09 + rng.uniform(0, .04), lado, vol * rng.uniform(.4, 1), rng.uniform(1300, 2100), .05)
def viga(p, t, lado, vol):  # madera que se queja
    n = int(1.1 * F); f = 88 + 22 * np.sin(np.linspace(0, 3, n)); f = np.cumsum(f) / F; poner(p, sum(np.sin(2 * np.pi * f * h) / h for h in range(1, 9)) * np.hanning(n) * (.4 + .6 * np.abs(np.sin(2 * np.pi * f / 5))), t, lado, vol)
def hoja(p, t, lado, vol):  # un roce de setos, corto
    n = int(.7 * F); x = np.diff(rng.normal(size=n + 1)); x = np.convolve(x, np.ones(6) / 6, 'same'); poner(p, x * np.hanning(n) * (.5 + .5 * np.abs(np.sin(np.linspace(0, 14, n)))), t, lado, vol)
def aire_hondo(p, t, lado, vol, f=98):  # el hueco de una galería, como soplar una botella
    poner(p, nota([f * .97, f, f * 1.01, f * .96], 4.5, 1.8, None, (1, .25, .08)), t, lado, vol)
def pista(cosas):
    p = np.zeros((2, N))
    for t, que, lado, v, *mas in cosas: que(p, t, lado, v, *mas)
    return p


guardar('fondo_bosque', eco(pista([(2, picamaderos, .7, .4), (7, trino, -.5, .4), (12, cuco, -.8, .3), (19, seco, .4, .3, 420), (21, dos_notas, .3, .4), (27, picamaderos, -.6, .28), (31, gorjeo, .8, .28), (36, paloma, -.3, .4), (42, trino, .5, .3)]), .5, .6, 2200) + brisa(120, 380, [(6, 6, 1), (24, 8, .9), (40, 7, 1)], .06), .13)
guardar('fondo_pantano', eco(pista([(1.5, rana, -.7, .4, 128), (3.2, rana, .6, .3, 164), (7, burbuja, .1, .6), (11, buho, .8, .3), (15, burbuja, -.5, .6), (18.5, rana, .4, .35, 142), (20.4, rana, -.8, .28, 118), (25, gota, .3, .4), (28, burbuja, .7, .5), (33, rana, -.3, .35, 128), (34.6, rana, .7, .3, 175), (39, burbuja, -.6, .6), (43, seco, .5, .2, 300)]), .4, .45, 1500) + brisa(90, 240, [(22, 8, 1), (44, 7, .8)], .03), .12)
guardar('fondo_cripta', eco(pista([(3, aire_hondo, -.3, .3), (9, gota, .6, .4), (14.5, cadena, -.8, .13), (21, aire_hondo, .4, .26, 82), (28, gota, -.5, .35), (28.6, gota, -.5, .25), (35, seco, .7, .22, 260), (39, aire_hondo, 0, .28, 92)]), 1.5, 1., 1300), .11)
guardar('fondo_mina', eco(pista([(2, gota, .5, .4), (5, viga, -.7, .2), (11, seco, .3, .3, 520), (11.3, seco, .35, .2, 610), (11.5, seco, .4, .14, 560), (17, gota, -.4, .5), (17.7, gota, -.4, .3), (24, aire_hondo, .5, .2, 110), (30, viga, .8, .16), (36, gota, .1, .5), (41, seco, -.6, .25, 470), (41.4, seco, -.62, .15, 540)]), 1.1, .9, 1600), .12)
guardar('fondo_jardin', eco(pista([(3, hoja, -.6, .5), (8, gorjeo, .7, .22), (14, hoja, .5, .4), (15.2, hoja, .7, .3), (22, dos_notas, -.4, .3), (29, hoja, -.8, .45), (35, seco, .3, .18, 640), (40, hoja, .2, .4)]), .35, .4, 2400) + brisa(130, 420, [(5, 6, 1), (30, 8, 1)], .05), .12)
guardar('fondo_salas', eco(pista([(6, gota, -.5, .3), (20, aire_hondo, .3, .14, 73), (37, seco, .6, .12, 380)]), 1.8, 1., 1100), .08)
guardar('fondo_hondo', eco(pista([(2, burbuja, -.4, .6), (6, aire_hondo, .2, .3, 65), (13, burbuja, .6, .5), (19, gota, -.6, .3), (25, aire_hondo, -.5, .26, 55), (31, burbuja, .1, .6), (32, burbuja, .2, .4), (40, aire_hondo, .5, .24, 73)]), 1.4, 1., 900), .12)
