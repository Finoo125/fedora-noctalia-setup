# SPDX-License-Identifier: GPL-3.0-or-later
"""Glass' icons: white logos on see-through tiles in each app's own colour, with a light edge, and folders of frosted glass."""
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Dark','Papirus-Dark','Colloid-Dark,breeze-dark,hicolor'
COMMENT='White logos on tiles of coloured glass, glass folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only blue turns teal
OWNDRAW=FROMPAP=set()
MASK=rounded(32,116);TA=np.asarray(MASK)/255.;Y=(np.mgrid[0:S,0:S][0]/S)[...,None];y=Y[...,0]
SHADOW=flat('#001a1a',np.roll(blur(TA,9),7,0)*.30*(1-TA))       # only around the tile: it would show through
SHINE=flat('#ffffff',TA*np.clip(.42-.95*y,0,1));EDGE=flat('#ffffff',np.clip(TA-np.asarray(rounded(37,111))/255.,0,1)*(.8-.45*y))
TEAL=-2.9                    # the look's own colour, for grey logos
def lch(h,l,c):return unlab(np.array([[l,c*np.cos(h),c*np.sin(h)]]))[0]
def glass(l,h):
    """the logo in white with a breath of its colour, its darker parts a little greyer, on the coloured tile"""
    r=SHADOW.copy();r.alpha_composite(img(np.dstack([lch(h,.72,.11)*(1-Y)+lch(h,.50,.12)*Y,TA*.80])));r.alpha_composite(SHINE);r.alpha_composite(EDGE)
    q=arr(l);v=lab(q[...,:3])[...,0];w=q[...,3]>.6
    if not w.any():w=q[...,3]>.1
    if not w.any():return r
    a,b=np.percentile(v[w],[4,96]);n=np.clip(1-(b-v)/max(b-a,.4),0,1);one=np.ones(n.shape)
    r.alpha_composite(flat('#001a1f',np.roll(blur(q[...,3],9),6,0)*.3*TA))
    r.alpha_composite(img(np.dstack([unlab(np.dstack([.80+.19*n,one*.03*np.cos(h),one*.03*np.sin(h)])),q[...,3]])));return r
def art(i):
    """a picture that is square already (games): only the corners are cut"""
    r=SHADOW.copy();r.alpha_composite(bleed(i,MASK));r.alpha_composite(EDGE);return r
def app(job):
    l,how,h=logo(job,.60)
    if 'art' in how:return art(l),how
    return glass(l,TEAL if h is None else h),how
def folder(t):
    t=lib.folder(t,('#ffffff','#bff3f2'),'#ffffff','#5fbfc6','#ffffff')
    if not t:return t
    y=int(re.search(r'<clipPath id="hc"><rect x="4" y="(\d+)"',t)[1])         # the back goes down behind the whole front, or a strip shows
    t=re.sub(r'(<path d="[^"]*" fill="#5fbfc6"/>)<rect[^>]*/>',rf'<g opacity=".72">\1<rect x="4" y="{y}" width="56" height="{55-y}" rx="4.35" fill="#5fbfc6"/></g>',t,count=1)
    return t.replace('fill="url(#hf)"/>','fill="url(#hf)" fill-opacity=".48" stroke="#ffffff" stroke-opacity=".7" stroke-width=".8"/>',1)
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('74e0dc' if h in BLUE else 'a5ebe8' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
