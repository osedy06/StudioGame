# PROTOTYPE - NOT FOR PRODUCTION
# Cuts Edu's Google Flow sheets into one atlas (assets/atlas.png + assets/atlas.json).
# Each sheet is an enlarged pixel drawing: sampling the centre of every enlarged pixel gives back the
# original drawing, pixel by pixel, so nothing is blurred. Hero and skeleton are also cut into joints.
import glob, json, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = '/mnt/project-files/arte/'
# sheet: (file, width in original pixels)
SHEETS = dict(hero=('flow-3/*ce2bc895*', 270), beasts=('flow-2/*45821b8e*', 451), crypt=('flow-2/*6e13deb9*', 288),
              cryptBig=('flow-2/*34029c7e*', 540), tiles=('flow/*b7164727*', 540), icons=('flow-2/*5762ec6d*', 358),
              cover=('flow-2/*e7d22068*', 270))


def sheet(name):
    """The sheet at its original pixel size: mean of the middle of each enlarged pixel."""
    pat, w = SHEETS[name]
    a = np.asarray(Image.open(glob.glob(ART + pat)[0]).convert('RGB')).astype(np.float32)
    g = a.shape[1] / w
    h = round(a.shape[0] / g)
    acc = 0
    offs = (-0.2, 0, 0.2)
    for oy in offs:
        for ox in offs:
            ys = np.clip(((np.arange(h) + 0.5 + oy) * g).astype(int), 0, a.shape[0] - 1)
            xs = np.clip(((np.arange(w) + 0.5 + ox) * g).astype(int), 0, a.shape[1] - 1)
            acc = acc + a[ys][:, xs]
    return acc / 9, g


