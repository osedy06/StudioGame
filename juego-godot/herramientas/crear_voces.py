"""Voces y golpes de las criaturas y los jefes, y pisadas de cada suelo. Todo con fórmulas: no hay grabaciones de terceros.
Una garganta (pulsos con temblor), la boca que la moldea (resonancias que se mueven) y un poco de sala alrededor.
Uso: python3 juego-godot/herramientas/crear_voces.py [nombre...]"""
import os, sys, wave, zlib
import numpy as np
from scipy.signal import stft, istft, fftconvolve, butter, sosfilt, resample_poly
SAL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'sonidos')
F = 44100
rng = np.random.default_rng(1)
HECHOS = {}


def curva(puntos, n):
    """[(momento de 0 a 1, valor)...] o un número."""
    if np.isscalar(puntos): return np.full(n, float(puntos))
    return np.interp(np.linspace(0, 1, n), [a for a, _ in puntos], [b for _, b in puntos])
def lento(n, hz):  # azar suave que cambia "hz" veces por segundo
    k = max(4, int(n / F * hz) + 3); return np.interp(np.linspace(0, k - 1, n), np.arange(k), rng.normal(size=k))
def forma(n, sube, baja):
    t = np.arange(n) / F; d = n / F; return np.minimum(1, t / max(sube, 1e-4)) ** .8 * np.minimum(1, (d - t) / max(baja, 1e-4)) ** 1.4
def pasa(x, bajo=None, alto=None, orden=2):
    if bajo: x = sosfilt(butter(orden, bajo, 'low', fs=F, output='sos'), x)
    if alto: x = sosfilt(butter(orden, alto, 'high', fs=F, output='sos'), x)
    return x
def boca(x, formantes, brillo=0.):
    """Resonancias que se mueven: formantes = [(puntos de Hz, ancho en Hz, fuerza)...]"""
    N = 1024; f, _, Z = stft(x, F, nperseg=N, noverlap=N * 3 // 4); m = Z.shape[1]; H = np.full((len(f), m), brillo)
    for p, ancho, g in formantes: H += g / (1 + ((f[:, None] - curva(p, m)[None]) / ancho) ** 2)
    return istft(Z * H, F, nperseg=N, noverlap=N * 3 // 4)[1][:len(x)]


def garganta(dur, tono, formantes, aspero=.3, aire=.15, sube=.03, baja=.25, tiembla=.012, ronca=38, voces=1, abre=1.):
    """aspero: cuánto se rompe la voz (gruñido). ronca: a qué velocidad vibra al gruñir. abre: 1 brillante, 2 apagada."""
    aire, tiembla = aire * .4, tiembla * .45                    # más voz que ruido: el ruido cansa y se oye a distorsión
    n = int(dur * F); y = np.zeros(n); f = curva(tono, n)
    for v in range(voces):
        g = f * (1 + tiembla * lento(n, 28) + .01 * lento(n, 6)) * (1 + .013 * (v - (voces - 1) / 2)); p = np.cumsum(np.repeat(g, 4)) / (4 * F) + rng.random()
        s = resample_poly(2 * (p % 1) - 1, 1, 4)[:n]; s = np.diff(np.cumsum(s), prepend=0) if abre <= 1 else pasa(s, 900 / (abre - .5), orden=1)
        y += s
    if aspero:
        r = np.cumsum(ronca * (1 + .3 * lento(n, 20))) / F; y *= 1 - aspero * (.5 + .5 * np.sign(np.sin(2 * np.pi * r)) * abs(np.sin(2 * np.pi * r)) ** .5); y += aspero * .15 * pasa(np.roll(y, 1) * lento(n, 220), 3000)
    y = y / voces + aire * rng.normal(size=n) * (.6 + .4 * abs(y) / (abs(y).max() + 1e-9)); y -= y.mean()
    return boca(y, formantes, .02) * forma(n, sube, baja)


def soplo(dur, hz, ancho, sube=.05, baja=.2):
    n = int(dur * F); return boca(rng.normal(size=n), [(hz, ancho, 1.)]) * forma(n, sube, baja)
def corte(dur, grave, agudo, cima=.4, peso=0.):
    """Algo grande cortando el aire. peso: cuánto empuja por debajo."""
    n = int(dur * F); u = np.arange(n) / n; e = np.where(u < cima, u / cima, (1 - u) / (1 - cima)); e = np.sin(np.pi / 2 * e) ** 2.4
    y = boca(rng.normal(size=n), [([(0, grave), (cima, agudo), (1, grave * .8)], 260 + agudo * .22, 1.), ([(0, grave * 2.3), (cima, agudo * 1.9), (1, grave)], agudo * .5, .3)])
    return (y / y.std() * .3 + peso * pasa(rng.normal(size=n), 160) * 2.2) * e
def golpe(f0, f1, dur, seco=.3, corte_=700):
    n = int(dur * F); t = np.arange(n) / F; p = 2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t / (dur * .12))) / F
    return np.sin(p) * np.exp(-t / (dur * .28)) + seco * pasa(rng.normal(size=n), corte_) * np.exp(-t / (dur * .09)) * 2
