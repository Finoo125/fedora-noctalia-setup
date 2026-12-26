# SPDX-License-Identifier: GPL-3.0-or-later
"""Mocha's icons: the apps' own logos in Catppuccin's colours on a dark rounded tile, mauve folders."""
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Dark','Papirus-Dark','Colloid-Dark,breeze-dark,hicolor'
COMMENT='Logos in Catppuccin colours on dark tiles, mauve folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only blue turns mauve
OWNDRAW=FROMPAP=set()
# Catppuccin Mocha's colours, from pink to lavender, that logos are painted in
CAT=lab(np.array([rgb(c) for c in('#f5c2e7','#cba6f7','#f38ba8','#eba0ac','#fab387','#f9e2af','#a6e3a1','#94e2d5','#89dceb','#74c7ec','#89b4fa','#b4befe')]))
HUES=np.arctan2(CAT[:,2],CAT[:,1]);LAVENDER=HUES[-1]
M=32;R=112
MASK=rounded(M,R);TA=np.asarray(MASK)/255.;Y=(np.mgrid[0:S,0:S][0]/S)[...,None]
SHADOW=flat('#000000',np.roll(blur(TA,9),7,0)*.30);RIM=flat('#ffffff',np.clip(TA-np.roll(TA,4,0),0,1)*.14)
TILE=SHADOW.copy();TILE.alpha_composite(img(np.dstack([rgb('#3a3b50')*(1-Y)+rgb('#292a3b')*Y,TA])));TILE.alpha_composite(RIM)
def paint(l,h):
    """the logo in Catppuccin's colours: every hue goes to its nearest ones, light and dark stay; grey parts take the hue h"""
    q=arr(l);L=lab(q[...,:3]);C=np.hypot(L[...,1],L[...,2]);v=L[...,0];w=q[...,3]>.6
    if not w.any():w=q[...,3]>.1
    if not w.any():return l
    H=np.where(C>.05,np.arctan2(L[...,2],L[...,1]),h)
    W=np.exp(-(np.abs(np.angle(np.exp(1j*(H[...,None]-HUES))))/.16)**2)+1e-9;W/=W.sum(-1,keepdims=True)
    o=W@CAT;a,b=np.percentile(v[w],[4,96]);n=np.clip(1-(b-v)/max(b-a,.3),0,1);o[...,0]*=.72+.30*n
    return img(np.dstack([unlab(o),q[...,3]]))
def art(i):
    """a picture that is square already (games): only the corners are cut"""
    r=SHADOW.copy();r.alpha_composite(bleed(i,MASK));r.alpha_composite(RIM);return r
def app(job):
    l,how,h=logo(job,.60)
    if 'art' in how:return art(l),how
    r=TILE.copy();r.alpha_composite(paint(l,LAVENDER if h is None else h));return r,how
def folder(t):return lib.folder(t,('#d6b8fb','#b893ec'),'#ebdcff','#8469b9','#45306e')
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('cba6f7' if h in BLUE else 'dcc4fa' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
