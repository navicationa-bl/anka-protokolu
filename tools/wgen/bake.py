"""Bakes ambient occlusion and shadowed lantern light into the vertices and into a map seen from above."""
import numpy as np, pickle, json, os, sys, time, glob
from PIL import Image
import scipy.ndimage as ndi
from concurrent.futures import ProcessPoolExecutor as PX
import multiprocessing as mp
from kit import *; from nature import *; import dump
O='/home/user/lab/w/'; t0=time.time(); D_=pickle.load(open(O+'place.pkl','rb')); CH,INST,LT,HU,OC=[D_[k] for k in('CH','INST','LT','HU','OC')]; HM=np.fromfile(O+'height.f32','<f4').reshape(1025,1025)
KINDS={**{'tree%d'%k:tree(k+1,[31,28,34,26,30,36][k],k%2 if k in(1,4) else 0,[1,1.4,.8,1.8,1.2,1.][k]) for k in range(6)},**{'dead%d'%k:deadtree(k+4,[9,7.5,11,8][k]) for k in range(4)},**{'mush%d'%k:mushroom(k+3,[4.2,3.,5.4,2.4][k]) for k in range(4)},**{'cry%d'%k:crystals(k+2,[7,9,6,10][k],[2.6,1.8,3.4,2.2][k],1.1) for k in range(4)},**{'rock%d'%k:rock(k+5,1.5) for k in range(5)},**{'grave%d'%k:grave(k) for k in range(7)},'fern':tuft(6,1.1,.95,3,2)}
TUFTS={'t_ash':tuft(3,.62,.42,2,1),'t_glow':tuft(4,.85,.48,2,2),'t_lily':tuft(5,.80,.40,2,3)}
VS,FS=[],[]; n=0
def push(V,F):
    global n
    VS.append(V.astype(np.float32)); FS.append((F+n).astype(np.int32)); n+=len(V)
for k,q in CH.items(): (k!='f_mother') and push(q[0],q[6])
for t,(m,f) in KINDS.items():
    if m is None: continue
    V,F=m.soup()[0],m.soup()[6]
    for x,y,z,a,s in INST.get(t,[]): push(V@RY(a).T*s+[x,y,z],F)
st=2; ax=np.linspace(-640,640,1025)[::st]; Zg,Xg=np.meshgrid(ax,ax,indexing='ij'); TV=np.stack([Xg,HM[::st,::st],Zg],-1).reshape(-1,3); i=np.arange(513*513).reshape(513,513); a,b,c,d=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,1:].ravel(),i[1:,:-1].ravel(); push(TV-[0,.12,0],np.concatenate([np.stack([a,b,c],1),np.stack([a,c,d],1)]))
VS=np.vstack(VS); FS=np.vstack(FS); LP=np.array([l[0] for l in LT],np.float32); LC=np.array([l[1] for l in LT],np.float32); LR=np.array([l[2] for l in LT],np.float32); print('scene tris',len(FS),'%.1fs'%(time.time()-t0))
SC=None
def scene():
    global SC
    if SC is None:
        from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
        SC=rs.EmbreeScene(); TriangleMesh(SC,VS,FS)
    return SC
def occ(o,d,L): return np.asarray(scene().run(o.astype(np.float32),d.astype(np.float32),dists=np.asarray(L,np.float32),query='OCCLUDED'))!=-1
def hemi(N,rs): r=rs.normal(size=N.shape); r=n_(r); return n_(N*1.02+r)
def ao(P,N,k,L,seed):
    rs=np.random.RandomState(seed); s=np.zeros(len(P)); 
    for _ in range(k):
        l=L*(.35 if _%2 else 1.); s+=occ(P+N*.05,hemi(N,rs),np.full(len(P),l))*(1. if _%2==0 else 1.)
    return np.clip(1-s/k*1.05,0,1)
def light(P,N,wrap=.18,seed=0):
    from scipy.spatial import cKDTree
    out=np.zeros((len(P),3),np.float32); T=cKDTree(P)
    for i in range(len(LP)):
        if LR[i]<2: continue
        ix=T.query_ball_point(LP[i],LR[i])
        if not ix: continue
        ix=np.array(ix); v=LP[i]-P[ix]; dd=np.linalg.norm(v,axis=1)+1e-4; dr=v/dd[:,None]; nl=np.clip((N[ix]*dr).sum(1)*(1-wrap)+wrap,0,1); f=(1-(dd/LR[i])**2).clip(0)**2/(1+(dd/LR[i]*2.6)**2)*nl; m=f>.004; ix=ix[m]; 
        if not len(ix): continue
        dr=dr[m]; dd=dd[m]; f=f[m]; h=occ(P[ix]+N[ix]*.06+dr*.05,dr,np.maximum(dd-.42,.01)); out[ix]+=(f*np.where(h,.10,1.))[:,None]*LC[i]
    return out
