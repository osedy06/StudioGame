"""Dibuja el zapato perdido del pantano: el objeto que se recoge, su relieve y el icono del inventario.
Uso: python3 juego-godot/herramientas/crear_zapato.py"""
import os
from PIL import Image

ARTE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'arte')
COLOR = {'o': (38, 24, 30), 'r': (150, 48, 52), 'R': (190, 74, 66), 'h': (226, 124, 98), 'd': (100, 32, 44),
         'i': (58, 36, 40), 's': (96, 66, 46), 'b': (232, 196, 110), 'm': (92, 116, 62)}
DIBUJO = """
......................
......................
...oooooo.............
..orRiiiio............
..orRiiiiioo..........
..orRRiiiio.ooo.......
..orrRRRRooohRRoo.....
..odrrRRbbRRRhhRRoo...
..odrrrRbbRRRRRRRRro..
..oddrrrRRRRRRRRrrro..
..odddrrrrrrrrrrrrdo..
..ossmddddddddddddso..
..osssooooossssssso...
...oooo....ooooooo....
......................
......................"""
filas = DIBUJO.strip('\n').split('\n')
im = Image.new('RGBA', (22, 22))
for y, f in enumerate(filas):
    for x, c in enumerate(f):
        if c in COLOR:
            im.putpixel((x, y + 4), COLOR[c] + (255,))
im = im.resize((44, 44), Image.NEAREST)
im.save(os.path.join(ARTE, 'interfaz', 'inventario', 'zapato.png'))
caja = im.getbbox()
suelto = im.crop((caja[0] - 1, caja[3] - 88, caja[2] + 1, caja[3]))  # con aire encima: en el suelo ha de verse pequeño
suelto.save(os.path.join(ARTE, 'objetos', 'zapato.png'))
plano = Image.new('RGBA', suelto.size, (128, 128, 255, 0))
plano.putalpha(suelto.split()[3])
plano.save(os.path.join(ARTE, 'objetos', 'zapato_relieve.png'))
