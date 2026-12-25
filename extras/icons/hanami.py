# SPDX-License-Identifier: GPL-3.0-or-later
"""Hanami's icons: the apps' own logos on a round white-pink tile, pink folders with a cherry blossom, light file types."""
from lib import *
import lib
from PIL import ImageFilter
BASE,PAPIRUS,INHERITS='Colloid-Light','Papirus-Light','Colloid-Light,breeze,hicolor'
COMMENT='Round app icons and pink folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only blue turns pink
OWNDRAW=FROMPAP=set()
PAPFIRST={'krita','org.kde.krita'}      # Colloid draws these as a picture on a tile
def blur(a,r):return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)))/255.
def flat(c,a):return img(np.dstack([np.broadcast_to(rgb(c),a.shape+(3,)),a]))
Y,X=(np.mgrid[0:S,0:S]+.5)/S;D=np.hypot(X-.5,Y-.5);DISC=np.clip((.437-D)*S/2,0,1);RING=flat('#f3b6ca',np.clip(1-np.abs(D-.432)*S/2.5,0,1))
MASK=Image.fromarray((DISC*255).round().astype('uint8'));SHADOW=flat('#b0607f',np.roll(blur(DISC,8),6,0)*.28)
TILE=SHADOW.copy();TILE.alpha_composite(img(np.dstack([rgb('#ffffff')*(1-Y[...,None])+rgb('#fde4ec')*Y[...,None],DISC])));TILE.alpha_composite(RING)
def own(l,h):
    """the logo in its real colours; a white or grey one takes the app's colour (h, None: a dark plum)"""
    q=arr(l);L=lab(q[...,:3]);v=L[...,0];C=np.hypot(L[...,1],L[...,2]);w=q[...,3]>.6
    if not w.any():w=q[...,3]>.1
    if not w.any():return l
    if (C[w]>.05).mean()<.25:
        a,b=np.percentile(v[w],[4,96]);n=np.clip(1-(b-v)/max(b-a,.3),0,1);c=.15 if h is not None else .03;h=h if h is not None else -.1
        return img(np.dstack([unlab(np.dstack([.46+.16*n,np.full(v.shape,c*np.cos(h)),np.full(v.shape,c*np.sin(h))])),q[...,3]]))
    white=(C<.04)&(v>.85)                             # white parts inside a coloured logo show on the white tile
    return img(np.dstack([unlab(np.dstack([np.where(white,.80,np.clip(v,0,.78+.1*(C>.1))),L[...,1:]])),q[...,3]]))
def art(i):
    """a picture that is square already (games): cut round"""
    r=SHADOW.copy();r.alpha_composite(bleed(i,MASK));r.alpha_composite(RING);return r
def app(job):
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
    if how in('own','loose') and square(l):return art(l),how+'-art'
    l=fit(l,.58);k,_=hue(l)
    if k is None and bg is not None and np.hypot(bg[1],bg[2])>.04:k=bg
    r=TILE.copy();r.alpha_composite(own(l,None if k is None else np.arctan2(k[2],k[1])));return r,how
BLOSSOM='<g transform="translate(0 {y})" fill="#fff" opacity=".6">'+''.join(f'<path d="M50.500 26c-3.400-2.500-3.400-6.300-1.300-8l1.300 1.300 1.300-1.300c2.100 1.700 2.100 5.500-1.300 8z" transform="rotate({a} 50.500 27)"/>' for a in range(0,360,72))+'</g>'
def folder(t):return lib.folder(t,('#ffc6d8','#f9a3bf'),'#ffe3ec','#e27197','#a83563',BLOSSOM)
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('d94d7e' if h in BLUE else 'f7bccf' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