def job(k):
    V,N,U,L,T,E,F=CH[k]; key=np.round(np.concatenate([V,N],1),2); _,a,b=np.unique(key,axis=0,return_index=True,return_inverse=True); b=b.ravel(); P,Q=V[a],N[a]; big=k[0] in 'bk'; A=ao(P,Q,12,14. if big else 4.5,1)[b]; Lq=light(P,Q)[b]; dump.write(O+'chunks/%s.bin'%k,CH[k],.12+.88*A,Lq); return len(V)
def tmap(r): # rows of the 2048 map
    N_=2048; g=(np.arange(N_)+.5)/N_*1280-640; zz,xx=np.meshgrid(g[r[0]:r[1]],g,indexing='ij'); f=lambda a:ndi.map_coordinates(a,[(zz+640)/1.25,(xx+640)/1.25],order=1); y=f(HM); gx=f(GX); gz=f(GZ); N=n_(np.stack([-gx,np.ones_like(gx),-gz],-1)).reshape(-1,3); P=np.stack([xx,y+.12,zz],-1).reshape(-1,3); L=light(P,N,.3); m=(P[:,1]>.2)&NEAR[(((zz+640)/8).astype(int)).ravel(),(((xx+640)/8).astype(int)).ravel()]; A=np.ones(len(P)); A[m]=ao(P[m],N[m],10,7.,r[0]); return np.concatenate([L,A[:,None]],1).reshape(r[1]-r[0],N_,4)
GZ,GX=np.gradient(HM,1.25); NEAR=np.zeros((161,161),bool); q=VS[:n-513*513]; NEAR[np.clip((q[:,2]+640)/8,0,159).astype(int),np.clip((q[:,0]+640)/8,0,159).astype(int)]=True; NEAR=ndi.binary_dilation(NEAR)
if __name__=='__main__':
    os.makedirs(O+'chunks',exist_ok=True); os.makedirs(O+'inst',exist_ok=True); [os.remove(p) for p in glob.glob(O+'chunks/*.bin')+glob.glob(O+'inst/*.bin')]
    ks=sorted([k for k in CH if k!='f_mother'],key=lambda k:-len(CH[k][0])); fm=CH['f_mother']; dump.write(O+'inst/motherf.bin',fm)
    with PX(4,mp_context=mp.get_context('fork')) as px:
        a=px.map(tmap,[(i,i+128) for i in range(0,2048,128)]); b=px.map(job,ks); M_=np.concatenate(list(a)); print('map %.1fs'%(time.time()-t0)); print('verts',sum(b),'%.1fs'%(time.time()-t0))
        A=M_[...,3]; A=ndi.gaussian_filter(A,1.0); L=ndi.gaussian_filter(M_[...,:3],(1.1,1.1,0)); np.save(O+'lmap.npy',np.concatenate([L,A[...,None]],-1).astype(np.float16)); im=np.uint8(np.clip(np.concatenate([np.sqrt(np.clip(L,0,8)/8),A[...,None]],-1),0,1)*255+.5); Image.fromarray(im,'RGBA').save('/home/user/kul/assets/world/light_map.png'); Image.fromarray(im[...,:3]).resize((1024,1024)).save('/tmp/claude-0/s/745991232482/scratchpad/lm.jpg'); Image.fromarray(im[...,3]).resize((1024,1024)).save('/tmp/claude-0/s/745991232482/scratchpad/ao.jpg')
    # instance meshes: own occlusion only
    HI={}
    for t,(m,f) in {**KINDS,**TUFTS}.items():
        if m: 
            q=m.soup(); V,N=q[0],q[1]; from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
            SC=rs.EmbreeScene(); TriangleMesh(SC,V.astype(np.float32),q[6].astype(np.int32)); A=ao(V,N,24,3.,3)*np.clip(.55+V[:,1]*.45,.35,1); dump.write(O+'inst/%s.bin'%t,q,.15+.85*A,np.zeros((len(V),3))); 
            if m.col and t[:4] in('rock',): HI[t]=[np.round(c,3).tolist() for c in m.col]
        if f and f.p: q=f.soup(); q[3]=q[3]; V=q[0]; c=V.mean(0); r=np.linalg.norm((V-c)/(np.ptp(V,axis=0)+.01),axis=1)*1.6; dump.write(O+'inst/%sf.bin'%t,q,np.clip(.35+.65*r,0,1) if t[:4]=='tree' else np.ones(len(V)))
    json.dump(dict(inst=INST,hull=HI,occ=[[*map(float,c),*map(float,s),float(y)] for c,s,y in OC]),open(O+'inst.json','w'))
    with open(O+'hulls.bin','wb') as fo: # every static convex piece
        fo.write(np.int32(len(HU)).tobytes()); 
        for h in HU: fo.write(np.int32(len(h)).tobytes()); fo.write(np.asarray(h,'<f4').tobytes())
    print('done %.1fs'%(time.time()-t0))
