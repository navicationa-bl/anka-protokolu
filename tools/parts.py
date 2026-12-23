"""Procedural geometry for the heroes: hair strands, ears, tails, horns, bands, capes, crystals."""
from base import *
def P1(V,N,UV,F,J,W,mat,C=None):
    V=np.asarray(V,float); JJ=np.empty((len(V),4),object); JJ[:]='Head'; WW=np.zeros((len(V),4))
    J=np.asarray(J,object)
    if J.ndim==0: JJ[:,0]=J.item(); WW[:,0]=1
    else: k=J.shape[1]; JJ[:,:k]=J; WW[:,:k]=W
    if N is None: N=normals(V,np.asarray(F,int).reshape(-1,3))
    return Part(V,N,UV,F,JJ,WW,mat,None,C)
def merge(ps):
    ps=[p for p in ps if p is not None]; o=0; F=[]
    for p in ps: F.append(p.F+o); o+=len(p.V)
    ks=set().union(*[set(p.T) for p in ps]); T={k:np.concatenate([p.T.get(k,np.zeros_like(p.V)) for p in ps]) for k in ks}
    return Part(np.concatenate([p.V for p in ps]),np.concatenate([p.N for p in ps]),np.concatenate([p.UV for p in ps]),np.concatenate(F),np.concatenate([p.J for p in ps]),np.concatenate([p.W for p in ps]),ps[0].mat,T,np.concatenate([p.C for p in ps]))
def resample(pts,n):
    pts=np.asarray(pts,float); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; t=np.linspace(0,d[-1],n)
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(d,pts)(t)
def frames(P,out):
    """tangent, outward normal, side for every point; out = array of preferred outward vectors"""
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-12; O=out-(out*T).sum(1,keepdims=True)*T; O/=np.linalg.norm(O,axis=1,keepdims=True)+1e-12; return T,O,np.cross(T,O)
def chainw(t,names):
    """weights along a chain of joints for parameter t in 0..1"""
    n=len(names); x=np.clip(t*n-.5,0,n-1); a=np.floor(x).astype(int); b=np.minimum(a+1,n-1); f=x-a; J=np.empty((len(t),2),object); nm=np.array(names,object); J[:,0]=nm[a]; J[:,1]=nm[b]; return J,np.stack([1-f,f],1)
def strand(pts,w,th,out,names,mat='Hair1',u0=0.,u1=1.,v0=0.,v1=1.,n=14,prof=None,rootj=None,curl=0.):
    """one anime hair lock: lens cross-section ribbon. w, th = max width / thickness"""
    P=resample(pts,n); t=np.linspace(0,1,n); out=np.asarray(out,float); out=np.stack([np.interp(np.linspace(0,1,n),np.linspace(0,1,len(out)),out[:,i]) for i in range(3)],1); T,O,S=frames(P,out)
    pr=prof(t) if prof else np.clip(np.minimum(1,.55+t*2.2),0,1)*np.power(np.clip(1-t**2.6,0,1),.75)
    if curl: a=curl*t; O,S=O*np.cos(a)[:,None]+S*np.sin(a)[:,None],S*np.cos(a)[:,None]-O*np.sin(a)[:,None]
    sec=np.array([[-.5,0.],[-.28,.72],[0,1.],[.28,.72],[.5,0.],[0,-.45]]); k=len(sec); V=[];U=[]
    for i in range(n):
        for a,b in sec: V.append(P[i]+S[i]*a*w*pr[i]+O[i]*b*th*max(pr[i],.12)); U.append([u0+(u1-u0)*(a+.5),v0+(v1-v0)*t[i]])
    F=[]
    for i in range(n-1):
        for q in range(k): a=i*k+q; b=i*k+(q+1)%k; c=a+k; d=b+k; F+=[[a,c,b],[b,c,d]]
    V=np.array(V); F=np.array(F); tt=np.repeat(t,k); J,W=chainw(tt,names)
    N=normals(V,F); cen=np.repeat(P,k,0); flip=((N*(V-cen)).sum(1).mean()<0)
    if flip: F=F[:,::-1]; N=-N
    C=np.zeros((len(V),4)); C[:,0]=.35+.65*np.repeat(pr,k); return P1(V,N,U,F,J,W,mat,C)
