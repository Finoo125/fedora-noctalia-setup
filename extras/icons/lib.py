# SPDX-License-Identifier: GPL-3.0-or-later
# (not MIT like the rest of the repository: the folder outline below comes from the Colloid icon theme, GPL-3.0)
"""What the looks' icon styles (hotaru.py, hanami.py, mocha.py, hearth.py, goldenhour.py, glass.py, graphite.py) share: reading icons, taking a logo off its tile, colours, folders."""
import re
import numpy as np
import gi,os,glob
gi.require_version('Rsvg','2.0')
from gi.repository import Rsvg
import cairo
from PIL import Image,ImageDraw,ImageFont,ImageFilter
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
S=512
BLUE={'3daee9','1d99f3','5294e2','4285f4','3daee6','1e92ff','60c0f0','5ea5fb','3889e9'}
def rgb(h):return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
M1=np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]])
M2=np.array([[.2104542553,.793617785,-.0040720468],[1.9779984951,-2.428592205,.4505937099],[.0259040371,.7827717662,-.8086757660]])
I1,I2=np.linalg.inv(M1),np.linalg.inv(M2)
def lab(c):return np.cbrt(np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)@M1.T)@M2.T
def unlab(l):
    c=np.clip(((l@I2.T)**3)@I1.T,0,1);return np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)
