"""Modela al héroe con fórmulas, a partir de la lámina de cuatro vistas de Edu (con la capa en rojo), y guarda malla, huesos y color.
Uso: python3 juego-godot/herramientas/modelar_heroe.py [mujer]
después: xvfb-run godot --path juego-godot -s res://codigo/nucleo/hornear_heroe.gd [-- mujer]
Los dos cuerpos comparten huesos, medidas y sitio de la espada: animaciones, trajes y equipo valen para ambos.
Postura base: brazos en cruz, mira hacia +z, su mano derecha está en -x. Medidas en metros."""
import json, os, sys
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUJER = 'mujer' in sys.argv; NOMBRE = 'heroina' if MUJER else 'heroe'
PIX = 1 / 80.0            # tamaño de un pixel del dibujo original sobre el cuerpo
LO = np.array([-.87, -.02, -.34]); HI = np.array([.87, 1.95, .24])
rng = np.random.default_rng(5)

# --- Huesos: nombre, padre, articulación
HUESOS = [('cadera', -1, (0, 1.0, 0)), ('pecho', 0, (0, 1.12, 0)), ('cabeza', 1, (0, 1.52, 0)),
          ('brazo_d', 1, (-.19, 1.42, 0)), ('antebrazo_d', 3, (-.485, 1.42, 0)), ('mano_d', 4, (-.72, 1.42, 0)),
          ('brazo_i', 1, (.19, 1.42, 0)), ('antebrazo_i', 6, (.485, 1.42, 0)), ('mano_i', 7, (.72, 1.42, 0)),
          ('muslo_d', 0, (-.095, .95, 0)), ('pierna_d', 9, (-.1, .52, .01)), ('pie_d', 10, (-.102, .10, -.01)),
          ('muslo_i', 0, (.095, .95, 0)), ('pierna_i', 12, (.1, .52, .01)), ('pie_i', 13, (.102, .10, -.01))]


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def eli(p, c, r):
    q = (p - np.array(c)) / np.array(r)
    l = np.linalg.norm(q, axis=-1)
    return (l - 1) * min(r)


