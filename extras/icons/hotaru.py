# SPDX-License-Identifier: GPL-3.0-or-later
"""Hotaru's icons: every app on the same rounded square in its own colour, yellow folders with an anthracite back, dark file
types. HOTARU_STYLE=colour|cream|anthracite picks the squares."""
import os
from lib import *
import lib
BASE,PAPIRUS,INHERITS='Colloid-Dark','Papirus-Dark','Colloid-Dark,breeze-dark,hicolor'
COMMENT='App squares and yellow folders. Made from Colloid and Papirus (GPL-3.0)'
SF=H+'/.local/share/hotaru-icons/style';STYLE=os.environ.get('HOTARU_STYLE') or (open(SF).read().strip() if os.path.exists(SF) else 'colour')   # colour | cream | anthracite
CREAM,YEL,Y2,AN,BACKC='#efebe0','#f7d775','#f9df91','#3b3932','#6f6a5f'
RENDER={'mimetypes':'mimetypes/scalable','devices':'devices/scalable','categories':'categories/32'}      # drawn as pictures, apps always are
TILE=svg('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#57534a"/><stop offset="1" stop-color="#434039"/></linearGradient><linearGradient id="e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8a8477"/><stop offset=".5" stop-color="#67625a"/><stop offset="1" stop-color="#57534a"/></linearGradient></defs><rect x="4" y="4" width="56" height="56" rx="13" fill="url(#g)"/><rect x="4.5" y="4.5" width="55" height="55" rx="12.5" fill="none" stroke="url(#e)"/></svg>''',S)
if STYLE=='cream':TILE=svg('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fefcf7"/><stop offset="1" stop-color="#f1ebde"/></linearGradient><linearGradient id="e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset=".5" stop-color="#f7f2e8"/><stop offset="1" stop-color="#e2dbcc"/></linearGradient></defs><rect x="4" y="4" width="56" height="56" rx="13" fill="url(#g)"/><rect x="4.5" y="4.5" width="55" height="55" rx="12.5" fill="none" stroke="url(#e)"/></svg>''',S)
def soft(i,lift=0):
    a=arr(i);l=lab(a[...,:3]);L=(.36+lift)+(.56-lift)*l[...,0]
    w=a[...,3]>.5
    if w.any() and not lift:                      # logo too dark for the square: lift it
        m=np.median(L[w])
        if m<.64:L=L+(.64-m)*.9*(1-l[...,0])
    return img(np.dstack([unlab(np.dstack([L,l[...,1:]*.82+np.array([.003,.012])])),a[...,3]]))
