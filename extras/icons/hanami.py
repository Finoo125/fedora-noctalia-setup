# SPDX-License-Identifier: GPL-3.0-or-later
"""Hanami's icons: the apps' own logos on a round white-pink tile, pink folders with a cherry blossom, light file types."""
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Light','Papirus-Light','Colloid-Light,breeze,hicolor'
COMMENT='Round app icons and pink folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only blue turns pink
OWNDRAW=FROMPAP=set()
Y,X=(np.mgrid[0:S,0:S]+.5)/S;D=np.hypot(X-.5,Y-.5);DISC=np.clip((.437-D)*S/2,0,1);RING=flat('#f3b6ca',np.clip(1-np.abs(D-.432)*S/2.5,0,1))
MASK=Image.fromarray((DISC*255).round().astype('uint8'));SHADOW=flat('#b0607f',np.roll(blur(DISC,8),6,0)*.28)
TILE=SHADOW.copy();TILE.alpha_composite(img(np.dstack([rgb('#ffffff')*(1-Y[...,None])+rgb('#fde4ec')*Y[...,None],DISC])));TILE.alpha_composite(RING)
def art(i):
    """a picture that is square already (games): cut round"""
    r=SHADOW.copy();r.alpha_composite(bleed(i,MASK));r.alpha_composite(RING);return r
def app(job):
    l,how,h=logo(job,.58)
    if 'art' in how:return art(l),how
    r=TILE.copy();r.alpha_composite(own(l,h));return r,how
BLOSSOM='<g transform="translate(0 {y})" fill="#fff" opacity=".6">'+''.join(f'<path d="M50.500 26c-3.400-2.500-3.400-6.300-1.300-8l1.300 1.300 1.300-1.300c2.100 1.700 2.100 5.500-1.300 8z" transform="rotate({a} 50.500 27)"/>' for a in range(0,360,72))+'</g>'
def folder(t):return lib.folder(t,('#ffc6d8','#f9a3bf'),'#ffe3ec','#e27197','#a83563',BLOSSOM)
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('d94d7e' if h in BLUE else 'f7bccf' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
