"""Recorta de las láminas de Edu lo que usa el mundo abierto: acantilados, roca, criaturas, vecinos y objetos.

Uso: python3 juego-godot/herramientas/recortar_mundo.py <carpeta assets/art del juego web>
Necesita las mismas láminas que recortar_arte.py. Los dibujos con transparencia salen del juego web (50 pixeles por metro).
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
WEB = sys.argv.pop(1).rstrip('/') + '/'
import recortar_arte as r

t = lambda x0, y0, x1, y1: r.T.crop((x0, y0 + 220, x1, y1 + 220))
r.guardar('suelo/roca', r.sin_costura(t(1272, 78, 1440, 248), 22))
r.guardar('suelo/acantilado', r.sin_costura(t(166, 648, 306, 776), 20))
r.guardar('suelo/acantilado_cueva', r.sin_costura(t(664, 596, 884, 726), 24))

# flequillo de hierba que cuelga del borde de los acantilados: solo se queda lo verde
f = r.sin_magenta(t(150, 586, 306, 650))
a = np.asarray(f).astype(int)
verde = (a[..., 1] > a[..., 0] * 1.06) & (a[..., 1] > a[..., 2] * 1.3)
verde = ndimage.binary_opening(verde, iterations=1)
verde[:22] = True
n = a.shape[1]
m = 24
q = np.dstack([a, verde * 255]).astype(np.uint8)
w = np.arange(m) / m
c = (w > np.random.default_rng(5).random((q.shape[0], m)) * .4 + .3)[..., None]
q[:, :m] = np.where(c, q[:, :m], q[:, n - m:])
Image.fromarray(q[:, :n - m], 'RGBA').save(os.path.join(r.RAIZ, 'arte/suelo/flequillo.png'))

LISTA = {
    'criaturas': dict(slime='babosa', wolf_roar='lobo_fiero', wolf_sad='lobo_manso', bunny='conejo', bunny_evil='bestia_palida',
                      stump='tocon', stump_alive='tocon_vivo', skeleton='esqueleto', critter='disfrazado', critter_reveal='disfrazado_descubierto', bat='murcielago'),
    'vecinos': dict(v_girl='lia', v_fisher='nico', v_young='emi', v_hood='capa'),
    'objetos': dict(rocks='rocas', chest='cofre', arch='arco', gate='verja', column='columna', statue='estatua', tomb='tumba', coffin='ataud',
                    coffin_open='ataud_abierto', banner='estandarte', skulls='calaveras', throne='trono', torch='antorcha', campfire='hoguera',
                    i_bell='campana', i_iron='hierro', i_crystal='cristal', i_essence='esencia', i_key='llave', i_shield='escudo',
                    i_letter='carta', i_book='libro', i_lantern='farol_mano', i_potion='pocion', q_calm='reina_quieta', critter='x'),
}
LISTA['objetos'].pop('critter')
for carpeta, cosas in LISTA.items():
    os.makedirs(os.path.join(r.RAIZ, 'arte', carpeta), exist_ok=True)
    for viejo, nuevo in cosas.items():
        r.figura(f'{carpeta}/{nuevo}', Image.open(WEB + viejo + '.png'))
os.makedirs(os.path.join(r.RAIZ, 'arte/historia'), exist_ok=True)
for viejo, nuevo in dict(m_dream='sueno', m_flee='huida', m_gold='oro', m_lost='perdida').items():
    Image.open(WEB + viejo + '.png').convert('RGB').save(os.path.join(r.RAIZ, f'arte/historia/{nuevo}.png'))
