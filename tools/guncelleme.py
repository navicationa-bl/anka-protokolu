#!/usr/bin/env python3
"""Describes a finished build so installed copies can update themselves.
index:    guncelleme.py index <package.pck|app.apk|program> <out.idx>      every packed file: offset, size, md5 (, res path)
manifest: guncelleme.py manifest <version> <signature> <dir> <out.json>    dir holds the files plus their .idx
version:  guncelleme.py version <project.godot> <export_presets.cfg> [signature]   copies the project version into the export settings"""
import sys,os,struct,hashlib,json,gzip,re,base64
def digest(f,off,n,h):
    f.seek(off)
    while n>0:
        b=f.read(min(n,1<<20)); assert b,'short read'; h.update(b); n-=len(b)
    return h.hexdigest()
def pck(p):
    f=open(p,'rb'); assert f.read(4)==b'GDPC'; ver,=struct.unpack('<I',f.read(4)); assert ver in(3,4),'package format %d'%ver
    f.seek(20); fl,base,dr=struct.unpack('<IQQ',f.read(20)); assert not fl&1,'encrypted directory'; f.seek(dr); n,=struct.unpack('<I',f.read(4)); o=[]
    for _ in range(n):
        l,=struct.unpack('<I',f.read(4)); f.read(l); a,s=struct.unpack('<QQ',f.read(16)); m=f.read(16).hex(); f.read(4)
        if s: o.append([a+base,s,m])
    a=o[len(o)//2]; assert digest(f,a[0],a[1],hashlib.md5())==a[2],'offsets do not match'
    return o
def apk(p): # only stored entries can be taken from the installed game
    f=open(p,'rb'); size=os.path.getsize(p); f.seek(max(0,size-70000)); t=f.read(); e=t.rfind(b'PK\5\6'); n,cs,co=struct.unpack('<HII',t[e+10:e+20]); f.seek(co); c=f.read(cs); q=0; o=[]
    for _ in range(n):
        m,=struct.unpack('<H',c[q+10:q+12]); s,=struct.unpack('<I',c[q+20:q+24]); nl,xl,cl=struct.unpack('<HHH',c[q+28:q+34]); lo,=struct.unpack('<I',c[q+42:q+46]); nm=c[q+46:q+46+nl].decode(); q+=46+nl+xl+cl
        if m or s<4096 or not nm.startswith('assets/'): continue
        f.seek(lo+26); a,b=struct.unpack('<HH',f.read(4)); d=lo+30+a+b; o.append([d,s,digest(f,d,s,hashlib.md5()),nm[7:]])
    return o
def blocks(f,size,n=131072): return [[a,min(n,size-a),digest(f,a,min(n,size-a),hashlib.md5())] for a in range(0,size,n)] # the program itself: only its version stamp differs
def index(p,out):
    k=os.path.splitext(p)[1]; size=os.path.getsize(p); f=open(p,'rb'); seg=pck(p) if k=='.pck' else apk(p) if k=='.apk' else blocks(f,size)
    seg.sort(); end=0; r=[]
    for s in seg:
        if s[0]<end: continue # two names, one body
        r.append(s); end=s[0]+s[1]
    assert end<=size
    # the slivers between the pieces (padding, entry headers) travel inside the index, otherwise each would cost a request of its own
    lit=b''; q=[]; end=0
    for s in r+[[size,0,'']]:
        g=s[0]-end
        if 0<g<=4096: f.seek(end); lit+=f.read(g); q.append([end,g,'!'])
        if s[1]: q.append(s)
        end=s[0]+s[1]
    r=q
    with open(out,'wb') as h: h.write(gzip.compress(json.dumps({'seg':r,'lit':base64.b64encode(lit).decode()},separators=(',',':')).encode(),9,mtime=0))
    print(p,size,'bytes,',len(r),'pieces,',sum(s[1] for s in r)*100//size,'% reusable, index',os.path.getsize(out))
def manifest(ver,sig,d,out):
    F={'windows':[('exe','guncelleme-windows.exe'),('pck','guncelleme-windows.pck')],'linux':[('exe','guncelleme-linux.x86_64'),('pck','guncelleme-linux.pck')],'android':[('apk','AnkaProtokolu-Android.apk')]}; R={}
    for pl,l in F.items():
        R[pl]=[]
        for kind,n in l:
            i=os.path.join(d,n+'.json'); x=json.load(open(i)); R[pl].append({'kind':kind,'url':n,'idx':n+'.idx','size':x['size'],'sha':x['sha']})
    json.dump({'v':ver,'imza':sig,'files':R},open(out,'w'),indent=1); print(open(out).read())
def stamp(p,out): json.dump({'size':os.path.getsize(p),'sha':digest(open(p,'rb'),0,os.path.getsize(p),hashlib.sha256())},open(out,'w'))
def version(proj,pres,sig=None):
    s=open(proj,encoding='utf8').read(); v=re.search(r'config/version="(\d+)\.(\d+)\.(\d+)"',s); a,b,c=map(int,v.groups())
    if sig is not None: s=re.sub(r'config/imza="[^"]*"','config/imza="%s"'%sig,s); open(proj,'w',encoding='utf8').write(s)
    t=open(pres,encoding='utf8').read(); t=re.sub(r'(application/(?:file|product)_version)="[^"]*"',r'\1="%d.%d.%d.0"'%(a,b,c),t); t=re.sub(r'version/code=\d+','version/code=%d'%(a*10000+b*100+c),t); t=re.sub(r'version/name="[^"]*"','version/name="%d.%d.%d"'%(a,b,c),t)
    assert 'REQUEST_INSTALL_PACKAGES' in t,'the phone build may not install updates without this permission'
    open(pres,'w',encoding='utf8').write(t); print('%d.%d.%d'%(a,b,c))
if __name__=='__main__':
    c,a=sys.argv[1],sys.argv[2:]
    if c=='index': index(*a); stamp(a[0],a[1][:-4]+'.json')
    elif c=='manifest': manifest(*a)
    elif c=='version': version(*a)
