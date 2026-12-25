"""Lo que comparten las fichas de los vecinos: huesos, brazos, manos, piernas, faldas y sombreros medidos sobre la lámina.
Todas las tablas son {fila: (x izquierda, x derecha, z atrás, z delante)} en puntos; las del brazo y la pierna son las de su derecha."""
import numpy as np
import cv2
from scipy import ndimage
from esculpir_vecino import HUESOS, Pieza, curva, dentro, hacia, torneado
e = lambda v, c, k: np.clip((v - c) / k + .5, 0, 1)


def distancia(g):
    """Cuánto falta hasta el borde de una silueta, positivo por dentro."""
    y, x = np.nonzero(g); o = np.array([x.min(), y.min()]) - 40; o = np.maximum(o, 0); t = np.array([x.max(), y.max()]) + 40; q = g[o[1]:t[1], o[0]:t[0]]
    d = ndimage.gaussian_filter(ndimage.distance_transform_edt(q) - ndimage.distance_transform_edt(~q), .8)
    return lambda u, y: ndimage.map_coordinates(d, [np.clip(y - o[1], 0, d.shape[0] - 1), np.clip(u - o[0], 0, d.shape[1] - 1)], order=1)


def pintada(partes, R, lo, hi, paso=.0085):
    """Malla y textura de lo que lleva: partes(p) da [(material, distancia)] y R, la rampa de cada material, con vetas a lo largo."""
    import modelar_vecinos as mv
    P, N, T = mv.redes(lambda q: np.min(np.stack([d for _, d in partes(q)]), 0), lo, hi, paso); D = np.stack([d for _, d in partes(P)]); mats = [k for k, _ in partes(P[:2])]; que = D.argmin(0); rng = np.random.default_rng(3); tira = np.zeros((128, 2048, 3), np.uint8)
    for i, k in enumerate(mats):
        ruido = ndimage.gaussian_filter(rng.random((128, 256)), (14, 2), mode='wrap'); ruido = (ruido - ruido.min()) / np.ptp(ruido); r = R[k]; v = (.30 + .62 * ruido) * (len(r) - 1); a = np.clip(np.round(v * 2) / 2, 0, len(r) - 1); b = np.floor(a).astype(int); t = (a - b)[..., None]; tira[:, i * 256:i * 256 + 256] = r[b] * (1 - t) + r[np.minimum(b + 1, len(r) - 1)] * t
    u = np.stack([(que + .1 + .8 * np.abs(np.arctan2(N[:, 0], N[:, 2])) / np.pi) / 8, .06 + .88 * np.abs((P[:, 1] * 1.3) % 2 - 1)], 1); return P, N, T, u, tira


