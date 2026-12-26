# SPDX-License-Identifier: GPL-3.0-or-later
"""Mocha's icons: the apps' own logos in Catppuccin's colours on a dark rounded tile, mauve folders."""
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Dark','Papirus-Dark','Colloid-Dark,breeze-dark,hicolor'
COMMENT='Logos in Catppuccin colours on dark tiles, mauve folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only blue turns mauve
OWNDRAW=FROMPAP=set()
PAPFIRST={'krita','org.kde.krita'}      # Colloid draws these as a picture on a tile
# Catppuccin Mocha's colours, from pink to lavender, that logos are painted in
CAT=lab(np.array([rgb(c) for c in('#f5c2e7','#cba6f7','#f38ba8','#eba0ac','#fab387','#f9e2af','#a6e3a1','#94e2d5','#89dceb','#74c7ec','#89b4fa','#b4befe')]))
HUES=np.arctan2(CAT[:,2],CAT[:,1]);LAVENDER=HUES[-1]
M=32;R=112
def rounded(m,r):
    i=Image.new('L',(S*2,S*2));ImageDraw.Draw(i).rounded_rectangle([m*2,m*2,(S-m)*2-1,(S-m)*2-1],r*2,fill=255);return i.resize((S,S),Image.LANCZOS)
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
    l=fit(l,.60);k,_=hue(l)
    if k is None and bg is not None and np.hypot(bg[1],bg[2])>.04:k=bg
    r=TILE.copy();r.alpha_composite(paint(l,LAVENDER if k is None else np.arctan2(k[2],k[1])));return r,how
def folder(t):return lib.folder(t,('#d6b8fb','#b893ec'),'#ebdcff','#8469b9','#45306e')
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('cba6f7' if h in BLUE else 'dcc4fa' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