def cap(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def aro(p, y, rx, rz, g, alto):   # anillo aplastado alrededor del cuerpo
    k = np.hypot(p[..., 0] / rx, p[..., 2] / rz)
    q = (k - 1) * min(rx, rz)
    return np.hypot(q / g, (p[..., 1] - y) / alto) * min(g, alto) - min(g, alto)


def espejo(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q


# --- Mechones: (raíz, punta, grosor). Flequillo partido, lados, corona y coleta.
MECHONES = [((-.03, 1.835, .07), (-.085, 1.665, .150), .036), ((-.06, 1.83, .06), (-.125, 1.64, .115), .036), ((.015, 1.835, .075), (-.030, 1.70, .155), .026),
            ((.03, 1.835, .07), (.085, 1.675, .150), .034), ((.06, 1.83, .06), (.125, 1.63, .115), .036), ((.02, 1.835, .075), (.045, 1.725, .160), .022),
            ((-.105, 1.74, .03), (-.150, 1.56, .055), .036), ((.105, 1.74, .03), (.150, 1.56, .055), .036),
            ((-.11, 1.77, -.01), (-.195, 1.70, .02), .036), ((.11, 1.77, -.01), (.195, 1.72, .0), .036), ((-.11, 1.70, -.05), (-.175, 1.60, -.06), .036),
            ((.11, 1.70, -.05), (.175, 1.61, -.07), .036), ((-.07, 1.84, .0), (-.145, 1.875, .03), .032), ((.07, 1.84, .0), (.145, 1.865, .0), .032),
            ((-.01, 1.85, .02), (.055, 1.915, .06), .032), ((.0, 1.85, -.03), (-.04, 1.915, -.05), .032), ((.02, 1.83, -.08), (.05, 1.87, -.165), .036),
            ((-.06, 1.80, -.09), (-.12, 1.80, -.18), .036), ((.07, 1.78, -.09), (.13, 1.76, -.175), .036),
            ((-.05, 1.60, -.08), (-.085, 1.50, -.115), .034), ((.05, 1.60, -.08), (.085, 1.50, -.115), .034)]
COLETA = [((.0, 1.655, -.13), (.0, 1.64, -.20), .030, .040), ((.0, 1.65, -.19), (.0, 1.50, -.255), .046, .012), ((-.015, 1.645, -.19), (-.055, 1.53, -.235), .036, .006),
          ((.015, 1.645, -.19), (.06, 1.52, -.24), .036, .006), ((.0, 1.65, -.20), (.015, 1.575, -.29), .034, .005), ((.0, 1.665, -.19), (-.05, 1.70, -.27), .028, .004), ((.0, 1.665, -.19), (.055, 1.69, -.26), .028, .004)]
if MUJER:   # raya al lado, melena que enmarca la cara y coleta alta y larga
    MECHONES = [((.035, 1.838, .06), (-.075, 1.715, .150), .040), ((.02, 1.835, .06), (-.120, 1.655, .118), .040), ((.045, 1.835, .06), (.095, 1.700, .140), .034), ((.06, 1.83, .05), (.125, 1.640, .110), .036),
                ((-.105, 1.74, .03), (-.128, 1.475, .062), .038), ((.105, 1.74, .03), (.128, 1.475, .062), .038), ((-.112, 1.72, -.01), (-.138, 1.52, .015), .038), ((.112, 1.72, -.01), (.138, 1.52, .015), .038),
                ((-.10, 1.68, -.06), (-.105, 1.52, -.075), .040), ((.10, 1.68, -.06), (.105, 1.52, -.075), .040), ((-.05, 1.62, -.09), (-.055, 1.50, -.105), .036), ((.05, 1.62, -.09), (.055, 1.50, -.105), .036),
                ((-.05, 1.82, -.06), (.0, 1.800, -.15), .040), ((.05, 1.82, -.06), (.0, 1.800, -.15), .040)]
    COLETA = [((.0, 1.785, -.13), (.0, 1.795, -.20), .032, .044), ((.0, 1.79, -.20), (.0, 1.62, -.265), .054, .046), ((.0, 1.62, -.265), (.02, 1.40, -.262), .046, .008), ((-.02, 1.76, -.21), (-.055, 1.50, -.255), .038, .006),
              ((.02, 1.76, -.21), (.065, 1.53, -.258), .038, .006), ((.0, 1.80, -.19), (-.045, 1.835, -.25), .026, .004), ((.0, 1.80, -.19), (.04, 1.83, -.26), .026, .004)]
Y0 = 1.06   # cinto


def q_(hombre, mujer): return mujer if MUJER else hombre


def partes(p):
    """Devuelve lista de (material, distancia)."""
    m = espejo(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]; ax = m[..., 0]
    out = []
    cara = smin(eli(p, (0, 1.71, -.005), (.108, .125, .118)), eli(p, (0, 1.615, .032), q_((.078, .092, .086), (.069, .088, .082))), .06)
    cara = smin(cara, eli(p, (0, 1.545, .072), q_((.030, .024, .030), (.021, .022, .026))), .03)                       # barbilla
    cara = smin(cara, cap(p, (0, 1.675, .112), (0, 1.622, q_(.135, .128)), .009, q_(.014, .010)), .02)              # nariz
    cara = smin(cara, eli(m, (.112, 1.645, -.01), (.014, .032, .022)), .01)
    cara = smin(cara, cap(p, (0, 1.44, -.01), (0, 1.58, .0), q_(.054, .044), q_(.052, .042)), .02)
    out.append(('piel', cara))
    pelo = smin(eli(p, (0, 1.745, -.018), (.128, .120, .132)), eli(p, (0, 1.665, -.05), (.115, .100, .100)), .04)
    pelo = np.maximum(pelo, -np.maximum(eli(p, (0, 1.63, .125), (.108, .118, .125)), -(z - .015)))
    for a, b, r in MECHONES: pelo = smin(pelo, cap(p, a, b, r * 1.12, .008), .034)
    for a, b, r, r2 in COLETA: pelo = smin(pelo, cap(p, a, b, r, r2), .025)
    out.append(('pelo', pelo))
    out.append(('capa', np.hypot(np.hypot(x, y - q_(1.648, 1.790)) - .036, z + .165) - .014))              # cinta de la coleta
    out.append(('oro', eli(m, (.120, 1.60, -.005), (.009, .024, .009))))                        # pendientes
    # cuello alto de la túnica
    out.append(('lino', np.maximum(np.abs(np.hypot(x, (z + .012) * 1.05) - .083 - (y - 1.47) * .25) - .012, np.maximum(1.42 - y, y - 1.545 + np.clip(z, 0, .1) * .7))))
    out.append(('oscuro', aro(p, 1.485, .062, .06, .016, .035)))
    # capucha caída: pliegues rojos en la espalda y sobre el hombro derecho
    q = p.copy(); q[..., 1] = y + x * .10 - np.clip(z, -.2, .2) * .28
    cap_ = smin(aro(q, 1.435, .135, .115, .038, .042), aro(q, 1.39, .170, .130, .030, .036), .02)
    cap_ = np.maximum(cap_, z - .055 - np.clip(-x, 0, .2) * .15)
    cap_ = smin(cap_, eli(p, (-.03, 1.40, -.125), (.13, .075, .055)), .03)
    out.append(('capa', cap_))
    torso = smin(eli(p, (0, 1.30, 0), q_((.186, .185, .110), (.158, .180, .098))), eli(p, (0, 1.13, .0), q_((.150, .160, .102), (.122, .160, .088))), q_(.14, .08))
    torso = smin(torso, eli(m, q_((.155, 1.405, -.005), (.142, 1.408, -.005)), q_((.075, .055, .070), (.070, .048, .060))), .04)
    if MUJER: torso = smin(torso, eli(m, (.062, 1.295, .058), (.066, .066, .058)), .045)
    out.append(('lino', torso))
    out.append(('cinto', aro(p, Y0, q_(.145, .130), q_(.106, .098), .017, .028)))
    q = p.copy(); q[..., 1] = y - x * .22 + .055                                             # faja torcida
    out.append(('capa', smin(aro(q, Y0 - .055, q_(.152, .146), q_(.116, .112), .020, .034), aro(q, Y0 - .10, .160, .122, .017, .028), .015)))
    out.append(('capa', smin(eli(p, (-.055, .985, .125), (.034, .030, .026)), cap(p, (-.06, .97, .125), (-.085, .80, .150), .022, .008), .01)))
    # faldón de lino, roto y más largo por los lados
    r = q_(.135 + (Y0 - y) * .22, .128 + (Y0 - y) * .32); ang = np.arctan2(x, z)
    bajo = .775 - .13 * np.sin(np.abs(ang)) ** 2 - .05 * np.sin(ang) + .018 * np.sign(np.sin(ang * 23)) * np.abs(np.sin(ang * 23)) ** .5 - .05 * (np.abs(ang) > 2.0)
    fal = np.maximum(np.abs(np.hypot(x, z * 1.22) - r) - q_(.013, .017), np.maximum(y - Y0 + .02, bajo - y))
    raja = np.minimum(np.where(z > 0, np.abs(x + .02) - .008 - (Y0 - y) * .16, 9), np.where(z <= 0, np.abs(x) - .006 - (Y0 - y) * .10, 9))
    out.append(('lino', np.maximum(fal, -raja)))
    out.append(('cinto', np.maximum(np.maximum(np.abs(x + .185) - .038, np.abs(y - .93) - .058), np.abs(z - .02) - .052) - .01))   # bolsa
    out.append(('oro', eli(p, (.0, Y0, .118), (.027, .023, .012))))
    # correa cruzada con hebilla
    d = torso - .012
    out.append(('cinto', np.maximum(np.maximum(d, -d - .03), np.abs((x - .02) * .66 - (y - 1.27) * .75) - .021)))
    out.append(('oro', eli(p, (.03, 1.28, .130), (.024, .024, .012))))
    # mangas oscuras, brazales, guantes
    out.append(('oscuro', cap(m, (.19, 1.42, 0), (.485, 1.42, 0), q_(.060, .050), q_(.047, .040))))
    braz = np.minimum(cap(m, (.515, 1.42, 0), (.690, 1.42, 0), q_(.056, .048), q_(.043, .039)), np.maximum(np.abs(ax - .505) - .012, np.hypot(y - 1.42, z) - q_(.066, .057)) - .004)
    braz = np.minimum(braz, np.maximum(np.abs(ax - .655) - .010, np.hypot(y - 1.42, z) - q_(.054, .048)) - .003)
    out.append(('cuero', braz))
    guante = smin(eli(m, (.755, 1.42, .0), q_((.050, .040, .042), (.048, .035, .037))), cap(m, (.70, 1.42, 0), (.74, 1.42, 0), .038, .038), .02)
    out.append(('oscuro', guante))
    dedos = smin(eli(m, (.800, 1.412, .005), q_((.030, .036, .040), (.028, .032, .036))), cap(m, (.755, 1.435, .035), (.80, 1.425, .045), .014, .011), .008)
    out.append(('piel', dedos))
    # hombrera izquierda: tres láminas de acero y una roja debajo
    for k, (cx, cy, R, mat) in enumerate(((.205, 1.425, .098, 'hierro'), (.255, 1.415, .094, 'hierro'), (.305, 1.405, .088, 'hierro'), (.350, 1.398, .078, 'capa'))):
        R = R * q_(1, .88); c = p - np.array([cx, cy, 0]); l = np.linalg.norm(c / np.array([1, 1, 1.05]), axis=-1)
        lam = np.maximum(np.abs(l - R) - .0105, np.maximum(-c[..., 1] - .012 + .25 * np.abs(c[..., 2]), np.abs(c[..., 0] - .012) - .042))
        out.append((mat, lam))
    # piernas
    out.append(('pantalon', smin(cap(m, (.092, .95, 0), (.100, .52, .010), q_(.088, .087), q_(.063, .056)), eli(p, (0, .97, 0), q_((.140, .085, .098), (.150, .090, .100))), .04)))
    pier = cap(m, (.100, .52, .010), (.102, .28, -.012), q_(.061, .055), q_(.055, .047))
    out.append(('pantalon', np.where(x < 0, pier, 9)))
    out.append(('venda', np.where(x >= 0, pier - .004 + .004 * np.abs(np.sin(y * 95 + z * 20)), 9)))
    bota = cap(m, (.102, .31, -.012), (.102, .10, -.012), q_(.062, .056), q_(.054, .048))
    bota = smin(bota, eli(m, (.106, .052, .045), q_((.056, .056, .125), (.050, .054, .116))), .035)
    bota = np.minimum(bota, np.maximum(np.abs(np.hypot(ax - .102, z + .012) - .072 - (y - .30) * .15) - .011, np.abs(y - .305) - .034) - .003)
    for a in (.10, .165): bota = np.minimum(bota, np.maximum(cap(m, (.102, .31, -.012), (.102, .08, -.004), .070, .066), np.abs(y - a - (z + .01) * .35) - .012))
    out.append(('bota', np.maximum(bota, -y)))
    out.append(('oro', eli(m, (.165, .165, .02), (.012, .018, .018))))
    return out


def espada(p):   # la de la lámina, en la mano derecha; hoja hacia abajo, filos a +z y -z
    q = p - np.array([-.785, 1.42, .0]); x, y, z = q[..., 0], -q[..., 1], q[..., 2]; v = np.stack([x, y, z], -1); a = np.abs(z)
    L = .95
    ancho = np.where(y < .20, .034 + .010 * np.abs(np.sin((y - .08) * 26)), np.where(y < L - .16, .036, np.clip((L - y) / .16, 0, 1) * .036))
    mella = sum(.010 * np.clip(1 - np.abs(y - c) / .013, 0, 1) * (np.sign(z) == s) for c, s in ((.34, 1), (.47, -1), (.55, 1), (.70, -1)))
    hoja = np.maximum((np.abs(x) / .013 + a / np.maximum(ancho - mella, 1e-3) - 1) * .012, np.maximum(.085 - y, y - L))
    hoja = np.maximum(hoja, -np.maximum(np.maximum(a - .006, .0065 - np.abs(x)), np.maximum(.2 - y, y - .75)))
    guarda = np.maximum(np.abs(x) - .015, np.maximum(np.abs(y - .075 + a * .10) - .016 - .006 * np.cos(a * 60), a - .115)) - .003
    punta = (np.abs(x) / .016 + np.abs(y - .063) / .024 + np.abs(a - .125) / .034 - 1) * .014
    pomo = (np.abs(x) / .020 + np.abs(y + .150) / .045 + a / .032 - 1) * .018
    gema = np.minimum((np.abs(x) / .024 + np.abs(y - .075) / .022 + a / .014 - 1) * .012, (np.abs(x) / .024 + np.abs(y + .15) / .022 + a / .014 - 1) * .012)
    return [('acero', hoja), ('hierro', np.minimum(np.minimum(guarda, punta), pomo)), ('cinto', cap(v, (0, -.13, 0), (0, .07, 0), .015, .015)), ('gema', gema)]


def redes(f, lo, hi, h):   # superficie lisa a partir de la distancia ("surface nets")
    n = np.ceil((hi - lo) / h).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * h for i in range(3)], indexing='ij'), -1)
    V = f(g); S = V < 0
    c = np.zeros(tuple(n - 1) + (3,)); k = np.zeros(tuple(n - 1))
    s = [slice(None, -1), slice(1, None)]
    for e in range(3):
        o = [a for a in range(3) if a != e]
        for u in range(2):
            for v in range(2):
                i0 = [0] * 3; i1 = [0] * 3; i0[e], i1[e] = s[0], s[1]
                i0[o[0]] = i1[o[0]] = s[u]; i0[o[1]] = i1[o[1]] = s[v]
                A, B = V[tuple(i0)], V[tuple(i1)]; cr = (A < 0) != (B < 0)
                t = np.where(cr, A / np.where(cr, A - B, 1), 0)
                c[..., e] += t; c[..., o[0]] += cr * u; c[..., o[1]] += cr * v; k += cr
    act = k > 0; idx = -np.ones(act.shape, int); idx[act] = np.arange(act.sum())
    P = lo + (np.argwhere(act) + c[act] / k[act][:, None]) * h
    T = []
    for e in range(3):
        o = [(e + 1) % 3, (e + 2) % 3]
        i0 = [slice(1, -1)] * 3; i1 = [slice(1, -1)] * 3; i0[e], i1[e] = slice(0, -1), slice(1, None)
        A, B = S[tuple(i0)], S[tuple(i1)]; q = np.argwhere(A != B); base = q.copy(); base[:, o[0]] += 1; base[:, o[1]] += 1
        dentro = A[tuple(q.T)]
        def en(a, b):
            w = base.copy(); w[:, o[0]] -= a; w[:, o[1]] -= b; return idx[tuple(w.T)]
        a, b, cc, d = en(1, 1), en(0, 1), en(0, 0), en(1, 0)
        for x_, y_, z_ in ((a, b, cc), (a, cc, d)): T.append(np.where(dentro[:, None], np.stack([x_, z_, y_], -1), np.stack([x_, y_, z_], -1)))
    T = np.concatenate(T); e = .003; N = np.stack([f(P + e * d) - f(P - e * d) for d in np.eye(3)], -1)
    return P, N / np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None], T[(T >= 0).all(1)]


