"""Prepara las texturas repetibles de Edu (arte/flow-4) para el juego.
Uso: python3 herramientas/preparar_texturas.py <carpeta flow-4>
Todas vienen con cada punto en 4x4 pixeles: se devuelven a su tamaño real (256 puntos, 5,12 metros en el juego)."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
ORI = sys.argv[1]; ARTE = os.path.join(os.path.dirname(__file__), '..', 'arte')


def leer(n):
    a = np.asarray(Image.open(os.path.join(ORI, 'textura-%s.png' % n)).convert('RGB')).astype(float)
    return np.stack([a[y::4, x::4] for y in (1, 2) for x in (1, 2)]).mean(0)


def igualar(b, s=20):
    """Quita los cambios lentos de color, que son los que delatan el borde al repetirse."""
    return b - np.stack([nd.gaussian_filter(b[..., c], s, mode='nearest') for c in range(3)], 2) + b.mean((0, 1))


def color(b, gana=(1, 1, 1), contraste=1.0, viveza=1.0):
    m = b.mean((0, 1)); b = m + (b - m) * contraste
    g = b.mean(2, keepdims=True)
    return np.clip((g + (b - g) * viveza) * gana, 0, 255)


def guardar(b, destino, fuerza=60.0, relieve=True):
    Image.fromarray(b.astype('uint8')).save(os.path.join(ARTE, destino + '.png'))
    if relieve:
        g = nd.gaussian_filter(b.mean(2), .6, mode='wrap')
        dx = np.roll(g, -1, 1) - np.roll(g, 1, 1); dy = np.roll(g, -1, 0) - np.roll(g, 1, 0)
        n = np.stack([-dx / fuerza, dy / fuerza, np.ones_like(g)], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
        Image.fromarray(((n * .5 + .5) * 255).astype('uint8')).save(os.path.join(ARTE, destino + '_relieve.png'))


guardar(color(igualar(leer('tierra')), (1.02, 1.04, 1.08), 1.5, .85), 'suelo/tierra')
guardar(color(leer('suelo-bosque'), (1.05, 1.05, 1.1), .8, .8), 'suelo/hojarasca')
guardar(color(leer('muro-piedra'), (.96, .96, 1.0), 1.1)[:64, :128], 'suelo/muro')
roca = igualar(leer('roca-cueva'), 32)
guardar(color(roca, (1.75, 1.7, 1.85), 1.1), 'suelo/roca', 80.0)
guardar(color(roca, (1.5, 1.42, 1.58), 1.1), 'suelo/acantilado_cueva', 80.0)
guardar(color(leer('tejas'), (.9, .92, .95), .95, .82), 'casas/tejas')
# un tablón tumbado, entre dos juntas de hierro, para vigas, barandas y puentes
m = leer('madera-2')
t = np.rot90(m[40:115, 66:80])
t = color(t, (1.58, 1.52, 1.46), 1.15); t[0] *= 1.12; t[-1] *= .55
guardar(np.clip(t, 0, 255), 'objetos/tabla')