def arr(i):return np.asarray(i.convert('RGBA')).astype(np.float32)/255
def img(a):return Image.fromarray((np.clip(a,0,1)*255).round().astype('uint8'),'RGBA')
def blur(a,r):return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)))/255.
def flat(c,a):return img(np.dstack([np.broadcast_to(rgb(c),a.shape+(3,)),a]))
def hexof(c):return '#%02x%02x%02x'%tuple((np.clip(c,0,1)*255).round().astype(int))
def fit(i,frac):
    b=i.getchannel('A').point(lambda v:255 if v>12 else 0).getbbox()
    if not b:return i
    i=i.crop(b);s=frac*S/max(i.size);i=i.resize((max(1,round(i.width*s)),max(1,round(i.height*s))),Image.LANCZOS)
    o=Image.new('RGBA',(S,S));o.paste(i,((S-i.width)//2,(S-i.height)//2),i);return o
# ---- apps
def cutbg(i,x,inset):
    """remove the flat colour of a tile; returns logo, tile colour (lab), how uneven the tile was"""
    a=arr(i);best=None;y=np.arange(S)
    for q in(x,1-x):
        c=a[:,int(q*S)];ok=np.where(c[:,3]>.97)[0];ok=ok[(ok>.2*S)&(ok<.8*S)]
        if len(ok)<S*.3:continue
        f=np.stack([np.polyval(np.polyfit(ok,c[ok,k],1),y) for k in range(3)],1);e=float(np.abs(f[ok]-c[ok,:3]).mean())
        if best is None or e<best[0]:best=(e,f)
    if best is None:return i,None,9
    f=lab(np.clip(best[1],0,1));d=np.linalg.norm(lab(a[...,:3])-f[:,None,:],axis=-1)
    m=Image.new('L',(S*2,S*2),0);ImageDraw.Draw(m).rounded_rectangle([int(v*S*2) for v in inset[:4]],int(inset[4]*S*2),fill=255)
    k=np.clip((d-.05)/.13,0,1)*a[...,3]*(np.asarray(m.resize((S,S),Image.LANCZOS))/255)
    return img(np.dstack([a[...,:3],k])),f[S//2],best[0]
def cover(i):return float((arr(i)[...,3]>.5).mean())
def tint(i,bg):
    a=arr(i);l=lab(a[...,:3]);w=a[...,3]>.5
    if bg is None or not w.any():return i
    C=np.hypot(l[...,1],l[...,2])
    if np.hypot(bg[1],bg[2])<.05 or np.median(C[w])>.05:return i
    t=np.clip(1-C/.06,0,1)[...,None]
    new=np.dstack([.42+.36*l[...,0],np.full(C.shape,bg[1]*.95),np.full(C.shape,bg[2]*.95)])
    return img(np.dstack([unlab(l*(1-t)+new*t),a[...,3]]))
def deep(i,lift=0):
    """logos for light squares: own strong colours, nothing near white"""
    a=arr(i);l=lab(a[...,:3]);C=np.hypot(l[...,1],l[...,2]);t=np.clip(1-C/.05,0,1)
    w=a[...,3]>.5;n0=l[...,0]
    white=w.any() and ((C[w]<.05)&(n0[w]>.7)).mean()>.6      # nearly all-white logo: draw it dark
    Ln=np.interp(n0,[0,.4,.7,1],[.92,.75,.45,.30]) if white else np.interp(n0,[0,.5,.8,1],[.24,.48,.80,.985])
    Lc=.24+.54*n0
    if w.any() and (C[w]>.05).any():
        m=np.median(Lc[w&(C>.05)])
        if m>.62:Lc=Lc-(m-.62)
    y=np.exp(-((np.arctan2(l[...,2],l[...,1])-1.6)/.3)**2)*np.clip(C/.09,0,1);Lc=Lc*(1-y)+y*(.22+.66*n0)   # yellow must stay light, or it turns olive
    L=Lc*(1-t)+t*Ln
    return img(np.dstack([unlab(np.dstack([L,l[...,1:]*1.02])),a[...,3]]))
def shade(i):
    """soft shadow, so white parts of a logo show on cream"""
    a=i.getchannel('A').filter(ImageFilter.GaussianBlur(7)).point(lambda v:int(v*.42));o=Image.new('RGBA',i.size,(58,54,46,0));o.putalpha(a)
    r=Image.new('RGBA',i.size);r.alpha_composite(o,(0,3));r.alpha_composite(i);return r
def solid(i):
    b=i.getchannel('A').point(lambda v:255 if v>200 else 0);bb=b.getbbox()
    if not bb:return False
    c=np.asarray(b.crop(bb))>0;w,h=bb[2]-bb[0],bb[3]-bb[1];return c.mean()>.9 and .9<w/h<1.1
def bleed(i,mask,z=1.):
    """a picture that is square already (or nearly): fill the whole square with it"""
    b=i.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox();i=i.crop(b);s=round(S*56/64*z)+4;i=i.resize((s,s),Image.LANCZOS)
    o=Image.new('RGBA',(S,S));o.alpha_composite(i,((S-s)//2,(S-s)//2)) if s<=S else o.paste(i,((S-s)//2,(S-s)//2),i)
    o.putalpha(Image.fromarray(np.minimum(np.asarray(o.getchannel('A')),np.asarray(mask))));return o
def hue(l):
    """main colour of a logo, and whether it is a single colour"""
    a=arr(l);q=lab(a[...,:3])[a[...,3]>.6];C=np.hypot(q[:,1],q[:,2]);k=C>.05
    if not k.size or k.mean()<.25:return None,False
    h=np.arctan2(q[k,2],q[k,1]);w=C[k];H,e=np.histogram(h,24,(-np.pi,np.pi),weights=w);m=e[H.argmax()]+np.pi/24
    near=np.abs(np.angle(np.exp(1j*(h-m))))<.6
    if not near.any():return None,False
    return np.array([q[k][near][:,0].mean(),np.median(C[k][near])*np.cos(m),np.median(C[k][near])*np.sin(m)]),(w[near].sum()/w.sum())>.86
def white(l):
    a=arr(l);L=lab(a[...,:3])[...,0];v=L[a[...,3]>.6]
    if not v.size:v=L[a[...,3]>.1]
    if not v.size:return l
    lo,hi=np.percentile(v,[5,95]);t=np.clip((L-lo)/max(hi-lo,.12),0,1) if hi-lo>.10 else np.ones_like(L)
    o=np.dstack([.80+.18*t,np.zeros_like(L),np.full_like(L,.008)]);return img(np.dstack([unlab(o),a[...,3]]))
def square(i):
    b=i.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox()
    if not b:return False
    w,h=b[2]-b[0],b[3]-b[1];return abs(w-h)<.05*max(w,h) and (arr(i.crop(b))[...,3]>.5).mean()>.9
PAPFIRST={'krita','org.kde.krita'}      # Colloid draws these as a picture on a tile
def logo(job,frac):
    """an app's logo without its tile, FRAC of the icon big; how it was made ("...-art": a square picture, to be cut to the
    tile's shape); the angle of its main colour (None: it is grey)"""
    n,c,p,o=job;bg=None;how='logo'
    if p and (n.startswith('ms-') or n in PAPFIRST):c=None;o=None
    if c:
        i=load(c,S);l,bg,e=cutbg(i,.11,(.085,.085,.915,.9,.17));cv=cover(l)
        b=l.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox() or (0,0,1,1)
        off=max(abs(b[0]+b[2]-S),abs(b[1]+b[3]-S))/2/S          # logo cut in half: not a flat tile
        if not(e<.03 and .015<cv<.62 and off<.12 and (arr(l)[...,3]>.6).any()):
            bg=None
            if p:l=load(p,S);how='papirus'
            else:l=i;how='loose'
    else:l=load(o or p,S);how='own'
    if how in('own','loose') and square(l):return l,how+'-art',None
    l=fit(l,frac);k,_=hue(l)
    if k is None and bg is not None and np.hypot(bg[1],bg[2])>.04:k=bg
    return l,how,None if k is None else np.arctan2(k[2],k[1])
def rounded(m,r):
    """a rounded square's shape, M from the edge"""
    i=Image.new('L',(S*2,S*2));ImageDraw.Draw(i).rounded_rectangle([m*2,m*2,(S-m)*2-1,(S-m)*2-1],r*2,fill=255);return i.resize((S,S),Image.LANCZOS)
def own(l,h):
    """for light tiles: the logo in its real colours; a white or grey one takes the app's colour (h, None: a dark plum)"""
    q=arr(l);L=lab(q[...,:3]);v=L[...,0];C=np.hypot(L[...,1],L[...,2]);w=q[...,3]>.6
    if not w.any():w=q[...,3]>.1
    if not w.any():return l
    if (C[w]>.05).mean()<.25:
        a,b=np.percentile(v[w],[4,96]);n=np.clip(1-(b-v)/max(b-a,.3),0,1);c=.15 if h is not None else .03;h=h if h is not None else -.1
        return img(np.dstack([unlab(np.dstack([.46+.16*n,np.full(v.shape,c*np.cos(h)),np.full(v.shape,c*np.sin(h))])),q[...,3]]))
    white=(C<.04)&(v>.85)                             # white parts inside a coloured logo show on the white tile
    return img(np.dstack([unlab(np.dstack([np.where(white,.80,np.clip(v,0,.78+.1*(C>.1))),L[...,1:]])),q[...,3]]))
# ---- folders
BACK="m8.3493 8.996h10.187c2.8348 0 2.9596 0.10961 5.8283 2.3812 2.6345 1.9881 3.5832 1.6252 7.0454 1.6252h24.236c2.4085-0.01263 4.3647 1.9419 4.3542 4.3504v26.293c0.004189 2.4065-1.9477 4.3583-4.3542 4.3541h-47.295c-2.405 0.002095-4.3546-1.9492-4.3504-4.3541v-30.296c-0.0041836-2.405 1.9454-4.3562 4.3504-4.3541z"
def folder(t,front,rim,back,ink,extra=''):
    """Colloid's folder in a look's colours: front (two colours, top and bottom), its rim, the back and the symbol (ink); other
    folder colours keep their (softened) colour. extra is drawn on the front. None: not a folder drawing"""
    body=re.sub(r'<defs\b.*?</defs>|<image\b[^>]*/>','',t,flags=re.S)
    g=[m for m in re.finditer(r'<rect\b[^>]*fill="url\(#[^>]*/>',body)]
    k=3.7795 if 'viewBox="0 0 16.933' in t else 1
    first=re.search(r'<path\b[^>]*\bd="[mM](8\.3[45]|2\.21 2\.38)[^>]*/>',body)
    if not first:return None
    m=(re.search(r'Highlight\s*\{\s*color:\s*(#[0-9a-fA-F]{6})',t) if 'Highlight' in first[0] else None) or re.search(r'fill="(#[0-9a-fA-F]{3,6})"',first[0])
    if not m:return None
    col=m[1].lower() if len(m[1])==7 else '#'+''.join(c*2 for c in m[1][1:].lower())
    if len(g)==1 and re.search(r'width="(5[56]\.?\d*|14\.8\d*)"',g[0][0]):y=round(float(re.search(r'\by="([\d.]+)"',g[0][0])[1])*k)      # 17 closed, 29 open
    elif re.search(r'd="M2\.21 7\.67h',body):y=29
    else:return None
    if col in('#60c0f0','#f7d775','#ffd485'):f1,f2=front
    else:
        l=lab(rgb(col)[None])[0];l=np.array([.45+.42*l[0],l[1]*.75,l[2]*.75]);f1,f2,rim=[hexof(unlab((l+np.array([d,0,0]))[None])[0]) for d in(0,.03,.08)]
    sym=body[g[0].end():body.rindex('</svg>')] if len(g)==1 else ''
    sym=sym.replace('currentColor',ink)
    sym=re.sub(r'\sopacity="0?\.\d+"','',sym);sym=re.sub(r'(fill|stroke)="#[0-9a-fA-F]{3,6}"',rf'\1="{ink}"',sym);sym=re.sub(r'opacity:0?\.\d+','opacity:1',sym)
    if k!=1:sym=f'<g transform="scale({k})">{sym}</g>'
    return f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="64" height="64" viewBox="0 0 64 64"><defs><linearGradient id="hf" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{f1}"/><stop offset="1" stop-color="{f2}"/></linearGradient><clipPath id="hc"><rect x="4" y="{y}" width="56" height="{55-y}" rx="4.35"/></clipPath></defs>
<path d="{BACK}" fill="{back}"/><rect x="4" y="{y-1}" width="56" height="20" rx="4.35" fill="#000" opacity=".18"/><rect x="4" y="{y}" width="56" height="{55-y}" rx="4.35" fill="url(#hf)"/><path clip-path="url(#hc)" transform="translate(0 {y-17})" d="M4 22.35v-1C4 18.95 5.95 17 8.35 17h47.3C58.05 17 60 18.95 60 21.35v1C60 19.95 58.05 18 55.65 18H8.35C5.95 18 4 19.95 4 22.35z" fill="{rim}"/>{extra.format(y=y-17)}<g fill="{ink}">{sym}</g></svg>'''