# --- Color: rampas tomadas del dibujo de Edu, de oscuro a claro
def rampa(*h): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in h], float)
RAMPAS = {'piel': rampa('a8694c', 'd0936c', 'ecb68c', 'fbd0a8'), 'pelo': rampa('17100f', '261a18', '38281f', '4e3a2c', '6b5140'),
          'capa': rampa('4a0c18', '78142a', 'a32030', 'c4343a'), 'lino': rampa('7d705f', 'a89a84', 'cbbea6', 'e4dac4'), 'oscuro': rampa('17161c', '24242c', '34353f', '474853'),
          'cuero': rampa('28170f', '40291c', '593a27', '785236'), 'cinto': rampa('27160f', '40281a', '5b3a24', '74502f'), 'oro': rampa('6e4c1c', 'b88a34', 'eccb70'),
          'hierro': rampa('23262d', '3d424c', '5f6671', '99a2ac'), 'pantalon': rampa('1b1a1c', '29282b', '39383c', '4a494e'), 'venda': rampa('4a4844', '6d6a63', '8f8b81', 'aba698'),
          'bota': rampa('24150f', '3a2519', '513625', '6d4b34'), 'acero': rampa('6c7886', '9fadb9', 'cdd8de', 'f2f7f8'), 'gema': rampa('0e5a60', '1f9c9e', '7be8dc')}


