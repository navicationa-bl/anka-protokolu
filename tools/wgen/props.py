"""Street furniture and set pieces."""
from gothic import *
from nature import *
def crate(s=1.,seed=0): m=M(); m.box((0,s/2,0),(s,s,s),'deck',m=1.4); [m.box((a*s*.5,s/2,b*s*.5),(.10*s,s*1.02,.10*s),'timber',m=1.,faces='xXzZY') for a in(-1,1) for b in(-1,1)]; m.solid_box((0,s/2,0),(s,s,s)); return m
def barrel(): m=M(); m.lathe([(.30,0),(.38,.45),(.38,.55),(.30,1.0),(.27,1.0),(.27,.92),(0,.92)],'deck',sides=10,m=1.2); [m.lathe([(.345,y-.04),(.365,y),(.345,y+.04)],'iron',sides=10) for y in(.18,.82)]; m.solid_box((0,.5,0),(.65,1,.65)); return m
def stall(seed):
    rs=np.random.RandomState(seed); m=M(); 
    for a in(-1,1):
        for b in(-1,1): m.box((a*1.5,1.2 if b>0 else 1.4,b*.9),(.1,2.4 if b>0 else 2.8,.1),'timber',m=1.)
    T=[(1.7,.55,.45),(.55,.75,1.4),(1.5,1.2,.55),(.9,.5,1.3)][rs.randint(4)]
    for k in range(6): x0,x1=-1.7+k*3.4/6,-1.7+(k+1)*3.4/6; t=np.array(T)*(1.15 if k%2 else .5); m.quad((x0,2.3,1.2),(x1,2.3,1.2),(x1,2.95,-1.05),(x0,2.95,-1.05),'leather',m=1.8,tint=t); m.quad((x1,2.28,1.2),(x0,2.28,1.2),(x0,2.93,-1.05),(x1,2.93,-1.05),'leather',m=1.8,tint=t*.5); m.quad((x0,2.02,1.22),(x1,2.02,1.22),(x1,2.3,1.2),(x0,2.3,1.2),'leather',m=1.8,tint=t)
    m.box((0,.9,.35),(3.1,.08,1.2),'deck',m=1.4); m.box((0,.45,.88),(3.1,.9,.06),'deck',m=1.4); m.box((0,1.7,-.8),(3.0,.06,.35),'deck',m=1.4)
    for k in range(14): m.box((rs.uniform(-1.4,1.4),.98+rs.rand()*.08,rs.uniform(0,.8)),rs.uniform(.12,.34,3),['deck','leather','rust','plaster','iron'][rs.randint(5)],RY(rs.rand()*3),m=.6)
    for k in range(4): m.lathe([(0,0),(.07,.02),(.08,.14),(.03,.2),(.03,.28)],['crystal','rust','plaster'][rs.randint(3)],(rs.uniform(-1.3,1.3),1.73,-.8),6,m=.5,e=1.)
    lantern(m,(1.1,1.75,.95),1.2,.3); m.solid_box((0,.7,.2),(3.2,1.4,1.8)); return m
def fountain():
    m=M(); m.lathe([(8.6,-.6),(8.6,.10),(8.1,.18),(8.1,.32),(7.6,.38)],'sandstone',sides=24,m=2.6); m.lathe([(6.4,.0),(6.6,.95),(6.75,1.1),(6.1,1.12),(6.0,.4),(0,.4)],'marble',sides=20,m=2.4,tint=(.8,.78,.8)); m.lathe([(6.02,.78),(0,.78)],'crystal',sides=20,m=5.,e=.55,tint=(.8,.55,.5)); m.lathe([(2.1,.3),(1.9,1.4),(2.3,1.9),(2.0,2.2),(.0,2.25)],'marble',sides=12,m=2.,tint=(.8,.78,.8))
    f,_=feather(9.5); m.add(f,t=(0,2.2,0)); 
    for k in range(8): a=k*np.pi/4+.39; c,_=crystals(k+30,4,1.7,.5); m.add(c,t=(np.cos(a)*4.4,.6,np.sin(a)*4.4))
    m.lights=[(np.array([0,2.5,0]),np.array([1.,.36,.12])*9,24.),(np.array([1,7,1]),np.array([1.,.36,.12])*6,26.)]; m.solid_box((0,.4,0),(11.8,1.6,11.8)); m.solid_box((0,.4,0),(11.8,1.6,11.8),RY(np.pi/4)); return m
