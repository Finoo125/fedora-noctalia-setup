# SPDX-License-Identifier: GPL-3.0-or-later
# (not MIT like the rest of the repository: the folder outline below comes from the Colloid icon theme, GPL-3.0)
"""Builds the Hotaru icon theme in ~/.local/share/icons/Hotaru from the installed Colloid-Dark and Papirus-Dark icons and
the apps' own icons. Run it through bin/hotaru-icons.
  build.py          everything        build.py update   only apps that have no square yet
HOTARU_STYLE=colour|cream|anthracite and HOTARU_OUT=NAME (another theme name) are for trying things out."""
import os,sys,shutil,re,configparser,numpy as np
import multiprocessing
Pool=multiprocessing.get_context("fork").Pool      # workers must see TMP as set in main()
from functools import lru_cache
from lib import *
S=512;ICONS=H+'/.local/share/icons/';CD=ICONS+'Colloid-Dark/';OUT=ICONS+os.environ.get('HOTARU_OUT','Hotaru')+'/';TMP=ICONS+'.Hotaru-new/'
SF=H+'/.local/share/hotaru-icons/style';STYLE=os.environ.get('HOTARU_STYLE') or (open(SF).read().strip() if os.path.exists(SF) else 'colour')   # colour | cream | anthracite
PROCS=max(4,(os.cpu_count() or 6)*2//3)
CREAM,YEL,Y2,AN,BACKC='#efebe0','#f7d775','#f9df91','#3b3932','#6f6a5f'
SIZES={'apps':(32,64,128,256),'mimetypes':(16,24,32,48,64,128),'devices':(32,48,64,128),'categories':(32,64,128)}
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
def hexof(c):return '#%02x%02x%02x'%tuple((np.clip(c,0,1)*255).round().astype(int))
def fit(i,frac):
    b=i.getchannel('A').point(lambda v:255 if v>12 else 0).getbbox()
    if not b:return i
    i=i.crop(b);s=frac*S/max(i.size);i=i.resize((max(1,round(i.width*s)),max(1,round(i.height*s))),Image.LANCZOS)
    o=Image.new('RGBA',(S,S));o.paste(i,((S-i.width)//2,(S-i.height)//2),i);return o
TILE=svg('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#57534a"/><stop offset="1" stop-color="#434039"/></linearGradient><linearGradient id="e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8a8477"/><stop offset=".5" stop-color="#67625a"/><stop offset="1" stop-color="#57534a"/></linearGradient></defs><rect x="4" y="4" width="56" height="56" rx="13" fill="url(#g)"/><rect x="4.5" y="4.5" width="55" height="55" rx="12.5" fill="none" stroke="url(#e)"/></svg>''',S)
if STYLE=='cream':TILE=svg('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fefcf7"/><stop offset="1" stop-color="#f1ebde"/></linearGradient><linearGradient id="e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset=".5" stop-color="#f7f2e8"/><stop offset="1" stop-color="#e2dbcc"/></linearGradient></defs><rect x="4" y="4" width="56" height="56" rx="13" fill="url(#g)"/><rect x="4.5" y="4.5" width="55" height="55" rx="12.5" fill="none" stroke="url(#e)"/></svg>''',S)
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
def soft(i,lift=0):
    a=arr(i);l=lab(a[...,:3]);L=(.36+lift)+(.56-lift)*l[...,0]
    w=a[...,3]>.5
    if w.any() and not lift:                      # logo too dark for the square: lift it
        m=np.median(L[w])
        if m<.64:L=L+(.64-m)*.9*(1-l[...,0])
    return img(np.dstack([unlab(np.dstack([L,l[...,1:]*.82+np.array([.003,.012])])),a[...,3]]))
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
    from PIL import ImageFilter
    a=i.getchannel('A').filter(ImageFilter.GaussianBlur(7)).point(lambda v:int(v*.42));o=Image.new('RGBA',i.size,(58,54,46,0));o.putalpha(a)
    r=Image.new('RGBA',i.size);r.alpha_composite(o,(0,3));r.alpha_composite(i);return r
def solid(i):
    b=i.getchannel('A').point(lambda v:255 if v>200 else 0);bb=b.getbbox()
    if not bb:return False
    c=np.asarray(b.crop(bb))>0;w,h=bb[2]-bb[0],bb[3]-bb[1];return c.mean()>.9 and .9<w/h<1.1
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
def bleed(i,z=1.):
    """a picture that is square already (or nearly): fill the whole square with it"""
    b=i.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox();i=i.crop(b);s=round(S*56/64*z)+4;i=i.resize((s,s),Image.LANCZOS)
    o=Image.new('RGBA',(S,S));o.alpha_composite(i,((S-s)//2,(S-s)//2)) if s<=S else o.paste(i,((S-s)//2,(S-s)//2),i)
    o.putalpha(Image.fromarray(np.minimum(np.asarray(o.getchannel('A')),np.asarray(MASK))));return o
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
GREY=lab(rgb('#3b3934')[None])[0]
SPLIT={'jetbrains-pycharm','jetbrains-rider'}      # logo parts reach the edge: keep them on a square
def square(i):
    b=i.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox()
    if not b:return False
    w,h=b[2]-b[0],b[3]-b[1];return abs(w-h)<.05*max(w,h) and (arr(i.crop(b))[...,3]>.5).mean()>.9
def colour(job):
    n,c,p,o=job;bg=None;how='colour'
    if n.rsplit('-',5)[0] in SPLIT or n in SPLIT:l=load(o or c or p,S);bg=np.array([.96,.002,.008])
    elif c:
        i=load(c,S);l,bg,e=cutbg(i,.11,(.085,.085,.915,.9,.17));cv=cover(l)
        b=l.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox() or (0,0,1,1)
        off=max(abs(b[0]+b[2]-S),abs(b[1]+b[3]-S))/2/S      # logo cut in half
        faint=not (arr(l)[...,3]>.6).any()
        if n.startswith('ms-') or faint or not(e<.03 and .015<cv<.62 and off<.12):
            if square(i):return bleed(i),'colour-art'
            l,bg=i,None;how='colour-loose'
    else:
        l=load(o or p,S);how='colour-own'
        if square(l):return bleed(l),'colour-own-art'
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
    n,c,p,o=job;how=''
    try:
        if STYLE=='colour':r,how=colour(job);save(r,'apps',n);return n,how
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
        save(r,'apps',n);return n,how
    except Exception as x:return n,'ERR '+repr(x)[:90]
# ---- file types and devices
def dark(i,page=.47,invert=True):
    a=arr(i);l=lab(a[...,:3]);C=np.hypot(l[...,1],l[...,2]);t=np.clip((C-.02)/.05,0,1)[...,None]
    L=np.interp(l[...,0],[0,.35,.7,.85,.93,.97,1],[.93,.93,.88,.78,.60,page,page]);w=a[...,3]>.8
    if not invert or(w.any() and (C[w]>.05).mean()>.45):L=.38+.52*l[...,0]
    neu=np.dstack([L,np.full(C.shape,.001),np.full(C.shape,.012)])
    col=np.dstack([.36+.56*l[...,0],l[...,1:]*.82+np.array([.003,.012])])
    return img(np.dstack([unlab(neu*(1-t)+col*t),a[...,3]]))
def page(job):
    n,c,ctx=job
    try:
        i=load(c,S);r=dark(i) if ctx=='mimetypes' else dark(i,invert=solid(i))
        save(r,ctx,n);return n,ctx
    except Exception as x:return n,'ERR '+repr(x)[:90]
def save(i,ctx,n):
    for s in SIZES[ctx]:i.resize((s,s),Image.LANCZOS).save(f'{TMP}{ctx}/{s}/{n}.png')
# ---- folders
BACK="m8.3493 8.996h10.187c2.8348 0 2.9596 0.10961 5.8283 2.3812 2.6345 1.9881 3.5832 1.6252 7.0454 1.6252h24.236c2.4085-0.01263 4.3647 1.9419 4.3542 4.3504v26.293c0.004189 2.4065-1.9477 4.3583-4.3542 4.3541h-47.295c-2.405 0.002095-4.3546-1.9492-4.3504-4.3541v-30.296c-0.0041836-2.405 1.9454-4.3562 4.3504-4.3541z"
def folder(t):
    """yellow front, anthracite back and symbol; other folder colours keep their (softened) colour. None: not a folder drawing"""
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
    if col in('#60c0f0','#f7d775','#ffd485'):f1,f2,rim=YEL,Y2,'#fbe7a8'
    else:
        l=lab(rgb(col)[None])[0];l=np.array([.45+.42*l[0],l[1]*.75,l[2]*.75]);f1,f2,rim=[hexof(unlab((l+np.array([d,0,0]))[None])[0]) for d in(0,.03,.08)]
    sym=body[g[0].end():body.rindex('</svg>')] if len(g)==1 else ''
    sym=sym.replace('currentColor',AN)
    sym=re.sub(r'\sopacity="0?\.\d+"','',sym);sym=re.sub(r'(fill|stroke)="#[0-9a-fA-F]{3,6}"',rf'\1="{AN}"',sym);sym=re.sub(r'opacity:0?\.\d+','opacity:1',sym)
    if k!=1:sym=f'<g transform="scale({k})">{sym}</g>'
    return f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="64" height="64" viewBox="0 0 64 64"><defs><linearGradient id="hf" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{f1}"/><stop offset="1" stop-color="{f2}"/></linearGradient><clipPath id="hc"><rect x="4" y="{y}" width="56" height="{55-y}" rx="4.35"/></clipPath></defs>
<path d="{BACK}" fill="{BACKC}"/><rect x="4" y="{y-1}" width="56" height="20" rx="4.35" fill="#000" opacity=".18"/><rect x="4" y="{y}" width="56" height="{55-y}" rx="4.35" fill="url(#hf)"/><path clip-path="url(#hc)" transform="translate(0 {y-17})" d="M4 22.35v-1C4 18.95 5.95 17 8.35 17h47.3C58.05 17 60 18.95 60 21.35v1C60 19.95 58.05 18 55.65 18H8.35C5.95 18 4 19.95 4 22.35z" fill="{rim}"/><g fill="{AN}">{sym}</g></svg>'''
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
# ---- everything together
def index(theme):
    s={}
    for r in(ICONS[:-1],'/usr/share/icons','/var/lib/flatpak/exports/share/icons',H+'/.local/share/flatpak/exports/share/icons'):
        for dp,_,fs in os.walk(f'{r}/{theme}',followlinks=True):
            if 'symbolic' in dp or '@2x' in dp:continue
            k=9999 if 'scalable' in dp else max([int(x.split('x')[0]) for x in dp.split('/') if x.split('x')[0].isdigit()] or [0])
            for f in fs:
                b,e=os.path.splitext(f)
                if e in('.svg','.png') and k>s.get(b,(-1,))[0]:s[b]=(k,dp+'/'+f)
    return {k:v[1] for k,v in s.items()}
def launchers():
    o=set()
    for d in(H+'/.local/share/applications','/usr/share/applications','/var/lib/flatpak/exports/share/applications',H+'/.local/share/flatpak/exports/share/applications'):
        for f in glob.glob(d+'/*.desktop'):
            c=configparser.ConfigParser(interpolation=None,strict=False)
            try:c.read(f);o.add(c['Desktop Entry'].get('Icon',''))
            except Exception:pass
    b=os.path.expanduser('~/.local/share/hotaru-icons/before.launchers')     # entries already switched to hotaru-<name>: use their old picture
    if os.path.exists(b):o|={l.split('\t')[1] for l in open(b) if l.count('\t')==2}
    return o-{''}
def entries(d):
    """real drawings and aliases of one Colloid folder"""
    real,links={},{}
    for f in os.listdir(d):
        if not f.endswith('.svg'):continue
        p=os.path.join(d,f);r=os.path.realpath(p)
        if os.path.islink(p) and os.path.basename(r)!=f and os.path.dirname(r)==os.path.realpath(d):links[f[:-4]]=os.path.basename(r)[:-4]
        else:real[f[:-4]]=r
    return real,links
def extras(have):
    hi=index('hicolor');pa=index('Papirus-Dark');co=index('Colloid-Dark');jobs=[]
    for n in sorted(launchers()-have):
        if n.startswith('/'):
            k='hotaru-'+os.path.splitext(os.path.basename(n))[0]
            if os.path.exists(n) and k not in have:jobs.append((k,None,None,n))
            continue
        q=ALIAS.get(n,n)
        if q in pa or q in hi or '/apps/' in co.get(q,''):jobs.append((n,co.get(q) if '/apps/' in co.get(q,'') else None,pa.get(q) if '/apps/' in pa.get(q,'') else None,hi.get(q)))
    return [j for j in jobs if any(j[1:])]
def main():
    global TMP
    only=len(sys.argv)>1 and sys.argv[1]=='update'
    if only:
        TMP=OUT;have={f[:-4] for f in os.listdir(OUT+'apps/128')};jobs=extras(have)
        with Pool(PROCS) as pool:R=pool.map(app,jobs)
    else:
        shutil.rmtree(TMP,ignore_errors=True)
        for c,ss in SIZES.items():
            for s in ss:os.makedirs(f'{TMP}{c}/{s}')
        pa=index('Papirus-Dark');hi=index('hicolor');links={};todo=[];pages=[]
        for ctx,src in(('apps','apps/scalable'),('mimetypes','mimetypes/scalable'),('devices','devices/scalable'),('categories','categories/32')):
            real,links[ctx]=entries(CD+src);al={}
            for a,b in links[ctx].items():al.setdefault(b,[]).append(a)
            for n,p in real.items():
                if ctx=='apps':todo.append((n,p,next((pa[x] for x in [n]+al.get(n,[]) if x in pa),None),hi.get(n)))
                else:pages.append((n,p,ctx))
            if ctx=='apps':
                for a in [a for a in links['apps'] if a in PAP|OWN and STYLE!='colour']:   # aliases that need their own drawing
                    todo.append((a,None if a in PAP else real.get(links['apps'][a]),pa.get(a),hi.get(a)));del links['apps'][a]
        mt=set(links['mimetypes'])|{p[0] for p in pages if p[2]=='mimetypes'}
        used=launchers();mt|={f[:-4] for f in os.listdir(CD+'actions/22')}-used       # toolbar icons stay plain lines
        drop=[t for t in todo if t[0] in mt];todo=[t for t in todo if t[0] not in mt]
        for t in drop:                                   # aliases of a dropped drawing get their own
            for a in [a for a,b in links['apps'].items() if b==t[0] and a not in mt]:todo.append((a,)+t[1:]);del links['apps'][a]
        links['apps']={a:b for a,b in links['apps'].items() if a not in mt}
        have={t[0] for t in todo}|set(links['apps'])|mt;todo+=extras(have)
        with Pool(PROCS) as pool:R=pool.map(app,todo,chunksize=12)+pool.map(page,pages,chunksize=12)
        for ctx,ls in links.items():
            for s in SIZES[ctx]:
                for a,b in ls.items():
                    if os.path.exists(f'{TMP}{ctx}/{s}/{b}.png') and not os.path.lexists(f'{TMP}{ctx}/{s}/{a}.png'):os.symlink(b+'.png',f'{TMP}{ctx}/{s}/{a}.png')
        small=[]
        for d in sorted(glob.glob(CD+'*/*/')):
            rel=d[len(CD):-1]
            if '@2x' in rel or rel in('apps/scalable','mimetypes/scalable','devices/scalable','categories/32'):continue
            small.append(rel);os.makedirs(TMP+rel,exist_ok=True)
            for f in os.listdir(d):
                p=d+f;o=TMP+rel+'/'+f;r=os.path.realpath(p)
                if os.path.islink(p) and os.path.dirname(r)==os.path.realpath(d) and os.path.basename(r)!=f:os.symlink(os.path.basename(r),o);continue
                t=open(r,encoding='utf-8',errors='replace').read()
                if rel=='places/scalable':t=folder(t) or place(t)
                elif 'symbolic' not in rel:t=recolor(t)
                open(o,'w').write(t)
        old=configparser.ConfigParser(interpolation=None,strict=False);old.optionxform=str;old.read(CD+'index.theme')
        dirs=small+[f'{c}/{s}' for c,ss in SIZES.items() for s in ss];C={'apps':'Applications','mimetypes':'MimeTypes','devices':'Devices','categories':'Categories'}
        with open(TMP+'index.theme','w') as f:
            f.write('[Icon Theme]\nName=Hotaru\nComment=App squares and yellow folders. Made from Colloid and Papirus (GPL-3.0)\nInherits=Colloid-Dark,breeze-dark,hicolor\nExample=folder\n')
            for k,v in old['Icon Theme'].items():
                if k.endswith(('Default','Sizes')):f.write(f'{k}={v}\n')
            hd={d:(d,old[d]['Size']) for d in small}|{f'{c}/{s//2}':(f'{c}/{s}',s//2) for c,ss in SIZES.items() for s in ss if s//2>=16}
            for d,(src,_) in hd.items():
                c,n=d.split('/');os.makedirs(f'{TMP}{c}@2x',exist_ok=True);os.symlink('../'+src,f'{TMP}{c}@2x/{n}')
            f.write('FollowsColorScheme=true\nDirectories='+','.join(dirs)+'\nScaledDirectories='+','.join(d.replace('/','@2x/') for d in hd)+'\n')
            for d in small:
                f.write(f'\n[{d}]\n'+''.join(f'{k}={v}\n' for k,v in old[d].items()))
            for c,ss in SIZES.items():
                for s in ss:f.write(f'\n[{c}/{s}]\nSize={s}\nContext={C[c]}\nType=Fixed\n')
            for d,(src,z) in hd.items():
                o2=dict(old[d]) if d in small else {'Size':z,'Context':C[d.split('/')[0]],'Type':'Fixed'};o2['Scale']=2
                f.write('\n['+d.replace('/','@2x/')+']\n'+''.join(f'{k}={v}\n' for k,v in o2.items()))
        if os.path.exists(OUT):shutil.rmtree(OUT)
        os.rename(TMP,OUT)
    from collections import Counter
    print(Counter(h.split(' ')[0] for _,h in R));print([r for r in R if r[1].startswith('ERR')][:20])
    if only:print('new:',', '.join(r[0] for r in R) or 'nothing')
    os.system(f'gtk-update-icon-cache -q -f "{OUT}"')
def folders():
    d=OUT+'places/scalable/'
    for f in os.listdir(d):
        if os.path.islink(d+f):continue
        t=open(os.path.realpath(CD+'places/scalable/'+f),encoding='utf-8',errors='replace').read();open(d+f,'w').write(folder(t) or place(t))
    os.system(f'gtk-update-icon-cache -q -f "{OUT}"')
if __name__=='__main__':folders() if sys.argv[1:]==['folders'] else main()