def pintar(c):
    """Color de cada cubo de PIX de lado (c: centros) y su zona: rojo piel, verde pantalón, azul botas. El juego tiñe cada una."""
    ps = partes(c) + [(a, d + .003) for a, d in espada(c)]
    D = np.stack([d for _, d in ps]); cual = D.argmin(0); forma = c.shape[:-1]
    x, y, z = c[..., 0], c[..., 1], c[..., 2]; ax = np.abs(x); ix, iy = np.floor(x / PIX + .5).astype(int), np.floor(y / PIX + .5).astype(int)
    ruido = rng.random(forma); col = np.zeros(forma + (3,)); ang = np.arctan2(x, z)
    # las partes se oscurecen donde otra las toca: así se leen los bordes desde lejos
    D2 = np.sort(D, 0)[:2]; junta = np.clip(1 - (D2[1] - D2[0]) / .016, 0, 1)
    for i, (mat, _) in enumerate(ps):
        R = RAMPAS[mat]; s = cual == i; n = len(R); t = np.full(forma, 1.9 if n > 3 else 1.2) + (ruido - .5) * .5
        if mat == 'pelo': t = 1.6 + .75 * np.sin(ang * 14 + y * 22) + (y - 1.72) * 5 + (ruido - .5) * .4
        elif mat == 'capa': t = 2.0 + np.sin(y * 150 + ang * 4) * .8 + (ruido - .5) * .3
        elif mat == 'lino':
            t = 2.4 + np.sin(ang * 9 + y * 7) * .55 + (ruido - .5) * .4 - (y < .82) * .5
            cruce = (z > 0) & (y > Y0 + .02) & (np.abs((x + .035) * .86 - (y - 1.20) * .42) < .016)
            ribete = cruce | ((z > 0) & (y > 1.25) & (y < 1.46) & (np.abs((x - .035) * .86 + (y - 1.27) * .5) < .014) & (x < .03))
            col[s & ribete] = RAMPAS['capa'][1 + (ruido > .5).astype(int)][s & ribete]; s = s & ~ribete
        elif mat == 'cuero': t = t - (np.abs(((ax - .52) / .045) % 1 - .5) > .40) * 1.0 + (np.abs(z) < .02) * .4
        elif mat == 'venda': t = 2.0 + np.sin(y * 95 + z * 20) * 1.3
        elif mat == 'pantalon': t = t + (z > .03) * .4 - (np.abs(ax - .1) < .006) * (z > 0) * 1.0
        elif mat == 'bota': t = t + (z > .05) * .3 - (y < .024) * 1.8 + (y > .27) * .8 - (np.abs(y - .1 - (z + .01) * .35) < .013) * .9 - (np.abs(y - .165 - (z + .01) * .35) < .013) * .9
        elif mat == 'hierro': t = 1.5 + np.sin(ang * 3 + y * 40) * .5 + (ruido - .5) * .7 + junta * 1.6
        elif mat == 'acero': t = np.where(np.abs(z) < .010, .5, 2.6) + (ruido - .5) * .8
        elif mat == 'piel': t = 2.15 + (ruido - .5) * .15 - ((y < 1.545) & (ax < .1)) * 1.3
        elif mat == 'gema': t = 1.2 + (ruido - .5)
        if mat not in ('hierro', 'gema', 'oro'): t = t - junta * 1.3
        col[s] = R[np.clip(np.round(t), 0, n - 1).astype(int)][s]
    zona = np.zeros(forma + (3,))
    for i, (mat, _) in enumerate(ps):
        if mat in ('piel', 'pantalon', 'bota'): zona[cual == i, ('piel', 'pantalon', 'bota').index(mat)] = 255
    # cara de la lámina: cejas rectas, ojos castaños, boca corta
    s = (cual == 0) & (z > .045) & (y > 1.53); a = np.abs(ix)
    f = lambda q, h: col.__setitem__(s & q, rampa(h)[0]); o = int(round(1.660 / PIX))
    def rasgo(q, h): f(q, h); zona[s & q] = 0   # ojos y cejas no cambian con la piel
    rasgo((a >= 2) & (a <= 6) & (iy == o + 1), '1d1212'); rasgo((a >= 2) & (a <= 5) & ((iy == o) | (iy == o - 1)), 'efe6da')
    rasgo((a >= 3) & (a <= 4) & (iy <= o) & (iy >= o - 1), '4a2a1c'); rasgo((a == 3) & (iy == o), '180d0c')
    if MUJER:   # pestañas, cejas finas y labios
        rasgo((a >= 6) & (a <= 7) & (iy == o + 2), '1d1212'); rasgo((a == 6) & (iy == o), '1d1212'); rasgo((a >= 3) & (a <= 6) & (iy == o + 4), '3a2620')
        f((a <= 1) & (iy == int(round(1.612 / PIX))), 'd9a07c'); f((a <= 2) & (iy == int(round(1.580 / PIX))), 'a8443f'); f((a <= 1) & (iy == int(round(1.580 / PIX)) - 1), 'c4625a')
    else:
        rasgo((a >= 2) & (a <= 6) & (iy == o + 4), '2b1b18'); rasgo((a >= 2) & (a <= 3) & (iy == o + 3), '2b1b18')
        f((a >= 2) & (a <= 5) & (iy == o - 2), 'cf946f'); f((a <= 1) & (iy == int(round(1.612 / PIX))), 'cd9070'); f((a <= 2) & (iy == int(round(1.580 / PIX))), 'a85f4e')
    return col, zona


