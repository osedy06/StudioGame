# PROTOTYPE - NOT FOR PRODUCTION
# Art pipeline script (one-off, paths point at the scratch folder where Edu's sheets were cut).
import numpy as np, json, os
from PIL import Image
from scipy import ndimage
from seg import mask_of, comps
F = '/mnt/project-files/arte/flow/'
K = int(os.environ.get('ART', '1'))  # detail factor: sprites are cut K times finer than the world grid
OUT = os.environ.get('ART_OUT', '/home/user/StudioGame/prototypes/plaza-robleda-arte/assets/flow/')
os.makedirs(OUT, exist_ok=True)
def f(prefix): return F + [x for x in os.listdir(F) if x.startswith(prefix)][0]
def cutout(path, box, pad=4):
    im = Image.open(path).convert('RGB'); x0, y0, x1, y1 = box
    im = im.crop((x0 - pad, y0 - pad, x1 + pad, y1 + pad))
    m = mask_of(im); m = ndimage.binary_opening(m, iterations=2); m = ndimage.binary_erosion(m, iterations=1)
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=3))
    if n > 1:  # keep only the big parts (drops stray specks)
        sizes = ndimage.sum(m, lab, range(1, n + 1)); keep = [i + 1 for i, s in enumerate(sizes) if s > sizes.max() * 0.02]
        m = m & np.isin(lab, keep)
    a = np.dstack([np.asarray(im), (m * 255).astype(np.uint8)])
    return Image.fromarray(a, 'RGBA')
def shrink(img, w=None, h=None):
    W0, H0 = img.size
    w = w and round(w * K); h = h and round(h * K)
    if w and not h: h = round(H0 * w / W0)
    if h and not w: w = round(W0 * h / H0)
    s = img.resize((w, h), Image.LANCZOS)
    a = np.asarray(s).copy(); a[..., 3] = np.where(a[..., 3] >= 140, 255, 0)
    return Image.fromarray(a, 'RGBA')
def main():
    sprites = {}
    # hero walk: rows down, left, right, up
    hw = f('Adventurer_sprite'); boxes = comps(hw)
    for i, b in enumerate(boxes): sprites[f'hero_{i // 4}_{i % 4}'] = shrink(cutout(hw, b), h=30)
    sprites['hero_stand'] = shrink(cutout(f('Adventurer_standing'), comps(f('Adventurer_standing'))[0]), h=30)
    # buildings
    bb = f('Medieval_pixel_art_building'); boxes = comps(bb)
    for name, b, w in zip(['cottage', 'tavern', 'smithy', 'ruin'], boxes, [96, 128, 108, 100]): sprites[name] = shrink(cutout(bb, b), w=w)
    # villagers
    vv = f('Medieval_villagers'); boxes = [b for b in comps(vv) if (b[2] - b[0]) > 100]; boxes.sort(key=lambda b: b[0])
    merged = []
    for b in boxes: merged.append(b)
    fish = merged[2]; merged[2] = (fish[0], fish[1], 874, fish[3])
    for name, b in zip(['v_woman', 'v_smith', 'v_fisher', 'v_young', 'v_girl', 'v_hood'], merged):
        hgt = round((b[3] - b[1]) / 500 * 30)
        sprites[name] = shrink(cutout(vv, b), h=hgt)
    om = f('Old_man_sweeping'); sprites['v_oldbroom'] = shrink(cutout(om, comps(om)[0]), h=31)
    q = f('Ghost_queen'); sprites['queen'] = shrink(cutout(q, comps(q)[0]), h=56)
    cr = f('Critter_hiding'); cb = comps(cr)[0]; full = cutout(cr, cb)
    sprites['critter_reveal'] = shrink(full, h=40)
    # while it pretends, the hole in the costume is patched with cloth from lower down the robe
    dis = full.copy(); patch = full.crop((844, 1504, 1204, 1849))
    from PIL import ImageDraw as _D
    pm = Image.new('L', patch.size, 0); _D.Draw(pm).ellipse((0, 0, patch.width - 1, patch.height - 1), fill=255)
    dis.paste(patch, (469, 1159), pm)
    sprites['critter'] = shrink(dis, h=40)
    # objects and nature from the sheet
    ts = f('Pixel_art_RPG_tileset'); boxes = comps(ts)
    def at(x, y): return [b for b in boxes if b[0] <= x <= b[2] and b[1] <= y <= b[3]][0]
    for name, (x, y), size in [('tree', (190, 1400), dict(w=54)), ('bush', (460, 1460), dict(w=22)), ('rocks', (720, 1470), dict(w=22)), ('flowers', (960, 1480), dict(w=14)),
                               ('mushrooms', (1170, 1480), dict(w=12)), ('stump', (1380, 1490), dict(w=16)),
                               ('well', (140, 2440), dict(w=36)), ('stall', (360, 2440), dict(w=44)), ('lamp', (548, 2440), dict(h=30)), ('barrel', (655, 2500), dict(w=12)),
                               ('crate', (795, 2500), dict(w=14)), ('bench', (960, 2500), dict(w=26)), ('campfire', (1130, 2510), dict(w=16)), ('sign', (1270, 2480), dict(w=15)), ('chest', (1410, 2500), dict(w=16))]:
        sprites[name] = shrink(cutout(ts, at(x, y)), **size)
    # cobblestone tile, cut from the inside of the swatch
    cob = Image.open(ts).convert('RGB').crop((650, 269, 880, 499)).resize((32 * K, 32 * K), Image.LANCZOS).convert('RGBA'); sprites['cobble'] = cob
    # one palette for everything: unify colours (only at K=1; finer sprites keep their own colours)
    if K > 1:
        for k, s in sprites.items(): s.save(OUT + k + '.png')
        print(len(sprites), {k: v.size for k, v in sprites.items()}); raise SystemExit
    allw = sum(s.width for s in sprites.values()); maxh = max(s.height for s in sprites.values())
    atlas = Image.new('RGBA', (allw, maxh)); x = 0
    for s in sprites.values(): atlas.paste(s, (x, 0)); x += s.width
    pal = atlas.convert('RGB').quantize(colors=56, method=Image.MEDIANCUT)
    for k, s in sprites.items():
        rgb = s.convert('RGB').quantize(palette=pal, dither=Image.NONE).convert('RGB')
        a = s.getchannel('A'); out = rgb.convert('RGBA'); out.putalpha(a); out.save(OUT + k + '.png')
    print(len(sprites), {k: v.size for k, v in sprites.items()})

if __name__ == '__main__': main()
