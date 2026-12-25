import gi,os,glob
gi.require_version('Rsvg','2.0')
from gi.repository import Rsvg
import cairo
from PIL import Image,ImageDraw,ImageFont
H=os.path.expanduser('~')
def svg(data,s):
    if isinstance(data,str): data=data.encode()
    h=Rsvg.Handle.new_from_data(data)
    surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,s,s);c=cairo.Context(surf)
    r=Rsvg.Rectangle();r.x=r.y=0;r.width=r.height=s
    h.render_document(c,r);surf.flush()
    return Image.frombuffer('RGBa',(s,s),bytes(surf.get_data()),'raw','BGRa',surf.get_stride(),1).convert('RGBA')
def load(p,s):
    if p.endswith('.svg'):
        return svg(open(p,'rb').read(),s)
    return Image.open(p).convert('RGBA').resize((s,s),Image.LANCZOS)
def find(theme,name):
    roots=[H+'/.local/share/icons','/usr/share/icons',H+'/.local/share/flatpak/exports/share/icons','/var/lib/flatpak/exports/share/icons']
    best=None
    for r in roots:
        for e in('svg','png'):
            for f in glob.glob(f'{r}/{theme}/**/{name}.{e}',recursive=True):
                if '/symbolic' in f: continue
                k=9999 if 'scalable' in f else max([int(x.split('x')[0]) for x in f.split('/') if x.split('x')[0].isdigit()] or [0])
                if best is None or k>best[0]: best=(k,f)
    return best and best[1]