def tube(P,r,sides,names,mat,vr=(0,1),ur=(0,1),out=None,rz=None,cap=True,tw=0.):
    P=np.asarray(P,float); n=len(P); r=np.broadcast_to(r,(n,)); rz=r if rz is None else np.broadcast_to(rz,(n,)); t=np.linspace(0,1,n); out=np.tile([0,1e-3,1.],(n,1)) if out is None else np.broadcast_to(np.asarray(out,float),(n,3)); T,O,S=frames(P,out); V=[];U=[];N=[]
    for i in range(n):
        for q in range(sides+1):
            a=2*np.pi*q/sides+tw*t[i]; d=S[i]*np.cos(a)*r[i]+O[i]*np.sin(a)*rz[i]; V.append(P[i]+d); U.append([ur[0]+(ur[1]-ur[0])*q/sides,vr[0]+(vr[1]-vr[0])*t[i]])
    F=[]
    for i in range(n-1):
        for q in range(sides): a=i*(sides+1)+q; b=a+1; c=a+sides+1; d=c+1; F+=[[a,b,c],[b,d,c]]
    V=np.array(V); F=np.array(F); N=normals(V,F); cen=np.repeat(P,sides+1,0)
    if (N*(V-cen)).sum()<0: F=F[:,::-1]; N=-N
    tt=np.repeat(t,sides+1); J,W=(chainw(tt,names) if not isinstance(names,str) else (names,None)); C=np.zeros((len(V),4)); C[:,0]=.8; return P1(V,N,U,F,J,W,mat,C)
def shells(p,layers,length,dens=(1,1),droop=.0):
    """fur: copies of the skin pushed outwards, layer height in COLOR.g, fur uv in UV2 (kept in .U2)"""
    out=[]; L=np.broadcast_to(length,(len(p.V),))[:,None]
    for k in range(layers):
        q=p.copy(); h=k/(layers-1); d=p.N*L*h; d[:,1]-=(L[:,0]*h*h*droop); q.V=p.V+d; q.C[:,1]=h; q.C[:,0]=1 if k==0 else 0; out.append(q)
    m=merge(out); m.U2=np.tile(p.UV*np.array(dens),(layers,1)); return m
def ear(side,H,s,h=.10,w=.085,at=(.062,.185,.0),tilt=(18,-10),bend=.0,depth=.025,fold=0.,joint=None,flop=0.,tip=.9,curve=1.0):
    """animal ear: cupped leaf shape. H = head joint, s = +1 left / -1 right. returns (outer fur part, inner part)"""
    nu,nv=9,12; O=[];I=[];U=[]
    for iv in range(nv):
        v=iv/(nv-1); ww=w*.5*np.power(max(1-v**(1.15*curve),0),tip)*(1+.25*np.sin(np.pi*min(v*1.4,1)))
        for iu in range(nu):
            u=iu/(nu-1)*2-1; x=u*ww; z=-depth*(1-u*u)*(1-v*.8)*1.0; y=h*v-.012*(u*u)*(1-v)
            y2=y; z2=z-flop*h*v*v*1.0; 
            if flop: y2=h*(v-.62*flop*v*v)
            O.append([x+bend*h*v*v*s,y2,z2]); U.append([u*.5+.5,v])
    O=np.array(O); th=.006*(1-np.array(U)[:,1]*.7); I=O.copy(); O[:,2]-=th+.004
    ax,az=np.radians(tilt[0])*-s,np.radians(tilt[1]); R=np.array([[np.cos(ax),-np.sin(ax),0],[np.sin(ax),np.cos(ax),0],[0,0,1]])@np.array([[1,0,0],[0,np.cos(az),-np.sin(az)],[0,np.sin(az),np.cos(az)]]); yw=np.radians(fold)*s; R=R@np.array([[np.cos(yw),0,np.sin(yw)],[0,1,0],[-np.sin(yw),0,np.cos(yw)]])
    o=H+np.array([at[0]*s,at[1],at[2]]); O=O@R.T+o; I=I@R.T+o; F=[]
    for iv in range(nv-1):
        for iu in range(nu-1): a=iv*nu+iu; b=a+1; c=a+nu; d=c+1; F+=[[a,b,c],[b,d,c]]
    F=np.array(F); U=np.array(U); j=joint or('L_Ear' if s>0 else 'R_Ear'); f=R@np.array([0,0,1.]); C=np.zeros((len(O),4)); C[:,0]=.8
    ni=normals(I,F); 
    if (ni@f).mean()<0: F=F[:,::-1]; ni=-ni
    inner=P1(I,ni,U,F,j,None,'EarIn',C.copy()); outer=P1(O,normals(O,F[:,::-1]),U,F[:,::-1],j,None,'Fur',C.copy()); return outer,inner,o,R
