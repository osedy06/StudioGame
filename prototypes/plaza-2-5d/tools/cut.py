# PROTOTYPE - NOT FOR PRODUCTION
# Cuts Edu's Google Flow sheets into the wall, roof, ground and prop textures of the 2.5D plaza.
# Slanted walls and roofs are straightened so they can be put on real 3D houses.
# Hero sprites are copied from ../nada-es-lo-que-parece/assets/art (already cut at 3x).
import glob, os, shutil, sys
import numpy as np
from PIL import Image
from scipy import ndimage
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, 'assets/art/')
SHEETS = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/arte/flow/'
B = Image.open(glob.glob(SHEETS + 'Medieval_pixel*')[0]).convert('RGB')
T = Image.open(glob.glob(SHEETS + 'Pixel_art_RPG_tileset*')[0]).convert('RGB')
UP, LOW, TIL = (250, 60), (250, 1300), (30, 220)   # origins the coordinates below are measured from
def rect(im, o, x0, y0, x1, y1): return im.crop((o[0] + x0, o[1] + y0, o[0] + x1, o[1] + y1))
def quad(im, o, tl, tr, br, bl, w, h):
    p = [c + d for q in (tl, bl, br, tr) for c, d in zip(q, o)]
    return im.transform((w, h), Image.QUAD, p, Image.BICUBIC)
def save(n, im, q=92): im.convert('RGB').save(OUT + n + '.jpg', quality=q, subsampling=0)
def unmagenta(im):  # small magenta corners left in a wall crop take the nearest wall colour
    a = np.asarray(im).copy().astype(int); bad = (a[..., 0] > 130) & (a[..., 2] > 120) & (a[..., 1] < 95)
    bad = ndimage.binary_dilation(bad, iterations=2)
    if bad.any() and not bad.all():
        i = ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True); a = a[i[0], i[1]]
    return Image.fromarray(a.astype(np.uint8))
walls = {
    'tav_wing': rect(B, UP, 180, 712, 474, 1236), 'cot_wing': rect(B, UP, 206, 228, 452, 516), 'ruin_wing': rect(B, LOW, 180, 812, 440, 1342),
    'tav_side': quad(B, UP, (754, 866), (878, 812), (864, 1142), (742, 1222), 170, 350),
    'cot_side': quad(B, UP, (712, 304), (832, 254), (832, 440), (710, 512), 160, 200),
    'cot_main': rect(B, UP, 484, 326, 704, 508),
    'ruin_main': rect(B, LOW, 512, 982, 722, 1312),
    'slate': quad(B, LOW, (432, 186), (790, 182), (706, 370), (348, 372), 358, 230),
    'thatch': rect(B, UP, 492, 142, 690, 316),
}
tm = rect(B, UP, 520, 878, 742, 1216)             # the tavern's painted barrels are removed: real 3D ones stand there
tm.paste(tm.crop((128, 292, 222, 338)), (0, 292)); tm.paste(tm.crop((128, 292, 222, 338)), (60, 292))
pl = tm.crop((12, 196, 44, 226))
for x in range(0, 160, 32): tm.paste(pl, (x, 262))
walls['tav_main'] = tm
for n, im in walls.items(): save(n, unmagenta(im))
def seamless(im, m):  # blends the borders over themselves so the tile repeats
    a = np.asarray(im).astype(float); H, W = a.shape[:2]
    w = np.clip(np.arange(m) / m, 0, 1); w = (w > np.random.default_rng(3).random((H, m)) * .6 + .2)[..., None]
    a[:, :m] = np.where(w, a[:, :m], a[:, W - m:]); a = a[:, :W - m]
    w = np.clip(np.arange(m) / m, 0, 1); w = (w[:, None] > np.random.default_rng(4).random((m, a.shape[1])) * .6 + .2)[..., None]
    a[:m] = np.where(w, a[:m], a[H - m:]); return Image.fromarray(a[:H - m].astype(np.uint8))
save('cobble', rect(T, TIL, 620, 49, 850, 279).resize((176, 176), Image.LANCZOS))
save('grass', seamless(rect(T, TIL, 26, 42, 180, 285).resize((128, 202), Image.LANCZOS), 20))
save('dirt', seamless(rect(T, TIL, 376, 110, 508, 225), 16))
save('cap', rect(T, TIL, 318, 572, 566, 610)); save('wall', rect(T, TIL, 318, 638, 566, 772)); save('flag', rect(T, TIL, 318, 526, 566, 566))
save('cliff', rect(T, TIL, 152, 652, 274, 772)); save('water', seamless(rect(T, TIL, 904, 42, 1152, 288), 24))
save('plank', rect(T, TIL, 962, 582, 1094, 606))
sys.path.insert(0, os.path.join(HERE, '../nada-es-lo-que-parece/tools'))
from seg import mask_of
def sprite(n, x, y, w):
    m = ndimage.binary_opening(mask_of(T), iterations=2) if not hasattr(sprite, 'm') else sprite.m
    if not hasattr(sprite, 'm'): sprite.m = m; sprite.lab = ndimage.label(ndimage.binary_dilation(m, iterations=5))[0]
    l = sprite.lab[y - 20:y + 20, x - 20:x + 20].max(); ys, xs = np.where((sprite.lab == l) & m)
    s = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    al = ndimage.binary_erosion(m[s] & (sprite.lab[s] == l), iterations=1); rgb = np.asarray(T)[s].copy()
    i = ndimage.distance_transform_edt(~al, return_distances=False, return_indices=True); rgb = rgb[i[0], i[1]]  # colour runs past the edge: no dark or pink fringe
    im = Image.fromarray(np.dstack([rgb, al * np.uint8(255)]), 'RGBA'); h = round(im.height * w / im.width)
    im = im.resize((w, h), Image.LANCZOS); a = np.asarray(im).copy(); a[..., 3] = np.where(a[..., 3] > 128, 255, 0); Image.fromarray(a, 'RGBA').save(OUT + n + '.png')
for n, x, y, w in [('tree', 190, 1330, 270), ('bush', 460, 1460, 190), ('flowers', 960, 1480, 110), ('mushrooms', 1170, 1480, 90), ('lamp', 526, 2500, 84), ('sign', 1262, 2480, 96), ('bench', 960, 2490, 170), ('stall', 360, 2440, 200)]: sprite(n, x, y, w)
src = os.path.join(HERE, '../nada-es-lo-que-parece/assets/art/')
for f in glob.glob(src + 'hero_*.png') + glob.glob(src + 'atk_*.png') + [src + v + '.png' for v in ('v_woman', 'v_oldbroom', 'v_girl', 'v_smith')]: shutil.copy(f, OUT)
