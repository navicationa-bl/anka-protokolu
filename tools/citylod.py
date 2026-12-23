"""Hand-made detail levels for the city chunks: windows lose their reveal, then become a five-sided plate (still lit); small loose parts vanish with distance.
Large parts are left to the engine's simplifier. Output next to the chunks: w/lod/<chunk>.bin = big index list + per level (key, indices)"""
import sys,os,glob; sys.path[:0]=['/home/user/pipeline2','/home/user/pipeline2/wgen']
import numpy as np
from comps import comps
from mats import L as NAMES
OUT='/home/user/lab/w/lod/'; os.makedirs(OUT,exist_ok=True)
GLOW={i for i,n in enumerate(NAMES) if n in('window','stained','rose','crystal')}
LEV=[(.05,.0,.0,1),(.10,.22,.0,2),(.18,.50,.2,2),(.30,.95,.4,2),(.55,1.7,.75,2),(1.1,3.2,1.2,2)] # key, drop below, drop glowing below, window level
def rd(p):
    b=open(p,'rb').read(); n,ni=np.frombuffer(b,'<u4',2); o=8; V=np.frombuffer(b,'<f4',n*3,o).reshape(-1,3); o+=n*32; L=np.frombuffer(b,'<f4',n,o); o+=n*12; I=np.frombuffer(b,'<u4',ni,o).reshape(-1,3); return V,L,I
tot=np.zeros(8,int); full=0; pan=0
for f in sorted(glob.glob('/home/user/lab/w/chunks/*.bin')):
    V,L,I=rd(f); full+=len(I); K=13; n=len(I); q=np.arange(K)
    # window plates: a fan of 13 around one vertex, then 13 quads for the reveal
    st=np.zeros(n,bool); c=I[:,0].astype(int)
    if n>=39:
        ok=np.ones(n-38,bool); s=np.arange(n-38)
        for k in range(K): ok&=(I[s+k,0]==c[s])&(I[s+k,1]==c[s]+1+(k+1)%K)&(I[s+k,2]==c[s]+1+k)
        st[:n-38]=ok
    S=np.flatnonzero(st); isp=np.zeros(n,bool)
    for s in S: isp[s:s+39]=True
    pan+=len(S); lt,e=comps(V,I); mid=e[lt,1]; lay=L[I[:,0]].astype(int); glow=np.isin(lay,list(GLOW)); rest=~isp; big=rest&(mid>=3.2)
    out=[I[big].astype('<u4')]; keys=[]
    for i,(key,d,dg,wl) in enumerate(LEV):
        keep=rest&~big&(mid>=np.where(glow,dg,d)); a=[I[keep]]
        for s in S:
            c0=int(I[s,0]); hgt=mid[s]
            if key>.9 and hgt<.9: continue
            if wl==1: a.append(I[s:s+K])
            else: p=[c0+1,c0+2,c0+3,c0+8,c0+13]; a.append(np.array([[p[0],p[2],p[1]],[p[0],p[3],p[2]],[p[0],p[4],p[3]]]))
        a=np.concatenate(a).astype('<u4'); out.append(a); keys.append(key); tot[i]+=len(a)
    rem=I[rest&~big]
    with open(OUT+os.path.basename(f),'wb') as h:
        h.write(np.uint32([len(out[0])*3,len(keys)]).tobytes()); h.write(np.float32(keys).tobytes()); h.write(np.uint32([len(x)*3 for x in out[1:]]).tobytes()); [h.write(x.tobytes()) for x in out]
    tot[7]+=big.sum()
print('layers',list(enumerate(NAMES))); print('full',full,'panels',pan,'big',tot[7],'small per level',tot[:len(LEV)])
