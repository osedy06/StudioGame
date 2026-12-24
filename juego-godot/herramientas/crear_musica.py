"""Crea la música del juego: una pieza por territorio, otra para la noche y otra para cada jefe.
Todas las melodías son originales, escritas aquí. Suenan con los instrumentos de FluidR3 GM (Frank Wen, licencia MIT).
Uso: apt install fluidsynth fluid-soundfont-gm ffmpeg; python3 juego-godot/herramientas/crear_musica.py [pieza...]
Las de territorio tienen final (el juego deja un silencio después); las de pelea dan la vuelta sin costura."""
import os, struct, subprocess, sys, tempfile, wave
from concurrent.futures import ThreadPoolExecutor
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SF2 = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
F = 44100
ESCALAS = {'mayor': (0, 2, 4, 5, 7, 9, 11), 'menor': (0, 2, 3, 5, 7, 8, 10), 'dorio': (0, 2, 3, 5, 7, 9, 10), 'frigio': (0, 1, 3, 5, 7, 8, 10),
    'lidio': (0, 2, 4, 6, 7, 9, 11), 'mixo': (0, 2, 4, 5, 7, 9, 10), 'armonica': (0, 2, 3, 5, 7, 8, 11)}
PIANO, CLAVE, CELESTA, CAJITA, VIBRA, MARIMBA, TUBOS, ORGANO, ACORDEON, GUITARRA = 0, 6, 8, 10, 11, 12, 14, 19, 21, 24
VIOLIN, CELLO, CONTRABAJO, TREMOLO, PIZZ, ARPA, TIMBAL, CUERDAS, LENTAS, CORO, UUH = 40, 42, 43, 44, 45, 46, 47, 48, 49, 52, 53
TROMBON, TROMPA, METAL, OBOE, INGLES, FAGOT, CLARINETE, FLAUTA, DULCE, OCARINA, KALIMBA, TAIKO, BATERIA = 57, 60, 61, 68, 69, 70, 71, 73, 74, 79, 108, 116, -1


def leer(texto):
    """«4:1 5:.5 r:1 | ...»: grado de la escala y cuántos tiempos dura. «r» es silencio; «+» sube medio tono."""
    s, t = [], 0.
    for x in texto.replace('|', ' ').split():
        g, d = x.split(':'); d = float(d)
        if g != 'r': s.append((t, d, int(g.rstrip('+')), g.count('+')))
        t += d
    return s, t


