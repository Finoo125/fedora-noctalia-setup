# SPDX-License-Identifier: GPL-3.0-or-later
"""Graphite's icons: the apps' own logos in their real colours on near-black tiles, like the dark icons of macOS, blue folders."""
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Dark','Papirus-Dark','Colloid-Dark,breeze-dark,hicolor'
COMMENT='Logos on graphite tiles, blue folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only blue turns the system blue
OWNDRAW=FROMPAP=set()
MASK=rounded(32,112);TA=np.asarray(MASK)/255.;Y=(np.mgrid[0:S,0:S][0]/S)[...,None]
SHADOW=flat('#000000',np.roll(blur(TA,9),7,0)*.36)
EDGE=flat('#ffffff',np.clip(TA-np.asarray(rounded(35,109))/255.,0,1)*(.30-.18*Y[...,0]))      # a hairline, brighter at the top
TILE=SHADOW.copy();TILE.alpha_composite(img(np.dstack([rgb('#3c3c3f')*(1-Y)+rgb('#19191b')*Y,TA])));TILE.alpha_composite(EDGE)
def night(l,h):
    """the logo in its real colours, bright enough for the dark tile; a white or grey one takes the app's colour (h, None: light grey)"""
    q=arr(l);L=lab(q[...,:3]);v=L[...,0];C=np.hypot(L[...,1],L[...,2]);w=q[...,3]>.6
    if not w.any():w=q[...,3]>.1
    if not w.any():return l
    a,b=np.percentile(v[w],[4,96])
    if (C[w]>.05).mean()<.25:
        n=np.clip(1-(b-v)/max(b-a,.3),0,1);c=.15 if h is not None else .004;t=h if h is not None else -1.5
        top=.74 if h is not None else .93
        return img(np.dstack([unlab(np.dstack([top-.22+.22*n,np.full(v.shape,c*np.cos(t)),np.full(v.shape,c*np.sin(t))])),q[...,3]]))
    v=.50+.50*v                                       # dark parts rise, light ones stay
    return img(np.dstack([unlab(np.dstack([v,L[...,1:]*1.06])),q[...,3]]))
def art(i):
    """a picture that is square already (games): only the corners are cut"""
    r=SHADOW.copy();r.alpha_composite(bleed(i,MASK));r.alpha_composite(EDGE);return r
lib.PAPFIRST=lib.PAPFIRST|{'okular','org.kde.okular'}   # Colloid's is glasses on a page: without the page they vanish on the dark tile
def app(job):
    l,how,h=logo(job,.60)
    if 'art' in how:return art(l),how
    r=TILE.copy();r.alpha_composite(night(l,h));return r,how
def folder(t):return lib.folder(t,('#6fc3ff','#3a9bf4'),'#a9dcff','#1f78cf','#0b3f78')
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('0a84ff' if h in BLUE else '64b5ff' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
