"""Mapa de rugosidad de suelos, paredes y tejados. Va en el canal alfa de cada _relieve.png, así se lee a la vez que el relieve.
Lo claro y saliente queda más pulido; las juntas y lo oscuro, mate. Pasarlo después de preparar_texturas.py o recortar_arte.py.
Uso: python3 herramientas/crear_rugosidad.py
"""
import os
import numpy as np
from PIL import Image

ARTE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'arte')
# de lo más pulido a lo más mate de cada material (0 espejo, 1 mate)
SUELO = {'empedrado': (.42, .9), 'losa': (.38, .85), 'muro': (.5, .95), 'borde': (.45, .9), 'roca': (.45, .95), 'acantilado': (.6, 1), 'acantilado_cueva': (.4, .95),
	'tierra': (.8, 1), 'hierba': (.72, 1), 'hierba_campo': (.72, 1), 'hojarasca': (.65, 1), 'agua': (.15, .3)}
CASAS = {'tejas': (.4, .9), 'pizarra': (.35, .85), 'paja': (.75, 1)}

def crear(carpeta, nombre, pulido, mate):
	ruta = os.path.join(ARTE, carpeta, nombre)
	gris = np.asarray(Image.open(ruta + '.png').convert('L'), float)
	bajo, alto = np.percentile(gris, (5, 95))
	claro = np.clip((gris - bajo) / max(alto - bajo, 1), 0, 1)
	rugoso = mate + (pulido - mate) * claro ** 1.5
	rel = Image.open(ruta + '_relieve.png').convert('RGB')
	rel.putalpha(Image.fromarray((rugoso * 255).astype('uint8')).resize(rel.size))
	rel.save(ruta + '_relieve.png')

for n, (a, b) in SUELO.items():
	crear('suelo', n, a, b)
for f in sorted(os.listdir(os.path.join(ARTE, 'casas'))):
	n = f[:-len('_relieve.png')]
	if f.endswith('_relieve.png') and os.path.exists(os.path.join(ARTE, 'casas', n + '.png')):
		crear('casas', n, *CASAS.get(n, (.6, 1)))
