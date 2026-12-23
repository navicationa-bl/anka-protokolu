"""Geometry kit: everything is a soup of parts sharing one material array. Local space y up, facade towards +z."""
import numpy as np
from mats import IX
from nz import *
def n_(v): return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-9)
def RY(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def RX(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def RZ(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
class M:
    """growing mesh: positions, normals, uv, layer, tint, glow factor, triangle indices"""
    def __init__(s): s.p=[]; s.n=0; s.lights=[]; s.col=[] # lights: pos,color,range ; col: collision boxes / tris
    def raw(s,V,N,UV,F,l,tint=(1,1,1),e=1.): 
        V=np.asarray(V,np.float64); k=len(V); l=IX[l] if isinstance(l,str) else l; t=np.broadcast_to(np.asarray(tint,float),(k,3)); s.p.append([V,np.asarray(N,float),np.asarray(UV,float),np.full(k,l,float) if np.ndim(l)==0 else l,t.copy(),np.full(k,e,float) if np.ndim(e)==0 else e,np.asarray(F,np.int64)+s.n]); s.n+=k
    def soup(s): 
        if not s.p: return None
        return [np.concatenate([q[i] for q in s.p]) for i in range(7)]
    def add(s,o,R=None,t=(0,0,0),sc=1.,tint=None):
        """append another mesh transformed"""
        q=o if isinstance(o,list) else o.soup()
        if q is None: return s
        V,N,U,L,T,E,F=q; V=V*sc; t=np.asarray(t,float)
        if R is not None: V=V@R.T; N=N@R.T
        s.p.append([V+t,N,U,L,T if tint is None else T*np.asarray(tint),E,F+s.n]); s.n+=len(V)
        if not isinstance(o,list):
            for p,c,r in o.lights: p=np.asarray(p,float)*sc; p=p@R.T if R is not None else p; s.lights.append((p+t,c,r*sc))
            for c in o.col: c=c*sc; c=c@R.T if R is not None else c; s.col.append(c+t)
        return s
    # ------------------------------------------------------------ primitives
    def quad(s,a,b,c,d,l,uv=None,m=2.,div=0.,tint=(1,1,1),e=1.,o=(0,0),flip=False):
        """a-b bottom edge, d-c top edge, counter-clockwise from the front. uv: rect in the layer or None for metric tiling (m metres per tile)"""
        a,b,c,d=[np.asarray(x,float) for x in(a,b,c,d)]; W=max(np.linalg.norm(b-a),np.linalg.norm(c-d)); Hh=max(np.linalg.norm(d-a),np.linalg.norm(c-b)); nx=max(1,int(round(W/div))) if div else 1; ny=max(1,int(round(Hh/div))) if div else 1
        u=np.linspace(0,1,nx+1); v=np.linspace(0,1,ny+1); Vv,Uu=np.meshgrid(v,u,indexing='ij'); Uu=Uu[...,None]; Vv=Vv[...,None]; P=(a*(1-Uu)+b*Uu)*(1-Vv)+(d*(1-Uu)+c*Uu)*Vv; n=n_(np.cross(b-a,d-a)+np.cross(c-b,a-b)*0+np.cross(c-d,c-b)*1.0)
        UV=np.concatenate([Uu*W/m+o[0],-Vv*Hh/m+o[1]],-1) if uv is None else np.concatenate([uv[0]+(uv[2]-uv[0])*Uu,uv[3]+(uv[1]-uv[3])*Vv],-1)
        i=np.arange((nx+1)*(ny+1)).reshape(ny+1,nx+1); A,B,C,DD=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,1:].ravel(),i[1:,:-1].ravel(); F=np.concatenate([np.stack([A,C,B],1),np.stack([A,DD,C],1)]) # godot: clockwise front
        P=P.reshape(-1,3); s.raw(P,np.broadcast_to(n,P.shape),UV.reshape(-1,2),F,l,tint,e)
    def box(s,c,sz,l,R=None,m=2.,div=0.,tint=(1,1,1),faces='xXyYzZ',e=1.,uv=None,taper=1.):
        x,y,z=np.asarray(sz,float)/2; c=np.asarray(c,float); q=lambda *p:[(np.array(v)*np.array([taper if v[1]>0 else 1,1,taper if v[1]>0 else 1]))@(R.T if R is not None else np.eye(3))+c for v in p]; o=(float(c[0])*.37%1,float(c[2])*.41%1)
        f={'Z':q((-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)),'z':q((x,-y,-z),(-x,-y,-z),(-x,y,-z),(x,y,-z)),'X':q((x,-y,z),(x,-y,-z),(x,y,-z),(x,y,z)),'x':q((-x,-y,-z),(-x,-y,z),(-x,y,z),(-x,y,-z)),'Y':q((-x,y,z),(x,y,z),(x,y,-z),(-x,y,-z)),'y':q((-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z))}
        for k in faces: s.quad(*f[k],l,m=m,div=div,tint=tint,e=e,o=o,uv=uv)
    def strip(s,P,r,l,sides=8,m=2.,tint=(1,1,1),e=1.,cap=True,up=None,rz=None,flat=False,vs=None,noise=None,ur=None):
        """tube along a polyline"""
        P=np.asarray(P,float); n=len(P); r=np.broadcast_to(np.asarray(r,float),(n,)); rz=r if rz is None else np.broadcast_to(np.asarray(rz,float),(n,)); T=n_(np.gradient(P,axis=0)); up=np.array([0,1.,0]) if up is None else np.asarray(up,float)
        if abs(T[0]@n_(up))>.95: up=np.array([1.,0,0])
        X=[]; x=n_(np.cross(up,T[0])); 
        for t in T: x=n_(x-t*(x@t)); X.append(x)
        X=np.array(X); Y=np.cross(T,X); a=np.linspace(0,2*np.pi,sides+1); ca,sa=np.cos(a),np.sin(a); rr=r[:,None,None]; rrz=rz[:,None,None]
        V=P[:,None]+X[:,None]*ca[None,:,None]*rr+Y[:,None]*sa[None,:,None]*rrz; Nn=n_(X[:,None]*ca[None,:,None]/np.maximum(rr,1e-4)+Y[:,None]*sa[None,:,None]/np.maximum(rrz,1e-4))
        if noise is not None: V=V+Nn*noise(V)[...,None]
        L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]); per=max(1,round(2*np.pi*float(r.max())/m)) if ur is None else ur; UV=np.stack([np.broadcast_to(a/2/np.pi*per,(n,sides+1)),np.broadcast_to((L/m)[:,None],(n,sides+1)) if vs is None else np.broadcast_to(np.linspace(*vs,n)[:,None],(n,sides+1))],-1)
        i=np.arange(n*(sides+1)).reshape(n,sides+1); A,B,C,D=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,1:].ravel(),i[1:,:-1].ravel(); F=np.concatenate([np.stack([A,B,C],1),np.stack([A,C,D],1)])
        VV=V.reshape(-1,3); NN=Nn.reshape(-1,3)
        if noise is not None or np.ptp(r)>1e-3: NN=vn(VV,F,weld=True)
        s.raw(VV,NN,UV.reshape(-1,2),F[:,[0,2,1]] if _ccw(VV,NN,F) else F,l,tint,e)
        if cap:
            for q,sg in((0,-1),(n-1,1)):
                if r[q]>.004: C_=P[q]; Q=V[q,:-1]; k=len(Q); vv=np.vstack([C_[None],Q]); nn=np.broadcast_to(T[q]*sg,vv.shape); f=np.array([[0,1+j,1+(j+1)%k] for j in range(k)]); s.raw(vv,nn,np.vstack([[.5,.5],np.stack([ca[:-1],sa[:-1]],1)*r[q]/m+.5]),f[:,[0,2,1]] if _ccw(vv,nn,f) else f,l,tint,e)
    def lathe(s,prof,l,c=(0,0,0),sides=10,m=2.,tint=(1,1,1),e=1.,flat=False,a0=0.): # prof: [(r,y)..]
        c=np.asarray(c,float); pr=np.asarray(prof,float); a=np.linspace(0,2*np.pi,sides+1)+a0
        for i in range(len(pr)-1):
            (r0,y0),(r1,y1)=pr[i],pr[i+1]
            for lo in(0,): 
                V0=np.stack([np.sin(a)*r0,np.full_like(a,y0),np.cos(a)*r0],1)+c; V1=np.stack([np.sin(a)*r1,np.full_like(a,y1),np.cos(a)*r1],1)+c; sl=np.array([y1-y0,r0-r1]); sl=sl/(np.linalg.norm(sl)+1e-9)
                if flat:
                    for k in range(sides): s.quad(V0[k],V0[k+1],V1[k+1],V1[k],l,m=m,tint=tint,e=e)
                    continue
                N=np.stack([np.sin(a)*sl[0],np.full_like(a,sl[1]),np.cos(a)*sl[0]],1); h=np.hypot(r1-r0,y1-y0); R_=max(r0,r1); per=max(1,round(2*np.pi*R_/m)); u=np.linspace(0,per,sides+1); k=np.arange(sides); F=np.concatenate([np.stack([k,k+sides+2,k+1],1),np.stack([k,k+sides+1,k+sides+2],1)]); s.raw(np.vstack([V0,V1]),np.vstack([N,N]),np.vstack([np.stack([u,np.full_like(u,-y0/m)],1),np.stack([u,np.full_like(u,-(y0+h)/m)],1)]),F,l,tint,e)
    def arch_panel(s,c,w,h,l,cell,R=None,depth=.10,frame=True,e=1.,tint=(1,1,1),seg=5): 
        """pointed-arch plate (window or door) cut out of a texture cell; c = bottom centre, +z out"""
        c=np.asarray(c,float); R=np.eye(3) if R is None else R; (i,j,nx,ny)=cell; sp=.56; P=[(-.5,0),(.5,0),(.5,sp)]
        for k in range(1,seg+1): t=k/seg; P.append((.5*np.cos(t*np.pi/2)**.85*1.0,sp+(1-sp)*np.sin(t*np.pi/2)))
        for k in range(seg-1,-1,-1): t=k/seg; P.append((-.5*np.cos(t*np.pi/2)**.85,sp+(1-sp)*np.sin(t*np.pi/2)))
        P=np.array(P); Q=np.stack([P[:,0]*w,P[:,1]*h,np.full(len(P),depth)],1)@R.T+c; uv=np.stack([(i+.5+P[:,0]*.84)/nx,(j+1-.025-P[:,1]*.93)/ny],1); ce=np.vstack([[0,h*.45,depth]@R.T+c]); V=np.vstack([ce,Q]); U=np.vstack([[(i+.5)/nx,(j+1-.025-.45*.93)/ny],uv]); k=len(Q); F=np.array([[0,1+(q+1)%k,1+q] for q in range(k)]); s.raw(V,np.broadcast_to(R@np.array([0,0,1.]),V.shape),U,F,l,tint,e)
        if depth>0:
            B=np.stack([P[:,0]*w,P[:,1]*h,np.full(len(P),-.02)],1)@R.T+c
            for q in range(k): s.quad(B[q],B[(q+1)%k],Q[(q+1)%k],Q[q],'trim',uv=(0,.27,.2,.36),tint=tint)
    def solid(s,V): s.col.append(np.asarray(V,float)) # convex hull points
    def solid_box(s,c,sz,R=None): x,y,z=np.asarray(sz,float)/2; V=np.array([[a,b,d] for a in(-x,x) for b in(-y,y) for d in(-z,z)]); s.solid((V@R.T if R is not None else V)+np.asarray(c,float))
def _ccw(V,N,F): a=V[F[:,0]]; g=np.cross(V[F[:,1]]-a,V[F[:,2]]-a); return ((g*N[F[:,0]]).sum(-1)).sum()>0 # godot wants clockwise fronts
def vn(V,F,weld=False):
    if weld: _,ix=np.unique(np.round(V,4),axis=0,return_inverse=True); ix=ix.ravel()
    else: ix=np.arange(len(V))
    g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); n=np.zeros((ix.max()+1,3)); 
    for k in range(3): np.add.at(n,ix[F[:,k]],g)
    return n_(n)[ix]
