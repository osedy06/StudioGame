# PROTOTYPE - NOT FOR PRODUCTION
# Art pipeline script (one-off, paths point at the scratch folder where Edu's sheets were cut).
import os
from PIL import Image
A = '/home/user/StudioGame/prototypes/plaza-robleda-arte/assets/flow/'; B = '/tmp/flow/out2/'
OUT = '/home/user/StudioGame/prototypes/nada-es-lo-que-parece/assets/art/'
sp = {}
for d in (A, B):
    for f in os.listdir(d): sp[f[:-4]] = Image.open(d + f).convert('RGBA')
keep = {k: v for k, v in sp.items() if k.startswith('m_')}
work = {k: v for k, v in sp.items() if not k.startswith('m_')}
allw = sum(s.width for s in work.values()); maxh = max(s.height for s in work.values())
atlas = Image.new('RGBA', (allw, maxh)); x = 0
for s in work.values(): atlas.paste(s, (x, 0)); x += s.width
pal = atlas.convert('RGB').quantize(colors=72, method=Image.MEDIANCUT)
for k, s in work.items():
    rgb = s.convert('RGB').quantize(palette=pal, dither=Image.NONE).convert('RGBA'); rgb.putalpha(s.getchannel('A')); rgb.save(OUT + k + '.png')
for k, s in keep.items(): s.save(OUT + k + '.png')
print(len(sp))