PAP={'firefox','vscode','md.obsidian.Obsidian','obsidian','com.rtosta.zapzap','com.mitchellh.ghostty','ark','accessories-calculator','it.mijorus.gearlever','okular','lutris','net.lutris.Lutris','org.kde.dolphin','system-file-manager','printer','kdeconnect','preferences-desktop-emoticons','jetbrains-toolbox','io.missioncenter.MissionCenter','kmenuedit','partitionmanager','btop','htop','virt-manager'}|{'ms-excel','ms-office'}|{'libreoffice-'+x for x in('base','calc','draw','impress','math','writer','startcenter')}
OWN={'org.localsend.localsend_app'}
ALIAS={'nwg-look':'preferences-desktop-theme','lpf-gui':'lpf','org.spotube.spotube':'spotube'}
FORCE={'org.audiveris.audiveris','java-25-openjdk','ai.storyteller.pdfcraft','ai.storyteller.photocraft','ai.storyteller.lightcraft'}   # cut out, never tint
LIFT={'ygo-omega':.2,'lpf':.25,'ai.storyteller.lightcraft':.12}
# ---- style colour: the app's own colour fills the square, big logo
MASK=svg('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect x="4" y="4" width="56" height="56" rx="13" fill="#fff"/></svg>',S).getchannel('A')
def hx(l):return hexof(unlab(np.array(l,dtype=float)[None])[0])
def ctile(c):
    c=np.array(c,dtype=float);d=lambda x:np.array([np.clip(c[0]+x,.05,.99),c[1],c[2]])
    return svg(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{hx(d(.035))}"/><stop offset="1" stop-color="{hx(d(-.035))}"/></linearGradient><linearGradient id="e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{hx(d(.14))}"/><stop offset=".5" stop-color="{hx(d(.04))}"/><stop offset="1" stop-color="{hx(d(-.05))}"/></linearGradient></defs><rect x="4" y="4" width="56" height="56" rx="13" fill="url(#g)"/><rect x="4.5" y="4.5" width="55" height="55" rx="12.5" fill="none" stroke="url(#e)"/></svg>''',S)
GREY=lab(rgb('#3b3934')[None])[0]
SPLIT={'jetbrains-pycharm','jetbrains-rider'}      # logo parts reach the edge: keep them on a square
def colour(job):
    n,c,p,o=job;bg=None;how='colour'
    if n.rsplit('-',5)[0] in SPLIT or n in SPLIT:l=load(o or c or p,S);bg=np.array([.96,.002,.008])
    elif c:
        i=load(c,S);l,bg,e=cutbg(i,.11,(.085,.085,.915,.9,.17));cv=cover(l)
        b=l.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox() or (0,0,1,1)
        off=max(abs(b[0]+b[2]-S),abs(b[1]+b[3]-S))/2/S      # logo cut in half
        faint=not (arr(l)[...,3]>.6).any()
        if n.startswith('ms-') or faint or not(e<.03 and .015<cv<.62 and off<.12):
            if square(i):return bleed(i,MASK),'colour-art'
            l,bg=i,None;how='colour-loose'
    else:
        l=load(o or p,S);how='colour-own'
        if square(l):return bleed(l,MASK),'colour-own-art'
    big=fit(l,.68);k,one=hue(l)
    if bg is None:
        bg=np.array([.27,k[1]*.55,k[2]*.55]) if k is not None else GREY
        a=arr(big);v=lab(a[...,:3])[...,0][a[...,3]>.6]
        if k is None and v.size and np.median(v)<.5:big=white(big)      # dark on dark
    elif np.hypot(bg[1],bg[2])<.05 or bg[0]>.86:       # no white, grey or pale squares
        if k is None:bg=GREY;big=white(big)
        elif one:bg=np.array([.56,k[1]*.95,k[2]*.95]);big=white(big)
        else:bg=np.array([.29,k[1]*.45,k[2]*.45])
    r=ctile(bg);r.alpha_composite(big);return r,how
def app(job):
    """job: name, colloid path, papirus path, the app's own icon path"""
    n,c,p,o=job
    if STYLE=='colour':r,how=colour(job);return r,how
    if n in OWN and o:l=load(o,S);how='own'
    elif n in PAP and p:l=load(p,S);how='papirus'
    elif c:
        i=load(c,S);l,bg,e=cutbg(i,.11,(.085,.085,.915,.9,.17));cv=cover(l)
        b=l.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox() or (0,0,1,1)
        off=max(abs(b[0]+b[2]-S),abs(b[1]+b[3]-S))/2/S          # logo cut in half: not a flat tile after all
        if e<.03 and .015<cv<.62 and off<.12:l=tint(l,bg);how='cut'
        elif p:l=load(p,S);how='papirus'
        else:l=i;how='art'
    elif p:l=load(p,S);how='papirus'
    else:
        l=load(o,S);how='own'
        if solid(l):
            l=fit(l,1.);k,bg,e=cutbg(l,.05,(.04,.04,.96,.96,.18));cv=cover(k)
            if n in FORCE or(e<.03 and .03<cv<.6):l=k if n in FORCE else tint(k,bg);how='own-cut'
            else:how='own-art'
    g=fit(l if how=='own-art' else deep(l) if STYLE=='cream' else soft(l,LIFT.get(n,0)),.66 if 'art' in how else .60)
    r=TILE.copy();r.alpha_composite(shade(g) if STYLE=='cream' else g)
    return r,how
# ---- file types and devices
def dark(i,page=.47,invert=True):
    a=arr(i);l=lab(a[...,:3]);C=np.hypot(l[...,1],l[...,2]);t=np.clip((C-.02)/.05,0,1)[...,None]
    L=np.interp(l[...,0],[0,.35,.7,.85,.93,.97,1],[.93,.93,.88,.78,.60,page,page]);w=a[...,3]>.8
    if not invert or(w.any() and (C[w]>.05).mean()>.45):L=.38+.52*l[...,0]
    neu=np.dstack([L,np.full(C.shape,.001),np.full(C.shape,.012)])
    col=np.dstack([.36+.56*l[...,0],l[...,1:]*.82+np.array([.003,.012])])
    return img(np.dstack([unlab(neu*(1-t)+col*t),a[...,3]]))
def page(n,p,ctx):
    i=load(p,S);return dark(i) if ctx=='mimetypes' else dark(i,invert=solid(i))
OWNDRAW=PAP|OWN if STYLE!='colour' else set()      # aliases that need their own drawing
FROMPAP=PAP
def folder(t):return lib.folder(t,(YEL,Y2),'#fbe7a8',BACKC,AN)
def place(t):
    """trash, server, user: yellow highlight, dark greys lifted off the background"""
    if 'Highlight' in t:t=re.sub('#ffffff',AN,t,flags=re.I);return recolor(t)
    def f(m):
        l=lab(rgb('#'+m[1])[None])[0]
        return '#'+m[1] if np.hypot(l[1],l[2])>.05 or l[0]>.75 else hexof(unlab(np.array([[.44+.42*l[0],.001,.012]]))[0])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
def recolor(t):
    def f(m):
        h=m[1].lower();return '#'+('efebe0' if h in('dedede','eff0f1','dfdfdf') else 'f7d775' if h in BLUE else 'fbe7a8' if h=='93cee9' else m[1])
    return re.sub(r'#([0-9a-fA-F]{6})\b',f,t)
