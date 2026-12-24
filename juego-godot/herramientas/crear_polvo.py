"""Dibuja las cuatro nubecillas de polvo y humo (arte/interfaz/polvo.png): bolas pintadas en tres tonos, con el borde limpio.
Uso: python3 juego-godot/herramientas/crear_polvo.py"""
import os
import numpy as np
from PIL import Image
T, S = 256, 3
rng = np.random.default_rng(4)
def nubecilla():
    n = T * S; y, x = np.mgrid[0:n, 0:n] / n; alto = np.full((n, n), -1.); luz = np.zeros((n, n))
    bolas = [(.5, .54, .25)] + [(.5 + np.cos(a) * r, .56 + np.sin(a) * r * .8, rng.uniform(.10, .17)) for a, r in zip(np.linspace(0, 2 * np.pi, 9, False) + rng.uniform(-.2, .2, 9), rng.uniform(.17, .25, 9))]
    for cx, cy, r in bolas:
        d = ((x - cx) ** 2 + (y - cy) ** 2) / r ** 2; z = np.sqrt(np.clip(1 - d, 0, 1)) * r + r * .4
        k = (d < 1) & (z > alto); alto[k] = z[k]; luz[k] = ((-(x - cx) * .45 - (y - cy) * .8) / r + np.sqrt(np.clip(1 - d, 0, 1)) * .45)[k]
    dentro = alto > -1; onda = .05 * np.sin(x * 60 + 3 * np.sin(y * 41)) ; l = luz + onda
    c = np.select([l > .62, l > .18, l > -.25], [.86, .73, .59], .46)
    im = np.dstack([c, c * .95, c * .92, dentro * 1.]); im[~dentro, :3] = .7
    p = im[..., 3:]; im = np.concatenate([im[..., :3] * p, p], 2).reshape(T, S, T, S, 4).mean((1, 3)); im[..., :3] /= np.maximum(im[..., 3:], 1e-3); im[im[..., 3] < .004, :3] = .7
    return im
h = np.vstack([np.hstack([nubecilla(), nubecilla()]), np.hstack([nubecilla(), nubecilla()])])
Image.fromarray((h.clip(0, 1) * 255).astype('u1')).save(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'arte/interfaz/polvo.png'))