def key(a):
    """Magenta to transparent, and the magenta tint taken off the edges."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mag = (r > 135) & (b > 125) & (g < 115) & (np.abs(r - b) < 95)
    alpha = ~mag
    near = ndimage.binary_dilation(mag, iterations=2)
    spill = np.clip(np.minimum(r, b) - g, 0, None) * near
    out = a.copy()
    out[..., 0] -= spill * 0.85
    out[..., 2] -= spill
    return np.dstack([out.clip(0, 255), alpha * 255.0]).astype(np.uint8)


def cut(sh, g, box, specks=True):
    """box in photo pixels -> trimmed RGBA, without loose specks."""
    x0, y0, x1, y1 = box
    c = key(sh)[max(0, int((y0 - 6) / g)):int(np.ceil((y1 + 6) / g)), max(0, int((x0 - 6) / g)):int(np.ceil((x1 + 6) / g))].copy()
    if specks:
        lab, n = ndimage.label(c[..., 3] > 0, structure=np.ones((3, 3)))
        for i, s in enumerate(ndimage.sum(c[..., 3] > 0, lab, range(1, n + 1))):
            if s < 6: c[lab == i + 1] = 0
    return c


def poly(shape, pts, s=1.0):
    m = Image.new('L', (shape[1], shape[0]), 0)
    ImageDraw.Draw(m).polygon([(x * s, y * s) for x, y in pts], fill=1)
    return np.asarray(m).astype(bool)


def split(img, parts, s=1.0):
    """First polygon that holds a pixel keeps it. Returns name -> full-size layer."""
    free = img[..., 3] > 0
    out = {}
    for name, pts in parts:
        m = poly(img.shape, pts, s) & free
        free = free & ~m
        layer = img.copy()
        layer[~m] = 0
        out[name] = layer
    left = img.copy()
    left[~free] = 0
    return out, left


sprites = {}   # name -> (rgba, origin x, origin y) ; origin = joint the part turns around


def add(name, layer, ox=0, oy=0):
    ys, xs = np.nonzero(layer[..., 3])
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    sprites[name] = (layer[y0:y1, x0:x1], float(ox - x0), float(oy - y0))


def skeleton():
    sh, g = sheet('beasts')
    im = cut(sh, g, (804, 1465, 1118, 1824))
    s = 3.29 / g
    parts = [
        ('skull', [(24, 0), (60, 0), (60, 31), (52, 43.5), (38, 43), (35, 37), (37, 31), (33, 30), (24, 29)]),
        ('sword', [(66, 58), (90, 14), (97, 14), (97, 34), (88, 46), (76, 62), (81, 63), (81, 69), (75, 69), (69, 63), (60, 57), (60, 51), (65, 52)]),
        ('sword2', [(55, 71), (62, 70), (65, 74), (63, 80), (55, 80)]),
        ('foreF', [(50, 53), (56, 54), (62, 60), (68, 60), (72, 66), (70, 74), (62, 74), (60, 69), (50, 63)]),
        ('upF', [(47, 41), (51, 41), (54, 52), (55, 58), (49, 60), (47, 52)]),
        ('upB', [(22, 36), (24, 42), (15, 55), (6, 53), (8, 48), (17, 36)]),
        ('foreB', [(4, 49), (15, 53), (13, 68), (18, 72), (18, 78), (15, 84), (2, 84), (2, 72), (6, 66)]),
        ('footB', [(8, 100.5), (25, 100.5), (26, 112), (8, 112)]),
        ('footF', [(41, 98.5), (64, 98.5), (64, 108), (41, 108)]),
        ('shinB', [(18, 87), (29, 84), (28, 92), (21, 101), (9, 101), (12, 94)]),
        ('thighB', [(21, 72), (26, 72), (28, 86), (19, 88)]),
        ('shinF', [(45, 84), (56, 84), (55, 93), (53, 99), (43, 99), (45, 92)]),
        ('thighF', [(41, 71), (46, 71), (57, 80), (56, 85), (45, 85), (44, 77)]),
        ('pelvis', [(17, 61), (27, 61), (29, 64), (33, 64), (35, 61), (47, 61), (47, 78), (40, 84), (33, 88), (17, 82)]),
        ('torso', [(18, 28), (52, 28), (52, 62), (18, 66)]),
    ]
    L, left = split(im, parts, s)
    print('skeleton left over px', int((left[..., 3] > 0).sum()))
    L['sword'] = np.maximum(L['sword'], L.pop('sword2'))
    # the grip is hidden by the hand in the drawing: paint it so the sword is whole when it turns
    p = Image.fromarray(L['sword']); d = ImageDraw.Draw(p)
    d.line([(61 * s, 74 * s), (69 * s, 62 * s)], fill=(74, 44, 30, 255), width=3)
    L['sword'] = np.asarray(p)
    J = dict(neck=(35, 39), shF=(48, 43), elF=(51.5, 57), haF=(66, 67), shB=(20.5, 39), elB=(10, 51.5), haB=(9, 75),
             hiB=(23.5, 74), knB=(24, 87), anB=(16, 101), hiF=(43, 73), knF=(52, 82.5), anF=(48, 98.5), waist=(31, 64), tip=(94, 18))
    J = {k: (x * s, y * s) for k, (x, y) in J.items()}
    at = dict(skull='neck', sword='haF', foreF='elF', upF='shF', upB='shB', foreB='elB', footB='anB', footF='anF',
              shinB='knB', thighB='hiB', shinF='knF', thighF='hiF', pelvis='waist', torso='waist')
    for k, j in at.items(): add('sk_' + k, L[k], *J[j])
    return J


def hero():
    sh, g = sheet('hero')
    boxes = [(68, 1178, 318, 1570), (402, 1235, 742, 1570), (770, 1235, 1184, 1570), (1190, 1235, 1479, 1570)]
    F = [cut(sh, g, b) for b in boxes]
    # cape on the left of the body (the game draws a moving one), legs from frame 1
    cape = {1: [(0, 60), (0, 28), (20, 15.5), (22, 18), (20, 21), (20.5, 33), (17.5, 37), (17.5, 60)],
            2: [(0, 60), (0, 28), (18, 15.5), (20, 17), (19, 21), (18.8, 33), (16, 37), (16, 60)],
            3: [(0, 60), (0, 28), (16, 15.5), (18, 18), (14.5, 21), (14.5, 33), (13.5, 37), (13.5, 60)],
            0: [(0, 72), (0, 40), (12, 36.5), (16.5, 37), (18.5, 47), (15, 48), (15, 72)]}
    cape0b = [(32, 28), (46, 28), (46, 72), (33, 72), (32, 47), (31, 37), (33, 34)]
    waist = {0: 51.5, 1: 40.6, 2: 40.6, 3: 40.6}
    hip = {0: (24, 51), 1: (28, 41), 2: (26, 41), 3: (23.5, 41)}
    for i, f in enumerate(F):
        up = f.copy()
        up[int(round(waist[i])):] = 0
        up[poly(f.shape, cape[i])] = 0
        if i == 0: up[poly(f.shape, cape0b)] = 0
        add(f'he_up{i}', up, *hip[i])
    f = F[1].copy()
    r, gg = f[..., 0].astype(int), f[..., 1].astype(int)
    f[(r > gg * 2.2 + 12)] = 0   # red cape seen between the legs
    f[poly(f.shape, cape[1]) & (np.arange(f.shape[0])[:, None] < 47)] = 0
    legs, _ = split(f, [('bootF', [(30, 47), (39, 47), (43, 58), (31, 58)]), ('thighF', [(29.5, 40), (40, 40), (40, 47.5), (30.5, 47.5)]),
                        ('bootB', [(13, 46.6), (17, 48), (23, 50), (20, 60), (10, 60), (10, 53)]), ('thighB', [(16, 40), (26, 40), (26, 50), (17, 49), (15, 46)])])
    add('he_thighF', legs['thighF'], 34, 41); add('he_bootF', legs['bootF'], 35, 47)
    add('he_thighB', legs['thighB'], 23, 41); add('he_bootB', legs['bootB'], 18, 48.5)


def flat(name, sheet_name, box, mirror=False):
    sh, g = CACHE.setdefault(sheet_name, None) or CACHE.__setitem__(sheet_name, sheet(sheet_name)) or CACHE[sheet_name]
    c = cut(sh, g, box)
    if mirror: c = c[:, ::-1]
    h, w = c.shape[:2]
    ys, xs = np.nonzero(c[..., 3])
    add(name, c, (xs.min() + xs.max() + 1) / 2, ys.max() + 1)


CACHE = {}


def main():
    J = skeleton()
    hero()
    flat('column', 'crypt', (621, 754, 904, 1297)); flat('statue', 'crypt', (95, 764, 415, 1302)); flat('gate', 'crypt', (1088, 796, 1462, 1249))
    flat('tomb', 'crypt', (47, 1556, 463, 1908)); flat('banner', 'crypt', (600, 1503, 930, 1925)); flat('skulls', 'crypt', (1083, 1604, 1467, 1866))
    flat('torch', 'crypt', (132, 2194, 362, 2566)); flat('throne', 'crypt', (63, 80, 447, 610)); flat('arch', 'crypt', (1083, 2130, 1466, 2641))
    flat('columnBig', 'cryptBig', (660, 733, 850, 1310)); flat('statueBig', 'cryptBig', (79, 732, 437, 1321))
    flat('campfire', 'tiles', (1063, 2437, 1199, 2573)); flat('chest', 'tiles', (1345, 2433, 1483, 2574)); flat('mushrooms', 'tiles', (1100, 1410, 1247, 1554))
    flat('bush', 'tiles', (354, 1360, 578, 1556)); flat('rocks', 'tiles', (614, 1380, 837, 1559)); flat('tree', 'tiles', (45, 1192, 341, 1556))
    flat('shield', 'icons', (74, 1410, 313, 1652)); flat('crystal', 'icons', (375, 727, 583, 984)); flat('wisp', 'icons', (680, 729, 852, 979))
    flat('lantern', 'icons', (971, 1402, 1129, 1659)); flat('bone', 'icons', (362, 1075, 597, 1310)); flat('bat', 'beasts', (388, 1534, 759, 1750))
    # atlas
    order = sorted(sprites, key=lambda k: -sprites[k][0].shape[0])
    W, x, y, rowh, pos = 512, 0, 0, 0, {}
    for k in order:
        h, w = sprites[k][0].shape[:2]
        if x + w + 1 > W: x, y, rowh = 0, y + rowh + 1, 0
        pos[k] = (x, y); x += w + 1; rowh = max(rowh, h)
    atlas = np.zeros((y + rowh, W, 4), np.uint8); meta = {}
    for k in order:
        im, ox, oy = sprites[k]; (x, y), (h, w) = pos[k], im.shape[:2]
        atlas[y:y + h, x:x + w] = im
        meta[k] = [x, y, w, h, round(ox, 2), round(oy, 2)]
    Image.fromarray(atlas).save(ROOT + '/assets/atlas.png')
    cov, _ = sheet('cover')
    Image.fromarray(cov.clip(0, 255).astype(np.uint8)).save(ROOT + '/assets/cover.png')
    json.dump(dict(s=meta, joints={k: [round(a, 2), round(b, 2)] for k, (a, b) in J.items()}), open(ROOT + '/assets/atlas.json', 'w'))
    print('atlas', atlas.shape, len(meta), 'cover', cov.shape)


if __name__ == '__main__': main()
