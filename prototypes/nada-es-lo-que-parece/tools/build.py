# PROTOTYPE - NOT FOR PRODUCTION
# Builds assets.js (every PNG in assets/art as a data URL) and the single-file dist HTML.
import base64, glob, os, json
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
art = {}
for f in sorted(glob.glob(os.path.join(root, 'assets/art/*.png')) + glob.glob(os.path.join(root, 'assets/art/*.jpg'))):
    mime = 'image/jpeg' if f.endswith('.jpg') else 'image/png'
    art[os.path.basename(f)[:-4]] = f'data:{mime};base64,' + base64.b64encode(open(f, 'rb').read()).decode()
open(os.path.join(root, 'assets.js'), 'w').write('// PROTOTYPE - NOT FOR PRODUCTION\n// Edu\'s art, cut out and inlined (built by tools/build.py).\nwindow.ASSETS = ' + json.dumps(art) + ';\n')
html = open(os.path.join(root, 'index.html')).read()
import re
def inline(m):
    src = m.group(1)
    return '<script>\n' + open(os.path.join(root, src)).read().replace('</script', '<\\/script') + '\n</script>'
out = re.sub(r'<script src="([^"]+)"></script>', inline, html)
os.makedirs(os.path.join(root, 'dist'), exist_ok=True)
open(os.path.join(root, 'dist/nada-es-lo-que-parece.html'), 'w').write(out)
print('assets', len(art), 'dist bytes', len(out))
