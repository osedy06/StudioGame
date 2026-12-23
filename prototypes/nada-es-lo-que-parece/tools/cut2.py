# PROTOTYPE - NOT FOR PRODUCTION
# Art pipeline script (one-off, paths point at the scratch folder where Edu's sheets were cut).
# Cuts the second batch of Edu's sheets (flow-2) plus the forest boss from flow-1.
import numpy as np, os
from PIL import Image
from scipy import ndimage
from seg import comps, mask_of
from cut import cutout, shrink
F2 = '/mnt/project-files/arte/flow-2/'; F1 = '/mnt/project-files/arte/flow/'
OUT = '/tmp/flow/out2/'; os.makedirs(OUT, exist_ok=True)
def f(d, prefix): return d + [x for x in os.listdir(d) if x.startswith(prefix)][0]
S = {}
def pick(path, pts, specs):
    bx = comps(path)
    for name, (x, y), size in zip([s[0] for s in specs], pts, [s[1] for s in specs]):
        b = [b for b in bx if b[0] <= x <= b[2] and b[1] <= y <= b[3]]
        b = max(b, key=lambda b: (b[2]-b[0])*(b[3]-b[1]))
        S[name] = shrink(cutout(path, b), **size)
q = f(F2, 'Ghost_queen_sprite_sheet_poses_0b4c4346')
pick(q, [(260, 850), (760, 800), (1250, 840), (260, 1900), (800, 2100), (1270, 1900)],
     [('q_calm', dict(h=72)), ('q_cast', dict(h=74)), ('q_lunge', dict(h=66)), ('q_scream', dict(h=72)), ('q_kneel', dict(h=46)), ('q_fade', dict(h=66))])
c = f(F2, 'Pixel_art_RPG_creature_sprites_8d9db6ce')
pick(c, [(230, 980), (590, 1020), (950, 970), (1300, 960), (230, 1840), (585, 1770), (945, 1780), (1300, 1770)],
     [('wolf_roar', dict(w=34)), ('wolf_sad', dict(w=32)), ('bunny', dict(w=14)), ('bunny_evil', dict(w=34)), ('slime', dict(w=16)), ('bat', dict(w=22)), ('skeleton', dict(h=28)), ('stump_alive', dict(h=26))])
k = f(F2, 'Pixel_art_RPG_crypt_assets_6e13deb9')
pick(k, [(255, 350), (766, 360), (1268, 360), (255, 1030), (760, 1020), (1275, 1020), (255, 1730), (765, 1710), (1275, 1735), (247, 2380), (765, 2390), (1275, 2390)],
     [('throne', dict(w=44)), ('coffin', dict(w=34)), ('coffin_open', dict(w=34)), ('statue', dict(h=42)), ('column', dict(h=40)), ('gate', dict(w=36)), ('tomb', dict(w=36)), ('banner', dict(h=30)), ('skulls', dict(w=28)), ('torch', dict(h=18)), ('stairs', dict(w=34)), ('arch', dict(w=46))])
it = f(F2, 'Pixel_art_RPG_item_icons_5762ec6d'); bx = comps(it)
bx = sorted(bx, key=lambda b: ((b[1] + b[3]) // 2 // 330, b[0]))
names = ['i_iron', 'i_crystal', 'i_essence', 'i_wood', 'i_leather', 'i_herb', 'i_bone', 'i_sword', 'i_sword_broken', 'i_sword_tempered',
         'i_shield', 'i_mirror', 'i_bell', 'i_lantern', 'i_pickaxe', 'i_book', 'i_key', 'i_potion', 'i_bread', 'i_letter']
rows = {}
for b in bx: rows.setdefault(round(((b[1] + b[3]) / 2 - 850) / 335), []).append(b)
ordered = [b for r in sorted(rows) for b in sorted(rows[r], key=lambda b: b[0])]
print('items', len(ordered))
for n, b in zip(names, ordered): S[n] = shrink(cutout(it, b), w=14) if (b[2]-b[0]) >= (b[3]-b[1]) else shrink(cutout(it, b), h=14)
e = f(F1, 'Eyeless_monster'); S['beast'] = shrink(cutout(e, comps(e)[0]), h=58)
m = f(F1, 'Pixel_mirror_knight'); S['knight'] = shrink(cutout(m, comps(m)[0]), h=60)
t = f(F1, 'Creature_holding'); S['thief'] = shrink(cutout(t, comps(t)[0]), h=44)
# motive pictures: four panels of the 2x2 illustration
il = Image.open(f(F2, 'Four_pixel_art_illustrations_grid_0cf874b1')).convert('RGB'); Wd, Hd = il.size
for i, n in enumerate(['m_lost', 'm_flee', 'm_gold', 'm_dream']):
    x0 = (i % 2) * Wd // 2; y0 = (i // 2) * Hd // 2
    p = il.crop((x0 + 40, y0 + 40, x0 + Wd // 2 - 40, y0 + Hd // 2 - 40)).resize((84, 150), Image.LANCZOS).quantize(colors=48, dither=Image.NONE).convert('RGBA')
    S[n] = p
for k2, v in S.items(): v.save(OUT + k2 + '.png')
print({k2: v.size for k2, v in S.items()})
