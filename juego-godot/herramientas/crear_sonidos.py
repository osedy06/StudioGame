"""Crea todos los sonidos del juego con fórmulas (no hay ninguna grabación de terceros).
Uso: python3 juego-godot/herramientas/crear_sonidos.py"""
import os, wave
import numpy as np
from scipy.signal import lfilter
SAL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'sonidos')
F = 44100
rng = np.random.default_rng(7)


def env(n, vol): return vol * (.001 / vol) ** (np.arange(n) / n)


def tono(f0, f1, dur, tipo='square', vol=.3, espera=0.):
    n = int(dur * F); f = f0 * (max(20, f1) / f0) ** (np.arange(n) / n); p = np.cumsum(f) / F
    o = {'square': np.sign(np.sin(2 * np.pi * p)) * .7, 'sine': np.sin(2 * np.pi * p), 'sawtooth': 2 * (p % 1) - 1, 'triangle': 4 * abs(p % 1 - .5) - 1}[tipo]
    return np.concatenate([np.zeros(int(espera * F)), o * env(n, vol)])


def ruido(f0, dur, vol=.4, q=1., f1=None, espera=0.):
    f1 = f1 or f0; n = int(dur * F); x = rng.uniform(-1, 1, n); y = np.zeros(n); zi = np.zeros(2); B = 256
    for i in range(0, n, B):
        w = 2 * np.pi * f0 * (f1 / f0) ** (i / n) / F; a = np.sin(w) / (2 * q); d = 1 + a
        y[i:i + B], zi = lfilter([a / d, 0, -a / d], [1, -2 * np.cos(w) / d, (1 - a) / d], x[i:i + B], zi=zi)
    return np.concatenate([np.zeros(int(espera * F)), y * env(n, vol)])


def guardar(nombre, *capas, pico=.8, fuerza=1.):
    s = np.zeros(max(map(len, capas)))
    for c in capas: s[:len(c)] += c
    s = np.tanh(s * fuerza * 1.6); s = s / abs(s).max() * pico; s[-200:] *= np.linspace(1, 0, 200)
    with wave.open(os.path.join(SAL, nombre + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((s * 32767).astype('<i2').tobytes())


guardar('espada', ruido(900, .16, .35, 1.2, 3200), pico=.35)
guardar('golpe', ruido(500, .14, .8, .8, 160), tono(180, 60, .16, 'square', .35), pico=.7)
guardar('bloqueo', tono(1500, 900, .22, 'triangle', .4), tono(2210, 1700, .3, 'sine', .25), ruido(3200, .08, .4), pico=.55)
guardar('paso', ruido(140, .09, .28, 1, 70), pico=.35)
guardar('pisada_grande', ruido(110, .14, .6, 1, 50), tono(70, 35, .12, 'sine', .4), pico=.45)
guardar('impacto', ruido(120, .35, 1.1, .7, 45), tono(90, 32, .4, 'sine', .8), pico=.9)
piedras = [ruido(rng.uniform(300, 1400), .05 + rng.uniform(0, .06), rng.uniform(.15, .5), 2, 200, espera=.06 + .75 * rng.random() ** 1.6) for _ in range(26)]
guardar('derrumbe', ruido(300, .8, 1.1, .5, 70), ruido(1800, .3, .5, .6, 500), tono(110, 28, .5, 'sine', .9), *piedras, pico=.95)
guardar('piedra', ruido(700, .07, .6, 2, 260), tono(240, 120, .05, 'triangle', .3), pico=.45)
guardar('madera', *[ruido(rng.uniform(500, 1500), .06, .5, 3, 300, espera=.02 * i + .02 * rng.random()) for i in range(9)], tono(170, 70, .14, 'triangle', .6), pico=.7)
guardar('rugido', tono(170, 58, .9, 'sawtooth', .42), tono(121, 47, 1., 'sawtooth', .38), ruido(600, .8, .35, 1.5, 220), pico=.85)
guardar('grunido', tono(82, 55, .4, 'sawtooth', .3), ruido(260, .35, .2, 2, 140), pico=.45)
guardar('aviso', tono(420, 760, .18, 'triangle', .22), pico=.35)
guardar('esquiva', ruido(1400, .2, .22, .8, 500), pico=.3)
guardar('dano', tono(260, 90, .25, 'square', .35), ruido(700, .15, .5), pico=.6)
guardar('esquiva_perfecta', tono(880, 1320, .3, 'sine', .3), tono(1320, 1760, .4, 'sine', .2, .08), pico=.4)
guardar('victoria', *[tono(f, f, .35, 'triangle', .25, i * .13) for i, f in enumerate((523, 659, 784, 1046))], pico=.5)
guardar('hablar', tono(330, 390, .07, 'triangle', .3), tono(440, 400, .07, 'triangle', .25, .07), pico=.3)

# Avisos de la bestia: cada ataque se reconoce de oído. Suben de tono hasta el momento de esquivar.
guardar('aviso_zarpa', tono(300, 1500, .34, 'sawtooth', .3), tono(303, 1540, .34, 'square', .16), ruido(900, .4, .5, 2.5, 4200), pico=.6)
guardar('aviso_pisoton', tono(620, 620, .14, 'square', .3), tono(620, 620, .14, 'square', .3, .2), tono(70, 190, .6, 'sawtooth', .5), pico=.62)
crujidos = [ruido(rng.uniform(250, 900), .07, .7, 2, 180, espera=.045 * i) for i in range(14)]
guardar('aviso_piedra', *crujidos, tono(95, 330, .75, 'triangle', .6), *[tono(980, 1100, .1, 'triangle', .35, .2 * i) for i in range(4)], pico=.68)
guardar('aviso_ya', tono(1760, 1760, .09, 'triangle', .4), tono(2637, 2637, .16, 'sine', .3, .05), pico=.5)
