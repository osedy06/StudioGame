"""Crea los sonidos de fondo (día, noche y bajo tierra) con fórmulas; no hay grabaciones de terceros.
Uso: python3 juego-godot/herramientas/crear_ambiente.py
Edu oyó los primeros como un ruido molesto: el viento era ruido blanco sin parar. Regla: nada suena todo el rato.
Hay brisa grave que viene y se va, silencio, y de vez en cuando un animal o una gota, con eco."""
import os, wave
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
    with wave.open(os.path.join(SAL, nombre + '.wav'), 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(F); w.writeframes((s.T * 32767).astype('<i2').tobytes())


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
