# SPDX-License-Identifier: GPL-3.0-or-later
"""Hearth's icons: the apps' own logos in cream on tiles in Gruvbox's colours, yellow folders."""
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Dark','Papirus-Dark','Colloid-Dark,breeze-dark,hicolor'
COMMENT='Cream logos on tiles in Gruvbox colours, yellow folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only blue turns yellow
OWNDRAW=FROMPAP=set()
# Gruvbox's colours, each from the normal to the dark one; a logo gets the tile nearest to its own colour
TILES=[('#cc241d','#9d0006'),('#d65d0e','#af3a03'),('#d79921','#b57614'),('#98971a','#79740e'),('#689d6a','#427b58'),('#458588','#076678'),('#b16286','#8f3f71')]
Q=lab(np.array([rgb(a) for a,_ in TILES]));HUES=np.arctan2(Q[:,2],Q[:,1]);BLUEISH=5
CREAM=rgb('#fbf1c7')
M=30;R=52
MASK=rounded(M,R);TA=np.asarray(MASK)/255.;Y=(np.mgrid[0:S,0:S][0]/S)[...,None]
SHADOW=flat('#000000',np.roll(blur(TA,9),7,0)*.30);RIM=flat('#ffffff',np.clip(TA-np.roll(TA,4,0),0,1)*.25)
def tile(k):
    r=SHADOW.copy();r.alpha_composite(img(np.dstack([rgb(TILES[k][0])*(1-Y)+rgb(TILES[k][1])*Y,TA])));r.alpha_composite(RIM);return r
def paint(l,k):
    """the logo in cream; its darker parts sink towards the tile, so its drawing stays readable"""
    q=arr(l);v=lab(q[...,:3])[...,0];w=q[...,3]>.6
    if not w.any():w=q[...,3]>.1
    if not w.any():return l
    a,b=np.percentile(v[w],[4,96]);n=np.clip(1-(b-v)/max(b-a,.35),0,1)[...,None]
    return img(np.dstack([CREAM*n+(CREAM*.35+rgb(TILES[k][0])*.65)*(1-n),q[...,3]]))
def art(i):
    """a picture that is square already (games): only the corners are cut"""
    r=SHADOW.copy();r.alpha_composite(bleed(i,MASK));r.alpha_composite(RIM);return r
def app(job):
    l,how,h=logo(job,.60)
    if 'art' in how:return art(l),how
    k=BLUEISH if h is None else int(np.argmin(np.abs(np.angle(np.exp(1j*(h-HUES))))))
    r=tile(k);r.alpha_composite(paint(l,k));return r,how
def folder(t):return lib.folder(t,('#fac04a','#e0a022'),'#ffe08a','#b57614','#6b4205')
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('fabd2f' if h in BLUE else 'fbd26a' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
