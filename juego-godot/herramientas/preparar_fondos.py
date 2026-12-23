"""Prepara la hierba y los horizontes de Edu (arte/flow-4) para el juego.
Uso: python3 herramientas/preparar_fondos.py <carpeta flow-4>
La hierba viene con cada punto en 4x4 pixeles: se devuelve a su tamaño real."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
ORI = sys.argv[1]; SAL = os.path.join(os.path.dirname(__file__), '..', 'arte')
# --- hierba
a = np.asarray(Image.open(os.path.join(ORI, 'textura-hierba.png')).convert('RGB')).astype(float)
b = np.stack([a[y::4, x::4] for y in (1, 2) for x in (1, 2)]).mean(0)      # el centro de cada bloque, sin sus bordes
m0 = b.mean((0, 1)); b = np.clip((m0 + (b - m0) * .62) * [1.34, 1.34, 1.3] + 6, 0, 255)                              # más luz: el juego la oscurece con sus sombras
Image.fromarray(b.astype('uint8')).save(os.path.join(SAL, 'suelo', 'hierba_campo.png'))
g = nd.gaussian_filter(b.mean(2), .6, mode='wrap')
dx = np.roll(g, -1, 1) - np.roll(g, 1, 1); dy = np.roll(g, -1, 0) - np.roll(g, 1, 0)
n = np.stack([-dx / 60, dy / 60, np.ones_like(g)], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype('uint8')).save(os.path.join(SAL, 'suelo', 'hierba_campo_relieve.png'))
# --- horizontes
os.makedirs(os.path.join(SAL, 'cielo'), exist_ok=True)
CORTE = 580                                                                   # debajo está el primer plano, que no se usa
t = Image.open(os.path.join(ORI, 'fondo-atardecer.png')).convert('RGB'); W, H = t.size
noche = Image.open(os.path.join(ORI, 'fondo-noche.png')).convert('RGB').resize((W, H), Image.LANCZOS)
t = np.asarray(t).astype(float); noche = np.asarray(noche).astype(float)
dia = np.asarray(Image.open(os.path.join(ORI, 'fondo-dia.png')).convert('RGB').resize((W, H), Image.LANCZOS)).astype(float)
for nom, im in (('atardecer', t), ('noche', noche), ('dia', dia)): Image.fromarray(np.clip(im[:CORTE], 0, 255).astype('uint8')).save(os.path.join(SAL, 'cielo', nom + '.png'))
# el alba, mientras no haya dibujo propio: el atardecer más frío y claro, mezclado con el día
alba = t * [.62, .66, .8] + dia * [.38, .34, .3] + [10, 4, 12]
if os.path.exists(os.path.join(ORI, 'fondo-amanecer.png')): alba = np.asarray(Image.open(os.path.join(ORI, 'fondo-amanecer.png')).convert('RGB').resize((W, H), Image.LANCZOS)).astype(float)
Image.fromarray(np.clip(alba[:CORTE], 0, 255).astype('uint8')).save(os.path.join(SAL, 'cielo', 'alba.png'))