class Ficha:
    """alto en metros; cima y suela, filas; filas: caderas, pecho, cuello, rodillas y tobillos; brazo: hombro, codo y muñeca de su derecha."""
    reflejo = False                # su brazo izquierdo toma el color del derecho (en la lámina lo tapa algo)
    agarra = None                  # cómo coge lo que lleva: giro de la muñeca (1 vara hacia arriba, -1 hacia abajo, 0 un asa) y radio
    def __init__(s, alto, cx, cxa, cz, cima, suela, filas, brazo, sep, piel):
        s.CX, s.CXA, s.CZ, s.SUELA, s.K = cx, cxa, cz, suela, (suela - cima) / alto; s.filas, s.sep, s.piel = filas, sep, piel; s.o = []
        s.BRAZO = [s.m(2 * cx - x, y, z) for x, y, z in brazo]; s.muneca = brazo[2]

    def m(s, x, y, z): return ((x - s.CX) / s.K, (s.SUELA - y) / s.K, (z - s.CZ) / s.K)

    def huesos(s):
        q = np.array(s.BRAZO); a, b = np.linalg.norm(q[1] - q[0]), np.linalg.norm(q[2] - q[1]); hx, hy = q[0][:2]; cad, pec, cue, rod, tob = [(s.SUELA - y) / s.K for y in s.filas]; x = s.sep / s.K
        o = {'cadera': (0, cad, 0), 'pecho': (0, pec, 0), 'cabeza': (0, cue, .02)}
        for l, d in (('d', -1), ('i', 1)): o.update({'brazo_' + l: (d * hx, hy, 0), 'antebrazo_' + l: (d * (hx + a), hy, 0), 'mano_' + l: (d * (hx + a + b), hy, 0), 'muslo_' + l: (d * x * .95, cad - .045, 0), 'pierna_' + l: (d * x, rod, .008), 'pie_' + l: (d * x * 1.02, tob, -.006)})
        return o

    def ajusta(s, t, d=12):
        """Acerca la tabla a la silueta de la lámina donde la tenga cerca."""
        f = curva(t); ys = np.unique(np.append(np.arange(min(t), max(t), 9), max(t))); V = f(ys); o = V.copy()
        for i, y in enumerate(ys):
            for k in range(4):
                q = s.h.g[int(y)]; c = int(round(V[i, k])); w = q[c - d:c + d + 1].astype(int); b = np.flatnonzero(np.diff(w) == (1 if k % 2 == 0 else -1)) - d + (k % 2 == 0)
                if len(b): o[i, k] = c + b[np.argmin(np.abs(b))]
        return {y: tuple(v) for y, v in zip(ys, ndimage.gaussian_filter1d(o, .8, axis=0))}

    # piezas
    def t(s, nombre, tabla, p=2.3, bulto=None, bajo=None, detras=None, ajusta=False, tapa=6.0, **k):
        """Torneado, con el bajo {distancia al centro: fila} si es una prenda abierta por abajo; detras, el bajo por la espalda si es otro."""
        if ajusta: tabla = s.ajusta(tabla)
        if bajo: tabla = dict(tabla); y = max(tabla); fondo = max([*bajo.values(), *(detras or bajo).values()]); tabla[fondo + 30] = tabla[y]
        campo, caja = torneado(tabla, p, bulto, tapa); k = {'paso': 7, **k}
        if bajo:
            a = campo; b = curva(bajo); c = curva(detras or bajo); w = lambda z: e((z - s.CZ), 0, 90)
            campo = lambda x, y, z: np.minimum(a(x, y, z), b(np.abs(x - s.CX))[..., 0] * w(z) + c(np.abs(x - s.CX))[..., 0] * (1 - w(z)) - y); caja = (caja[0], (caja[1][0], fondo), caja[2])
        s.o.append(Pieza(nombre, campo, caja, **k))

    def dos(s, nombre, tabla, huesos, ajusta=True, **k):
        """La pieza y su reflejo al otro lado."""
        if ajusta: tabla = s.ajusta(tabla)
        for l, d in (('d', -1), ('i', 1)): s.t(nombre, tabla if l == 'd' else {y: (2 * s.CX - v[1], 2 * s.CX - v[0], v[2], v[3]) for y, v in tabla.items()}, huesos=huesos + '_' + l, espejo=s.reflejo and l == 'i' and huesos == 'brazo', **{**k, 'parte': k.get('parte', 0) + (l == 'i' and k.get('parte', 0) > 0)})

    def sin_brazo(s, poli, tope):
        """La lámina con la tela que tapa el brazo en la vista de lado, repetida desde más abajo (hasta la fila tope)."""
        a = s.h.a.copy(); g = cv2.dilate(dentro(poli, a.shape[:2]).astype(np.uint8), np.ones((15, 15), np.uint8)) > 0
        for u in np.flatnonzero(g.any(0)):
            y = np.flatnonzero(g[:, u]); b = y[-1] + 1; d = b - y; L = max(tope - b - 12, 20); d = d % (2 * L); a[y, u] = s.h.a[b + np.where(d > L, 2 * L - d, d), u]
        return a

    def elipse(s, nombre, c, r, espejo=False, **k):
        k = {'paso': 3, 'huesos': 'cabeza', 'linea': .6, **k}
        for d in (1, -1) if espejo else (1,):
            q = (s.CX + d * c[0], c[1], c[2]); s.o.append(Pieza(nombre, lambda x, y, z, q=q: (1 - np.sqrt(((x - q[0]) / r[0]) ** 2 + ((y - q[1]) / r[1]) ** 2 + ((z - q[2]) / r[2]) ** 2)) * min(r), tuple((q[i] - r[i], q[i] + r[i]) for i in range(3)), **k))

    def bloque(s, nombre, c, r, espejo=False, red=8, **k):
        k = {'paso': 5, **k}
        for d in (1, -1) if espejo else (1,):
            q = (s.CX + d * c[0], c[1], c[2])
            def campo(x, y, z, q=q): v = np.stack([np.abs(x - q[0]) - r[0], np.abs(y - q[1]) - r[1], np.abs(z - q[2]) - r[2]]) + red; return red - np.linalg.norm(np.maximum(v, 0), axis=0) - np.minimum(v.max(0), 0)
            s.o.append(Pieza(nombre, campo, tuple((q[i] - r[i], q[i] + r[i]) for i in range(3)), **k))

    def vara(s, nombre, a, b, ra, rb=None, **k):
        """Un palo recto de a a b (distancia al centro, fila, z), de extremos planos."""
        a, b = [np.array([s.CX + q[0], q[1], q[2]], float) for q in (a, b)]; rb = rb or ra; d = b - a; L = np.linalg.norm(d); d /= L
        def campo(x, y, z): q = [x - a[0], y - a[1], z - a[2]]; t = q[0] * d[0] + q[1] * d[1] + q[2] * d[2]; r = np.sqrt(np.maximum(q[0] ** 2 + q[1] ** 2 + q[2] ** 2 - t * t, 0)); return np.minimum(ra + (rb - ra) * np.clip(t / L, 0, 1) - r, np.minimum(t, L - t))
        m = max(ra, rb); s.o.append(Pieza(nombre, campo, tuple((min(a[i], b[i]) - m, max(a[i], b[i]) + m) for i in range(3)), **{'paso': 4, 'linea': .8, **k}))

    def rollo(s, nombre, c, ry, rz, g, **k):
        """Una cuerda enrollada, colgada al costado."""
        q = (s.CX + c[0], c[1], c[2])
        def campo(x, y, z): return g - np.hypot((np.hypot((y - q[1]) / ry, (z - q[2]) / rz) - 1) * min(ry, rz), x - q[0])
        s.o.append(Pieza(nombre, campo, ((q[0] - g, q[0] + g), (q[1] - ry - 2 * g, q[1] + ry + 2 * g), (q[2] - rz - g, q[2] + rz + g)), **{'paso': 4, 'huesos': 'falda', 'linea': .7, **k}))

    def ala(s, cz, ax, az, y0, pend, sube, dentro_=.5, grueso=5, **k):
        """El ala de un sombrero: su borde, inclinado, y lo que sube hasta la copa."""
        def campo(x, y, z):
            r = np.hypot((x - s.CX) / ax, (z - cz) / az); return np.minimum(np.minimum(grueso - np.abs(y - (y0 + pend * (z - cz) - np.clip(1 - r, 0, 1) * np.interp(z, (cz - az, cz, cz + az), sube))) * .8, (1 - r) * ax), (r - dentro_) * ax)
        b = abs(pend) * az; s.o.append(Pieza('ala', campo, ((s.CX - ax, s.CX + ax), (y0 - b - max(sube), y0 + b + 10), (cz - az, cz + az)), **{'paso': 4, 'huesos': 'cabeza', 'suave': .6, **k}))

    def cara(s, tabla, ojos, nariz, boca, sale, ancho=11, sep=33, ojo_lado=None, hondo=4, cutis=None, tapa=None, **k):
        """tapa: el color de lo que la rodea por delante; cutis: el de la piel, de lado; nariz: su fila de abajo; sale: lo que asoma sobre la tabla."""
        def bulto(x, y):
            d = np.abs(x - s.CX); n = np.interp(y, [ojos - 12, ojos + 4, nariz - 26, nariz - 12, nariz - 5, nariz + 2], [0, sale * .22, sale * .6, sale, sale * .8, 0]); l = np.interp(y, [boca - 13, boca - 4, boca, boca + 4, boca + 14], [0, 4, 2.5, 4, 0]) if boca else 0
            return n * np.exp(-(d / np.interp(y, [ojos, nariz - 10], [ancho * .6, ancho])) ** 2) + l * np.exp(-(d / 17) ** 2) - hondo * np.interp(y, [ojos - 14, ojos - 4, ojos + 4, ojos + 14], [0, 1, 1, 0]) * np.exp(-((d - sep) / 14) ** 2)
        cerca = lambda y: np.interp(np.abs(y - ojos), [16, 34], [1, 0])
        s.t('cara', tabla, 2.45, bulto, **{'paso': 3.5, 'huesos': 'cabeza', 'linea': .7, 'lateral': lambda y: (.62 + .22 * cerca(y), .86 + .12 * cerca(y)), 'quita': [(2, ojo_lado)] if ojo_lado else [], 'vale': {v: f for v, f in ((0, tapa and (lambda t: ~tapa(t))), (2, cutis)) if f}, **k})

    def manos(s, fin, lado, contorno=None, hasta=None, sobre=False, **k):
        """Con la silueta de los dedos: la de frente es su derecha; lado, dónde está en la vista de lado; contorno, su dibujo ahí si no es toda piel; hasta, la columna donde acaba si toca la ropa; sobre, si detrás tiene tela y no fondo."""
        (wx, wy, wz), h = s.muneca, s.h; y0 = wy - 12; F = h.g.copy(); F[:int(y0)] = F[int(fin) + 8:] = False; F[:, hasta or F.shape[1]:] = False; F &= ndimage.binary_dilation(s.piel(h.tono), iterations=3) if sobre else True; e_, n = ndimage.label(F); F = e_ == np.bincount(e_[int(wy) + 15:int(fin) - 10, int(wx) - 45:int(wx) + 50].ravel())[1:].argmax() + 1
        x0, x1 = np.flatnonzero(F.any(0))[[0, -1]]; za, zb = lado if not contorno else (min(p[0] for p in contorno), max(p[0] for p in contorno)); L = np.zeros_like(F); q = s.piel(h.tono[int(y0):int(fin) + 22, za:zb]); q = ndimage.binary_opening(q, iterations=1)
        e_, n = ndimage.label(ndimage.binary_dilation(q, iterations=2)); L[int(y0):int(fin) + 22, za:zb] = e_ == np.bincount(e_.ravel())[1:].argmax() + 1
        if contorno: L = dentro(contorno, F.shape)
        dF, dL = distancia(F), distancia(L); y1 = np.flatnonzero(L.any(1) | F.any(1))[-1]; largo = s.largo = (fin - wy) / s.K
        for l, d in (('d', -1), ('i', 1)):
            def campo(x, y, z, d=d): a, b = dF(x if d < 0 else 2 * s.CX - x, y), dL(z, y); return np.minimum(a, b) - np.maximum(4 - np.abs(a - b), 0) ** 2 / 16
            c = (x0, x1) if d < 0 else (2 * s.CX - x1, 2 * s.CX - x0); s.o.append(Pieza('mano', campo, (c, (y0, y1), (za, zb)), huesos='brazo_' + l, linea=.5, suave=.7, lateral=(.45, .75), fuera=d, espejo=s.reflejo and d > 0, dobla=s.puno(largo) if d < 0 and s.agarra else None, **{'paso': 3, **k}))

    def puno(s, largo):
        """La muñeca gira y los dedos rodean lo que lleva."""
        giro, R = s.agarra
        def dobla(V, N, J):
            o = J['mano_d']; q = V - o; u = -q[:, 0]; u0 = s.nudillo(largo); a = np.clip((u - u0) / R, 0, 4.0); r = R + q[:, 1]; resto = np.maximum(u - u0 - 4.0 * R, 0); k = a > 0
            c, n = np.cos(a), np.sin(a); X = np.where(k, u0 + r * n + resto * c, u); Y = np.where(k, -R + r * c - resto * n, q[:, 1]); M = -N[:, 0]
            nx, ny = np.where(k, M * c + N[:, 1] * n, M), np.where(k, -M * n + N[:, 1] * c, N[:, 1]); P = np.stack([-X, Y, q[:, 2]], 1); Q = np.stack([-nx, ny, N[:, 2]], 1); f = np.clip((u + .03) / .06, 0, 1) * giro * np.pi / 2; c, n = np.cos(f), np.sin(f)
            if s.empuna is not None: o = o + np.clip((u + .03) / .06, 0, 1)[:, None] * (s.empuna - np.array([-u0, -R if giro == 0 else 0, -giro * R]))
            return np.stack([P[:, 0], P[:, 1] * c - P[:, 2] * n, P[:, 1] * n + P[:, 2] * c], 1) + o, np.stack([Q[:, 0], Q[:, 1] * c - Q[:, 2] * n, Q[:, 1] * n + Q[:, 2] * c], 1)
        return dobla

    empuna = None                  # dónde queda lo que coge, desde la muñeca, si lo fija el juego
    nudillo = staticmethod(lambda largo: largo * .42)
    lleva = None                   # clase de modelar_vecinos.py cuya cosa lleva, giro en redondo y cuánto se mueve

    @property
    def cosa(s):
        if not s.lleva: return None
        def hacer(J):
            import modelar_vecinos as mv
            cls, gira, mueve = s.lleva; c = getattr(mv, cls)(); esc = c.alto / 1.85; o = np.array([-(c.mx + .06), c.hom, 0])
            P, N, T, u, tira = pintada(lambda q: c.cosa(q + o), c.R, (-.19, -1.45, -.19), (.19, .72, .19)); G, S = np.cos(gira), np.sin(gira); giro = lambda q: np.stack([q[:, 0] * G + q[:, 2] * S, q[:, 1], q[:, 2] * G - q[:, 0] * S], 1)
            g, R = s.agarra; L = s.nudillo(s.largo); sitio = J['mano_d'] + [-L, -R if g == 0 else 0, -g * R]
            return giro(P + mueve) * esc + sitio, giro(N), T[:, ::-1] if s.reves else T, u, tira
        return hacer
    reves = False

    def pies(s, za, zb, alto, x, w):
        """alto: {z: fila del empeine}; x: centro del talón y de la punta; w: media anchura."""
        L = zb - za; px, pw, ph = curva({za: x[0], za + L * .4: x[0] * .8 + x[1] * .2, zb: x[1]}), curva({za - 2: w * .35, za + L * .06: w * .68, za + L * .3: w * .76, za + L * .7: w, za + L * .88: w * .92, zb - 6: w * .62, zb: w * .25}), curva(alto); y1 = s.SUELA
        for l, d in (('d', -1), ('i', 1)):
            def campo(x, y, z, d=d):
                x = x if d < 0 else 2 * s.CX - x; a, t = np.maximum(pw(z)[..., 0], 1), y1 - ph(z)[..., 0]; r = (np.abs((x - px(z)[..., 0]) / a) ** 2.6 + np.abs(np.minimum(y - y1 + 23, 0) / np.maximum(t - 23, 3)) ** 2.6) ** (1 / 2.6); return np.minimum(np.minimum((1 - r) * np.minimum(a, 30), y1 - y), np.minimum(z - za, zb - z))
            c = (min(x) - w - 6, max(x) + w + 6); c = c if d < 0 else (2 * s.CX - c[1], 2 * s.CX - c[0]); s.o.append(Pieza('pie', campo, (c, (min(alto.values()), y1), (za, zb)), paso=5.5, huesos='pierna_' + l, suave=.8, vale=lambda t: t[..., 2] > 40))

    def piezas(s, h): s.h = h; s.o = []; s.largo = 0; s.hacer(); return s.o

    def pesos(s, z, M, J):
        x, y = M[:, 0], M[:, 1]; W = np.zeros((len(M), 15)); I = HUESOS.index; q = z.huesos; cad, pec, cue, rod, tob = [(s.SUELA - f) / s.K for f in s.filas]
        if q == 'cabeza': W[:, 2] = 1
        elif q.startswith('brazo'):
            l = q[-1]; H = [np.array(p) * [1 if l == 'i' else -1, 1, 1] for p in s.BRAZO]; eje = lambda k: (H[k] - H[k - 1]) / np.linalg.norm(H[k] - H[k - 1])
            c, n = [np.clip((M - H[k]) @ eje(k) / a + .5, 0, 1) for k, a in ((1, .07), (2, .04))]; t = np.clip(((M - H[0]) @ eje(1) + .035) / .07, 0, 1)
            W[:, 1] = 1 - t; W[:, I('brazo_' + l)] = t * (1 - c); W[:, I('antebrazo_' + l)] = t * c * (1 - n); W[:, I('mano_' + l)] = t * c * n
        elif q.startswith('pierna'):
            l = q[-1]; r = e(-y, -rod, .08); f = e(-y, -tob - .027, .06); c = e(y, cad - .03, .08); W[:, 0] = c; W[:, I('muslo_' + l)] = (1 - c) * (1 - r); W[:, I('pierna_' + l)] = (1 - c) * r * (1 - f); W[:, I('pie_' + l)] = (1 - c) * r * f
        elif q == 'falda':
            t = e(y, pec + .02, .10); k = np.clip((cad - y) / (cad - rod), 0, 1) * .62; lado = e(x, 0, .26); W[:, 1] = t; W[:, 0] = (1 - t) * (1 - k); W[:, 9] = (1 - t) * k * (1 - lado); W[:, 12] = (1 - t) * k * lado
        elif q == 'velo':          # cuelga de la cabeza y descansa en la espalda
            c = e(y, cue - .03, .26); W[:, 2] = c; W[:, 1] = 1 - c
        else:
            c = e(y, cue + (.014 if q != 'trenza' else -.04), .10); t = e(y, pec - .018, .11); W[:, 2] = c; W[:, 1] = (1 - c) * t; W[:, 0] = (1 - c) * (1 - t)
        return W
