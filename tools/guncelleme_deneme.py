#!/usr/bin/env python3
"""Lets a finished build update itself on this machine: guncelleme_deneme.py <folder with AnkaProtokolu.exe/.pck> <work folder>
A copy whose version digits are all 9 plays the new release; a local server plays GitHub. Passes when the running game swapped itself."""
import sys,os,re,shutil,subprocess,time,json,hashlib,struct,glob
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import guncelleme as G
src,W=os.path.abspath(sys.argv[1]),os.path.abspath(sys.argv[2]); win=os.name=='nt'; ext='.exe' if win else '.x86_64'; key='windows' if win else 'linux'; PORT=8123
play=os.path.join(W,'Çağrının Oyunları'); rel=os.path.join(W,'r'); os.makedirs(play); os.makedirs(rel); N='AnkaProtokolu'
for e in(ext,'.pck'): shutil.copy2(os.path.join(src,N+e),os.path.join(play,N+e)); shutil.copy2(os.path.join(src,N+e),os.path.join(rel,'guncelleme-'+key+e))
new={e:os.path.join(rel,'guncelleme-'+key+e) for e in(ext,'.pck')}
def patch(p): # raise the version inside the package without the engine
    with open(p,'r+b') as f:
        f.seek(20); _,base,d=struct.unpack('<IQQ',f.read(20)); f.seek(d); n,=struct.unpack('<I',f.read(4))
        for _ in range(n):
            l,=struct.unpack('<I',f.read(4)); nm=f.read(l).rstrip(b'\0'); o,s=struct.unpack('<QQ',f.read(16)); at=f.tell(); f.read(20)
            if nm.endswith(b'project.binary'):
                f.seek(base+o); b=f.read(s); k=b.index(b'application/config/version'); m=re.compile(rb'\d+\.\d+\.\d+').search(b,k); v=m.group().decode(); w=re.sub(r'\d','9',v); b=b[:m.start()]+w.encode()+b[m.end():]
                f.seek(base+o); f.write(b); f.seek(at); f.write(hashlib.md5(b).digest()); return v,w
    raise SystemExit('project.binary not found')
old,ver=patch(new['.pck']); open(new[ext],'ab').write(b'yeni'); F=[]
for k,e in(('exe',ext),('pck','.pck')): n=os.path.basename(new[e]); G.index(new[e],new[e]+'.idx'); F.append(dict(kind=k,url=n,idx=n+'.idx',size=os.path.getsize(new[e]),sha=G.digest(open(new[e],'rb'),0,os.path.getsize(new[e]),hashlib.sha256())))
json.dump({'v':ver,'imza':'','files':{key:F}},open(os.path.join(rel,'guncelleme.json'),'w'))
srv=subprocess.Popen([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),'uptest_serve.py'),rel,str(PORT)]); time.sleep(1.5); exe=os.path.join(play,N+ext); os.chmod(exe,0o755)
def sha(p):
    try: return G.digest(open(p,'rb'),0,os.path.getsize(p),hashlib.sha256())
    except OSError: return ''
def logs(): return sorted(glob.glob(os.path.join(os.environ.get('APPDATA','') if win else os.environ.get('XDG_DATA_HOME',os.path.expanduser('~/.local/share')),'[Gg]odot','app_userdata','*','logs','*.log')),key=os.path.getmtime)
print('eski',old,'yeni',ver,flush=True); subprocess.Popen([exe,'--headless','--','guncel=http://127.0.0.1:%d/'%PORT],cwd=play); t=time.time(); ok=False; last=''
while time.time()-t<300:
    time.sleep(1); s=' '.join('%s=%d'%(f[len(N):],os.path.getsize(os.path.join(play,f))>>20) for f in sorted(os.listdir(play)) if os.path.exists(os.path.join(play,f)))
    if s!=last: print('%4d s '%(time.time()-t),s,flush=True); last=s
    if sorted(os.listdir(play))==sorted([N+ext,N+'.pck']) and os.path.getsize(exe)==os.path.getsize(new[ext]) and sha(exe)==F[0]['sha'] and sha(exe[:-len(ext)]+'.pck')==F[1]['sha']: ok=True; break
time.sleep(6); up=False
for p in logs()[-6:]:
    x=open(p,encoding='utf8',errors='replace').read(); up=up or 'ANKA v'+ver in x; print('---',os.path.basename(p)); print(x[-1500:])
subprocess.run(['taskkill','/F','/IM',N+'*'] if win else ['pkill','-f',play],stdout=subprocess.DEVNULL); srv.kill(); print('dosyalar','TAMAM' if ok else 'HATA','| yeni sürüm açıldı','TAMAM' if up else 'HATA'); sys.exit(0 if ok and up else 1)
