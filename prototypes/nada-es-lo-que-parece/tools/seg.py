# PROTOTYPE - NOT FOR PRODUCTION
# Art pipeline script (one-off, paths point at the scratch folder where Edu's sheets were cut).
import numpy as np, sys, json
from PIL import Image
from scipy import ndimage
def mask_of(im):
    a = np.asarray(im.convert('RGB')).astype(int); r,g,b = a[...,0],a[...,1],a[...,2]
    mag = (r > 150) & (b > 150) & (g < 120) & (abs(r - b) < 90)
    return ~mag
def comps(path, minarea=400):
    im = Image.open(path); m = mask_of(im)
    m2 = ndimage.binary_opening(m, iterations=2)
    m3 = ndimage.binary_dilation(m2, iterations=6)
    lab, n = ndimage.label(m3)
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        ys, xs = sl; area = (ys.stop - ys.start) * (xs.stop - xs.start)
        if area < minarea: continue
        out.append((xs.start, ys.start, xs.stop, ys.stop))
    out.sort(key=lambda b: (b[1] // 120, b[0]))
    return out
if __name__ == '__main__':
    for p in sys.argv[1:]:
        print(p.split('/')[-1][:30], comps(p))