class Pieza:
    def __init__(s, nombre, tono, escala, pulso, compas, gira=False):
        s.nombre, s.tono, s.escala, s.pulso, s.compas, s.gira = nombre, tono, ESCALAS[escala], pulso, compas, gira
        s.pistas, s.rng, s.fin = [], np.random.default_rng(sum(map(ord, nombre))), 0.

    def alto(s, grado, octava=0): return s.tono + 12 * octava + 12 * (grado // 7) + s.escala[grado % 7]

    def pista(s, instrumento, vol=90, lado=64, sala=60):
        p = dict(i=instrumento, vol=vol, lado=lado, sala=sala, n=[]); s.pistas.append(p); return p

    def nota(s, p, t, d, alto, fuerza=80, suelto=.012):
        if alto < 0 or alto > 127: raise ValueError((s.nombre, alto))
        t0 = max(0, t + s.rng.normal(0, suelto)); p['n'].append((t0, max(.08, d), int(alto), int(np.clip(fuerza + s.rng.normal(0, 4), 12, 125)))); s.fin = max(s.fin, t + d)

    def canta(s, p, texto, compas, octava=0, fuerza=82, liga=.96, espejo=None, traspone=0):
        """Una melodía desde un compás. "espejo": da la vuelta a los intervalos alrededor de ese grado."""
        for t, d, g, a in leer(texto)[0]:
            if espejo is not None: g = 2 * espejo - g
            acento = 7 if t % s.compas == 0 else 0
            s.nota(p, compas * s.compas + t, d * liga, s.alto(g, octava) + a + traspone, fuerza + acento)

    def acorde(s, raiz, centro, voces=3, traspone=0):
        """Las notas del acorde de esa raíz, puestas cerca de "centro" para que las voces se muevan poco."""
        r = sorted((centro + (s.alto(raiz + 2 * k) + traspone - centro + 6) % 12 - 6) for k in range(voces)); return r

    def colchon(s, p, acordes, compas, centro, fuerza=55, voces=3, traspone=0):
        for i, a in enumerate(acordes):
            if a is not None:
                for n in s.acorde(a, centro, voces, traspone): s.nota(p, (compas + i) * s.compas, s.compas * 1.02, n, fuerza, .02)

    def rasgueo(s, p, acordes, compas, centro, dibujo, paso, fuerza=62, dura=1.6, traspone=0):
        """Arpegio: "dibujo" son las voces que se tocan, una cada "paso"; None calla."""
        for i, a in enumerate(acordes):
            if a is None: continue
            v = s.acorde(a, centro, 3, traspone); v = v + [x + 12 for x in v]
            for k, j in enumerate(dibujo):
                if j is not None: s.nota(p, (compas + i) * s.compas + k * paso, paso * dura, v[j], fuerza + (8 if k == 0 else 0))

    def bajo(s, p, acordes, compas, octava, golpes, fuerza=78, traspone=0):
        """golpes = [(tiempo, cuánto, 0 la raíz | 4 la quinta | 7 la octava)...]"""
        for i, a in enumerate(acordes):
            if a is None: continue
            r = a if a < 4 else a - 7
            for t, d, g in golpes: s.nota(p, (compas + i) * s.compas + t, d, s.alto(r + g, octava) + traspone, fuerza)

    def golpes(s, p, desde, hasta, dibujo, fuerza=70):
        """dibujo = [(tiempo, nota, cuánto fuerte de 0 a 1)...] en cada compás."""
        for c in range(desde, hasta):
            for t, n, k in dibujo: s.nota(p, c * s.compas + t, .3, n, fuerza * k, .006)

    # ---- a fichero ----
    def midi(s, vueltas=1):
        q = 480; trozos = []
        def var(n):
            b = [n & 127]; n >>= 7
            while n: b.append(n & 127 | 128); n >>= 7
            return bytes(reversed(b))
        canales = iter([c for c in range(16) if c != 9])
        cab = b'\0\xff\x51\x03' + struct.pack('>I', int(60e6 / s.pulso))[1:] + b'\0\xff\x2f\0'
        trozos.append(cab)
        largo = s.compases * s.compas
        for p in s.pistas:
            c = 9 if p['i'] < 0 else next(canales); ev = []
            for v in range(vueltas):
                for t, d, n, f in p['n']:
                    a = int((t + v * largo) * q); ev += [(a, 1, bytes([0x90 | c, n, f])), (a + max(20, int(d * q)), 0, bytes([0x80 | c, n, 0]))]
            ev.sort(key=lambda e: e[:2]); o = b'' if c == 9 else b'\0' + bytes([0xC0 | c, p['i']])
            for k, x in ((7, p['vol']), (10, p['lado']), (91, p['sala']), (93, 8)): o += b'\0' + bytes([0xB0 | c, k, x])
            ya = 0
            for t, _, b in ev: o += var(t - ya) + b; ya = t
            trozos.append(o + b'\0\xff\x2f\0')
        return b'MThd' + struct.pack('>IHHH', 6, 1, len(trozos), q) + b''.join(b'MTrk' + struct.pack('>I', len(x)) + x for x in trozos)

    def guardar(s, sala=(.72, .3, .6)):
        s.compases = int(np.ceil(s.fin / s.compas - .1)); seg = s.compases * s.compas * 60 / s.pulso
        with tempfile.TemporaryDirectory() as d:
            m, w = d + '/a.mid', d + '/a.wav'; open(m, 'wb').write(s.midi(2 if s.gira else 1))
            subprocess.run(['fluidsynth', '-ni', '-q', '-g', '.5', '-r', str(F), '-R', '1', '-C', '1', '-o', f'synth.reverb.room-size={sala[0]}', '-o', f'synth.reverb.damp={sala[1]}',
                '-o', f'synth.reverb.level={sala[2]}', '-o', 'synth.polyphony=512', '-F', w, SF2, m], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            with wave.open(w) as f: x = np.frombuffer(f.readframes(f.getnframes()), '<i2').reshape(-1, 2).astype(np.float32) / 32768
            if s.gira: # la segunda vuelta ya lleva la cola de la primera: por eso no se nota la costura
                n = int(round(seg * F)); x = x[n:2 * n].copy()
            else:
                x = x[:int((seg + 5) * F)].copy(); k = min(len(x), 4 * F); x[-k:] *= np.linspace(1, 0, k)[:, None] ** 1.5
            rms = np.sqrt((x ** 2).mean()); x *= min(.1 / rms, .8 / abs(x).max())
            sal = os.path.join(RAIZ, 'musica', s.nombre + '.ogg')
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(F), '-ac', '2', '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '3.5', sal], input=x.astype('<f4').tobytes(), check=True)
        print('%-16s %5.1f s  pico %.2f  %4d KB  consonancia %.0f %%' % (s.nombre, len(x) / F, abs(x).max(), os.path.getsize(sal) // 1024, 100 * s.consonancia()))

    def consonancia(s):
        """Cuántas notas que empiezan en el primer tiempo del compás caben con lo que suena debajo (sin semitonos pisados)."""
        n = [(t, d, a) for p in s.pistas if p['i'] not in (BATERIA, TAIKO) for t, d, a, _ in p['n']]; bien = tot = 0
        for c in range(s.compases):
            t = c * s.compas + .1; suena = {a % 12 for x, d, a in n if x <= t < x + d}
            if len(suena) > 1: tot += 1; bien += not any((a + 1) % 12 in suena for a in suena)
        return bien / max(1, tot)


# La melodía del reino: es la de la portada y vuelve escondida en casi todos los territorios. Nada es lo que parece.
REINO_A = '0:1 4:1.5 3:.5 | 2:2 1:1 | 2:1 3:1 4:1 | 1:3 | 0:1 4:1.5 5:.5 | 6:1 5:1 4:1 | 3:1 2:1 1:1 | 0:3'
REINO_A_AC = [0, 5, 2, 6, 0, 2, 6, 0]
REINO_B = '7:2 6:1 | 5:1 4:2 | 5:1 6:1 5:1 | 4:3 | 3:1 4:1 5:1 | 4:1.5 3:.5 2:1 | 1:1 2:1 -1:1 | 0:3'
REINO_B_AC = [0, 3, 3, 4, 3, 0, 6, 0]


def titulo():
    m = Pieza('titulo', 62, 'menor', 80, 3); ac = REINO_A_AC + REINO_B_AC
    arpa, cu, vc, ob, co, fl = m.pista(ARPA, 88, 44, 75), m.pista(LENTAS, 66, 70, 80), m.pista(CELLO, 92, 78, 70), m.pista(OBOE, 84, 54, 75), m.pista(CORO, 46, 64, 95), m.pista(FLAUTA, 76, 48, 80)
    m.rasgueo(arpa, [0, 5, 0, 6], 0, 62, (0, 1, 2, 3, 2, 1), .5); m.rasgueo(arpa, ac * 2, 4, 62, (0, 1, 2, 3, 2, 1), .5, 58)
    m.canta(ob, REINO_A, 4); m.canta(vc, REINO_B, 12, -1, 84)
    m.colchon(cu, REINO_B_AC + ac, 12, 60, 50); m.colchon(co, ac, 20, 65, 42)
    m.canta(vc, REINO_A, 20, -1, 78); m.canta(fl, REINO_A, 20, 1, 70); m.canta(ob, REINO_B, 28, 0, 84); m.canta(fl, REINO_B, 28, 1, 62)
    m.rasgueo(arpa, [0], 36, 62, (0, 1, 2, 3, 4, 5), .5, 50, 4); m.colchon(cu, [0], 36, 60, 40); return m


def robleda():
    m = Pieza('robleda', 67, 'mayor', 126, 3)
    A = '2:1 4:1 7:1 | 6:1 5:1 4:1 | 5:1.5 4:.5 3:1 | 4:3 | 2:1 4:1 7:1 | 8:1 7:1 5:1 | 4:1 3:1 1:1 | 0:2 r:1'; AA = [0, 4, 3, 0, 0, 5, 4, 0]
    B = '5:1 5:.5 6:.5 7:1 | 4:2 2:1 | 3:1 3:.5 4:.5 5:1 | 1:2 r:1 | 5:1 6:1 7:1 | 9:1.5 8:.5 7:1 | 6:1 4:1 5:1 | 4:3'; BA = [5, 0, 3, 4, 3, 0, 4, 4]
    fl, gu, ba, ac, ta, cu, cl = m.pista(FLAUTA, 88, 50), m.pista(GUITARRA, 92, 76, 45), m.pista(PIZZ, 88, 60, 45), m.pista(ACORDEON, 58, 84, 55), m.pista(BATERIA, 60, 64, 50), m.pista(CUERDAS, 50, 64, 70), m.pista(CLARINETE, 74, 78)
    ar = AA + AA + BA + AA + BA + AA
    m.rasgueo(gu, [0, 4, 3, 4], 0, 62, (0, 2, 1, 3, 2, 1), .5, 64); m.rasgueo(gu, ar, 4, 62, (0, 2, 1, 3, 2, 1), .5, 60)
    m.bajo(ba, [0, 4, 3, 4] + ar, 0, -2, [(0, .8, 0), (1, .5, 4), (2, .5, 4)], 72)
    m.canta(fl, A, 4, 0); m.canta(cl, A, 12, 0, 74); m.canta(fl, B, 20, 0); m.canta(fl, A, 28, 0, 88); m.canta(cl, A, 28, -1, 62)
    m.canta(ac, B, 36, 0, 78); m.canta(fl, A, 44, 1, 70); m.canta(cl, A, 44, 0, 70)
    m.colchon(cu, ar[16:], 20, 59, 44); m.golpes(ta, 12, 52, [(0, 54, .7), (1, 54, .4), (2, 54, .5), (2.5, 54, .3)], 62)
    m.rasgueo(gu, [0], 52, 62, (0, 1, 2, 3, 4, 5), .25, 60, 6); m.bajo(ba, [0], 52, -2, [(0, 2, 0)], 70); return m


def robleda_noche():
    m = Pieza('robleda_noche', 62, 'mayor', 72, 3); aa = [0, 5, 0, 4, 0, 4, 4, 0]; ac = aa + [0, 3, 3, 4, 3, 0, 4, 0]  # en mayor: la misma, sonriendo
    ca, ar, cu, cl = m.pista(CAJITA, 88, 58, 85), m.pista(ARPA, 70, 76, 75), m.pista(LENTAS, 44, 60, 90), m.pista(CLARINETE, 70, 48, 80)
    m.rasgueo(ar, [0, None], 0, 62, (0, 2, 3, None, None, None), .5, 50, 4); m.canta(ca, REINO_A, 2, 1, 66)
    m.rasgueo(ar, ac, 2, 58, (0, None, 2, None, 3, None), .5, 48, 3); m.colchon(cu, ac, 2, 57, 38)
    m.canta(cl, REINO_B, 10, 0, 62); m.canta(ca, REINO_A, 20, 1, 60); m.rasgueo(ar, aa, 20, 58, (0, None, 2, None, 3, None), .5, 44, 3)
    m.rasgueo(ar, [0], 28, 62, (0, 1, 2, 3, 4, None), .5, 40, 5); return m


BOSQUE_A = '0:1.5 2:1 3:.5 | 4:2 6:1 | 5:1.5 4:1 2:.5 | 3:3 | 4:1.5 3:1 2:.5 | 1:2 -1:1 | 0:1 1:.5 2:1 1:.5 | 0:3'
BOSQUE_AA = [0, 0, 2, 3, 0, 6, 6, 0]
BOSQUE_B = '7:1.5 6:1 4:.5 | 5:3 | 6:1.5 5:1 3:.5 | 4:3 | 3:1 4:.5 5:1 3:.5 | 4:2 2:1 | 1:1.5 3:1 1:.5 | 0:3'
BOSQUE_BA = [0, 3, 6, 4, 3, 0, 6, 0]


def bosque():
    m = Pieza('bosque', 62, 'dorio', 92, 3)
    ob, cl, ar, pz, cu, tu, tr = m.pista(OBOE, 82, 46, 75), m.pista(CLARINETE, 80, 80, 75), m.pista(ARPA, 80, 72, 65), m.pista(PIZZ, 80, 56, 60), m.pista(LENTAS, 58, 64, 80), m.pista(TUBOS, 44, 30, 110), m.pista(TROMPA, 60, 90, 90)
    dib = (0, 2, 3, 4, 3, 2); ac = BOSQUE_AA * 2 + BOSQUE_BA + BOSQUE_AA + BOSQUE_BA
    m.rasgueo(ar, [0, 3, 0, 3], 0, 58, dib, .5, 52); m.rasgueo(ar, ac, 4, 58, dib, .5, 52)
    m.bajo(pz, ac[8:], 12, -2, [(0, .6, 0), (1.5, .6, 4)], 68)
    m.canta(ob, BOSQUE_A, 4); m.canta(cl, BOSQUE_A, 12); m.canta(ob, BOSQUE_B, 20); m.canta(tr, '0:3 | 3:3 | 6:3 | 4:3 | 3:3 | 2:3 | 1:3 | 0:3', 20, -1, 58)
    m.canta(cl, BOSQUE_A, 28, 0, 84); m.canta(ob, BOSQUE_A, 28, 1, 58); m.canta(ob, BOSQUE_B, 36, 0, 78); m.canta(cl, '4:3 | 3:3 | 3:3 | 1:3 | 0:3 | 0:3 | -1:3 | 0:3', 36, 0, 62)
    m.colchon(cu, ac[8:], 12, 57, 42)
    for c in (0, 12, 20, 28, 36): m.nota(tu, c * 3, 3, 74, 46)
    m.colchon(cu, [0], 44, 57, 36); m.rasgueo(ar, [0], 44, 58, (0, 1, 2, 3, 4, 5), .5, 46, 5); return m


def bosque_noche():
    m = Pieza('bosque_noche', 57, 'menor', 60, 3)
    oc, cu, ar, vc, ce = m.pista(OCARINA, 66, 52, 100), m.pista(LENTAS, 52, 70, 90), m.pista(ARPA, 66, 40, 85), m.pista(CELLO, 74, 82, 80), m.pista(CELESTA, 52, 92, 100)
    ac = [0, 0, 2, 3, 0, 6, 6, 0]
    m.colchon(cu, [0, 5], 0, 57, 38); m.canta(oc, BOSQUE_A, 2, 1, 62); m.colchon(cu, ac, 2, 57, 40); m.rasgueo(ar, ac, 2, 57, (0, None, None, 2, None, 3), .5, 42, 3)
    m.canta(vc, BOSQUE_B, 12, 0, 66); m.colchon(cu, BOSQUE_BA, 12, 57, 40)
    for c, g in ((13, 9), (15, 8), (17, 11), (19, 7)): m.canta(ce, 'r:1 %d:.5 %d:1.5' % (g, g - 2), c, 1, 46)
    m.colchon(cu, [0], 20, 57, 34); return m


def cripta():
    m = Pieza('cripta', 57, 'frigio', 56, 4)
    co, uh, ce, vc, cb, tu = m.pista(CORO, 62, 56, 115), m.pista(UUH, 54, 76, 115), m.pista(CELESTA, 66, 90, 115), m.pista(CELLO, 78, 44, 95), m.pista(CONTRABAJO, 74, 64, 80), m.pista(TUBOS, 40, 20, 120)
    ac = [0, 1, 6, 0, 3, 1, 6, 0]
    m.colchon(co, ac, 0, 57, 44); m.canta(vc, '0:3 1:1 | 3:2 1:2 | -1:3 1:1 | 0:4 | 3:3 4:1 | 5:2 3:2 | 1:1 -1:3 | 0:4', 0, -1, 64)
    # la canción que ella canta, a lo lejos
    m.canta(uh, '7:2 9:2 | 8:2 6:2 | 8:1 6:3 | 7:4 | 10:2 9:2 | 8:3 7:1 | 6:4 | 7:4', 8, 0, 54); m.colchon(co, [0, 1, 6, 0, 3, 1, 6, 0], 8, 55, 36)
    m.bajo(cb, ac, 8, -2, [(0, 3.6, 0)], 56)
    for c, t in ((1, '11:.5 8:.5 r:3'), (3, 'r:2 9:.5 7:1.5'), (6, '8:.5 6:2'), (9, 'r:3 11:.5 8:.5'), (12, '10:.5 7:2'), (15, '9:.5 7:3')): m.canta(ce, t, c, 1, 44)
    for c in (0, 8): m.nota(tu, c * 4, 4, 57, 40)
    m.colchon(co, [0], 16, 57, 32); return m


MINA = '0:1 2:.5 4:.5 3:1 1:1 | 2:1.5 0:.5 -1:1 0:1 | 4:1 3:.5 2:.5 5:1 4:1 | 3:1 2:1 1:2 | 0:1 4:.5 6:.5 5:1 3:1 | 4:1.5 2:.5 1:1 2:1 | 3:1 1:.5 -1:.5 1:2 | 0:4'
MINA_A = [0, 0, 2, 6, 0, 2, 6, 0]


def mina():
    m = Pieza('mina', 54, 'menor', 76, 4)
    vi, vo, ma, cu, ti, pz = m.pista(VIBRA, 86, 24, 95), m.pista(VIBRA, 74, 104, 105), m.pista(MARIMBA, 74, 60, 80), m.pista(LENTAS, 50, 64, 85), m.pista(TIMBAL, 62, 64, 95), m.pista(PIZZ, 70, 70, 80)
    m.rasgueo(ma, MINA_A * 3, 2, 54, (0, None, 2, None, 3, None, 2, None), .5, 46, 1); m.rasgueo(ma, [0, 0], 0, 54, (0, None, 2, None, 3, None, 2, None), .5, 42, 1)
    m.canta(vi, MINA, 2, 1, 70)
    m.canta(vi, MINA, 10, 1, 72); m.canta(vo, 'r:2 ' + MINA, 10, 1, 46)                 # el eco
    m.canta(vi, MINA, 18, 1, 72); m.canta(vo, '4:4 | 2:4 | 4:4 | 1:4 | 2:4 | 4:4 | 3:4 | 4:4', 18, 1, 58)
    m.colchon(cu, MINA_A * 2, 10, 54, 40); m.bajo(pz, MINA_A * 2, 10, -1, [(0, .8, 0), (2.5, .5, 4)], 58)
    for c in (0, 9, 17): m.nota(ti, c * 4 + 2, 2, 42, 44)
    m.colchon(cu, [0], 26, 54, 34); m.nota(vi, 26 * 4, 4, 66, 50); return m


def pantano():
    m = Pieza('pantano', 59, 'frigio', 88, 5)
    fg, ka, pz, cl, cu, mb = m.pista(FAGOT, 92, 48, 60), m.pista(KALIMBA, 80, 88, 70), m.pista(PIZZ, 84, 64, 50), m.pista(CLARINETE, 74, 76, 70), m.pista(TREMOLO, 40, 60, 80), m.pista(BATERIA, 46, 64, 70)
    A = '0:1.5 1:.5 0:1 -3:2 | 0:1.5 2:.5 1:1 0:2 | 3:1.5 2:.5 1:1 3:1 1:1 | 0:3 r:2 | 4:1.5 3:.5 4:1 2:2 | 3:1.5 1:.5 2:1 0:2 | 1:1 0:1 -1:1 1:2 | 0:4 r:1'; AA = [0, 0, 1, 0, 0, 3, 6, 0]
    B = '7:1 4:1 5:1 4:2 | 3:1 5:1 4:1 3:2 | 2:1 4:1 3:1 1:2 | 0:5 | 5:1 3:1 5:1 8:2 | 7:1 4:1 5:1 4:2 | 3:1 1:1 -1:1 1:2 | 0:4 r:1'; BA = [0, 3, 6, 0, 1, 0, 6, 0]
    ac = [0, 0] + AA + AA + BA + AA
    m.bajo(pz, ac, 0, -2, [(0, .7, 0), (1.5, .4, 4), (3, .7, 7), (4, .4, 4)], 66); m.rasgueo(ka, ac[10:], 10, 66, (0, None, 3, None, 2, None, 4, None, 3, None), .5, 52, 1)
    m.canta(fg, A, 2, -1, 84); m.canta(fg, A, 10, -1, 80); m.canta(cl, B, 18, 0, 74); m.canta(fg, A, 26, -1, 84); m.canta(cl, A, 26, 0, 58)
    m.colchon(cu, BA + AA, 18, 57, 34); m.golpes(mb, 10, 34, [(0, 77, .9), (3, 76, .6), (4.5, 77, .4)], 50)
    m.nota(fg, 34 * 5, 4, 35, 60); m.bajo(pz, [0], 34, -2, [(0, 2, 0)], 60); return m


def hondo():
    m = Pieza('hondo', 50, 'menor', 46, 4)
    cu, vc, pi, uh, vi = m.pista(LENTAS, 62, 60, 110), m.pista(CELLO, 80, 80, 100), m.pista(PIANO, 66, 40, 115), m.pista(UUH, 46, 64, 120), m.pista(VIBRA, 54, 96, 120)
    ac = [0, 5, 3, 0, 5, 2, 6, 0]
    m.colchon(cu, ac, 0, 50, 46); m.canta(vc, 'r:4 | 5:3 6:1 | 3:4 | r:4 | 2:2 5:2 | 6:3 4:1 | 3:2 1:2 | 0:4', 0, 0, 62)
    for c, t in ((0, '-7:2 r:2'), (3, 'r:1 11:1 9:2'), (7, 'r:2 7:2'), (9, '12:1 9:3'), (11, '8:4')): m.canta(pi, t, c, 0, 46)
    m.colchon(uh, [0, 5, 3, 4, 0], 8, 62, 38); m.colchon(cu, [0, 5, 3, 4, 0], 8, 50, 42); m.canta(vi, '7:2 r:2 | r:2 9:2 | 7:4 | r:1 8:3 | 7:4', 8, 1, 40); return m


def jardin():
    m = Pieza('jardin', 64, 'armonica', 108, 3)
    cv, v1, vc, pz, fl = m.pista(CLAVE, 78, 76, 55), m.pista(VIOLIN, 64, 44, 75), m.pista(CELLO, 72, 84, 65), m.pista(PIZZ, 70, 60, 55), m.pista(DULCE, 74, 52, 75)
    A = '4:1 7:1 6:1 | 7:1.5 6:.5 5:1 | 4:1 3:1 2:1 | 1:3 | 2:1 5:1 4:1 | 3:1.5 2:.5 1:1 | 2:1 1:1 -1:1 | 0:3'; AA = [0, 3, 0, 4, 5, 3, 4, 0]
    # el mismo paseo cuatro veces, cada una en otro tono: crees que has vuelto al principio y no
    for i, (tr, quien) in enumerate(((0, fl), (3, v1), (6, fl), (-3, v1), (0, fl))):
        c = 2 + i * 8; m.canta(quien, A, c, 0, 76, traspone=tr); m.rasgueo(cv, AA, c, 60 + tr % 12 // 2, (0, 2, 3, 4, 3, 2), .5, 58, 1, tr); m.bajo(pz, AA, c, -2, [(0, .8, 0), (2, .4, 4)], 66, tr)
        if i: m.canta(vc, '0:3 | 3:3 | 2:3 | 4:3 | 2:3 | 3:3 | 4:3 | 0:3', c, -1, 58, traspone=tr)
    m.rasgueo(cv, [0, 4], 0, 62, (0, 2, 3, 4, 3, 2), .5, 58, 1); m.rasgueo(cv, [0], 42, 62, (0, 1, 2, 3, 4, 5), .25, 56, 8); return m


def salas():
    m = Pieza('salas', 60, 'dorio', 50, 4)
    pi, cu = m.pista(PIANO, 72, 60, 120), m.pista(LENTAS, 40, 70, 115)
    for c, t in enumerate(('7:2 r:2', 'r:1 4:1 5:2', 'r:4', '3:1 4:1 2:2', 'r:4', '7:1 6:1 4:2', 'r:2 5:2', 'r:4', '3:1 2:1 1:2', '0:4')): m.canta(pi, t, c, 0, 46, 1.5)
    m.colchon(cu, [0, None, 3, None, 5, None, 3, None, 6, 0], 0, 55, 32); return m


# ---- Peleas ----

def asalto():
    m = Pieza('asalto', 50, 'menor', 144, 4, True)
    ta, cu, me, bt, cb, tr = m.pista(TAIKO, 100, 64, 60), m.pista(CUERDAS, 84, 50, 55), m.pista(METAL, 74, 78, 65), m.pista(BATERIA, 74, 64, 50), m.pista(CONTRABAJO, 90, 64, 40), m.pista(TROMPA, 84, 88, 70)
    ac = [0, 0, 5, 6, 0, 0, 3, 4]; todo = ac * 4
    m.rasgueo(cu, todo, 0, 57, (0, 0, 2, 0, 1, 0, 2, 1), .5, 66, .7); m.bajo(cb, todo, 0, -1, [(k, .4, 0) for k in (0, 1, 1.5, 2, 3, 3.5)], 78)
    m.golpes(ta, 0, 32, [(0, 45, 1), (1.5, 45, .7), (2, 40, .85), (3, 45, .75), (3.5, 45, .6)], 92); m.golpes(bt, 8, 32, [(0, 36, .8), (1, 38, .7), (2, 36, .7), (3, 38, .8), (3.75, 38, .4)], 72)
    A = '0:1.5 4:1.5 3:1 | 2:1 3:1 4:2 | 5:1.5 4:1.5 2:1 | 3:2 1:2 | 0:1.5 4:1.5 6:1 | 7:3 6:1 | 5:1 3:1 5:1 7:1 | 6:4'
    m.canta(tr, A, 8, 1, 86); m.canta(tr, A, 24, 1, 90); m.canta(me, A, 24, 0, 78); m.colchon(me, ac, 16, 57, 62)
    m.canta(cu, '7:4 | 7:2 6:2 | 5:4 | 6:4 | 7:4 | 9:2 8:2 | 7:4 | 8:4', 16, 1, 74); return m


def bestia():
    m = asalto(); m.nombre = 'bestia'; m.pulso = 126; return m


def jefe_escucha():
    # Compases de siete. Cada ocho, la música se calla y solo queda el pulso: también está escuchando.
    m = Pieza('jefe_escucha', 48, 'frigio', 156, 7, True)
    ta, cb, fg, cu, tr, tb, ti = m.pista(TAIKO, 104, 64, 65), m.pista(CONTRABAJO, 96, 60, 45), m.pista(FAGOT, 88, 44, 55), m.pista(TREMOLO, 72, 70, 70), m.pista(TROMPA, 84, 88, 75), m.pista(TROMBON, 82, 40, 65), m.pista(TIMBAL, 84, 64, 70)
    sieteb = [(0, 45, 1), (2, 45, .7), (4, 40, .9), (5, 45, .6), (6, 45, .7)]; ac = [0, 0, 1, 0, 0, 3, 1, 0]
    A = '0:2 1:2 3:3 | 4:4 3:3 | 5:2 4:2 1:3 | 0:7 | 0:2 1:2 4:3 | 5:4 7:3 | 5:2 3:2 1:3 | 0:7'
    for v in range(3):
        c = v * 10; m.golpes(ta, c, c + 8, sieteb, 94); m.bajo(cb, ac, c, -1, [(0, 1.6, 0), (2, 1.6, 0), (4, .9, 4), (5, .9, 0), (6, .9, 0)], 82)
        m.colchon(cu, ac, c, 55, 50 + 6 * v); m.canta(fg, A, c, 0 if v else -1, 84)
        if v: m.canta(tb, A, c, 0, 78)
        if v == 2: m.canta(tr, A, c, 1, 86)
        for t in (0, 1, 7, 8): m.nota(ti, (c + 8) * 7 + t, 1, 36, 50 if t % 7 == 0 else 36)  # un corazón
    return m


def jefe_reina():
    m = Pieza('jefe_reina', 57, 'armonica', 138, 3, True)
    og, co, cu, pz, v1, ta, tu = m.pista(ORGANO, 70, 64, 85), m.pista(CORO, 78, 60, 95), m.pista(CUERDAS, 70, 74, 70), m.pista(PIZZ, 88, 52, 55), m.pista(VIOLIN, 78, 40, 70), m.pista(TIMBAL, 84, 64, 75), m.pista(TUBOS, 60, 100, 95)
    # sale de la canción que ella tararea: la, do, si, sol, la
    A = '0:3 | 2:3 | 1:3 | -1:3 | 0:2 1:1 | 2:1 3:1 5:1 | 4:3 | 4:3'; AA = [0, 0, 4, 4, 3, 3, 4, 4]
    B = '7:3 | 9:2 8:1 | 8:1 7:1 6:1 | 7:3 | 5:2 7:1 | 5:1 4:1 3:1 | 4:1 3:1 1:1 | 0:3'; BA = [0, 0, 4, 0, 5, 3, 4, 0]
    ac = AA + BA + AA + BA + BA + BA
    m.bajo(pz, ac, 0, -2, [(0, .9, 0)], 80); m.rasgueo(cu, ac, 0, 60, (None, 1, 2), 1, 56, .5); m.rasgueo(cu, ac, 0, 57, (None, 0, 1), 1, 54, .5)
    m.canta(co, A, 0, 1, 76); m.canta(co, B, 8, 0, 80); m.canta(og, A, 16, 1, 70); m.canta(v1, B, 24, 0, 82); m.canta(co, B, 32, 0, 86); m.canta(v1, B, 32, 1, 76); m.canta(co, B, 40, 0, 88); m.canta(og, B, 40, 1, 66)
    m.colchon(og, ac[16:], 16, 57, 50); m.canta(v1, '4:.5 7:.5 9:.5 7:.5 4:.5 7:.5 | ' * 2 + '4:.5 6:.5 8:.5 6:.5 4:.5 6:.5 | ' * 2 + '3:.5 5:.5 7:.5 5:.5 3:.5 5:.5 | ' * 2 + '4:.5 6:.5 8:.5 6:.5 4:.5 6:.5 | ' * 2, 16, 1, 58)
    m.golpes(ta, 16, 48, [(0, 45, 1), (2, 45, .5)], 66)
    for c in range(0, 48, 8): m.nota(tu, c * 3, 3, 69, 56)
    return m


def jefe_caballero():
    # Un canon con su propio espejo: la segunda voz es la primera del revés, medio compás tarde.
    m = Pieza('jefe_caballero', 52, 'menor', 132, 4, True)
    v1, v2, cv, cb, bt, me, cr = m.pista(VIOLIN, 84, 24, 60), m.pista(VIOLIN, 76, 104, 70), m.pista(CLAVE, 74, 64, 55), m.pista(CONTRABAJO, 90, 64, 40), m.pista(BATERIA, 66, 64, 55), m.pista(TROMPA, 74, 80, 70), m.pista(CUERDAS, 64, 60, 65)
    A = '0:1 4:.5 3:.5 2:1 4:1 | 0:1 2:.5 4:.5 7:1 4:1 | 5:1 3:.5 5:.5 7:1 5:1 | 4:2 1:1 4:1 | 2:1 4:.5 2:.5 0:1 2:1 | 5:1 4:.5 3:.5 5:1 0:1 | 3:1 1:.5 3:.5 6:1 1:1 | 0:3 r:1'
    ac = [0, 0, 3, 4, 0, 5, 6, 0]; dib = (0, 2, 3, 2, 4, 2, 3, 2)
    m.rasgueo(cv, ac * 4, 0, 60, dib, .5, 62, .9); m.bajo(cb, ac * 4, 0, -1, [(0, .9, 0), (1, .9, 0), (2, .9, 4), (3, .9, 0)], 76)
    m.canta(v1, A, 0, 1, 80); m.canta(v1, A, 8, 1, 82); m.canta(v2, A, 16, 1, 82)
    m.colchon(me, ac, 8, 59, 54); m.canta(v2, '4:2 2:2 | 2:2 0:2 | 0:2 3:2 | 1:4 | 4:2 2:2 | 2:2 0:2 | 1:2 -1:2 | 0:4', 8, 1, 66)
    m.canta(v1, 'r:.5 7:.5 r:.5 4:.5 r:.5 7:.5 r:.5 9:.5 | ' * 2 + 'r:.5 7:.5 r:.5 5:.5 r:.5 7:.5 r:.5 10:.5 | r:.5 8:.5 r:.5 6:.5 r:.5 8:.5 r:.5 11:.5 | ' + 'r:.5 7:.5 r:.5 4:.5 r:.5 7:.5 r:.5 9:.5 | r:.5 7:.5 r:.5 5:.5 r:.5 7:.5 r:.5 9:.5 | r:.5 8:.5 r:.5 6:.5 r:.5 8:.5 r:.5 10:.5 | r:.5 7:.5 r:.5 4:.5 7:2', 16, 1, 60)
    m.canta(v1, A, 24, 1, 86); m.canta(me, A, 24, 0, 78); m.colchon(cr, ac * 2, 16, 57, 56)
    m.golpes(bt, 0, 32, [(0, 38, .8), (1, 38, .45), (1.5, 38, .45), (2, 38, .7), (3, 38, .45), (3.25, 38, .35), (3.5, 38, .5)], 56); m.golpes(bt, 8, 32, [(0, 36, 1), (2, 36, .8)], 74); return m


def jefe_ladron():
    m = Pieza('jefe_ladron', 64, 'armonica', 176, 3, True)
    gu, cl, pz, ac_, ca, vi, fg = m.pista(GUITARRA, 92, 76, 40), m.pista(CLARINETE, 86, 46, 55), m.pista(PIZZ, 94, 60, 40), m.pista(ACORDEON, 70, 88, 50), m.pista(BATERIA, 74, 64, 45), m.pista(VIOLIN, 78, 34, 55), m.pista(FAGOT, 80, 60, 50)
    A = '4:1 4:.5 5:.5 4:1 | 2:1 0:1 2:1 | 3:1 3:.5 4:.5 3:1 | 1:1 -1:1 1:1 | 4:1 4:.5 5:.5 4:1 | 7:1 6:1 7:1 | 5:.5 4:.5 3:.5 2:.5 1:.5 -1:.5 | 0:2 r:1'; AA = [0, 0, 3, 4, 0, 0, 4, 0]
    B = '7:1.5 8:.5 9:1 | 8:1 7:1 5:1 | 6:1.5 7:.5 8:1 | 7:1 6:1 4:1 | 5:1.5 6+:.5 7:1 | 4:1 2:1 0:1 | 1:.5 2:.5 1:.5 0:.5 -1:1 | 0:2 r:1'; BA = [0, 3, 4, 0, 3, 0, 4, 0]
    ac = AA + AA + BA + AA + BA + AA
    m.bajo(pz, ac, 0, -2, [(0, .5, 0), (2, .4, 4)], 84); m.rasgueo(gu, ac, 0, 60, (None, 0, 1, 2, 1, 2), .5, 62, .8)
    m.canta(cl, A, 0, 0, 84, .7); m.canta(cl, A, 8, 0, 80, .7); m.canta(fg, A, 8, -2, 76, .6); m.canta(vi, B, 16, 0, 84, .8); m.canta(ac_, A, 24, 0, 82, .8); m.canta(cl, A, 24, 0, 70, .7); m.canta(vi, B, 32, 0, 84, .8); m.canta(cl, B, 32, 0, 70, .8); m.canta(vi, A, 40, 1, 76, .7); m.canta(fg, A, 40, -1, 80, .6)
    m.golpes(ca, 0, 48, [(0, 85, .8), (1, 85, .5), (1.5, 85, .5), (2, 85, .7)], 66); m.golpes(ca, 16, 48, [(0, 54, .8), (1, 54, .4), (2, 54, .6)], 62); return m


TODAS = [titulo, robleda, robleda_noche, bosque, bosque_noche, cripta, mina, pantano, hondo, jardin, salas, asalto, bestia, jefe_escucha, jefe_reina, jefe_caballero, jefe_ladron]
if __name__ == '__main__':
    os.makedirs(os.path.join(RAIZ, 'musica'), exist_ok=True)
    with ThreadPoolExecutor(4) as e: list(e.map(lambda f: f().guardar(), [f for f in TODAS if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]))
