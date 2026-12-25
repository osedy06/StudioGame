"""Vecinos y protagonista con acabado de dibujo: malla lisa medida sobre la lámina de cuatro vistas y la propia lámina como textura.
Uso: python3 herramientas/esculpir_vecino.py <carpeta flow-6> <nombre>      (después, hornear_vecinos.gd)
Las medidas van en puntos de la lámina: x en la vista de frente, z en la de lado (mirando a la derecha) e y en filas.
Cada pieza se modela en la postura de la lámina, y los brazos se llevan luego a la postura en cruz de los huesos del juego."""
import importlib, json, os, sys
import numpy as np
import cv2
from PIL import Image
from scipy import ndimage
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HUESOS = ['cadera', 'pecho', 'cabeza', 'brazo_d', 'antebrazo_d', 'mano_d', 'brazo_i', 'antebrazo_i', 'mano_i', 'muslo_d', 'pierna_d', 'pie_d', 'muslo_i', 'pierna_i', 'pie_i']
PADRES = [-1, 0, 1, 1, 3, 4, 1, 6, 7, 0, 9, 10, 0, 12, 13]


def curva(t):
    """Tabla {fila: (a, b, ...)} a curvas suaves, quietas fuera de la tabla."""
    y = np.array(sorted(t), float); v = np.array([np.atleast_1d(t[k]) for k in sorted(t)], float); f = PchipInterpolator(y, v, axis=0)
    return lambda q: f(np.clip(q, y[0], y[-1]))


class Pieza:
    """Un volumen: campo(x, y, z) positivo por dentro, en puntos; paso de la malla; y de dónde saca el color.
    fuera: por qué lado (-1 o 1) se ve la vista de lado; dobla: la mano que agarra; espejo: toma el color de su reflejo.
    relleno(tono): de qué color se prolonga la tela donde la lámina no la enseña.
    zona(tono): qué se puede teñir de otro color; parte: número con el que el juego la quita y la pone."""
    def __init__(s, nombre, campo, caja, paso=5, lado='cuerpo', suave=1.0, huesos='tronco', lateral=(.62, .86), quita=(), linea=1.0, vale=None, atras=1.0, dibujo=None, fuera=0, dobla=None, zona=None, parte=0, espejo=False, relleno=None):
        s.__dict__.update(locals())


def torneado(filas, p=2.2, bulto=None, tapa=6.0):
    """Anillos elípticos fila a fila: {y: (x izquierda, x derecha, z atrás, z delante)}. tapa: lo que se redondean los extremos."""
    f = curva(filas); y0, y1 = min(filas), max(filas)
    def campo(x, y, z):
        v = f(y); xa, xb, za, zb = [v[..., i] for i in range(4)]
        if bulto: zb = zb + bulto(x, y)
        a, b = np.maximum((xb - xa) / 2, 1), np.maximum((zb - za) / 2, 1)
        r = (np.abs((x - (xa + xb) / 2) / a) ** p + np.abs((z - (za + zb) / 2) / b) ** p) ** (1 / p); d = (1 - r) * np.minimum(a, b)
        e = np.minimum(y - y0, y1 - y); return np.where(e < tapa, d - (tapa - np.clip(e, -50, tapa)) ** 2 / tapa * .5, d)
    return campo, ((min(v[0] for v in filas.values()), max(v[1] for v in filas.values())), (y0, y1), (min(v[2] for v in filas.values()), max(v[3] for v in filas.values()) + 20))


def dentro(poli, forma):
    m = np.zeros(forma, np.uint8); cv2.fillPoly(m, [np.array(poli, np.int32)], 1); return m > 0


