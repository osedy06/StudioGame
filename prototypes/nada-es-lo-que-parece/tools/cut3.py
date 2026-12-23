# PROTOTYPE - NOT FOR PRODUCTION
# Art pipeline script: the hero's sword attack, from Edu's sheet in flow-3 (ce2bc895).
# 3 rows (front, right side, back) x 4 frames (sword up, wind-up, strike, recovery). The left side is the
# right side mirrored. Scaled so the head matches the walking sheet, feet on one line, head centred.
import glob, os, numpy as np
from PIL import Image, ImageOps
from seg import comps
from cut import cutout, K
OUT = os.environ.get('ART_OUT', '/tmp/hd/a/')
A = glob.glob('/mnt/project-files/arte/flow-3/*ce2bc895.jpg')[0]
WALK_SCALE = 30 / 560           # the walking hero: a 560 px box becomes 30 world px
HEAD_WALK, HEAD_ATK = 212, 121  # hair height in each sheet (see /tmp/hd/measure.py)
s = WALK_SCALE * HEAD_WALK / HEAD_ATK * K
def head_x(img):
    a = np.asarray(img.convert('RGB')).astype(int); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = (r > 90) & (r < 200) & (g > 50) & (g < 140) & (b < 90) & (r - b > 50); m[int(a.shape[0] * 0.4):] = False
    xs = np.nonzero(m)[1]; return (xs.min() + xs.max()) / 2
boxes = comps(A); assert len(boxes) == 12
base = {0: 800, 1: 1570, 2: 2335}
for i, b in enumerate(boxes):
    row, col = i // 4, i % 4
    im = cutout(A, b, pad=4); hx = head_x(im)
    w = max(hx, im.width - hx) * 2; c = Image.new('RGBA', (int(w), im.height)); c.paste(im, (int(w / 2 - hx), 0))
    c = c.resize((max(1, round(c.width * s)), max(1, round(c.height * s))), Image.LANCZOS)
    a = np.asarray(c).copy(); a[..., 3] = np.where(a[..., 3] >= 140, 255, 0); c = Image.fromarray(a, 'RGBA')
    d = {0: 0, 1: 2, 2: 3}[row]
    c.save(f'{OUT}atk_{d}_{col}.png')
    if row == 1: ImageOps.mirror(c).save(f'{OUT}atk_1_{col}.png')
    print(d, col, c.size)