def modos(frecs, dur, brillo=1., pica=.0):
    """Un cuerpo duro al que golpean: cada modo se apaga a su ritmo, los agudos antes."""
    n = int(dur * F); t = np.arange(n) / F; y = np.zeros(n)
    for i, f in enumerate(frecs):
        for d in (.9992, 1.0011): y += np.sin(2 * np.pi * f * d * t + rng.random() * 6) * np.exp(-t / (dur * .3 / (1 + brillo * i * .45))) / (1 + i * .5)
    m = max(8, int(.004 * F)); y[:m] *= np.linspace(0, 1, m); y /= len(frecs) ** .5
    if pica: k = rng.normal(size=n) * np.exp(-t / .005); y += pica * pasa(k, 9000, 1500)
    return y
def metal(base, dur, brillo=1., pica=.5, n=8): return modos([base * r * rng.uniform(.985, 1.015) for r in (1, 1.58, 2.24, 2.92, 3.76, 4.61, 5.83, 7.1)[:n]], dur, brillo, pica)
def hueso(f, dur=.09): return modos([f, f * 2.76, f * 5.1], dur, 1.5, .6)
def palo(f, dur=.12): return modos([f, f * 1.9, f * 3.3], dur, 2., .35) + golpe(f * .7, f * .4, dur, .3, 1200) * .5
def en(t, x, v=1.): return np.concatenate([np.zeros(int(t * F)), x * v])
def suma(*c):
    s = np.zeros(max(map(len, c)))
    for x in c: s[:len(x)] += x
    return s
def crujir(dur, hz, cuantos, tono=600):
    """Madera o bisagra que cede: chasquidos que se juntan y suenan a cuerda rota."""
    n = int(dur * F); y = np.zeros(n); f = curva(hz, n); p = np.cumsum(f * (1 + .25 * lento(n, 30))) / F; k = np.flatnonzero(np.diff(np.floor(p), prepend=0) > 0)
    y[k] = rng.uniform(.3, 1, len(k)); return boca(y, [(tono, 90, 1.), (tono * 2.3, 160, .7), (tono * 4.1, 300, .4)]) * forma(n, .02, .1) * cuantos
def mojado(dur, grave, agudo, burbujas=6):
    n = int(dur * F); y = boca(rng.normal(size=n), [([(0, agudo), (.35, grave), (1, agudo * .7)], 220, 1.)]) * forma(n, .008, dur * .7); y /= y.std() * 4
    for _ in range(burbujas):
        d = rng.uniform(.03, .07); m = int(d * F); f = rng.uniform(260, 900) * (1 + .9 * np.linspace(0, 1, m)); b = np.sin(2 * np.pi * np.cumsum(f) / F) * np.hanning(m) * rng.uniform(.3, .8); i = int(rng.uniform(0, max(.01, dur - d)) * F); y[i:i + m] += b[:n - i]
    return y
def sala(x, largo=.35, cuanto=.2, corta=2600):
    n = int(largo * 3 * F); ir = pasa(rng.normal(size=n), corta) * np.exp(-np.arange(n) / F / largo * 2.3); ir[:int(.008 * F)] = 0; ir /= np.sqrt((ir ** 2).sum())
    w = fftconvolve(x, ir); return suma(x, w * cuanto)


