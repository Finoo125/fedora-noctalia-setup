# SPDX-License-Identifier: GPL-3.0-or-later
"""Builds a look's icon theme in ~/.local/share/icons/NAME from the installed Colloid and Papirus icons and the apps' own
icons. Run it through bin/look-icons.
  build.py NAME          everything        build.py NAME update   only apps that have no icon yet
The style is in NAME.py next to this file, in small letters. LOOK_ICONS_OUT=OTHER_NAME is for trying things out."""
import os,sys,shutil,configparser,importlib
import multiprocessing
Pool=multiprocessing.get_context("fork").Pool      # workers must see TMP as set in main()
from lib import *
NAME=sys.argv[1] if len(sys.argv)>1 else sys.exit(__doc__)
style=importlib.import_module(NAME.lower())
ICONS=H+'/.local/share/icons/';CD=ICONS+style.BASE+'/';OUT=ICONS+os.environ.get('LOOK_ICONS_OUT',NAME)+'/';TMP=f'{ICONS}.{NAME}-new/'
PROCS=max(4,(os.cpu_count() or 6)*2//3)
SIZES={c:s for c,s in {'apps':(32,64,128,256),'mimetypes':(16,24,32,48,64,128),'devices':(32,48,64,128),'categories':(32,64,128)}.items() if c=='apps' or c in style.RENDER}
ALIAS={'nwg-look':'preferences-desktop-theme','lpf-gui':'lpf','org.spotube.spotube':'spotube'}
def save(i,ctx,n):
    for s in SIZES[ctx]:i.resize((s,s),Image.LANCZOS).save(f'{TMP}{ctx}/{s}/{n}.png')
def app(job):
    """job: name, colloid path, papirus path, the app's own icon path"""
    try:r,how=style.app(job);save(r,'apps',job[0]);return job[0],how
    except Exception as x:return job[0],'ERR '+repr(x)[:90]
def page(job):
    n,p,ctx=job
    try:save(style.page(n,p,ctx),ctx,n);return n,ctx
    except Exception as x:return n,'ERR '+repr(x)[:90]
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
    b=os.path.expanduser(f'~/.local/share/{NAME.lower()}-icons/before.launchers')     # entries already switched to hotaru-<name>: use their old picture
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
    hi=index('hicolor');pa=index(style.PAPIRUS);co=index(style.BASE);jobs=[]
    for n in sorted(launchers()-have):
        if n.startswith('/'):
            k=NAME.lower()+'-'+os.path.splitext(os.path.basename(n))[0]
            if os.path.exists(n) and k not in have:jobs.append((k,None,None,n))
            continue
        q=ALIAS.get(n,n)
        if q in pa or q in hi or '/apps/' in co.get(q,''):jobs.append((n,co.get(q) if '/apps/' in co.get(q,'') else None,pa.get(q) if '/apps/' in pa.get(q,'') else None,hi.get(q)))
    return [j for j in jobs if any(j[1:])]
def main():
    global TMP
    only=sys.argv[2:]==['update']
    if only:
        TMP=OUT;have={f[:-4] for f in os.listdir(OUT+'apps/128')};jobs=extras(have)
        with Pool(PROCS) as pool:R=pool.map(app,jobs)
    else:
        shutil.rmtree(TMP,ignore_errors=True)
        for c,ss in SIZES.items():
            for s in ss:os.makedirs(f'{TMP}{c}/{s}')
        pa=index(style.PAPIRUS);hi=index('hicolor');links={};todo=[];pages=[]
        for ctx,src in[('apps','apps/scalable'),*style.RENDER.items()]:
            real,links[ctx]=entries(CD+src);al={}
            for a,b in links[ctx].items():al.setdefault(b,[]).append(a)
            for n,p in real.items():
                if ctx=='apps':todo.append((n,p,next((pa[x] for x in [n]+al.get(n,[]) if x in pa),None),hi.get(n)))
                else:pages.append((n,p,ctx))
            if ctx=='apps':
                for a in [a for a in links['apps'] if a in style.OWNDRAW]:   # aliases that need their own drawing
                    todo.append((a,None if a in style.FROMPAP else real.get(links['apps'][a]),pa.get(a),hi.get(a)));del links['apps'][a]
        mt=set(links.get('mimetypes',()))|{p[0] for p in pages if p[2]=='mimetypes'}|({f[:-4] for f in os.listdir(CD+'mimetypes/scalable')} if 'mimetypes' not in SIZES else set())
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
            if '@2x' in rel or rel in('apps/scalable',*style.RENDER.values()):continue
            small.append(rel);os.makedirs(TMP+rel,exist_ok=True)
            for f in os.listdir(d):
                p=d+f;o=TMP+rel+'/'+f;r=os.path.realpath(p)
                if os.path.islink(p) and os.path.dirname(r)==os.path.realpath(d) and os.path.basename(r)!=f:os.symlink(os.path.basename(r),o);continue
                t=open(r,encoding='utf-8',errors='replace').read()
                if rel=='places/scalable':t=style.folder(t) or style.place(t)
                elif 'symbolic' not in rel:t=style.recolor(t)
                open(o,'w').write(t)
        old=configparser.ConfigParser(interpolation=None,strict=False);old.optionxform=str;old.read(CD+'index.theme')
        dirs=small+[f'{c}/{s}' for c,ss in SIZES.items() for s in ss];C={'apps':'Applications','mimetypes':'MimeTypes','devices':'Devices','categories':'Categories'}
        with open(TMP+'index.theme','w') as f:
            f.write('[Icon Theme]\nName='+NAME+'\nComment='+style.COMMENT+'\nInherits='+style.INHERITS+'\nExample=folder\n')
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
if __name__=='__main__':main()
