# SPDX-License-Identifier: GPL-3.0-or-later
"""GoldenHour's icons: the apps' own logos in their real colours on a warm white rounded tile, sky blue folders."""
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Dark','Papirus-Dark','Colloid-Dark,breeze-dark,hicolor'
COMMENT='Logos on warm white tiles, sky blue folders. Made from Colloid and Papirus (GPL-3.0)'
RENDER={}                    # file types and devices stay Colloid's drawings, only their blue gets softer
OWNDRAW=FROMPAP=set()
MASK=rounded(32,112);TA=np.asarray(MASK)/255.;Y=(np.mgrid[0:S,0:S][0]/S)[...,None]
SHADOW=flat('#000000',np.roll(blur(TA,9),7,0)*.30);RIM=flat('#ffffff',np.clip(TA-np.roll(TA,4,0),0,1)*.9)
TILE=SHADOW.copy();TILE.alpha_composite(img(np.dstack([rgb('#fffdfa')*(1-Y)+rgb('#f3e6da')*Y,TA])));TILE.alpha_composite(RIM)
def art(i):
    """a picture that is square already (games): only the corners are cut"""
    r=SHADOW.copy();r.alpha_composite(bleed(i,MASK));return r
def app(job):
    l,how,h=logo(job,.60)
    if 'art' in how:return art(l),how
    r=TILE.copy();r.alpha_composite(own(l,h));return r,how
def folder(t):return lib.folder(t,('#a6d0fb','#79b1ee'),'#d3e7fd','#4d8fd0','#1f5187')
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('8fbcf0' if h in BLUE else 'b4d3f6' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
place=recolor
