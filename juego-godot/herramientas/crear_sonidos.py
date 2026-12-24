"""Crea todos los sonidos del juego con fórmulas (no hay ninguna grabación de terceros).
Uso: python3 juego-godot/herramientas/crear_sonidos.py"""
import os, wave
import numpy as np
from scipy.signal import lfilter
SAL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'sonidos')
F = 44100
rng = np.random.default_rng(7)
# Estos los rehace crear_voces.py con mejor garganta. Aquí se siguen calculando (sin guardarlos) para no mover el azar de los demás.
APARTE = ('rugido', 'grunido', 'espada', 'golpe', 'paso', 'escucha_', 'reina_', 'caballero_', 'ladron_', 'armadura_', 'alma_')
SIGUEN = ('escucha_ya', 'reina_ya', 'caballero_ya', 'ladron_ya', 'ladron_coge')   # la señal de esquivar no cambia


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
    if nombre.startswith(APARTE) and nombre not in SIGUEN: return
    s = np.zeros(max(map(len, capas)))
    for c in capas: s[:len(c)] += c
    s = np.tanh(s * fuerza * 1.6); s = s / abs(s).max() * pico; s[-200:] *= np.linspace(1, 0, 200)
    with wave.open(os.path.join(SAL, nombre + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((s * 32767).astype('<i2').tobytes())


suave = np.random.default_rng(11)  # azar aparte: así retocar estos no cambia los demás
def gastar(*durs): rng.bit_generator.advance(sum(int(d * F) for d in durs))  # el azar que usaban antes


def silbido(f0, f1, dur, vol, q=3., cima=.45):
    """Aire cortado: crece y se apaga, sin estallido al principio. El tono sube hasta la cima y vuelve a bajar."""
    n = int(dur * F); u = np.arange(n) / n; x = suave.uniform(-1, 1, n); y = np.zeros(n); zi = np.zeros(2); B = 64
    sube = np.where(u < cima, u / cima, (1 - u) / (1 - cima))
    for i in range(0, n, B):
        w = 2 * np.pi * f0 * (f1 / f0) ** sube[i] / F; a = np.sin(w) / (2 * q); d = 1 + a
        y[i:i + B], zi = lfilter([a / d, 0, -a / d], [1, -2 * np.cos(w) / d, (1 - a) / d], x[i:i + B], zi=zi)
    return y * np.sin(np.pi * sube / 2) ** 2 * vol


def ronco(f0, f1, dur, vol, tope=1800, caida=1.2, entra=.03, espera=0.):
    """Voz grave hecha solo con los armónicos que caben bajo "tope": llena, pero sin zumbido de sierra."""
    n = int(dur * F); f = f0 * (f1 / f0) ** (np.arange(n) / n); p = np.cumsum(f) / F; o = np.zeros(n)
    for k in range(1, int(tope / min(f0, f1)) + 1): o += np.sin(2 * np.pi * k * p + k * k) / k ** caida * np.clip((tope - k * f) / (tope * .3), 0, 1)
    return np.concatenate([np.zeros(int(espera * F)), o * env(n, vol) * np.minimum(1, np.arange(n) / (entra * F))])


# La espada: el aire que corta la hoja y un hilo de acero que queda sonando.
guardar('espada', silbido(420, 1900, .24, 1.6), *[c * np.minimum(1, np.arange(len(c)) / (.05 * F)) for c in (tono(2730, 2700, .3, 'sine', .05), tono(4120, 4080, .22, 'sine', .03))], pico=.35, fuerza=.5)
guardar('golpe', silbido(300, 900, .09, .9, 1.5, .2), tono(170, 55, .2, 'sine', .8), tono(2350, 2300, .12, 'sine', .07), pico=.7, fuerza=.6)
guardar('desenvaina', silbido(1500, 4200, .26, .7, 5., .8), *[c * np.minimum(1, np.arange(len(c)) / (.02 * F)) for c in (tono(2730, 2715, .5, 'sine', .14, .16), tono(4120, 4100, .4, 'sine', .08, .16))], pico=.3, fuerza=.5)
guardar('envaina', silbido(3600, 1300, .22, .6, 5., .3), tono(210, 120, .09, 'sine', .35, .2), tono(1650, 1600, .08, 'sine', .08, .2), pico=.28, fuerza=.5)
gastar(.16, .14)
guardar('bloqueo', tono(1500, 900, .22, 'triangle', .4), tono(2210, 1700, .3, 'sine', .25), ruido(3200, .08, .4), pico=.55)
guardar('paso', ruido(140, .09, .28, 1, 70), pico=.35)
guardar('pisada_grande', ruido(110, .14, .6, 1, 50), tono(70, 35, .12, 'sine', .4), pico=.45)
guardar('impacto', ruido(120, .35, 1.1, .7, 45), tono(90, 32, .4, 'sine', .8), pico=.9)
piedras = [ruido(rng.uniform(300, 1400), .05 + rng.uniform(0, .06), rng.uniform(.15, .5), 2, 200, espera=.06 + .75 * rng.random() ** 1.6) for _ in range(26)]
guardar('derrumbe', ruido(300, .8, 1.1, .5, 70), ruido(1800, .3, .5, .6, 500), tono(110, 28, .5, 'sine', .9), *piedras, pico=.95)
guardar('piedra', ruido(700, .07, .6, 2, 260), tono(240, 120, .05, 'triangle', .3), pico=.45)
guardar('madera', *[ruido(rng.uniform(500, 1500), .06, .5, 3, 300, espera=.02 * i + .02 * rng.random()) for i in range(9)], tono(170, 70, .14, 'triangle', .6), pico=.7)
guardar('rugido', ronco(170, 58, 1., .42, 2000, .9, .06), ronco(121, 47, 1.1, .38, 2000, .9, .06), silbido(260, 620, .8, .5, 1.5, .2), pico=.8, fuerza=.45)
guardar('grunido', ronco(82, 55, .42, .3, 1500, .8), silbido(150, 280, .35, .25, 2., .3), pico=.45, fuerza=.5)
gastar(.8, .35)
guardar('aviso', tono(420, 760, .18, 'triangle', .22), pico=.35)
guardar('esquiva', ruido(1400, .2, .22, .8, 500), pico=.3)
guardar('dano', ronco(260, 90, .25, .35, 1600, entra=.004), silbido(300, 800, .12, .6, 1.5, .2), pico=.6, fuerza=.6)
gastar(.15)
guardar('esquiva_perfecta', tono(880, 1320, .3, 'sine', .3), tono(1320, 1760, .4, 'sine', .2, .08), pico=.4)
guardar('victoria', *[tono(f, f, .35, 'triangle', .25, i * .13) for i, f in enumerate((523, 659, 784, 1046))], pico=.5)
guardar('hablar', tono(330, 390, .07, 'triangle', .3), tono(440, 400, .07, 'triangle', .25, .07), pico=.3)

# Avisos de la bestia: cada ataque se reconoce de oído. Suben de tono hasta el momento de esquivar.
guardar('aviso_zarpa', ronco(300, 1500, .38, .3, 4200, 1.6, .02), silbido(900, 3400, .4, .5, 4., .85), pico=.55, fuerza=.5)
gastar(.4)
guardar('aviso_pisoton', ronco(620, 620, .14, .5, 2600, 1.6, .006), ronco(620, 620, .14, .5, 2600, 1.6, .006, .2), ronco(70, 190, .6, .32, 1200), pico=.62, fuerza=.5)
# Parar un golpe: acero contra acero. Un toque seco y un tañido limpio, sin ruido que lo ensucie.
guardar('parada', *[tono(f, f * .998, d, 'sine', v) for f, d, v in ((1244, .5, .3), (2093, .6, .34), (3317, .45, .24), (4699, .3, .16), (6271, .18, .1))], tono(420, 180, .07, 'sine', .4), silbido(3000, 6500, .02, .5, 1.5, .1), pico=.6, fuerza=.35)
crujidos = [ruido(rng.uniform(250, 900), .07, .7, 2, 180, espera=.045 * i) for i in range(14)]
guardar('aviso_piedra', *crujidos, tono(95, 330, .75, 'triangle', .6), *[tono(980, 1100, .1, 'triangle', .35, .2 * i) for i in range(4)], pico=.68)
guardar('aviso_ya', tono(1760, 1760, .09, 'triangle', .4), tono(2637, 2637, .16, 'sine', .3, .05), pico=.5)

# El mundo: cosas que se abren, se leen, se aprenden y suenan.
guardar('cofre', *[tono(f, f, .4, 'triangle', .25, i * .08) for i, f in enumerate((523, 659, 784, 1046, 1319))], pico=.45)
guardar('pagina', ruido(2600, .12, .3, 1, 900), ruido(1500, .1, .2, 1, 600, .07), pico=.25)
guardar('aprender', *[tono(f, f, 1.1, 'sine', .22, i * .16) for i, f in enumerate((392, 523, 659, 988, 1319))], tono(196, 196, 1.8, 'triangle', .25), pico=.55)
guardar('salpicar', ruido(900, .5, .7, .7, 300), ruido(2400, .3, .3, 1, 900, .05), pico=.5)
for nombre, f in (('bronce', 220), ('plata', 523), ('hierro', 147), ('hueso', 330)):
    capas = [tono(f * k, f * k * .998, d, 'sine', v) for k, v, d in ((1, .5, 2.6), (2.01, .3, 2.0), (2.76, .22, 1.4), (5.4, .1, .7))]
    guardar('campana_' + nombre, *(capas if nombre != 'hueso' else [ruido(f * 2, .12, .8, 5), tono(f, f * .9, .5, 'triangle', .4)]), pico=.6)


rng.bit_generator.advance(1720096)  # el azar que gastaban los fondos (ahora en crear_ambiente.py), para que lo de abajo siga sonando igual


# El Que Escucha. Lleva campanillas colgadas: tintinean mientras prepara un ataque y se callan de golpe justo antes.
def tintineo(dur, cuantas, sube=1.):
    """Campanillas pequeñas y rotas. "sube": cuánto se aprietan y agudizan hacia el final."""
    capas = []
    for i in range(cuantas):
        u = i / max(1, cuantas - 1); f = rng.choice([1180, 1490, 1770, 2210]) * (1 + .25 * sube * u) * rng.uniform(.98, 1.02)
        capas += [tono(f, f * .995, .16, 'sine', .16 + .12 * u, dur * u ** (1 / (1 + .5 * sube))), tono(f * 2.7, f * 2.68, .08, 'sine', .08, dur * u ** (1 / (1 + .5 * sube)))]
    return capas


guardar('escucha_paso', ruido(110, .13, .6, 1, 50), tono(66, 36, .12, 'sine', .4), *[c * .35 for c in tintineo(.1, 3, 0)], pico=.4)
guardar('escucha_respira', ruido(320, .9, .02, 1.5, 700), ruido(620, 1.1, .3, 1.2, 180, .8), pico=.3)
guardar('escucha_zarpa', *tintineo(.42, 9), ruido(500, .5, .4, 2.5, 2600), tono(90, 210, .45, 'sawtooth', .25), pico=.6)
guardar('escucha_golpe', *tintineo(.6, 6, .3), tono(60, 260, .75, 'sawtooth', .4), ruido(240, .7, .4, 1.5, 900), pico=.62)
rascar = [ruido(rng.uniform(500, 900), .16, .7, 1.2, 220, espera=.3 * i + .1) for i in range(3)]
guardar('escucha_carga', *rascar, *tintineo(.7, 7, .2), tono(74, 62, .85, 'sawtooth', .35), pico=.62)
guardar('escucha_ya', tono(2960, 2960, .05, 'triangle', .4), tono(1480, 700, .12, 'sine', .3, .02), pico=.45)
guardar('escucha_corre', tono(130, 95, .8, 'sawtooth', .4), tono(97, 66, .9, 'sawtooth', .35), ruido(420, .8, .4, 1.2, 160), pico=.75)
guardar('escucha_ruge', tono(118, 62, 1.3, 'sawtooth', .36), tono(233, 128, 1.1, 'sawtooth', .2), tono(247, 121, 1.1, 'sawtooth', .18), ruido(900, 1.2, .45, 1.2, 300), pico=.85)
guardar('escucha_hambre', tono(70, 104, .9, 'sawtooth', .4), tono(73, 110, .9, 'sawtooth', .35), ruido(200, .9, .4, 2, 520), pico=.7)
guardar('escucha_dolor', tono(640, 980, .28, 'sawtooth', .28), tono(980, 420, .5, 'sawtooth', .3, .24), tono(1010, 440, .5, 'square', .12, .24), ruido(1500, .6, .4, 1.5, 500), pico=.75)
guardar('escucha_fin', tono(210, 48, 1.9, 'sawtooth', .34), tono(203, 44, 2., 'sawtooth', .3), ruido(700, 1.5, .35, 1.2, 120), *[np.concatenate([np.zeros(int(1.2 * F)), c]) for c in tintineo(.9, 8, -.4)], pico=.8)

# La Reina Sin Vida: voz de mujer lejana, cristal y viento.
def voz(notas, dur, vol=.3, vibra=5.5, hondo=.012, aire=.12):
    """Un «aaah» sostenido: varias voces casi iguales que pasan por dos resonancias. notas = [(segundo, Hz)...]"""
    n = int(dur * F); t = np.arange(n) / F; f = np.exp(np.interp(t, [a for a, _ in notas], np.log([b for _, b in notas]))); s = np.zeros(n)
    for d in (.994, 1., 1.007): s += 2 * (np.cumsum(f * d * (1 + hondo * np.sin(2 * np.pi * vibra * t + d * 40))) / F % 1) - 1
    s += rng.uniform(-1, 1, n) * aire * 3; r = np.zeros(n)
    for c_, q, g in ((820, 7, 1.), (1250, 9, .6), (2900, 9, .25)):
        w = 2 * np.pi * c_ / F; a = np.sin(w) / (2 * q); r += g * lfilter([a / (1 + a), 0, -a / (1 + a)], [1, -2 * np.cos(w) / (1 + a), (1 - a) / (1 + a)], s)
    return r * np.minimum(1, t / (dur * .15)) * np.minimum(1, (dur - t) / (dur * .4)) * vol


guardar('reina_canta', voz([(0, 220), (.7, 262), (1.2, 247), (1.8, 196), (2.6, 220)], 2.6, .4, 5, .01), pico=.3)
guardar('reina_va', ruido(2400, .4, .5, 1.5, 500), voz([(0, 520), (.4, 300)], .4, .25), pico=.45)
guardar('reina_viene', ruido(500, .35, .5, 1.5, 2600), *[tono(f, f * 1.02, .4, 'sine', .15, .05 * i) for i, f in enumerate((1244, 1480, 1865))], pico=.5)
guardar('reina_ya', tono(2489, 2489, .08, 'triangle', .4), tono(3729, 3729, .16, 'sine', .28, .04), pico=.5)
guardar('reina_llama_manos', voz([(0, 150), (.8, 104)], .9, .5, 7, .02), *[ruido(rng.uniform(250, 700), .06, .6, 2, 160, espera=.06 * i) for i in range(12)], pico=.6)
guardar('reina_mano', ruido(420, .16, .8, 1, 130), tono(150, 60, .16, 'triangle', .5), *[ruido(1500, .03, .4, 3, 700, espera=.02 * i) for i in range(4)], pico=.6)
guardar('reina_aire', ruido(300, 1., .05, 2, 2600) * np.linspace(.2, 6, int(1. * F)), voz([(0, 330), (1., 520)], 1., .12), pico=.5)
guardar('reina_lamento', voz([(0, 460), (.12, 880), (.7, 830), (1.3, 440)], 1.4, .6, 8, .03, .3), voz([(0, 470), (.12, 932), (.7, 870), (1.3, 420)], 1.4, .4, 9, .03, .3), pico=.85)
guardar('reina_rie', *[np.concatenate([np.zeros(int(.17 * i * F)), voz([(0, 560 - 38 * i), (.15, 400 - 28 * i)], .16, .5, 9, .02, .3)]) for i in range(7)], pico=.7)
guardar('reina_dolor', voz([(0, 700), (.1, 990), (.6, 420)], .7, .5, 11, .05, .3), pico=.65)
guardar('reina_fin', voz([(0, 392), (.8, 440), (1.6, 330), (3.2, 262)], 3.4, .5, 5, .01), voz([(0, 294), (1.6, 262), (3.2, 196)], 3.4, .3, 5, .01), pico=.6)
guardar('llama_golpe', ruido(1800, .22, .5, .8, 600), ruido(300, .12, .5, 1, 120), pico=.5)
guardar('llama_apaga', ruido(5200, .9, .5, .7, 1400), tono(330, 120, .5, 'sine', .3), pico=.6)
guardar('llama_prende', ruido(300, .5, .7, .8, 1600), tono(90, 180, .4, 'sawtooth', .2), pico=.7)
guardar('alma_muere', tono(1244, 1865, .22, 'sine', .3), tono(1865, 2489, .3, 'sine', .2, .06), ruido(2600, .2, .2), pico=.42)
# El Caballero del Espejo: metal y cristal
guardar('caballero_paso', ruido(900, .05, .5, 1.5, 300), tono(140, 70, .1, 'triangle', .4), tono(1730, 1700, .07, 'sine', .12, .01), pico=.4)
guardar('caballero_alza', tono(233, 466, .55, 'triangle', .12), tono(1180, 1960, .5, 'sine', .16), ruido(1800, .5, .05, 4, 5200), pico=.45)
guardar('caballero_tiembla', *[tono(rng.uniform(1900, 3400), 1800, .05, 'triangle', .22, .045 * i) for i in range(17)], tono(98, 196, .8, 'sawtooth', .12), pico=.5)
guardar('caballero_ya', tono(3136, 3136, .07, 'triangle', .4), tono(4186, 4186, .2, 'sine', .3, .03), pico=.55)
guardar('caballero_estocada', ruido(3400, .3, .7, 1.2, 700), tono(880, 220, .22, 'sawtooth', .16), pico=.7)
guardar('caballero_rebota', *[tono(f, f, d, 'sine', .22) for f, d in ((1567, .6), (2349, .45), (3520, .3), (4699, .2))], ruido(5200, .06, .4), pico=.6)
guardar('suelo_cruje', *[ruido(rng.uniform(500, 1500), .04, .6, 3, 300, espera=.05 * i + rng.uniform(0, .03)) for i in range(6)], pico=.5)
guardar('suelo_cede', ruido(700, .9, .9, .8, 90), tono(80, 32, .7, 'sawtooth', .4), *[ruido(rng.uniform(300, 1200), .07, .6, 2, 160, espera=.07 * i) for i in range(9)], pico=.85)
guardar('caballero_cae', *[tono(f, f * .97, .5, 'triangle', .2, .012 * i) for i, f in enumerate((311, 466, 740, 1175, 1865))], ruido(1500, .25, .7, 1, 300), pico=.75)
guardar('armadura_desarma', *[tono(f := rng.uniform(260, 2300), f * .95, rng.uniform(.12, .4), 'triangle', .3, .07 * i + rng.uniform(0, .06)) for i in range(22)], *[ruido(rng.uniform(800, 3000), .06, .5, 2, 400, espera=.075 * i) for i in range(20)], pico=.8)
# Talar y picar. Cuanto más fino el mineral, más limpio y agudo suena.
guardar('hacha', ruido(420, .09, .9, 1.6, 170), tono(210, 85, .13, 'triangle', .6), ruido(1700, .04, .35, 2, 700), pico=.6)
guardar('pico', tono(1180, 1080, .16, 'triangle', .3), ruido(2100, .05, .6, 1.5, 700), tono(260, 110, .07, 'triangle', .4), pico=.5)
guardar('pico_fino', *[tono(f, f * .995, d, 'sine', v) for f, d, v in ((1760, .5, .3), (2794, .4, .22), (4435, .25, .12))], ruido(3000, .04, .4, 1.5, 1200), pico=.45)
guardar('arbol_cae', *[ruido(rng.uniform(260, 900), .06, .5, 3, 160, espera=.09 * i ** .85 + rng.uniform(0, .03)) for i in range(11)], ruido(500, .5, .5, .6, 1600, .35), ruido(150, .45, 1.2, .7, 50, .85), tono(85, 34, .4, 'sine', .8, .85), pico=.85)

# Ataques a Robleda. La campana de alarma no se parece a las cuatro del claro: aguda, rota y muy seguida.
def rebato(golpes, cada, largo):
    r = []
    for i in range(golpes):
        for f, v in ((587, .5), (933, .34), (1410, .26), (1873, .16), (2960, .1)):
            r.append(tono(f, f * .997, largo, 'sine', v * .5, i * cada))
        r.append(ruido(2600, .03, .5, 1.5, 900, i * cada))
    return r


def lejos(capas, corte, eco):
    """Lo que queda de un sonido al llegar de lejos: sin agudos y con ecos."""
    n = max(map(len, capas)) + int(1.2 * F); s = np.zeros(n)
    for c in capas:
        for k, (t, v) in enumerate(eco): j = int(t * F); s[j:j + len(c)] += c[:n - j] * v
    a = np.exp(-2 * np.pi * corte / F)
    for _ in range(2): s = lfilter([1 - a], [1, -a], s)
    return s


guardar('rebato', *rebato(9, .3, .9), pico=.6)
guardar('rebato_lejos', lejos(rebato(9, .3, .9), 900, ((0, 1), (.19, .5), (.43, .35), (.8, .2))), pico=.42, fuerza=.6)
guardar('eco_sordo', lejos([ruido(90, .5, 1.2, .8, 40, espera=.55 * i) for i in range(3)] + rebato(5, .3, .5), 140, ((0, 1), (.27, .6), (.6, .4), (1., .25))), pico=.6, fuerza=.6)
# El Ladrón
guardar('ladron_rie', *[np.concatenate([np.zeros(int(.11 * i * F)), voz([(0, 250 + 34 * (i % 3)), (.09, 170)], .1, .5, 14, .05, .4)]) for i in range(8)], pico=.6)
guardar('ladron_saca', *[tono(f, f * 1.25, .22, 'triangle', .22, .11 * i) for i, f in enumerate((1318, 1046, 1568, 880))], *[ruido(4200, .1, .4, 2, 6500, espera=.11 * i) for i in range(4)], pico=.55)
guardar('ladron_dedos', *[ruido(rng.uniform(1600, 2600), .025, .6, 4, 900, espera=.07 * i) for i in range(8)], voz([(0, 140), (.6, 210)], .6, .25, 9, .03, .3), pico=.45)
guardar('ladron_ya', tono(1975, 1975, .06, 'triangle', .4), tono(2637, 2637, .16, 'sine', .3, .03), pico=.5)
guardar('ladron_coge', ruido(2600, .1, .6, 1.5, 700), *[tono(f, f, .18, 'sine', .2, .05 + .035 * i) for i, f in enumerate((2093, 2637, 3136))], pico=.6)
guardar('ladron_duele', voz([(0, 420), (.06, 300), (.22, 190)], .24, .6, 12, .06, .4), pico=.6)
guardar('ladron_cae', *[tono(f := rng.uniform(1500, 4200), f * .98, rng.uniform(.1, .3), 'sine', .25, .05 * i + rng.uniform(0, .04)) for i in range(18)], ruido(260, .3, .8, 1, 80), pico=.75)
guardar('cascabel', *[tono(f, f, .35, 'sine', .25, .0) for f in (3520, 5274, 7040)], *[tono(f, f, .25, 'sine', .18, .13) for f in (3520, 5588)], pico=.4)

# Las voces de las Salas Calladas: cinco notas que se distinguen bien.
for i, f in enumerate((262, 330, 392, 523, 659)):
    guardar('nota_%d' % i, *[tono(f * k, f * k * .999, d, 'sine', v) for k, v, d in ((1, .5, 1.3), (2, .22, .9), (3.01, .12, .6), (5.02, .05, .3))], pico=.55)

# El salto: tela y aire al subir, tierra al caer. El segundo hace sonar el aire como una campana pequeña.
guardar('salto', silbido(260, 760, .2, .8, 1.6, .35), pico=.2, fuerza=.5)
guardar('cae', silbido(120, 240, .14, .9, 1.2, .1), tono(96, 48, .12, 'sine', .5), pico=.32, fuerza=.5)
guardar('salto_doble', silbido(420, 1500, .26, .5, 2.5, .4), *[c * np.minimum(1, np.arange(len(c)) / (.008 * F)) for c in (tono(784, 782, .8, 'sine', .3), tono(1572, 1566, .5, 'sine', .14), tono(2360, 2350, .3, 'sine', .07))], pico=.36, fuerza=.5)