def pesos(P, metal):
    W = np.zeros((len(P), 15)); x, y, z = P.T; ax = np.abs(x)
    s = lambda v, c, k: np.clip((v - c) / k + .5, 0, 1)
    for d, (br, mu) in (((x < 0), (3, 9)), ((x >= 0), (6, 12))):
        b = s(y, 1.325, .05) * s(ax, .20, .10) * d; e = s(ax, .485, .06); w = s(ax, .72, .03)
        W[:, br] += b * (1 - e); W[:, br + 1] += b * e * (1 - w); W[:, br + 2] += b * e * w
        l = s(-y, -.93, .09) * d; r = s(-y, -.52, .08); f = s(-y, -.12, .05)
        W[:, mu] += l * (1 - r); W[:, mu + 1] += l * r * (1 - f); W[:, mu + 2] += l * r * f
    queda = 1 - W.sum(1); c = s(y, 1.535, .05) * (np.hypot(x, z) < .4); t = s(y, 1.10, .12)
    W[:, 2] += queda * c; W[:, 1] += queda * (1 - c) * t; W[:, 0] += queda * (1 - c) * (1 - t)
    # la punta de la coleta baja del cuello pero es de la cabeza
    cola = (z < -.17) & (y > q_(1.47, 1.36)); W[cola] = 0; W[cola, 2] = 1
    # hombrera: casi toda del brazo, para que suba con él
    hom = (x > .12) & (x < .43) & (y > 1.40) & (y < 1.535) & (np.hypot(y - 1.42, z) > .068); W[hom] = 0; W[hom, 6] = .55; W[hom, 1] = .45
    W[metal] = 0; W[metal, 5] = 1
    return W


