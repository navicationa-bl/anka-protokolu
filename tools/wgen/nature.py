"""Trees, mushrooms, crystals, rocks, relics. Each function returns (solid mesh, foliage mesh or None)."""
import numpy as np
from kit import *
from bones import curve,nz3
def card(f,c,X,Y,cell,n=None,tint=(1,1,1),sway=1.,bend=0.):
    """foliage quad: centre-bottom c, half width X, height Y; cell 0..7 in the 4x2 atlas"""
    c,X,Y=[np.asarray(q,float) for q in(c,X,Y)]; u,v=(cell%4)/4,(cell//4)/2; N=n_(np.cross(X,Y)) if n is None else n; b=n_(np.cross(X,Y))*bend; V=np.array([c-X,c+X,c+X+Y*.5+b*.3,c-X+Y*.5+b*.3,c+X+Y+b,c-X+Y+b]); U=np.array([[u+.004,v+.496],[u+.246,v+.496],[u+.246,v+.25],[u+.004,v+.25],[u+.246,v+.004],[u+.004,v+.004]]); f.raw(V,np.broadcast_to(N,V.shape),U,[[0,1,2],[0,2,3],[3,2,4],[3,4,5]],np.array([0,0,.5,.5,1,1])*sway,tint)
def blob(f,c,r,cell,rs,n=5,tint=(1,1,1),flat=.7): # leaf cluster: crossed cards with spherical normals
    c=np.asarray(c,float)
    for k in range(n):
        a=rs.uniform(0,np.pi); t=rs.uniform(-.55,.55); X=np.array([np.cos(a),rs.uniform(-.15,.15),np.sin(a)])*r; Y=n_(np.array([np.sin(a)*np.sin(t),np.cos(t)*flat,-np.cos(a)*np.sin(t)]))*r*2*flat if k<3 else n_(np.array([-np.sin(a),rs.uniform(-.2,.3),np.cos(a)]))*r*2; o=c-Y*.5+rs.normal(size=3)*r*.18; u,v=(cell%4)/4,(cell//4)/2; V=np.array([o-X,o+X,o+X+Y,o-X+Y]); N=n_((V-c)*[1,1,1]+[0,r*.55,0]); f.raw(V,N,np.array([[u+.004,v+.496],[u+.246,v+.496],[u+.246,v+.004],[u+.004,v+.004]]),[[0,1,2],[0,2,3]],np.full(4,.55),np.array(tint)*rs.uniform(.75,1.2))
def tree(seed,h=30.,cell=0,twist=1.,lod=0):
    """giant twisted tree with a glowing crown"""
    rs=np.random.RandomState(seed); m,f=M(),M(); r0=h*.055; lean=rs.normal(size=2)*h*.07; P=curve([[0,-1.5,0],[rs.normal()*r0,h*.18,rs.normal()*r0],[lean[0]*.7+rs.normal()*r0*1.6*twist,h*.42,lean[1]*.7+rs.normal()*r0*1.6*twist],[lean[0]+rs.normal()*r0*twist,h*.62,lean[1]]],15); t=np.linspace(0,1,15); s=9 if lod==0 else 5; m.strip(P,r0*(1-.52*t)*(1+1.1*np.exp(-t*9)),'bark',s,m=3.6,noise=nz3(seed,2.4,r0*.12),cap=False)
    for k in range(6 if lod==0 else 4): a=k*6.283/(6 if lod==0 else 4)+rs.uniform(-.3,.3); d=np.array([np.cos(a),0,np.sin(a)]); L=r0*rs.uniform(3,5.2); m.strip(curve([d*r0*.6+[0,r0*1.9,0],d*(r0*1.4+L*.25)+[0,r0*.7,0],d*(r0+L*.7)+[0,-.1,0],d*(r0+L)+[0,-1.3,0]],7),np.array([.72,.66,.52,.42,.32,.22,.1])*r0,'bark',6 if lod==0 else 4,m=3.,cap=False)
    tip=P[-1]; ends=[]; nb=7 if lod==0 else 5
    for k in range(nb):
        a=k*2.4+rs.uniform(-.4,.4); i=int(rs.uniform(8,14)) if k else 14; b=P[i]; up=rs.uniform(.25,.8); L=h*rs.uniform(.24,.36); d=np.array([np.cos(a),0,np.sin(a)]); C=curve([b,b+d*L*.38+[0,L*up*.3,0],b+d*L*.75+[rs.normal()*L*.10,L*up*.75,rs.normal()*L*.10],b+d*L+[0,L*up,0]],8); rr=r0*(1-.52*i/14)*.52; m.strip(C,rr*np.linspace(1,.16,8),'bark',6 if lod==0 else 4,m=2.6,cap=False); ends.append(C[-1]); ends.append(C[5])
        if lod==0: e=C[4]+n_(np.cross(d,[0,1,0]))*L*.45*rs.choice([-1,1])+[0,L*.3,0]; m.strip(curve([C[4],(C[4]+e)/2+[0,.4,0],e],5),rr*np.linspace(.5,.08,5),'bark',5,m=2.,cap=False); ends.append(e)
    cr=tip+[0,h*.16,0]; R=h*.17
    for e in ends+[cr,cr+[R*.6,-R*.2,0],cr-[R*.5,R*.1,R*.4]]: blob(f,e+[0,R*.12,0],R*rs.uniform(.75,1.12),cell,rs,5 if lod==0 else 3,flat=.62)
    if lod==0:
        for e in ends[::2]: 
            for a in(0,1.57): X=np.array([np.cos(a),0,np.sin(a)])*R*.55; card(f,e+[0,-R*1.55,0],X,(0,R*1.6,0),7,sway=0.)
            f.p[-1][3][:]=f.p[-1][3][::-1]*0+.4
    return m,f
def deadtree(seed,h=9.):
    rs=np.random.RandomState(seed); m,f=M(),M(); r0=h*.05
    def br(b,d,L,r,dep):
        d=n_(d); q=[b]; dd=d
        for k in range(3): dd=n_(dd+rs.normal(size=3)*.30+np.array([0,.10,0])); q.append(q[-1]+dd*L/3)
        C=curve(q,7 if dep<2 else 4); m.strip(C,r*np.linspace(1,.5 if dep<2 else .12,len(C)),'bark',7 if dep==0 else 5 if dep==1 else 3,m=2.2,cap=False,tint=(1.25,1.18,1.15))
        if dep<2:
            for k in range(3): a=rs.uniform(0,6.28); br(C[-1 if k<2 else 4],dd+np.array([np.cos(a),rs.uniform(.1,.7),np.sin(a)])*.95,L*rs.uniform(.55,.75),r*.5,dep+1)
        else: 
            if rs.rand()<.7: a=rs.uniform(0,3); s=h*.13; card(f,C[-1]-[0,s*.2,0],np.array([np.cos(a),0,np.sin(a)])*s,dd*s*2,2,sway=.3)
    br(np.array([0,-.5,0]),np.array([rs.normal()*.2,1,rs.normal()*.2]),h*.42,r0,0); 
    for k in range(5): a=k*1.25; d=np.array([np.cos(a),0,np.sin(a)]); m.strip([d*r0*.4+[0,r0*1.6,0],d*r0*2.2+[0,.1,0],d*r0*4+[0,-.5,0]],[r0*.6,r0*.45,r0*.1],'bark',5,m=2.,cap=False,tint=(1.25,1.18,1.15))
    return m,f
def mushroom(seed,h=5.):
    rs=np.random.RandomState(seed); m,f=M(),M(); R=h*rs.uniform(.38,.55); P=curve([[0,-.4,0],[rs.normal()*.06*h,h*.4,rs.normal()*.06*h],[rs.normal()*.08*h,h*.9,rs.normal()*.08*h]],8); m.strip(P,h*np.array([.085,.06,.052,.05,.048,.047,.048,.05]),'bone',8,m=1.6,cap=False,tint=(.62,.86,.92)); c=P[-1]; pr=[(0,.36),(.35,.33),(.68,.20),(.90,.02),(1.,-.16)]; m.lathe([(r*R,y*R) for r,y in pr[::-1]],'leather',c+[0,.08*h,0],14,m=2.6,tint=(.55,1.25,1.65),e=1.); m.lathe([(R*.12,-.02*R),(R*.98,-.16*R)],'crystal',c+[0,.08*h,0],14,m=2.2,e=.75,tint=(.25,1.6,1.9)); 
    return m,None
def crystals(seed,n=9,h=5.,spread=1.6,tint=(1,1,1),e=1.):
    rs=np.random.RandomState(seed); m=M()
    for k in range(n):
        L=h*(1. if k==0 else rs.uniform(.25,.72)); r=L*rs.uniform(.10,.15); a=rs.uniform(0,6.28); ti=0.12 if k==0 else rs.uniform(.2,.75); o=np.array([np.cos(a),0,np.sin(a)])*(0 if k==0 else rs.uniform(.2,1)*spread); D=n_(np.array([np.cos(a)*np.tan(ti),1,np.sin(a)*np.tan(ti)])); X=n_(np.cross(D,[.3,.1,1.])); Y=np.cross(D,X); s=rs.randint(5,7); an=np.linspace(0,2*np.pi,s+1)[:-1]+rs.rand(); ring=lambda t,q:np.array([o+D*L*t+(X*np.cos(b)*rs_[i]+Y*np.sin(b)*rs_[i])*r*q for i,b in enumerate(an)]); rs_=rs.uniform(.8,1.2,s); A,B,C=ring(-.15,.8),ring(.45,1.05),ring(.80+.0,.92); T=o+D*L+X*r*.2
        for i in range(s): j=(i+1)%s; sh=rs.uniform(.7,1.3)*np.array(tint); [m.quad(*(q if np.dot(np.cross(q[1]-q[0],q[3]-q[0]),(q[0]+q[1])/2-o-D*np.dot((q[0]+q[1])/2-o,D))>0 else (q[1],q[0],q[3],q[2])),'crystal',m=2.4,tint=sh,e=e,o=(k*.3,i*.2)) for q in((A[i],A[j],B[j],B[i]),(B[i],B[j],C[j],C[i]),(C[i],C[j],T+0*T,T+1e-3))]
    m.lights.append((np.array([0,h*.45,0]),np.array([1.,.30,.08])*np.array(tint)*h*.8*e,h*2.6)); return m,None
def rock(seed,r=2.,l='rock',sq=(1,.75,1),tint=(1,1,1),sub=2):
    rs=np.random.RandomState(seed); from skimage import measure as _; 
    # icosphere
    p=(1+5**.5)/2; V=n_(np.array([[-1,p,0],[1,p,0],[-1,-p,0],[1,-p,0],[0,-1,p],[0,1,p],[0,-1,-p],[0,1,-p],[p,0,-1],[p,0,1],[-p,0,-1],[-p,0,1]],float)); F=np.array([[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]])
    for _i in range(sub):
        E={}; V=list(V); G=[]
        def mid(a,b):
            k=(min(a,b),max(a,b))
            if k not in E: E[k]=len(V); V.append(n_(V[a]+V[b]))
            return E[k]
        for a,b,c in F: x,y,z=mid(a,b),mid(b,c),mid(c,a); G+=[[a,x,z],[b,y,x],[c,z,y],[x,y,z]]
        V=np.array(V); F=np.array(G)
    D=V.copy(); R=np.ones(len(V))
    for k in range(11): n=n_(rs.normal(size=3)*[1,.8,1]); d=rs.uniform(.62,.95); q=D@n; R=np.minimum(R,np.where(q>1e-3,d/np.maximum(q,1e-3),9)) # cut planes: faceted boulder
    R=R*(1+.05*nz3(seed,.5,1.)(D)); P=D*R[:,None]*r*np.array(sq); m=M(); 
    f=F if not _c2(P,D,F) else F[:,[0,2,1]]; Q=P[f].reshape(-1,3); fn=np.repeat(n_(np.cross(P[f[:,2]]-P[f[:,0]],P[f[:,1]]-P[f[:,0]])),3,0); sn=vn(P,f); sn=np.where((sn*D).sum(-1,keepdims=True)<0,-sn,sn)[f].reshape(-1,3); N=n_(fn*.35+sn); w=np.abs(fn); U=np.stack([np.where((w[:,0]>w[:,1])&(w[:,0]>w[:,2]),Q[:,2],Q[:,0]),-np.where(w[:,1]>np.maximum(w[:,0],w[:,2]),Q[:,2],Q[:,1])],1)/3.4; m.raw(Q,N,U,np.arange(len(Q)).reshape(-1,3),l,tint); m.solid(P[::3]); return m,None
def _c2(P,D,F): g=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); return ((g*D[F[:,0]]).sum(-1)).sum()>0
def tuft(cell,h=.9,w=.55,n=3,seed=0): f=M(); rs=np.random.RandomState(seed); [card(f,(rs.normal()*.06,-.04,rs.normal()*.06),np.array([np.cos(a),0,np.sin(a)])*w,np.array([-np.sin(a)*.18,1,np.cos(a)*.18])*h*rs.uniform(.85,1.1),cell,n=np.array([0,1.,0]),bend=.10) for a in np.arange(n)*np.pi/n+.3]; return None,f
def grave(seed):
    rs=np.random.RandomState(seed); m=M(); k=rs.randint(3); T=np.array([1,1,1])*rs.uniform(.8,1.1); R=RX(rs.uniform(-.12,.10))@RZ(rs.uniform(-.10,.10))
    if k==0: m.box((0,.55,0),(.75,1.5,.18),'sandstone',R=R,m=2.,tint=T); m.arch_panel((0,1.05,-.09),.75,.55,'sandstone',(0,0,1,1),R,.18,tint=T)
    elif k==1: m.box((0,.8,0),(.20,2.0,.16),'sandstone',R=R,m=2.,tint=T); m.box((0,1.25,0),(.85,.18,.15),'sandstone',R=R,m=2.,tint=T); m.lathe([(.26,-.03),(.30,0),(.26,.03)],'iron',(0,1.25,0),10)
    else: m.strip([[0,-.3,0],[.03,.8,0],[0,1.7,.05]],[.06,.05,.04],'timber',5,m=1.); m.lathe([(.0,-.02),(.17,.0),(.13,.18),(0,.24)],'iron',(0,1.62,0),7)
    m.box((0,.04,.85),(.9,.22,1.7),'ash',m=2.,tint=(.8,.8,.8)); return m,None
def feather(L=14.,seed=0): # petrified feather stuck in the ground
    m=M(); C=curve([[0,-1.5,0],[.3,L*.35,.2],[1.2,L*.72,.9],[3.,L,2.2]],14); m.strip(C,np.linspace(.42,.05,14),'bone',7,m=3.,cap=False); rs=np.random.RandomState(seed)
    for i in range(3,13):
        for s in(-1,1): 
            w=L*.20*np.sin((i-1)/12*np.pi)**.6; d=np.array([s*.95,.45,s*.10]); a,b=C[i],C[min(i+1,13)]; q=(a,a+d*w,b+d*w*.96+[0,.1,0],b); m.quad(*q,'bone',m=2.6,tint=(.85,.60,.52)); m.quad(q[1],q[0],q[3],q[2],'bone',m=2.6,tint=(.85,.60,.52)); g=(a+d*w*.92,a+d*w,b+d*w*.96+[0,.1,0],b+d*w*.88+[0,.1,0]); [m.quad(*(np.array(h_)+[0,0,z_]),'crystal',m=2.,e=1.4) for h_,z_ in((g,.02),((g[1],g[0],g[3],g[2]),-.02))]
    m.lights.append((np.array([1,L*.6,1]),np.array([1.,.35,.10])*2.4,L)); m.solid_box((.4,L*.3,.3),(1.2,L*.7,1.2)); return m,None
def ruin(seed):
    rs=np.random.RandomState(seed); m=M(); n=rs.randint(2,4)
    for k in range(n): h=rs.uniform(1.4,5.4); m.box((k*2.4-n*1.2,h/2-.5,rs.normal()*.1),(2.45,h+1,.8),'wall',m=3.,div=1.6,tint=np.ones(3)*rs.uniform(.8,1.05)); m.box((k*2.4-n*1.2+rs.normal()*.3,h+.15,0),(1.2,.5,.7),'block',R=RY(rs.normal()*.3),m=2.)
    if rs.rand()<.6: h=6.; [m.box((sx*2+5,h/2-.5,0),(.9,h+1,.9),'block',m=3.) for sx in(-1,1)]; t=np.linspace(0,1,11); m.strip(np.stack([5+2*np.cos(np.pi*(1-t[:8 if rs.rand()<.5 else 11])),h+2.6*np.sin(np.pi*t[:8 if False else len(t[:8 if False else 11])])[:len(t)],0*t],1) if False else np.stack([5-2*np.cos(np.pi*t),h+2.6*np.sin(np.pi*t)**.8,0*t],1),.48,'sandstone',6,m=2.)
    for k in range(5): m.add(rock(seed*7+k,rs.uniform(.3,.7),'block',sub=1)[0],t=(rs.uniform(-5,8),.1,rs.uniform(-2,2)))
    m.solid_box((-.3,1.2,0),(n*2.4,4.5,1.)); return m,None
if __name__=='__main__':
    from dump import write
    a,b=M(),M(); X=0
    for o,w in((tree(1,32,0),18),(tree(2,30,1),20),(deadtree(4),9),(mushroom(3),6),(crystals(2),6),(rock(5),6),(tuft(3),2),(tuft(4),2),(tuft(5,.8,.5,2),2),(tuft(6,1.1,.9),3),(grave(1),2),(grave(3),2),(grave(5),3),(feather(),6),(ruin(2),14)):
        X+=w/2; print(*[len(q.soup()[6]) if q and q.p else 0 for q in o],end=' | ')
        for d,q in zip((a,b),o): 
            if q and q.p: d.add(q,t=(X,0,0))
        X+=w/2
    write('/home/user/lab/w/pv_nat.bin',a.soup()); write('/home/user/lab/w/pv_natf.bin',b.soup())