def saint(h=5.5,seed=0): # hooded lantern bearer
    m=M(); rs=np.random.RandomState(seed); m.lathe([(1.15,0),(1.15,.5),(.95,.6),(.95,1.5),(1.1,1.62),(0,1.66)],'sandstone',sides=4,m=2.,flat=True,a0=np.pi/4); s=h/5.5; b=1.6; pr=[(.72,0),(.66,.5),(.50,1.5),(.44,2.2),(.50,2.65),(.40,2.95),(.22,3.05)]; m.lathe([(r*s,b+y*s) for r,y in pr],'marble',sides=12,m=2.,tint=(.72,.70,.74)); m.lathe([(0,b+2.92*s),(.30*s,b+3.0*s),(.34*s,b+3.3*s),(.24*s,b+3.62*s),(0,b+3.78*s)],'marble',(0,0,.03),10,m=2.,tint=(.70,.68,.72)); m.lathe([(0,-.17),(.14,-.10),(.17,.05),(.0,.15)],'scorch',(0,b+3.28*s,.24*s),8,m=1.,tint=(.3,.3,.3))
    for sx in(-1,1): m.strip([[sx*.42*s,b+2.7*s,0],[sx*.55*s,b+2.1*s,.25*s],[sx*.12*s,b+1.95*s,.72*s]],[.17*s,.17*s,.10*s],'marble',7,m=2.,tint=(.72,.70,.74)); m.strip(curve([[sx*.3*s,b+2.6*s,-.25*s],[sx*1.2*s,b+3.6*s,-.5*s],[sx*1.7*s,b+3.0*s,-.6*s],[sx*1.8*s,b+1.4*s,-.65*s]],10),np.array([.1,.2,.3,.36,.4,.4,.36,.3,.2,.04])*s,'marble',6,m=2.,rz=np.full(10,.06*s),tint=(.70,.67,.70),cap=False)
    lantern(m,(0,b+1.45*s,.80*s),2.,.15,pw=1.8); m.solid_box((0,2,0),(1.7,4,1.7)); return m
def bell(r=3.2): m=M(); pr=[(1.02,0),(1.,.10),(.84,.42),(.66,.95),(.58,1.35),(.46,1.62),(.2,1.74),(0,1.76)]; m.lathe([(a*r,b*r) for a,b in pr],'rust',sides=18,m=2.6,tint=(1.1,1.0,.7)); m.lathe([(a*r*.94,b*r) for a,b in pr][::-1][1:],'iron',sides=18,m=2.6); m.strip([[-.3*r,1.74*r,0],[-.25*r,2.05*r,0],[.25*r,2.05*r,0],[.3*r,1.74*r,0]],.09*r,'iron',6); [m.lathe([(q*r,y*r),(q*r*1.035,(y+.03)*r),(q*r,(y+.06)*r)],'trim',sides=18,m=3.) for q,y in((.88,.30),(.60,1.2))]; m.solid_box((0,r*.8,0),(r*1.7,r*1.7,r*1.7)); return m
def cloister(n=5,seed=0,broken=True):
    rs=np.random.RandomState(seed); m=M(); w=3.6
    for k in range(n+1):
        x=(k-n/2)*w; h=4.2 if not broken or rs.rand()<.8 else rs.uniform(1.2,3.); m.lathe([(.55,-1.),(.55,.3),(.36,.45),(.34,h-.4),(.55,h)],'sandstone',(x,0,0),8,m=2.); m.solid_box((x,h/2,0),(.8,h,.8))
        if k<n and h>4: 
            t=np.linspace(0,1,11) if rs.rand()<.75 or not broken else np.linspace(0,.55,7); m.strip(np.stack([x+w*t,h+2.2*np.sin(np.arccos(np.clip(1-2*t,-1,1)))**.9,0*t],1),.34,'sandstone',6,m=1.8)
            if rs.rand()<.6: m.box((x+w/2,h+2.9,0),(w,.9,.8),'block',m=3.)
    return m
