# PROTOTYPE - NOT FOR PRODUCTION
# Joins art and code into one HTML file that opens with a double click.
import base64, json, os
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rd = lambda p, m='r': open(os.path.join(root, p), m).read()
url = lambda p: 'data:image/png;base64,' + base64.b64encode(rd(p, 'rb')).decode()
art = 'const ART = ' + json.dumps(dict(atlas=url('assets/atlas.png'), cover=url('assets/cover.png'), meta=json.loads(rd('assets/atlas.json')))) + ';'
code = '\n'.join(rd(f'src/{f}.js') for f in ['config', 'core', 'scene', 'fx', 'hero', 'foes', 'main'])
out = rd('index.template.html').replace('<!--CODE-->', '<script>\n' + art + '\n' + code.replace('</script', '<\\/script') + '\n</script>')
open(os.path.join(root, 'sala-de-lado.html'), 'w').write(out)
print('sala-de-lado.html', len(out), 'bytes')