def crystal(c,d,l,r,j,mat='Gem',sides=5,seed=0):
    rs=np.random.RandomState(seed); d=np.asarray(d,float); d/=np.linalg.norm(d); a=np.cross(d,[.3,1,.2]); a/=np.linalg.norm(a); b=np.cross(d,a); V=[];F=[];U=[]
    ring=lambda k,h,q:[c+d*h+(a*np.cos(2*np.pi*i/sides+k)+b*np.sin(2*np.pi*i/sides+k))*q for i in range(sides)]
    A=ring(0,-r,r*.8);B=ring(.1,l*.66,r);T=c+d*l+(a*rs.uniform(-.3,.3)+b*rs.uniform(-.3,.3))*r
    for i in range(sides):
        k=(i+1)%sides
        for tri,uv in(((A[i],A[k],B[i]),(0,0,.6)),((A[k],B[k],B[i]),(0,.6,.6)),((B[i],B[k],T),(.6,.6,1))):
            o=len(V); V+=list(tri); U+=[[rs.uniform(.2,.8),q] for q in uv]; F.append([o,o+1,o+2])
    V=np.array(V);F=np.array(F);N=np.cross(V[1::3]-V[0::3],V[2::3]-V[0::3]); m=(V[0::3]+V[1::3]+V[2::3])/3-c-d*l*.4; fl=(N*m).sum(1)<0; F[fl]=F[fl][:,::-1]; N[fl]*=-1; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; C=np.zeros((len(V),4)); return P1(V,np.repeat(N,3,0),U,F,j,None,mat,C)
def section(parts,axis,c0,c1,cen,n=48,sel=None):
    """outer radius of the given parts around an axis (0 = x limb, 1 = y body): slices the triangles with planes between two heights"""
    o=[i for i in range(3) if i!=axis]; R=np.zeros(n)
    for p in parts:
        ok=np.ones(len(p.V),bool) if sel is None else sel(p); F=p.F[ok[p.F].all(1)]
        if not len(F): continue
        E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); A=p.V[E[:,0]]; B=p.V[E[:,1]]
        for h in np.linspace(c0,c1,5):
            da=A[:,axis]-h; db=B[:,axis]-h; m=(da*db)<0
            if not m.any(): continue
            q=(da/(da-db+1e-15))[m,None]; X=A[m]+(B[m]-A[m])*q; d=X[:,o]-np.array(cen)[o]; th=np.arctan2(d[:,1],d[:,0]); r=np.hypot(d[:,0],d[:,1]); k=((th/(2*np.pi))%1*n).astype(int)%n; np.maximum.at(R,k,r)
    if (R==0).any():
        g=np.where(R>0)[0]; R=np.interp(np.arange(n),np.r_[g-n,g,g+n],np.r_[R[g],R[g],R[g]])
    R=np.maximum(R,(np.roll(R,1)+np.roll(R,-1))*.5); return ndi.gaussian_filter1d(R,1.4,mode='wrap')