def crane(): # Kor derrick
    m=M(); H=15.
    for a in(-1,1):
        for b in(-1,1): m.strip([[a*2.2,-1,b*2.2],[a*.8,H,b*.8]],.16,'rust',4,m=1.4)
        for k in range(5): y=1.+k*2.8; q=2.2-1.4*(y+1)/(H+1); q2=2.2-1.4*(y+3.8)/(H+1); [m.strip([[a*q,y,-q],[a*q2,y+2.8,q2]],.07,'rust',4,m=1.) for _ in(0,)]; m.strip([[-q,y,a*q],[q,y,a*q]],.08,'rust',4,m=1.); m.strip([[a*q,y,-q],[a*q,y,q]],.08,'rust',4,m=1.)
    m.strip([[0,H,-3.4],[0,H+.6,9.]],.22,'rust',4,m=1.4); m.strip([[0,H+3,0],[0,H+.5,8.6]],.04,'iron',4); m.strip([[0,H+3,0],[0,H,-3.2]],.04,'iron',4); m.strip([[0,H-.4,0],[0,H+3.2,0]],.14,'rust',4); m.box((0,H-.6,-2.8),(1.6,1.6,1.3),'iron',m=1.4); m.strip([[0,H+.5,8.4],[0,5.6,8.4]],.03,'iron',4); c,_=crystals(77,5,2.4,.5); m.add(c,RX(np.pi),(0,5.6,8.4)); m.lights[-1]=(np.array([0,4.8,8.4]),np.array([1.,.3,.08])*5,16.); lantern(m,(0,H+3.2,0),1.6); m.solid_box((0,3,0),(4.4,8,4.4)); return m
def rail(P,step=1.1):
    m=M(); P=np.asarray(P); 
    for s in(-1,1): d=n_(np.gradient(P,axis=0)); q=P+np.cross(d,[0,1.,0])*s*.55+[0,.16,0]; m.strip(q,.055,'iron',4,m=1.,cap=False)
    L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; 
    for l in np.arange(0,L[-1],step): i=min(np.searchsorted(L,l,'right')-1,len(P)-2); t=(l-L[i])/(L[i+1]-L[i]); c=P[i]*(1-t)+P[i+1]*t; dd=P[i+1]-P[i]; m.box(c+[0,.06,0],(1.6,.12,.24),'timber',RY(np.arctan2(dd[0],dd[2])),m=1.2,faces='xXYzZ')
    return m
def cart(full=True): 
    m=M(); m.box((0,.85,0),(1.3,.75,1.9),'rust',m=1.4,taper=1.15); [m.lathe([(.28,-.06),(.28,.06),(0,.06)],'iron',(0,0,0),10) for _ in()]; 
    for a in(-1,1):
        for b in(-1,1): m.strip([[a*.50,.32,b*.6],[a*.66,.32,b*.6]],.27,'iron',9,m=1.)
    if full: c,_=crystals(12,8,1.5,.5); m.add(c,t=(0,1.1,0)); m.lights[-1]=(np.array([0,1.7,0]),np.array([1.,.3,.08])*2.4,8.)
    m.solid_box((0,.9,0),(1.5,1.4,2.1)); return m