f = lambda p: np.min(np.stack([d for _, d in partes(p)]), 0)
fe = lambda p: np.min(np.stack([d for _, d in espada(p)]), 0)
P, N, T = redes(f, LO, HI, .0145)
Pe, Ne, Te = redes(fe, np.array([-.835, .44, -.19]), np.array([-.735, 1.64, .19]), .0085)
metal = np.r_[np.zeros(len(P), bool), np.ones(len(Pe), bool)]
T = np.r_[T, Te + len(P)]; P = np.r_[P, Pe]; N = np.r_[N, Ne]
W = pesos(P, metal)
# faldón, faja y bolsa: de la cadera arriba; abajo siguen al muslo de su lado
ps = partes(P); D = np.stack([d for _, d in ps]); cual = D.argmin(0)
ropa = np.isin(cual, [i for i, (m, _) in enumerate(ps) if m in ('lino', 'capa', 'cinto', 'oro')]) & (P[:, 1] < 1.08) & (P[:, 1] > .5) & ~metal
if MUJER: suelto = (cual == 1) & ~metal; W[suelto] = 0; W[suelto, 2] = 1   # la melena larga va con la cabeza, no con el hombro
k = np.clip((1.0 - P[:, 1]) / .30, 0, .8); lado = np.clip(P[:, 0] / .10 * .5 + .5, 0, 1)
W[ropa] = 0; W[ropa, 0] = (1 - k)[ropa]; W[ropa, 9] = (k * (1 - lado))[ropa]; W[ropa, 12] = (k * lado)[ropa]
orden = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, orden, 1); w4 /= w4.sum(1, keepdims=True)
n = np.ceil((HI - LO) / PIX).astype(int)
g = np.stack(np.meshgrid(*[(np.floor(LO[i] / PIX) + np.arange(n[i]) + .5 * (i == 2)) * PIX for i in range(3)], indexing='ij'), -1)
col, zona = (np.clip(a, 0, 255).astype(np.uint8) for a in pintar(g))
os.makedirs(os.path.join(RAIZ, 'modelos'), exist_ok=True)
json.dump({'p': np.round(P, 4).ravel().tolist(), 'n': np.round(N, 3).ravel().tolist(), 'i': T.ravel().tolist(), 'h': orden.ravel().tolist(), 'w': np.round(w4, 3).ravel().tolist(),
           'huesos': [[a, b, list(c)] for a, b, c in HUESOS], 'tam': n.tolist(), 'origen': [float(np.floor(LO[0] / PIX) - .5), float(np.floor(LO[1] / PIX) - .5), float(np.floor(LO[2] / PIX))], 'pixel': PIX},
          open(os.path.join(RAIZ, 'herramientas/%s_piezas.json' % NOMBRE), 'w'))
for que, a in (('color', col), ('zonas', zona)): open(os.path.join(RAIZ, 'herramientas/%s_%s.bin' % (NOMBRE, que)), 'wb').write(a.transpose(2, 1, 0, 3).tobytes())
print(len(P), 'puntos', len(T), 'caras', n)