def band(R,axis,cen,h0,h1,off,th,names,mat,prof=None,uv=None,flare=0.,wfn=None,slant=None):
    """belt / cuff / collar that follows a measured section"""
    n=len(R); o=[i for i in range(3) if i!=axis]; rows=[(h0,off),(h0,off+th),(h0*.5+h1*.5,off+th*1.15),(h1,off+th),(h1,off)]; V=[];U=[]
    for k,(h,e) in enumerate(rows):
        fl=flare*((h-h0)/(h1-h0+1e-9))
        for i in range(n+1):
            a=2*np.pi*((i%n)+.5)/n; r=R[i%n]+e+fl; p=np.zeros(3); p[o[0]]=cen[o[0]]+np.cos(a)*r; p[o[1]]=cen[o[1]]+np.sin(a)*r; p[axis]=h+(slant(a) if slant else 0); V.append(p); U.append([i/n,k/4])
    F=[]
    for k in range(4):
        for i in range(n): a=k*(n+1)+i; b=a+1; c=a+n+1; d=c+1; F+=[[a,b,c],[b,d,c]]
    V=np.array(V);F=np.array(F);N=normals(V,F); q=V.copy(); q[:,axis]=0; ce=np.array(cen,float).copy(); ce[axis]=0; mid=slice(2*(n+1),3*(n+1))
    if (N[mid]*(q-ce)[mid]).sum()<0: F=F[:,::-1]; N=-N
    C=np.zeros((len(V),4)); C[:,0]=.8
    if wfn: J,W=wfn(V)
    else: J,W=names,None
    return P1(V,N,U,F,J,W,mat,C)
def boxy(c,size,R,j,mat,bev=.18):
    """bevelled box (pouch, buckle, plate)"""
    s=np.array(size)*.5; b=min(s)*bev*2; V=[];F=[]
    for ax in range(3):
        for sg in(-1,1):
            u,v=[(1,2),(2,0),(0,1)][ax]; q=[]
            for a,e in((-1,-1),(1,-1),(1,1),(-1,1)): p=np.zeros(3); p[ax]=sg*s[ax]; p[u]=a*(s[u]-b); p[v]=e*(s[v]-b); q.append(p)
            o=len(V); V+=q; F+=[[o,o+1,o+2],[o,o+2,o+3]] if sg>0 else [[o,o+2,o+1],[o,o+3,o+2]]
    from scipy.spatial import ConvexHull
    V=np.array(V); h=ConvexHull(V); F=h.simplices.copy(); n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); fl=(n*(V[F].mean(1))).sum(1)<0; F[fl]=F[fl][:,::-1]; VV=V[F.ravel()]; FF=np.arange(len(VV)).reshape(-1,3); N=np.repeat(np.cross(VV[1::3]-VV[0::3],VV[2::3]-VV[0::3]),3,0); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; U=np.stack([VV[:,0]/size[0]+.5,VV[:,1]/size[1]+.5],1); R=np.eye(3) if R is None else np.asarray(R); C=np.zeros((len(VV),4)); C[:,0]=.6
    return P1(VV@R.T+c,N@R.T,U,FF,j,None,mat,C)
def rot(axis,deg):
    a=np.radians(deg); c,s=np.cos(a),np.sin(a); return {'x':np.array([[1,0,0],[0,c,-s],[0,s,c]]),'y':np.array([[c,0,s],[0,1,0],[-s,0,c]]),'z':np.array([[c,-s,0],[s,c,0],[0,0,1]])}[axis]
def sheet(fn,nu,nv,mat,wfn,C=None,double=.004):
    """cloth panel from a function fn(u,v)->point; closed with a thin back face"""
    g=np.array([[fn(iu/(nu-1),iv/(nv-1)) for iu in range(nu)] for iv in range(nv)]).reshape(-1,3); U=np.array([[iu/(nu-1),iv/(nv-1)] for iv in range(nv) for iu in range(nu)]); F=[]
    for iv in range(nv-1):
        for iu in range(nu-1): a=iv*nu+iu; b=a+1; c=a+nu; d=c+1; F+=[[a,c,b],[b,c,d]]
    F=np.array(F); N=normals(g,F); V=np.concatenate([g,g-N*double]); Fb=F[:,::-1]+len(g); E=[]
    rim=[i for i in range(nu)]+[i*nu+nu-1 for i in range(1,nv)]+[(nv-1)*nu+i for i in range(nu-2,-1,-1)]+[i*nu for i in range(nv-2,0,-1)]
    for a,b in zip(rim,rim[1:]+rim[:1]): E+=[[a,b,a+len(g)],[b,b+len(g),a+len(g)]]
    F=np.concatenate([F,Fb,np.array(E)]); J,W=wfn(V,np.concatenate([U,U])); CC=np.zeros((len(V),4)); CC[:,0]=.8; return P1(V,np.concatenate([N,-N]),np.concatenate([U,U]),F,J,W,mat,CC)