def wagon(seed,tip=0.): # caravan wagon
    m=M(); rs=np.random.RandomState(seed); b=M(); b.box((0,1.25,0),(2.1,.22,4.2),'deck',m=1.8); [b.box((s*1.02,1.65,0),(.08,.65,4.2),'deck',m=1.8) for s in(-1,1)]; t=np.linspace(0,np.pi,7)
    for i in range(6): 
        p=lambda k,z:(np.cos(t[k])*1.06,1.9+np.sin(t[k])*1.25,z)
        if rs.rand()<.85: b.quad(p(i,2.1),p(i,-2.1),p(i+1,-2.1),p(i+1,2.1),'leather',m=2.4,div=1.5,tint=(1.5,1.4,1.3)); b.quad(p(i,-2.08),p(i,2.08),p(i+1,2.08),p(i+1,-2.08),'leather',m=2.4,tint=(.5,.45,.45))
    for z in(-1.5,0,1.5): b.strip([[np.cos(q)*1.03,1.9+np.sin(q)*1.22,z] for q in t],.04,'timber',4,cap=False)
    for a in(-1,1):
        for z in(-1.35,1.35): 
            c=np.array([a*1.25,.72,z]); an=np.linspace(0,2*np.pi,15); b.strip(np.stack([0*an,np.cos(an)*.68,np.sin(an)*.68],1)+c,.065,'timber',4,cap=False,up=(1,0,0)); [b.strip([c,c+[0,np.cos(q)*.66,np.sin(q)*.66]],.03,'timber',4) for q in np.arange(6)*np.pi/3]
    b.solid_box((0,1.8,0),(2.4,2.8,4.3)); m.add(b,RZ(tip),(0,.9*abs(np.sin(tip)),0)); return m
def scaffold(h=9.,w=6.):
    m=M(); 
    for x in(-w/2,0,w/2):
        for z in(0,1.8): m.strip([[x,-2,z],[x,h+1,z]],.09,'timber',5,m=1.2)
    for y in np.arange(2.6,h+.1,3.1): m.box((0,y,.9),(w+.4,.12,2.0),'deck',m=1.8); m.strip([[-w/2,y+1,1.8],[w/2,y+1,1.8]],.05,'timber',4); m.solid_box((0,y,.9),(w+.4,.16,2.))
    for k in range(3): s=1 if k%2 else -1; m.strip([[-s*w/2,k*3.,1.85],[s*w/2,k*3.+2.8,1.85]],.055,'timber',4)
    lantern(m,(w/2,3.6,2.0),1.4,.3); return m
def hut(seed): h=house(seed,6,6.5,1,1); return h
def shrine(): # Lamp of the Last Breath: a fast-travel lamp base
    m=M(); m.lathe([(1.7,-.5),(1.7,.18),(1.45,.24),(1.45,.42),(0,.44)],'sandstone',sides=8,m=2.,flat=True); m.lathe([(.42,.4),(.30,.8),(.20,1.4),(.18,2.2),(.34,2.45),(.38,2.55),(0,2.6)],'marble',sides=8,m=1.6,tint=(.75,.73,.76)); 
    for k in range(4): a=k*np.pi/2+.785; d=np.array([np.cos(a),0,np.sin(a)]); m.strip(curve([d*.22+[0,2.45,0],d*.55+[0,2.8,0],d*.48+[0,3.45,0],d*.10+[0,3.95,0]],8),.045,'iron',5,m=1.); m.strip(curve([d*1.2+[0,.4,0],d*1.15+[0,1.1,0],d*.95+[0,1.45,0]],5),[.10,.08,.07,.05,.02],'bone',5)
    m.lathe([(0,3.9),(.14,3.95),(.05,4.2),(0,4.7)],'iron',sides=6); m.solid_box((0,1.2,0),(.7,3,.7)); m.solid_box((0,.1,0),(2.6,.7,2.6)); return m
def floatrock(seed,r): # an island hanging in the air
    m=M(); a,_=rock(seed,r,'rock',(1,.95,1),sub=3); q=a.soup(); V=q[0]; V[:,1]=np.where(V[:,1]>r*.10,r*.10+(V[:,1]-r*.10)*.06,V[:,1]*1.35); q[1]=vn(V,q[6]) ; q[1]=np.where((np.abs(V[:,1:2]-r*.10)<r*.06)&(V[:,1:2]>r*.099),[0,1.,0],q[1]); m.add(q); m.solid(V[::4]); c,_=crystals(seed,5,r*.5,r*.18); m.add(c,RX(np.pi),(0,-r*.95,0)); m.lights[-1]=(np.array([0,-r*1.2,0]),np.array([1.,.3,.08])*r*.7,r*3); return m
