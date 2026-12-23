"""The carcass of the Phoenix: ribs, spine, wings, the horned skull. World metres."""
import numpy as np
from kit import *
from skimage import measure
def curve(P,n): # catmull-rom
    P=np.asarray(P,float); Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); t=np.linspace(0,len(P)-1,n); i=np.minimum(t.astype(int),len(P)-2); u=(t-i)[:,None]; a,b,c,d=Q[i],Q[i+1],Q[i+2],Q[i+3]; return .5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3)
def nz3(sd,sc,am): 
    r=np.random.RandomState(sd); K=r.normal(size=(7,3))/sc; ph=r.rand(7)*6.28
    return lambda V: am*sum(np.sin(V@K[i]*(1+.35*i)+ph[i])/(1+.4*i) for i in range(7))/2.2
def rib(m,sx,z,H,sp,seed,brk=0.,tint=(1,1,1),lod=1):
    rs=np.random.RandomState(seed); B=np.array([sx*sp,-14,z+rs.uniform(-3,3)]); P=[B,[sx*(sp+16),H*.22,z*1.02],[sx*(sp+14),H*.52,z*1.0+rs.uniform(-3,3)],[sx*(sp*.70),H*.84,z*.99],[sx*(sp*.30),H*.99,z*.98],[sx*3.5,H*1.0,z*.98]]; C=curve(P,46//lod); t=np.linspace(0,1,len(C)); r=3.4+4.0*np.sin(np.clip(t*1.15,0,1)*np.pi)**.8+2.2*ss(.85,1.,t); 
    if brk: k=int(len(C)*brk); C=C[:k]; r=r[:k]*np.r_[np.ones(k-3),[.9,.62,.18]]
    m.strip(C,r,'bone',12,m=9.,rz=r*.62,noise=nz3(seed,9.,.55),tint=tint,cap=False)
    for k in range(3 if lod==1 else 0): # embers trapped in cracks of the bone
        i=int(len(C)*rs.uniform(.12,.45)); T=n_(C[i+1]-C[i-1]); a=rs.uniform(0,6.28); q=C[i-1:i+4]+np.array([-sx,0.1,rs.uniform(-.6,.6)])*(r[i-1:i+4,None]*.80); m.strip(q,[.05,.40,.55,.35,.05],'crystal',6,m=4.,e=1.6,cap=False)
    return C
def spine(m,z0,z1,H,n,sag=0,x0=0.,lod=1):
    for k in range(n):
        t=(k+.5)/n; z=z0+(z1-z0)*t; y=H(t); r=6.2; c=np.array([x0,y,z]); a=np.linspace(0,1,9); 
        m.strip(c+np.stack([0*a,.6*np.sin(a*np.pi),(a-.5)*abs(z1-z0)/n*.86],1),r*(1-.30*np.sin(a*np.pi)),'bone',12//lod+2,m=8.,noise=nz3(k+50,6.,.4)); s=curve([[0,4,0],[0,13,2.5],[0,21,7.5],[0,26,14]],9)+c; m.strip(s,[3.2,2.7,2.2,1.8,1.5,1.2,.9,.55,.12],'bone',8,m=8.,rz=np.array([3.2,2.7,2.2,1.8,1.5,1.2,.9,.55,.12])*.42,noise=nz3(k+80,5.,.3),cap=False)
        for sx in(-1,1): q=curve([[sx*3,1,0],[sx*10,2.6,-1.5],[sx*15,.4,-3]],7)+c; m.strip(q,[2.8,2.4,2.,1.7,1.4,1.,.2],'bone',8,m=8.,cap=False)
def wing(m,sx,root,tips,seed): # shoulder - elbow - wrist - fingers, quills hanging down
    rs=np.random.RandomState(seed); A=[np.array(p,float) for p in root]
    for a,b,r in zip(A[:-1],A[1:],(7.5,6.0,4.6)):
        t=np.linspace(0,1,16)[:,None]; C=a+(b-a)*t+np.array([0,1,0])*np.sin(t*np.pi)*np.linalg.norm(b-a)*.06; q=t[:,0]; m.strip(C,r*(.62+.55*(np.abs(q-.5)*2)**2.2),'bone',12,m=9.,noise=nz3(seed,8.,.5)); seed+=1
    for p in A[1:]: m.strip([p-[0,5,0],p,p+[0,5,0]],[2.,8.2,2.],'bone',10,m=9.,noise=nz3(seed,6.,.8),cap=False)
    w=A[-1]
    for k,tp in enumerate(tips): C=curve([w,w*.5+np.array(tp)*.5+[0,14-3*k,0],tp],14); m.strip(C,np.linspace(3.6,.3,14),'bone',9,m=9.,noise=nz3(seed+k,6.,.3),cap=False)
    P=curve(A,40)
    for k in range(4,40,2): 
        p=P[k]; L=rs.uniform(16,44); q=curve([p,p+[rs.uniform(-3,3),-L*.4,rs.uniform(1,5)],p+[rs.uniform(-7,7),-L,rs.uniform(6,16)]],7); m.strip(q,np.linspace(.75,.06,7),'bone',5,m=6.,cap=False,tint=(.75,.7,.72))
def skull(scale=1.):
    """bird of prey with two crowns of horns, jaw buried. looks towards +z. ~90 long, 62 tall before scaling"""
    n=(100,104,190); lo=np.array([-40,-20,-46.]); hi=np.array([40,64,100.]); G=np.stack(np.meshgrid(*[np.linspace(lo[i],hi[i],n[i]) for i in range(3)],indexing='ij'),-1).astype(np.float32); X,Y,Z=G[...,0],G[...,1],G[...,2]; ax=np.abs(X)
    el=lambda c,r:(np.sqrt(((ax-c[0])/r[0])**2+((Y-c[1])/r[1])**2+((Z-c[2])/r[2])**2)-1)*min(r); U=lambda a,b,k:(lambda h:b+(a-b)*h-k*h*(1-h))(np.clip(.5+.5*(b-a)/k,0,1)); S=lambda a,b,k:-U(-a,b,k)
    def cap(a,b,ra,rb): a,b=np.array(a,float),np.array(b,float); ba=b-a; P=np.stack([ax,Y,Z],-1)-a; h=np.clip((P@ba)/(ba@ba),0,1); return np.linalg.norm(P-h[...,None]*ba,axis=-1)-(ra+(rb-ra)*h)
    d=el((0,26,-10),(25,24,30)); d=U(d,el((0,20,14),(21,19,26)),9.); 
    bz=np.clip((Z-22)/64,0,1); by=22-10*bz**1.5-15*bz**5; bw=np.maximum(15.5*(1-bz)**.62,.2); bh=np.maximum(15.0*(1-bz)**.52,.2); beak=(np.sqrt((X/bw)**2+((Y-by)/bh)**2)-1)*np.minimum(bw,bh); beak=np.maximum(beak,np.maximum(20-Z,Z-87)); d=U(d,beak,5.)
    d=U(d,cap((10,40,18),(21,37,2),5.2,6.5),5.); d=U(d,cap((21,16,14),(23,12,-18),3.8,5.),4.); d=U(d,cap((21,14,16),(12,9,36),3.6,2.6),4.) # brow, cheek arch
    d=S(d,el((18.5,27,11),(12.5,9.8,11.5)),2.6); d=S(d,el((19,22,-9),(7.5,8.5,8)),2.2); d=S(d,el((8.2,26,38),(4.4,4.6,10.)),1.6); d=S(d,el((0,3,20),(12,9,46)),4.); d=S(d,el((0,16,-34),(9,9,10)),3.)
    d=S(d,el((0,-1,58),(7,6,34)),3.); d+= 1.3*np.sin(X*.22+1.3)*np.sin(Y*.26)*np.sin(Z*.19)+.35*np.sin(X*.55)*np.sin(Y*.6+2)*np.sin(Z*.5)
    V,F,_,_=measure.marching_cubes(d.astype(np.float32),0.,spacing=tuple((hi-lo)/(np.array(n)-1)),step_size=2); V=V+lo; 
    # collapse to a light mesh through vertex clustering is not needed: step 2 is ~40k tris, the engine makes lods
    N=vn(V,F); N=-N if ((N*(V-V.mean(0))).sum(-1)).mean()<0 else N; m=M(); w=np.abs(N); ux=np.where((w[:,0]>w[:,1])&(w[:,0]>w[:,2]),V[:,2],V[:,0]); uy=np.where(w[:,1]>np.maximum(w[:,0],w[:,2]),V[:,2],V[:,1]); f=F if not _c(V,N,F) else F[:,[0,2,1]]
    cv=np.clip((26-V[:,2])/40,0,1); T=np.stack([1.0-.10*cv,.97-.12*cv,.93-.10*cv],1); m.raw(V,N,np.stack([ux,-uy],1)/9.,f,'bone',T)
    for sx in(-1,1):
        for k,(b,dr,L,r) in enumerate((((15,45,-6),(.55,.60,-.62),46,4.8),((20,38,-16),(.80,.32,-.75),34,3.8),((8,50,-2),(.18,.86,-.45),30,3.2),((22,28,-24),(.90,.02,-.7),22,2.8))):
            b=np.array(b,float)*[sx,1,1]; dr=n_(np.array(dr,float)*[sx,1,1]); up=np.array([0,1.,.15]); P=curve([b-dr*4,b+dr*L*.4,b+dr*L*.75+up*L*.16,b+dr*L*.95+up*L*.48],16); m.strip(P,r*np.linspace(1,.04,16)**.75,'bone',9,m=7.,noise=nz3(k+3,5.,.25),cap=False,tint=(.62,.55,.56))
        for r_,e in((5.4,2.4),(2.4,3.0)): m.lathe([(0,-r_),(r_*.72,-r_*.6),(r_,0),(r_*.72,r_*.6),(0,r_)],'crystal',(sx*13.5,26.5,9.5),10,m=6.,e=e,flat=False)
        m.lights.append((np.array([sx*21,27,14.]),np.array([1.,.32,.08])*22,60.))
    q=M(); q.add(m,sc=scale); return q
def _c(V,N,F): g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); return ((g*N[F[:,0]]).sum(-1)).sum()>0
def carcass():
    """ribs around the city (centre 0,0), spine above, wings east and west, neck towards the skull at (0,-452)"""
    m=M(); H=lambda t:150-30*(t-.42)**2*4; Z=np.linspace(168,-168,10)
    for k,z in enumerate(Z):
        t=k/9; sp=128+34*np.sin(t*np.pi)
        for sx in(-1,1): rib(m,sx,z,H(t),sp,k*2+(sx>0),brk={(1,1):.55,(8,-1):.62,(0,-1):.42}.get((k,sx),0))
    spine(m,186,-190,H,15)
    hy=lambda t:150-30*4*.34-70*ss(0,1,t)+20*np.sin(t*np.pi); spine(m,-196,-398,lambda t:hy(t)+0*t,8,lod=1)
    wing(m,1,[(40,140,-120),(190,196,-150),(372,150,-60),(470,92,60)],[(560,30,150),(540,24,230),(480,22,290)],11); wing(m,-1,[(-40,140,-120),(-180,186,-190),(-330,120,-250),(-452,66,-210)],[(-560,20,-150),(-566,18,-260),(-520,12,-330)],31); return m
if __name__=='__main__':
    from dump import write; import sys
    k=skull(1.05); print('skull',len(k.soup()[6])); write('/home/user/lab/w/pv_skull.bin',k.soup()); c=carcass(); print('carcass',len(c.soup()[6])); q=c.soup(); write('/home/user/lab/w/pv_ribs.bin',q)