class Hoja:
    """Las tres vistas de la lámina y la silueta de cada una."""
    def __init__(h, ruta, cx, cz, cxa):
        i = Image.open(ruta).convert('RGB'); i = i if i.width > 2000 else i.resize((i.width * 2, i.height * 2), Image.LANCZOS)      # las láminas pequeñas, al doble
        h.a = np.asarray(i); h.cx, h.cz, h.cxa = cx, cz, cxa
        d = np.abs(h.a.astype(int) - np.median(h.a[:30].reshape(-1, 3), 0)).max(-1); g = ndimage.binary_opening(d > 30, iterations=1); e, n = ndimage.label(~g)
        h.tono = cv2.cvtColor(cv2.medianBlur(h.a, 5), cv2.COLOR_RGB2HSV).astype(int)
        k = np.bincount(e.ravel()); v = ndimage.median(d, e, np.arange(n + 1)); v[0] = 99; v[e[0, 0]] = 0
        h.g = ~np.isin(e, np.flatnonzero((v < 9) & (k > 40)))        # los claros de la piel y la camisa no son fondo

    def tramo(h, y, x):
        f = h.g[int(y)]; a = b = int(x)
        while f[a - 1]: a -= 1
        while f[b + 1]: b += 1
        return a, b


def empaquetar(tam, ancho=2048):
    """Coloca los recortes en estantes. Devuelve los sitios y el alto."""
    sitios = [None] * len(tam); x = y = alto = 0
    for i in sorted(range(len(tam)), key=lambda i: -tam[i][0]):
        h, w = tam[i]
        if x + w > ancho: x = 0; y += alto; alto = 0
        sitios[i] = (y, x); x += w; alto = max(alto, h)
    return sitios, y + alto


def recorte(dibujo, mascara, caja, dentro_=4, relleno=None):
    """El trozo de lámina de una pieza, sin su contorno y con el color extendido hacia fuera."""
    (x0, x1), (y0, y1) = caja; m = mascara[y0:y1, x0:x1]; a = dibujo[y0:y1, x0:x1].copy()
    q = np.pad(m, 1); q = ndimage.binary_erosion(q, iterations=dentro_)[1:-1, 1:-1]
    if q.sum() < 50: q = m
    falta = ~q
    if relleno is not None and (q & relleno[y0:y1, x0:x1]).sum() > 50: q = q & relleno[y0:y1, x0:x1]
    lejos = ~q; cerca = ndimage.distance_transform_edt(falta); i = ndimage.distance_transform_edt(lejos, return_distances=False, return_indices=True)
    b = a[tuple(i)]; suave, hay = np.zeros(a.shape), np.zeros(q.shape)
    for s in (6, 14, 40, 120):     # lejos del borde, la media de alrededor, cada vez más ancha
        n = cv2.GaussianBlur(q.astype(float), (0, 0), s); c = cv2.GaussianBlur(a * q[..., None].astype(float), (0, 0), s) / np.maximum(n, 1e-6)[..., None]
        t = np.clip(n / .1, 0, 1) * (1 - hay); suave += c * t[..., None]; hay += t
    suave = np.where(hay[..., None] > .01, suave / np.maximum(hay, .01)[..., None], b); k = np.clip(cerca / 8, 0, 1)[..., None]
    return np.where(falta[..., None], b * (1 - k) + suave * k, a).astype(np.uint8)