def G(nombre, pico, *capas, eco=(.3, .18)):
    """Guarda: suma, sala, sin graves que no se oyen, y un tope suave para que no raspe."""
    x = suma(*[c / (abs(c).max() + 1e-9) * v for c, v in capas]); x = sala(x, *eco) if eco else x; x = pasa(x, 14000, 35)
    x /= abs(x).max(); x = np.tanh(1.2 * x) / np.tanh(1.2) * pico
    fin = np.flatnonzero(abs(x) > .006 * pico)[-1] + 1; x = x[:fin]; k = min(len(x), int(.04 * F)); x[-k:] *= np.linspace(1, 0, k); HECHOS[nombre] = len(x) / F
    with wave.open(os.path.join(SAL, nombre + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())


R = {}   # nombre -> receta
def receta(f): R[f.__name__] = f; return f
CAN = [([(0, 420), (.3, 640), (1, 380)], 130, 1.), ([(0, 1050), (.3, 1300), (1, 900)], 200, .7), (2600, 500, .25)]
FIERA = [([(0, 300), (.25, 560), (1, 260)], 120, 1.), ([(0, 800), (.25, 1150), (1, 640)], 190, .75), (2300, 600, .3)]
ENORME = [([(0, 210), (.25, 430), (1, 190)], 100, 1.), ([(0, 620), (.25, 880), (1, 480)], 170, .8), (1900, 600, .28)]
TANGO = (.55, .3, 2200)   # rugidos: más sala
SECO = (.07, .1, 2600)     # avisos: se callan de golpe, sin cola, porque ese silencio es la señal

# ---- Lobos ----
@receta
def lobo_grune(): return .42, (garganta(.75, [(0, 92), (.4, 108), (1, 84)], CAN, .75, .25, .08, .3, .03, 31, abre=1.6), 1.)
@receta
def lobo_ladra(): return .6, (garganta(.2, [(0, 210), (.3, 340), (1, 170)], CAN, .45, .4, .006, .12, .03, 60), 1.), (en(.0, corte(.3, 300, 900)), .3)
@receta
def lobo_ruge(): return .72, (garganta(1.05, [(0, 130), (.2, 205), (1, 92)], FIERA, .6, .35, .04, .5, .03, 44, 2), 1.)
@receta
def lobo_dolor(): return .5, (garganta(.3, [(0, 520), (.2, 880), (1, 420)], [([(0, 900), (1, 700)], 250, 1.), (2300, 400, .5)], .12, .15, .008, .2, .015), 1.)
@receta
def lobo_gime(): return .45, *[(en(t, garganta(.26, [(0, 760 - i * 60), (.3, 900 - i * 60), (1, 560 - i * 50)], [(1000, 300, 1.), (2400, 400, .3)], .05, .12, .03, .14)), 1. - .2 * i) for i, t in enumerate((0, .33, .62))]
@receta
def lobo_muere(): return .55, (garganta(.9, [(0, 420), (.15, 520), (1, 110)], CAN, .35, .3, .01, .6, .02, 34), 1.), (en(.5, golpe(110, 45, .3)), .5)
# ---- Sudario: tela y aire, nadie dentro ----
TELA = [([(0, 500), (.4, 900), (1, 420)], 170, 1.), (1700, 380, .3)]
@receta
def sudario_despierta(): return .38, (soplo(.8, [(0, 380), (.5, 700), (1, 300)], 90, .25, .4), 1.), (garganta(.7, [(0, 230), (1, 205)], TELA, 0, .5, .2, .4, .03, abre=2), .4)
@receta
def sudario_abre(): return .5, (garganta(.42, [(0, 210), (1, 330)], TELA, .05, .6, .12, .05, .03, abre=1.6), 1.), (soplo(.42, [(0, 400), (1, 1100)], 160, .2, .05), .7), SECO
@receta
def sudario_abraza(): return .55, (corte(.32, 260, 950, .35, .25), 1.), (en(.05, soplo(.2, 1500, 500, .02, .15)), .3)
@receta
def sudario_cruza(): return .42, (corte(.4, 220, 620, .5), 1.), *[(en(t, soplo(.07, 900, 300, .01, .05)), .35) for t in (.03, .13, .22)]
@receta
def sudario_esfuma(): return .38, (soplo(.6, [(0, 1000), (1, 260)], 150, .03, .5), 1.)
@receta
def sudario_dolor(): return .48, (garganta(.35, [(0, 480), (.2, 620), (1, 300)], TELA, .1, .4, .01, .25, .03, abre=1.3), 1.), (soplo(.15, 1300, 400, .005, .1), .5)
@receta
def sudario_muere(): return .5, (garganta(1.1, [(0, 420), (.2, 470), (1, 130)], TELA, .08, .6, .03, .8, .04, abre=1.5), 1.), (en(.3, soplo(.8, [(0, 800), (1, 220)], 140, .1, .6)), .6)
# ---- Cangrejo: piedra, patas y cristal ----
def vidrio(f, dur): return modos([f, f * 2.32, f * 3.9], dur, .8, .15)
@receta
def cangrejo_cava(): return .5, (golpe(95, 45, .4, .9, 900), 1.), *[(en(t, palo(f, .08)), .4) for t, f in ((.06, 210), (.15, 170), (.21, 240), (.33, 150))]
@receta
def cangrejo_alza(): return .42, *[(en(i * .055, hueso(520 + i * 60, .05)), .6 + i * .08) for i in range(6)], SECO
@receta
def cangrejo_pinza(): return .6, (golpe(130, 48, .32, .7, 1400), 1.), (hueso(700, .07), .6), (en(.05, palo(180, .1)), .4)
@receta
def cangrejo_vibra(): return .5, *[(en(i * .1, vidrio(620 * 1.09 ** i, .35)), .4 + i * .08) for i in range(8)], SECO
@receta
def cangrejo_estalla(): return .7, (golpe(150, 50, .35, 1., 2600), 1.), *[(en(rng.uniform(.0, .35), vidrio(rng.uniform(900, 2600), .3)), rng.uniform(.25, .5)) for _ in range(12)]
@receta
def cangrejo_crece(): return .32, *[(en(i * .09, vidrio(f, .5)), .7) for i, f in enumerate((700, 880, 1180))]
@receta
def cangrejo_dolor(): return .5, (garganta(.22, [(0, 260), (.3, 380), (1, 190)], [(900, 250, 1.), (2100, 500, .5)], .7, .3, .005, .15, .03, 70), 1.), (hueso(430, .08), .5)
@receta
def cangrejo_muere(): return .55, (garganta(.6, [(0, 330), (1, 90)], [(800, 250, 1.), (1800, 500, .4)], .75, .3, .01, .4, .03, 46), 1.), *[(en(t, palo(f, .1)), .5) for t, f in ((.3, 230), (.42, 190), (.5, 150))]
# ---- El conejo y lo que hay debajo ----
@receta
def conejo_muere(): return .3, (garganta(.16, [(0, 1500), (.3, 2100), (1, 1300)], [(1900, 500, 1.)], .05, .1, .01, .1), 1.)
@receta
def palida_nace(): return .8, (garganta(1.25, [(0, 300), (.18, 720), (.6, 540), (1, 150)], FIERA, .5, .5, .02, .6, .05, 52, 2), 1.), (garganta(1.2, [(0, 74), (1, 52)], ENORME, .5, .2, .05, .5, abre=1.4), .6)
@receta
def palida_grune(): return .5, (garganta(.5, [(0, 70), (.8, 120), (1, 110)], ENORME, .7, .35, .05, .12, .04, 27, abre=1.4), 1.)
@receta
def palida_dolor(): return .55, (garganta(.4, [(0, 520), (.2, 690), (1, 260)], FIERA, .4, .4, .008, .25, .04, 58), 1.)
@receta
def palida_muere(): return .7, (garganta(1.3, [(0, 600), (.15, 500), (1, 70)], FIERA, .55, .5, .01, .8, .05, 40, 2), 1.), (en(.8, golpe(90, 36, .5)), .7)
# ---- Tocón ----
@receta
def tocon_despierta(): return .55, (crujir(.55, [(0, 26), (1, 90)], 1., 420), 1.), (garganta(.5, [(0, 68), (1, 92)], ENORME, .6, .2, .1, .2, abre=1.6), .6)
@receta
def tocon_carga(): return .5, (crujir(.5, [(0, 30), (1, 190)], 1., 560), 1.), SECO
@receta
def tocon_gira(): return .5, *[(en(i * .165, corte(.24, 240, 620, .5)), .8) for i in range(6)], (en(0, crujir(1., 60, 1., 380)), .5)
@receta
def tocon_dolor(): return .5, (palo(300, .16), 1.), (crujir(.16, 80, 1., 700), .4)
@receta
def tocon_muere(): return .65, (crujir(.5, [(0, 160), (1, 24)], 1., 420), 1.), *[(en(.06 + rng.uniform(0, .4), palo(rng.uniform(180, 520))), .6) for _ in range(6)]
# ---- Babosa ----
@receta
def babosa_salta(): return .32, (mojado(.2, 340, 1100, 3), 1.)
@receta
def babosa_cae(): return .4, (mojado(.24, 260, 900, 4), 1.), (golpe(130, 60, .14), .5)
@receta
def babosa_dolor(): return .45, (mojado(.22, 420, 1700, 6), 1.)
@receta
def babosa_muere(): return .5, (mojado(.5, 240, 1300, 12), 1.), (golpe(150, 50, .2), .4)
# ---- Murciélago ----
def _chillido(n, f): return [(en(i * .075, garganta(.06, [(0, f), (.4, f * 1.35), (1, f * .85)], [(f * 1.2, 900, 1.)], .1, .12, .004, .03)), 1. - .12 * i) for i in range(n)]
def _aleteo(n, cada, v=1.): return [(en(i * cada, corte(.09, 180, 420, .4, .3)), v) for i in range(n)]
@receta
def murci_ronda(): return .26, *_chillido(2, 2300), *_aleteo(4, .1, .7)
@receta
def murci_chilla(): return .42, *_chillido(5, 2900)
@receta
def murci_pica(): return .4, (corte(.42, 380, 1700, .6), 1.), *_aleteo(3, .08, .4)
@receta
def murci_dolor(): return .38, *_chillido(1, 3300), *_aleteo(2, .07, .5)
@receta
def murci_muere(): return .4, (garganta(.28, [(0, 3400), (1, 1300)], [(2400, 900, 1.)], .15, .2, .006, .15), 1.), (en(.2, golpe(180, 90, .1)), .5)
# ---- Ahogado ----
def _gorgoteo(d, k): return mojado(d, 240, 520, k)
@receta
def ahogado_sube(): return .42, (_gorgoteo(.75, 26), 1.), (garganta(.75, [(0, 70), (1, 96)], [(300, 120, 1.), (720, 160, .3)], .6, .1, .2, .1, abre=1.8), .8)
@receta
def ahogado_agarra(): return .6, (garganta(.7, [(0, 120), (.2, 165), (1, 78)], [([(0, 380), (1, 300)], 130, 1.), (850, 200, .5)], .55, .5, .02, .4, .03, 24, 2, abre=1.3), 1.), (_gorgoteo(.6, 14), .7)
@receta
def ahogado_dolor(): return .5, (garganta(.35, [(0, 170), (.2, 210), (1, 100)], [(480, 150, 1.), (980, 220, .5)], .5, .4, .01, .2, .03, 27), 1.), (_gorgoteo(.3, 8), .6)
@receta
def ahogado_muere(): return .55, (garganta(1.1, [(0, 160), (1, 55)], [([(0, 460), (1, 240)], 130, 1.), (820, 200, .3)], .6, .4, .02, .7, .03, 20), 1.), (_gorgoteo(1.2, 36), .8)
# ---- Esqueleto, estatua, cofre ----
def _huesos(n, dur, f=(700, 1900)): return [(en(rng.uniform(0, 1) ** 1.3 * dur, hueso(rng.uniform(*f), rng.uniform(.05, .11))), rng.uniform(.4, 1)) for _ in range(n)]
@receta
def esqueleto_despierta(): return .45, *_huesos(11, .5), (metal(620, .3, 1., .4, 5), .35)
@receta
def esqueleto_alza(): return .42, (crujir(.34, [(0, 50), (1, 150)], 1., 1100), 1.), *_huesos(4, .3), SECO
@receta
def esqueleto_tajo(): return .45, (corte(.28, 360, 1700, .45), 1.), *_huesos(3, .12, (900, 1600))
@receta
def esqueleto_dolor(): return .5, (hueso(620, .14), 1.), *_huesos(4, .13)
@receta
def esqueleto_muere(): return .6, *_huesos(24, .8, (420, 1700)), (en(.1, golpe(140, 60, .2)), .4)
@receta
def estatua_arrastra(): return .4, (boca(rng.normal(size=int(.3 * F)) * (1 + lento(int(.3 * F), 90)), [(260, 130, 1.), (620, 200, .6), (1500, 500, .3)]) * forma(int(.3 * F), .04, .15), 1.)
@receta
def estatua_alza(): return .55, (boca(rng.normal(size=int(.56 * F)) * (1 + lento(int(.56 * F), 70)), [([(0, 180), (1, 480)], 120, 1.), ([(0, 500), (1, 1300)], 260, .6)]) * forma(int(.56 * F), .3, .05), 1.), (crujir(.55, [(0, 14), (1, 60)], 1., 240), .8), SECO
@receta
def mimico_abre(): return .5, (crujir(.5, [(0, 34), (.5, 80), (1, 46)], 1., 820), 1.), (garganta(.6, [(0, 76), (1, 98)], FIERA, .7, .3, .15, .2, abre=1.5), .7)
@receta
def mimico_muerde(): return .6, (palo(210, .16), 1.), (en(.012, palo(340, .1)), .7), (garganta(.22, [(0, 150), (1, 90)], FIERA, .6, .3, .01, .1), .5), (metal(980, .12, 1.4, .4, 4), .25)
@receta
def mimico_dolor(): return .5, (palo(260, .14), 1.), (garganta(.28, [(0, 190), (1, 110)], FIERA, .6, .3, .01, .15), .7)
@receta
def mimico_muere(): return .6, (crujir(.4, [(0, 120), (1, 20)], 1., 700), .8), (garganta(.8, [(0, 180), (1, 50)], FIERA, .65, .4, .02, .5), 1.), (en(.55, palo(170, .2)), .9)
# ---- El monstruo del prado: ruge demasiado. Quien escuche hasta el final oye que la voz se le quiebra. ----
@receta
def prado_ruge(): return .8, (garganta(1.5, [(0, 92), (.15, 150), (.78, 104), (.8, 104), (1, 84)], ENORME, .65, .4, .05, .35, .04, 34, 3), 1.), (en(1.24, garganta(.13, [(0, 900), (1, 1500)], [(1500, 500, 1.)], .05, .1, .01, .07)), .2)
@receta
def prado_chilla(): return .45, *[(en(i * .15, garganta(.15, [(0, 1100), (.4, 1700 - i * 90), (1, 1200)], [(1700, 500, 1.), (3100, 500, .3)], .08, .12, .01, .07)), 1.) for i in range(4)]
# ---- Los que atacan Robleda ----
@receta
def manada_ruge(): return .78, (garganta(1.2, [(0, 110), (.2, 175), (1, 74)], FIERA, .6, .35, .04, .6, .03, 39, 3), 1.)
@receta
def madre_burbujea(): return .55, (mojado(.8, 160, 520, 18), 1.), (garganta(.8, [(0, 48), (1, 62)], ENORME, .5, .1, .2, .3, abre=1.8), .7)
@receta
def apaga_chilla(): return .5, (garganta(.4, [(0, 700), (.8, 1700), (1, 1600)], [([(0, 1100), (1, 2300)], 500, 1.), (3600, 700, .4)], .4, .35, .05, .06, .04, 66), 1.), (soplo(.4, [(0, 900), (1, 3000)], 500, .3, .04), .4), SECO

# ---- La bestia de la plaza ----
@receta
def rugido(): return .82, (garganta(1.35, [(0, 88), (.18, 142), (1, 56)], ENORME, .62, .35, .06, .7, .03, 33, 3), 1.), (garganta(1.3, [(0, 44), (1, 30)], [(150, 80, 1.)], .3, 0, .05, .6, abre=1.8), .5), TANGO
@receta
def grunido(): return .48, (garganta(.55, [(0, 66), (.4, 80), (1, 58)], ENORME, .7, .3, .05, .3, .03, 26, 2, 1.4), 1.)
@receta
def bestia_zarpazo(): return .62, (corte(.4, 210, 1050, .42, .8), 1.), (garganta(.35, [(0, 120), (1, 80)], ENORME, .6, .4, .04, .2), .5)
# ---- El Que Escucha: garganta vieja y seca. Las campanillas de sus avisos se quedan como estaban. ----
SECA = [([(0, 260), (.3, 520), (1, 230)], 95, 1.), ([(0, 900), (.3, 1250), (1, 700)], 150, .8), ([(0, 2100), (1, 1700)], 420, .4)]
def _campanillas(dur, n, sube=1.):
    return [(en(dur * (i / max(1, n - 1)) ** (1 / (1 + .5 * sube)), modos([f := rng.choice([1180, 1490, 1770, 2210]) * (1 + .25 * sube * i / n), f * 2.71], .2, 1., .1)), .22 + .16 * i / n) for i in range(n)]
@receta
def escucha_ruge(): return .85, (garganta(1.4, [(0, 96), (.16, 182), (.6, 130), (1, 58)], SECA, .6, .5, .04, .7, .05, 29, 3), 1.), (garganta(1.3, [(0, 340), (.2, 610), (1, 210)], SECA, .3, .4, .05, .7, .05, 47), .28), TANGO
@receta
def escucha_hambre(): return .7, (garganta(.95, [(0, 62), (.7, 104), (1, 92)], SECA, .75, .5, .1, .25, .05, 17, 2), 1.), (soplo(.9, [(0, 300), (1, 900)], 180, .5, .2), .5)
@receta
def escucha_dolor(): return .75, (garganta(.75, [(0, 380), (.15, 640), (1, 170)], SECA, .5, .55, .008, .5, .05, 41, 2), 1.), *_campanillas(.3, 4, 0)
@receta
def escucha_fin(): return .82, (garganta(2.3, [(0, 260), (.12, 330), (1, 40)], SECA, .6, .55, .02, 1.6, .05, 21, 3), 1.), *[(en(1.3, c), v) for c, v in _campanillas(1.1, 8, -.4)], (en(1.7, golpe(80, 32, .7)), .8), TANGO
@receta
def escucha_respira(): return .3, (soplo(.95, [(0, 320), (1, 720)], 190, .4, .3), .7), (en(.9, soplo(1.1, [(0, 640), (1, 220)], 170, .1, .8)), 1.), (en(.9, garganta(1., 41, SECA, .8, .1, .2, .6, abre=1.8)), .35)
@receta
def escucha_paso(): return .42, (golpe(92, 40, .22, .5, 420), 1.), *_campanillas(.12, 3, 0)
@receta
def escucha_zarpa(): return .58, *_campanillas(.42, 9), (garganta(.5, [(0, 84), (1, 190)], SECA, .6, .4, .2, .06, abre=1.3), .75), SECO
@receta
def escucha_golpe(): return .62, *_campanillas(.6, 6, .3), (garganta(.75, [(0, 58), (1, 205)], SECA, .65, .4, .3, .06, .04, 24, 2), .9), SECO
@receta
def escucha_carga(): return .62, *[(en(.1 + .3 * i, boca(rng.normal(size=int(.2 * F)), [([(0, 800), (1, 260)], 200, 1.)]) * forma(int(.2 * F), .02, .14)), .8) for i in range(3)], *_campanillas(.7, 7, .2), (garganta(.88, [(0, 60), (1, 72)], SECA, .75, .4, .1, .1, .04, 19, 2), .7), SECO
@receta
def escucha_corre(): return .75, (garganta(.9, [(0, 128), (.2, 165), (1, 82)], SECA, .6, .5, .03, .35, .05, 36, 2), 1.), *[(en(.16 * i, golpe(96, 42, .2, .5, 500)), .55) for i in range(5)]
@receta
def escucha_zarpazo(): return .68, (corte(.42, 230, 1250, .4, .9), 1.), *[(en(.1 + .02 * i, corte(.22, 900, 2600 + 300 * i, .4)), .22) for i in range(3)]
# ---- La Reina Sin Vida: una mujer que canta muy lejos, y hielo ----
def _dama(dur, notas, aire=.12, asp=0., sube=.12, baja=.5, voces=3, a=(780, 1180)):
    n = int(dur * F); v = 1 + .012 * np.sin(2 * np.pi * 5.4 * np.arange(n) / F) * np.minimum(1, np.arange(n) / F / .5); f = np.exp(curva([(t / dur, np.log(h)) for t, h in notas], n)) * v
    return garganta(dur, list(zip(np.linspace(0, 1, n // 40), f[::40][:n // 40])), [(a[0], 120, 1.), (a[1], 150, .6), (2850, 260, .28), (3700, 400, .1)], asp, aire, sube, baja, .004, 40, voces)
def _hielo(n, dur, f=(1800, 5200)): return [(en(rng.uniform(0, dur), modos([g := rng.uniform(*f), g * 2.4], rng.uniform(.1, .35), 1., .1)), rng.uniform(.1, .32)) for _ in range(n)]
CAPILLA = (1.1, .5, 3200)
@receta
def reina_canta(): return .3, (_dama(2.6, [(0, 220), (.62, 220), (.72, 262), (1.2, 262), (1.28, 247), (1.8, 247), (1.9, 196), (2.4, 196), (2.6, 220)], .1), 1.), CAPILLA
@receta
def reina_va(): return .45, (soplo(.42, [(0, 2600), (1, 500)], 500, .02, .3), 1.), (_dama(.45, [(0, 520), (.45, 300)], .3), .6), *_hielo(6, .3), CAPILLA
@receta
def reina_viene(): return .5, (soplo(.4, [(0, 500), (1, 2600)], 500, .3, .08), 1.), *[(en(.05 * i, modos([f, f * 2.7], .6, 1., .1)), .5) for i, f in enumerate((1244, 1480, 1865))], CAPILLA
@receta
def reina_llama_manos(): return .6, (_dama(.95, [(0, 150), (.95, 100)], .25, .45, a=(520, 900)), 1.), *[(en(.07 * i, hueso(rng.uniform(300, 800))), .5) for i in range(11)], (.6, .3, 2600)
@receta
def reina_mano(): return .62, (golpe(150, 55, .28, .7, 1100), 1.), *_huesos(5, .1, (420, 1100))
@receta
def reina_aire(): return .5, (soplo(1.02, [(0, 300), (1, 2300)], 380, .95, .04), 1.), (_dama(1.02, [(0, 330), (1.02, 540)], .5, 0, .8, .05), .6)
@receta
def reina_lamento(): return .85, (_dama(1.45, [(0, 460), (.12, 880), (.7, 830), (1.45, 430)], .35, .25, .02, .8, 4, (980, 1500)), 1.), (_dama(1.45, [(0, 470), (.12, 932), (.7, 870), (1.45, 410)], .35, .3, .02, .8, 2, (980, 1500)), .6), *_hielo(8, .5), CAPILLA
@receta
def reina_rie(): return .65, *[(en(.17 * i, _dama(.17, [(0, 590 - 38 * i), (.17, 410 - 28 * i)], .35, .1, .012, .09, 2)), 1. - .06 * i) for i in range(7)], CAPILLA
@receta
def reina_dolor(): return .62, (_dama(.75, [(0, 690), (.1, 980), (.75, 410)], .35, .3, .01, .5, 3, (950, 1450)), 1.), *_hielo(5, .2), (.8, .4, 3000)
@receta
def reina_fin(): return .6, (_dama(3.5, [(0, 392), (.8, 440), (1.6, 330), (3.5, 262)], .15, 0, .1, 1.6), 1.), (_dama(3.5, [(0, 294), (1.6, 262), (3.5, 196)], .15, 0, .1, 1.6), .6), *_hielo(14, 2.6), CAPILLA
@receta
def reina_tajo(): return .55, (corte(.38, 500, 2300, .42, .2), 1.), *_hielo(9, .25, (2400, 6200))
@receta
def alma_muere(): return .4, (_dama(.4, [(0, 700), (.4, 1250)], .3, 0, .02, .3, 2), 1.), *_hielo(6, .2), (.6, .35, 3500)
# ---- El Caballero del Espejo: acero de verdad y cristal ----
@receta
def caballero_paso(): return .4, (golpe(130, 60, .14, .5, 900), 1.), (metal(520, .16, 1.6, .5, 6), .5), (en(.02, metal(1150, .1, 1.6, .4, 5)), .25)
@receta
def caballero_alza(): return .45, (soplo(.55, [(0, 1600), (1, 5200)], 500, .4, .06), .5), (metal(1180, .6, .6, .2, 6) * np.linspace(.2, 1, int(.6 * F)), 1.)
@receta
def caballero_tiembla(): return .5, *[(en(.045 * i, metal(rng.uniform(900, 1700), .09, 1.6, .4, 5)), .4 + .035 * i) for i in range(17)]
@receta
def caballero_estocada(): return .68, (corte(.34, 700, 3000, .3, .4), 1.), (metal(1480, .4, 1., .5, 6), .4)
@receta
def caballero_tajo(): return .62, (corte(.36, 380, 1900, .42, .5), 1.), (en(.1, metal(1240, .45, .8, .1, 6)), .3)
@receta
def caballero_rebota(): return .6, (metal(1040, .9, .7, 1.2), 1.), *_hielo(6, .12, (3000, 6500))
@receta
def caballero_cae(): return .75, (golpe(110, 40, .5, .8, 900), 1.), *[(en(.035 * i + rng.uniform(0, .03), metal(rng.uniform(320, 1500), .35, 1.2, .8)), .6) for i in range(9)], *_hielo(12, .5)
@receta
def armadura_desarma(): return .8, *[(en(.07 * i + rng.uniform(0, .06), metal(rng.uniform(260, 1500), rng.uniform(.2, .5), 1.2, .8)), rng.uniform(.4, 1)) for i in range(22)], *_hielo(20, 1.4), (.6, .3, 4000)
# ---- El Ladrón: risa entre dientes y muchas hojas ----
def _raton(d, notas, asp=.25): return garganta(d, [(t / d, f) for t, f in notas], [(620, 140, 1.), (1500, 220, .8), (2700, 400, .4)], asp, .3, .008, d * .5, .03, 52, 2)
@receta
def ladron_rie(): return .6, *[(en(.115 * i, _raton(.1, [(0, 262 + 36 * (i % 3)), (.1, 175)])), 1. - .07 * (i % 4)) for i in range(8)]
@receta
def ladron_saca(): return .55, *[(en(.11 * i, metal(f, .3, .8, .5, 6)), .7) for i, f in enumerate((1318, 1046, 1568, 880))], *[(en(.11 * i, corte(.1, 2600, 5600, .7)), .4) for i in range(4)]
@receta
def ladron_dedos(): return .45, *[(en(.07 * i, hueso(rng.uniform(1300, 2300), .05)), .8) for i in range(8)], (_raton(.62, [(0, 130), (.62, 205)], .5), .45)
@receta
def ladron_duele(): return .6, (_raton(.27, [(0, 430), (.05, 330), (.27, 180)], .35), 1.)
@receta
def ladron_tajo(): return .5, (corte(.26, 520, 2500, .42, .15), 1.), (en(.06, metal(1900, .25, 1., .1, 5)), .25)
@receta
def ladron_giro(): return .55, *[(en(i * .14, corte(.22, 420, 1700, .5, .3)), .8) for i in range(8)], *[(en(.14 * i, metal(1500 + 260 * (i % 3), .15, 1.2, .1, 5)), .14) for i in range(8)]
@receta
def ladron_cae(): return .72, (golpe(120, 50, .4), .8), *[(en(.05 * i + rng.uniform(0, .04), metal(rng.uniform(1100, 3200), rng.uniform(.12, .3), 1., .5, 5)), rng.uniform(.4, .9)) for i in range(18)]

# ---- Pisadas: cada suelo suena a lo suyo, y nunca dos iguales seguidas ----
def _pisada(tipo):
    if tipo == 'tierra': return .3, (golpe(rng.uniform(105, 130), 58, .1, .9, 750), 1.), (soplo(.07, rng.uniform(1100, 1500), 700, .004, .06), .22)
    if tipo == 'hierba': return .26, (golpe(105, 60, .08, .5, 500), .7), *[(en(rng.uniform(0, .05), soplo(rng.uniform(.03, .07), rng.uniform(2200, 4200), 1200, .008, .04)), rng.uniform(.4, .9)) for _ in range(4)]
    if tipo == 'piedra': return .3, (golpe(rng.uniform(170, 210), 95, .06, .9, 1800), 1.), (hueso(rng.uniform(900, 1300), .04), .25), (.5, .22, 2400)
    return .32, (mojado(.17, 240, rng.uniform(700, 950), 3), 1.), (golpe(100, 55, .1), .6)
for _t in ('tierra', 'hierba', 'piedra', 'barro'):
    for _i in range(1, 5): R['paso_%s_%d' % (_t, _i)] = lambda t=_t: _pisada(t)
# La espada del héroe y sus golpes: variantes, para que una serie de tajos no suene a máquina
for _i in range(1, 4):
    R['espada_%d' % _i] = lambda i=_i: (.36, (corte(.25 + .02 * i, 400 + 40 * i, 1750 + 190 * i, .42 + .03 * i), 1.), (en(.05, metal(2500 + 170 * i, .3, .7, .0, 4) * np.minimum(1, np.arange(int(.3 * F)) / (.04 * F))), .1))
    # la templada: corta más fino y el cristal se queda cantando
    R['espada_templada_%d' % _i] = lambda i=_i: (.4, (corte(.2 + .02 * i, 700 + 60 * i, 3100 + 260 * i, .36 + .03 * i), .8), (en(.04, metal(3300 + 240 * i, .55, .8, .0, 5) * np.minimum(1, np.arange(int(.55 * F)) / (.03 * F))), .22), (en(.05, metal(1650 + 120 * i, .4, .6, .0, 3)), .12))
    R['golpe_%d' % _i] = lambda i=_i: (.7, (golpe(175 + 14 * i, 55, .2, .7, 1500), 1.), (soplo(.09, 700 + 160 * i, 500, .003, .08), .5), (metal(2100 + 140 * i, .14, 1., .2, 4), .1))
    R['golpe_duro_%d' % _i] = lambda i=_i: (.6, (hueso(560 + 90 * i, .12), 1.), (golpe(190, 80, .12, .6, 1600), .7), (metal(1700 + 200 * i, .2, 1., .5, 5), .3))

R['espada_lista'] = lambda: (.4, (metal(1980, .7, .8, .0, 4), .6), (en(.07, metal(2970, .7, .8, .0, 4)), .5), (en(.0, corte(.3, 500, 2600, .8, .2)), .3))


if __name__ == '__main__':
    for nombre, f in R.items():
        if len(sys.argv) > 1 and nombre not in sys.argv[1:]: continue
        rng = np.random.default_rng(zlib.crc32(nombre.encode()))  # cada sonido, su azar: retocar uno no cambia los demás
        pico, *capas = f(); eco = capas.pop() if len(capas[-1]) == 3 else SECO if nombre.startswith(('paso', 'espada', 'golpe')) else (.3, .16)
        G(nombre, pico, *capas, eco=eco)
    print(len(HECHOS), 'sonidos'); print(' '.join('%s:%.2f' % x for x in HECHOS.items()))