def esculpir(nombre, carpeta):
    ficha = importlib.import_module('fichas.' + nombre); ficha = getattr(ficha, 'FICHA', ficha); h = Hoja(os.path.join(carpeta, getattr(ficha, 'lamina', 'vecino-%s-4-vistas.jpeg' % nombre)), ficha.CX, ficha.CZ, ficha.CXA)
    K = ficha.K; J = {n: np.array(v, float) for n, v in ficha.huesos().items()}; piezas = ficha.piezas(h)
    recortes, zonas, datos = [], [], []
    for z in piezas:
        margen = 4 * z.paso; ejes = [np.arange(a - margen, b + margen, z.paso, dtype=np.float32) for a, b in z.caja]
        X, Y, Z = np.meshgrid(*ejes, indexing='ij'); f = ndimage.gaussian_filter(z.campo(X, Y, Z).astype(np.float32), z.suave)
        f[[0, -1]] = f[:, [0, -1]] = f[:, :, [0, -1]] = -5
        e, n = ndimage.label(f > 0); k = np.bincount(e.ravel()); k[0] = 0; f[(k < k.max() * .01)[e] & (e > 0)] = -1        # sin migas sueltas
        P, T, _, _ = marching_cubes(np.clip(f, -30, 30), 0); G = np.stack([ndimage.map_coordinates(g, P.T, order=1) for g in np.gradient(f)], 1)
        g = ndimage.gaussian_filter(f, 12 / z.paso); D = np.stack([ndimage.map_coordinates(q, P.T, order=1) for q in np.gradient(g)], 1); D /= -np.maximum(np.linalg.norm(D, axis=1), 1e-9)[:, None]   # hacia dónde da, sin arrugas
        P = P * z.paso + [e[0] for e in ejes]; N = -G / np.maximum(np.linalg.norm(G, axis=1), 1e-9)[:, None]
        cara = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); giro = (cara * N[T].mean(1)).sum(1) < 0; T[giro] = T[giro][:, ::-1]
        # recortes de cada vista: la silueta de la pieza, dentro de la figura y sin lo que la tapa
        lo, hi = np.floor(P.min(0)).astype(int) - 3, np.ceil(P.max(0)).astype(int) + 4; F = h.g.shape; vistas = []
        for v, (u, base) in enumerate((((2 * h.cx - P[:, 0] if z.espejo else P[:, 0]), None), (h.cxa - (P[:, 0] - h.cx) * (-1 if z.espejo else 1), None), (P[:, 2], None))):
            m = np.zeros(F, np.uint8); t = np.stack([u, P[:, 1]], 1)[T]; cv2.fillPoly(m, list(np.round(t).astype(np.int32)), 1) if len(t) < 3 else [cv2.fillConvexPoly(m, q, 1) for q in np.round(t).astype(np.int32)]
            m = (m > 0) & h.g
            for w, poli in z.quita:
                if w == v: m &= ~cv2.dilate(dentro(poli, F).astype(np.uint8), np.ones((17, 17), np.uint8)).astype(bool)
            vale = z.vale.get(v) if isinstance(z.vale, dict) else z.vale
            if vale:             # lo que no es de su color (una mano encima, otra prenda) no cuenta; las líneas finas sí
                malo = ndimage.binary_opening(~vale(h.tono), iterations=4); m &= ~cv2.dilate(malo.astype(np.uint8), np.ones((13, 13), np.uint8)).astype(bool)
            c = ((max(int(u.min()) - 3, 0), int(u.max()) + 4), (max(int(P[:, 1].min()) - 3, 0), int(P[:, 1].max()) + 4)); vistas.append((len(recortes), u, c)); recortes.append(recorte(h.a if z.dibujo is None else z.dibujo, m, c, relleno=z.relleno and z.relleno(h.tono))); zonas.append(recorte(z.zona(h.tono), m, c, relleno=z.relleno and z.relleno(h.tono)) if z.zona else np.zeros_like(recortes[-1]))
        datos.append((z, P, N, T, D, vistas))
    sitios, alto = empaquetar([r.shape[:2] for r in recortes]); alto = -(-alto // 64) * 64; atlas, tinte = np.zeros((2, alto, 2048, 3), np.uint8)
    for r, q, (y, x) in zip(recortes, zonas, sitios): atlas[y:y + r.shape[0], x:x + r.shape[1]] = r; tinte[y:y + r.shape[0], x:x + r.shape[1]] = q
    Ps, Ns, Ts, Ws, Us, base = [], [], [], [], [], 0
    for z, P, N, T, D, vistas in datos:
        uv = [np.stack([(u - c[0][0] + .5 + sitios[i][1]) / 2048, (P[:, 1] - c[1][0] + .5 + sitios[i][0]) / alto], 1) for i, u, c in vistas]
        a, b = z.lateral(P[:, 1]) if callable(z.lateral) else z.lateral; lado = np.clip(((D[:, 0] * z.fuera if z.fuera else np.abs(D[:, 0])) - a) / (b - a), 0, 1); lado = lado * lado * (3 - 2 * lado); atras = np.clip(.5 - D[:, 2] / .3, 0, 1) * z.atras
        M = np.stack([(P[:, 0] - h.cx) / K, (ficha.SUELA - P[:, 1]) / K, (P[:, 2] - h.cz) / K], 1); Q = N * [1, -1, 1]
        if hasattr(ficha, 'coloca'): M = ficha.coloca(z, M)
        W = ficha.pesos(z, M, J); V, R = a_la_cruz(M, Q, W, ficha, J)
        if z.dobla: V, R = z.dobla(V, R, J)
        Ps.append(V); Ns.append(R); Ts.append(T + base); Ws.append(W); Us.append(np.concatenate([uv[0], uv[1], uv[2], lado[:, None], atras[:, None], np.full((len(P), 1), z.linea), np.full((len(P), 1), z.parte)], 1)); base += len(P)
    cosa = getattr(ficha, 'cosa', None); corte = sum(map(len, Ts))
    if cosa:                       # lo que lleva en la mano, con sus colores en un trozo aparte de la textura
        P, N, T, u, tira = cosa(J); atlas = np.concatenate([atlas, tira]); tinte = np.concatenate([tinte, tira * 0]); n = len(atlas); v = (u * tira.shape[:2][::-1] + [0, alto]) / [2048, n]
        for q in Us: q[:, 1:6:2] *= alto / n
        W = np.zeros((len(P), 15)); W[:, 5] = 1; Ps.append(P); Ns.append(N); Ts.append(T + base); Ws.append(W); Us.append(np.concatenate([v, v, v, np.zeros((len(P), 2)), np.ones((len(P), 1)), np.zeros((len(P), 1))], 1)); alto = n
    P, N, T, W, U = [np.concatenate(q) for q in (Ps, Ns, Ts, Ws, Us)]
    o = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, o, 1); w4 /= w4.sum(1, keepdims=True); sal = os.path.join(RAIZ, 'herramientas', 'vecino_' + nombre); donde = os.path.join(RAIZ, 'arte', getattr(ficha, 'carpeta', 'vecinos')); os.makedirs(donde, exist_ok=True)
    json.dump({'p': np.round(P, 4).ravel().tolist(), 'n': np.round(N, 3).ravel().tolist(), 'i': T.ravel().tolist(), 'h': o.ravel().tolist(), 'w': np.round(w4, 3).ravel().tolist(), 'uv': np.round(U, 5).ravel().tolist(),
               'corte': corte * 3, 'huesos': [[n, PADRES[i], J[n].tolist()] for i, n in enumerate(HUESOS)]}, open(sal + '.json', 'w'))
    Image.fromarray(atlas).save(os.path.join(donde, nombre + '_lamina.png'))
    if tinte.any(): Image.fromarray(tinte).resize((1024, alto // 2), Image.BOX).save(os.path.join(donde, nombre + '_zonas.png'))
    if '-v' in sys.argv: print(*('%s %d' % (d[0].nombre, len(d[1])) for d in datos), sep=', ')
    return '%s: %d puntos, %d caras, textura 2048 x %d' % (nombre, len(P), len(T), alto)


def hacia(a, b):
    """Giro más corto de la dirección a a la b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); c = a @ b; k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


def a_la_cruz(M, N, W, ficha, J):
    V, R = np.zeros_like(M), np.zeros_like(N); resto = 1 - W[:, 3:9].sum(1); V += M * resto[:, None]; R += N * resto[:, None]
    for l, s in (('d', -1), ('i', 1)):
        H = [np.array(q) * [s, 1, 1] for q in ficha.BRAZO]; fin = H[2] + (H[2] - H[1]) * .5; hondo = [0, 0, H[0][2] * getattr(ficha, 'fondo_brazo', 0)]
        for k, n in enumerate(('brazo_', 'antebrazo_', 'mano_')):
            a, b = H[k], (H + [fin])[k + 1]; G = hacia(b - a, np.array([s, 0, 0])); w = W[:, HUESOS.index(n + l)][:, None]
            largo = abs(J[('antebrazo_', 'mano_')[k] + l][0] - J[n + l][0]) / np.linalg.norm(b - a) if k < 2 else 1       # el brazo de la lámina, a la medida del hueso
            V += w * ((M - a) @ G.T * [largo, 1, 1] + J[n + l] + hondo); R += w * (N @ G.T)
    return V, R / np.maximum(np.linalg.norm(R, axis=1), 1e-9)[:, None]


if __name__ == '__main__':
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.modules['esculpir_vecino'] = sys.modules['__main__']
    for n in [a for a in sys.argv[2:] if a != '-v']: print(esculpir(n, sys.argv[1]))
