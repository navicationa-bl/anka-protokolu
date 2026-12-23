"""Hero weapons. Grip at the origin, blade along +Y, cutting edge towards +Z. One shared atlas."""
from common import *
W_=dict(size=(2048,1024),Blade=(0,0,256,1024),BladeH=(256,0,256,1024),Dark=(512,0,256,512),Gold=(768,0,256,512),Steel=(1024,0,256,512),Wrap=(1280,0,256,512),Wood=(1536,0,256,512),Lea=(1792,0,256,512),Ember=(512,512,192,512),Viol=(704,512,192,512),Cyan=(896,512,192,512),Leaf=(1088,512,192,512),Star=(1280,512,192,512),Pink=(1472,512,192,512),Ice=(1664,512,192,512),White=(1856,512,192,512))
def atlas():
    img=Image.new('RGBA',W_['size']); mk=Image.new('RGB',(1024,512)); T={}; h,w=1024,256; v=np.linspace(0,1,h)[:,None]; u=np.linspace(0,1,w)[None,:]
    def bl(back,face,edge_c,ham,seed): # u: 0 spine -> 1 cutting edge
        n=fbm((h,w),5,4,seed); ha=.66+.035*np.sin(v*70)+.03*np.sin(v*23+1); c=mix(np.broadcast_to(hexc(back),(h,w,3)),np.broadcast_to(hexc(face),(h,w,3)),ss(.05,.5,u+0*v)); c=c*(.80+.35*n)[...,None]; c=mix(c,np.broadcast_to(hexc(edge_c),(h,w,3)),ss(ha-.02,ha+.05,u+0*v)*ham); fl=lines(u-.26+0*v,.02); c=c*(1-.45*fl)[...,None]; c=c+(.35*np.exp(-((v-.5+u*.25)/.10)**2))[...,None]; g=lines(u-.26+0*v,.012)*(v<.8); return c,g
    a,g=bl('#3a3640','#8f8d9c','#f4f2f6',.95,1); c=mix(a,np.broadcast_to(hexc('#ff6a22'),a.shape),g*.9); T['Blade']=(c,np.stack([1-g,g*.95,0*g],-1)); a,g=bl('#241a1e','#5a4a52','#f2c08a',.9,2); T['BladeH']=(a,np.stack([1-g*.2,g*0,0*g],-1))
    for k,c in(('Dark','#3a3742'),('Gold','#d6a44e'),('Steel','#b4bac6')): m=metal(c,512,4)[...,:3]; T[k]=(m,flat([1,0,0]))
    vv,uu=np.mgrid[0:512,0:512]/512.; x=(uu*4)%1; y=(vv*16+uu*4*0)%1; d=abs(x-.5)+abs(y-.5); wr=ss(.30,.46,d); T['Wrap']=(mix(np.broadcast_to(hexc('#d8cfc0'),(512,512,3)),np.broadcast_to(hexc('#1b1518'),(512,512,3)),wr),flat([0,0,0])); 
    n=fbm((512,512),4,5,8); st=.5+.5*np.sin(uu*60+n*14); T['Wood']=(mix(np.broadcast_to(hexc('#3c2618'),(512,512,3)),np.broadcast_to(hexc('#8a6240'),(512,512,3)),st),flat([0,0,0])); T['Lea']=(fabric('#2a1c1c',512,2,.1,.3,60)[...,:3],flat([0,0,0]))
    for k,a,b in(('Ember','#8a1c06','#ffb45a'),('Viol','#4a1290','#e6a0ff'),('Cyan','#0a4aa0','#a0f4ff'),('Leaf','#0d6a3c','#d0ffa0'),('Star','#2a2090','#d8d0ff'),('Pink','#8a0c48','#ffa0d0'),('Ice','#1a5a90','#d8f8ff'),('White','#b8b8c4','#ffffff')): T[k]=(gem(a,b,512,3)[...,:3],flat([.2,.9 if k!='White' else 0,0]))
    for k,(c,m) in T.items(): x,y,w2,h2=W_[k]; img.paste(Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)).convert('RGBA').resize((w2,h2),Image.LANCZOS),(x,y)); mk.paste(Image.fromarray((np.clip(m,0,1)*255).astype(np.uint8)).resize((w2//2,h2//2)),(x//2,y//2))
    return img,mk
def P_(V,U,F,mat): V=np.array(V,float); F=np.array(F); return P1(V,normals(V,F),U,F,'Root',None,mat)
def flatshade(p):
    V=p.V[p.F.ravel()]; U=p.UV[p.F.ravel()]; F=np.arange(len(V)).reshape(-1,3); N=np.cross(V[1::3]-V[0::3],V[2::3]-V[0::3]); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; q=P1(V,np.repeat(N,3,0),U,F,'Root',None,p.mat); q.C[:,0]=.7; return q
def blade(L,w,th,mat='Blade',curve=0.,y0=0.,tip=.12,prof=None,n=28,back=.35,x=0.,both=False):
    """single or double edged blade: spine at -z, edge at +z"""
    V=[];U=[];F=[]; t=np.linspace(0,1,n)
    for i in range(n):
        y=y0+L*t[i]; c=curve*(t[i]**2); q=prof(t[i]) if prof else 1.; ed=1-np.clip((t[i]-(1-tip))/tip,0,1)**1.7
        e=w*q*(1-back)*(ed if not both else np.sqrt(max(ed,0))); b=-w*q*back*(np.sqrt(max(ed,0)) if both else 1); 
        if i==n-1 and not both: e=b+1e-4
        z=[b,b*.4 if not both else 0,e]; T=th*(1-.5*t[i])*(1 if i<n-1 else .1)
        for s_ in(1,-1): V+= [[x+0,y,c+b],[x+s_*T,y,c+(b+e)*.30 if not both else c+(b+e)/2],[x+0,y,c+e]]; U+=[[0,1-t[i]],[.45,1-t[i]],[1,1-t[i]]] if not both else [[1,1-t[i]],[.30,1-t[i]],[1,1-t[i]]]
    for i in range(n-1):
        for s_ in(0,1):
            for k in(0,1): a=i*6+s_*3+k; b=a+1; c=a+6; d=c+1; F+=[[a,c,b],[b,c,d]] if s_==0 else [[a,b,c],[b,d,c]]
    p=P_(V,U,F,mat); m=np.array([(p.V[f].mean(0)) for f in p.F]); fn=np.cross(p.V[p.F[:,1]]-p.V[p.F[:,0]],p.V[p.F[:,2]]-p.V[p.F[:,0]]); fl=(fn[:,0]*(m[:,0]-x))<0; p.F[fl]=p.F[fl][:,::-1]; return flatshade(p)
def cyl(pts,r,mat,sides=10,**k): p=tube(np.array(pts,float),r,sides,'Root',mat,**k); return p
def ringp(c,R,r,mat,ax='y',n=28,a0=0,a1=360,prof=None):
    A=np.radians(np.linspace(a0,a1,n)); z=np.zeros_like(A); P={'y':np.stack([np.sin(A)*R,z,np.cos(A)*R],1),'x':np.stack([z,np.cos(A)*R,np.sin(A)*R],1),'z':np.stack([np.sin(A)*R,np.cos(A)*R,z],1)}[ax]+c; rr=r*(prof(np.linspace(0,1,n)) if prof else 1); return tube(P,rr*np.ones(n),8,'Root',mat,out={'y':[0,1,0.],'x':[1.,0,0],'z':[0,0,1.]}[ax])
def box(c,s,mat,R=None): p=boxy(np.array(c,float),s,R,'Root',mat); return p
def cry(c,d,l,r,mat,sides=5,seed=0): return crystal(np.array(c,float),d,l,r,'Root',mat,sides,seed)
def katana(): return [blade(.84,.034,.0042,'Blade',-.055,.045,tip=.07,back=.45),cyl([[0,-.24,.006],[0,-.10,.002],[0,.03,0]],[.0135,.0125,.0145],'Wrap',10,rz=[.018,.016,.018],vr=(0,1)),cyl([[0,.032,0],[0,.042,0]],[.040,.040],'Dark',18),ringp(np.array([0,.037,0]),.040,.0045,'Gold'),cyl([[0,.042,0],[0,.066,0]],[.0095,.0085],'Gold',10,rz=[.021,.019]),cyl([[0,-.262,.007],[0,-.235,.006]],[.0155,.0145],'Gold',10,rz=[.020,.019]),cyl([[0,-.262,.012],[.0,-.30,.03],[.0,-.36,.028],[0,-.42,.034]],[.003,.003,.004,.002],'Ember',6),cry([0,-.262,.007],[0,-1,0],.02,.009,'Ember')]
def dagger(m=0): 
    pr=lambda t:.75+.45*np.sin(np.pi*min(t*1.1,1))**1.2; return [blade(.34,.046,.0052,'BladeH',.050,.035,tip=.35,back=.40,prof=pr),blade(.10,.020,.004,'Viol',.02,.03,tip=.6,back=.5,x=0),cyl([[0,-.115,0],[0,-.04,.004],[0,.02,0]],[.0115,.0135,.0125],'Wrap',10,rz=[.015,.017,.015]),box([0,.026,0],[.024,.018,.078],'Gold'),ringp(np.array([0,-.142,0]),.024,.005,'Gold','x'),cry([0,.026,.0],[0,1,0],.03,.012,'Viol'),cyl([[0,.03,.034],[0,.052,.054],[0,.085,.058]],[.007,.005,.0008],'Gold',8)]
def pistol():
    return [box([0,.0,0],[.034,.115,.046],'Lea',rot('x',14)),box([0,.074,.055],[.040,.052,.190],'White'),box([0,.096,.075],[.030,.020,.235],'Dark'),box([0,.058,.110],[.026,.030,.130],'Dark'),cyl([[0,.080,.15],[0,.080,.215]],[.014,.013],'Steel',12,out=[0,1,0]),cyl([[0,.080,.212],[0,.080,.2165]],[.0100,.0100],'Cyan',12,out=[0,1,0]),box([.0225,.076,.050],[.004,.012,.130],'Cyan'),box([-.0225,.076,.050],[.004,.012,.130],'Cyan'),ringp(np.array([0,.030,.052]),.024,.0038,'Steel','x'),box([0,.110,-.030],[.018,.020,.030],'Gold'),box([0,.052,-.045],[.030,.036,.018],'Gold'),box([0,-.062,-.014],[.038,.014,.054],'Gold',rot('x',14))]
def greatsword():
    pr=lambda t:1.0-.10*t+.10*np.sin(t*np.pi*3)**2*(1-t); o=[blade(1.28,.190,.016,'BladeH',.0,.10,tip=.22,back=.38,prof=pr,n=34),cyl([[0,-.42,0],[0,-.18,0],[0,.06,0]],[.017,.0155,.018],'Lea',10),cyl([[0,-.455,0],[0,-.43,0],[0,-.405,0]],[.020,.031,.020],'Gold',8),cry([0,-.45,0],[0,-1,0],.055,.018,'Ember'),box([0,.075,.0],[.055,.070,.120],'Dark'),box([0,.11,.010],[.046,.030,.215],'Gold')]
    for x in(1,-1): o+=[cyl([[0,.08,x*.05],[0,.10,x*.13],[0,.16,x*.185],[0,.235,x*.19]],[.022,.019,.013,.001],'Dark',8),box([x*.0135,.70,-.020],[.010,.80,.024],'Ember')]
    for k in range(5): o.append(cyl([[0,.25+k*.19,-.066],[0,.285+k*.19,-.098],[0,.35+k*.19,-.112]],[.016,.010,.001],'Dark',6))
    o.append(cry([0,.085,.066],[0,0,1],.035,.024,'Ember',6)); return o
def staff():
    o=[cyl([[0,-.80,0],[0,-.3,.004],[0,.30,-.004],[0,.62,.006]],[.010,.0125,.013,.015],'Wood',10),cyl([[0,-.83,0],[0,-.76,0]],[.004,.014],'Gold',8),cyl([[0,.60,.006],[0,.64,.006]],[.022,.022],'Gold',10)]
    for s_ in(1,-1):
        A=np.linspace(0,1,16); P=np.stack([np.zeros(16),.62+.34*A-.10*A**3,s_*(.13*np.sin(A*np.pi*.95))+0*A+.006],1); o.append(cyl(P,.013*(1-A*.80),'Wood',8)); 
        for k,(y,z,d) in enumerate(((.72,.085,1),(.82,.125,1),(.90,.095,.6))): o.append(cyl([[0,y,s_*z],[0,y+.03,s_*(z+.03*d)],[0,y+.075,s_*(z+.035*d)]],[.007,.005,.0008],'Wood',6)); o+= [flatshade(tube(np.array([[.0,y+.055,s_*(z+.036*d)],[.012*s_,y+.075,s_*(z+.045*d)],[0,y+.115,s_*(z+.05*d)]]),[.002,.013,.0005],5,'Root','Leaf',rz=[.002,.004,.0005]))]
    o+=[cry([0,.735,.006],[0,1,0],.115,.030,'Leaf',6,2),cry([0,.74,.006],[0,-1,0],.045,.029,'Leaf',6,3),ringp(np.array([0,.775,.006]),.066,.0035,'Gold','y'),ringp(np.array([0,.775,.006]),.078,.0028,'Gold','x')]
    return o
def astrolabe():
    o=[ringp(np.array([0,0,0]),.175,.0065,'Gold','x',40),ringp(np.array([0,0,0]),.150,.0045,'Steel','y',40),ringp(np.array([0,0,0]),.128,.0040,'Gold','z',40),flatshade(tube(np.array([[0,-.055,0],[0,-.03,0],[0,.03,0],[0,.055,0]]),[.004,.045,.045,.004],8,'Root','Star')),cyl([[0,-.195,0],[0,.195,0]],[.0035,.0035],'Gold',6)]
    for k in range(12): a=2*np.pi*k/12; o.append(cry([0,np.cos(a)*.178,np.sin(a)*.178],[0,np.cos(a),np.sin(a)],.028 if k%3 else .055,.007,'Gold' if k%3 else 'Star',4,k))
    return o
def halberd():
    o=[cyl([[0,-1.05,0],[0,0,0],[0,.86,0]],[.0155,.0165,.0165],'Wood',10),cyl([[0,-1.12,0],[0,-1.02,0]],[.003,.021],'Steel',8),cyl([[0,.66,0],[0,.90,0]],[.022,.022],'Steel',10),blade(.46,.075,.012,'Blade',0,.88,tip=.55,both=True,back=.5),cry([0,.90,0],[0,1,0],.10,.018,'Ice',6)]
    A=np.radians(np.linspace(-62,62,17)); V=[];U=[];F=[]
    for i,a in enumerate(A):
        ro=.285*(1-.05*abs(np.sin(a*3))); c=np.array([0,.765,.02]); p=c+np.array([0,np.sin(a)*ro*.95,np.cos(a)*ro*.92]); q=c+np.array([0,np.sin(a)*.115,.030+np.cos(a)*.05]); V+=[q+[.013,0,0],q*.35+p*.65+[.008,0,0],p,q-[.013,0,0],q*.35+p*.65-[.008,0,0]]; U+=[[.05,i/16],[.6,i/16],[1,i/16],[.05,i/16],[.6,i/16]]
    for i in range(16):
        a=i*5; b=a+5; F+=[[a,b,a+1],[a+1,b,b+1],[a+1,b+1,a+2],[a+2,b+1,b+2],[a+3,a+4,b+3],[a+4,b+4,b+3],[a+4,a+2,b+4],[a+2,b+2,b+4]]
    p=P_(V,U,F,'Blade'); m=p.V[p.F].mean(1); fn=np.cross(p.V[p.F[:,1]]-p.V[p.F[:,0]],p.V[p.F[:,2]]-p.V[p.F[:,0]]); fl=(fn[:,0]*m[:,0])<0; p.F[fl]=p.F[fl][:,::-1]; o.append(flatshade(p)); o+=[cyl([[0,.80,-.01],[0,.79,-.10],[0,.72,-.20]],[.022,.015,.001],'Steel',6),box([0,.765,.02],[.050,.13,.06],'Dark'),cry([.026,.765,.02],[1,0,0],.018,.018,'Ice',6),cry([-.026,.765,.02],[-1,0,0],.018,.018,'Ice',6)]
    return o
def shield():
    """tower shield: front towards +Z, handle at the origin"""
    H=1.02; W=.60; nu,nv=17,22; V=[];U=[]; 
    def f(u,v): x=u*2-1; y=(.5-v)*H; hw=W*.5*(1-.55*np.clip((v-.55)/.45,0,1)**2.0)*(1-.10*np.clip((.12-v)/.12,0,1)); return np.array([x*hw,y+(.05*(1-abs(x))*(v<.02)),.055+.075*(1-x*x)-.03*(v-.5)**2])
    p=sheet(f,nu,nv,'Dark',lambda V,U:('Root',None),double=.022); o=[p]; E=np.array([f(0,v) for v in np.linspace(0,1,14)]+[f(u,1) for u in np.linspace(.1,.9,7)]+[f(1,v) for v in np.linspace(1,0,14)]+[f(u,0) for u in np.linspace(.9,0,8)]); o.append(tube(E+[0,0,-.010],np.full(len(E),.016),8,'Root','Steel',out=[0,0,1.])); C=f(.5,.42)
    o+=[cry(C+[0,0,.0],[0,0,1],.05,.062,'Ice',8),ringp(C+[0,0,.004],.080,.010,'Gold','z'),ringp(C+[0,0,.0],.15,.007,'Steel','z')]
    for k in range(8): a=2*np.pi*k/8+.39; d=np.array([np.cos(a),np.sin(a),0]); o.append(cyl([C+d*.085+[0,0,.004],C+d*.15+[0,0,-.004],C+d*(.235 if k%2 else .20)+[0,0,-.024]],[.012,.009,.001],'Steel',6,out=[0,0,1.]))
    for s_ in(1,-1): o.append(cyl([f(.5+.30*s_,.05)+[0,0,.004],f(.5+.33*s_,.45)+[0,0,.004],f(.5+.20*s_,.92)+[0,0,.004]],[.006,.008,.004],'Gold',6))
    o.append(cyl([[0,-.10,.02],[0,.10,.02]],[.014,.014],'Lea',8)); return o
def lamp():
    """lantern of the city lamp keepers (used by npcs and as a prop)"""
    return [cyl([[0,-.02,0],[0,.02,0]],[.055,.055],'Dark',8),cyl([[0,.18,0],[0,.215,0],[0,.27,0]],[.060,.045,.006],'Dark',8),cry([0,.03,0],[0,1,0],.13,.022,'Ember',6)]+[cyl([[np.cos(a)*.048,.01,np.sin(a)*.048],[np.cos(a)*.052,.19,np.sin(a)*.052]],[.005,.005],'Gold',6) for a in np.linspace(0,2*np.pi,7)[:6]]+[ringp(np.array([0,.295,0]),.026,.004,'Gold','x')]
def bellhammer():
    """cracked temple bell on a beam: the Bell-head's weapon"""
    a=np.linspace(0,1,9); R=.16+.13*a**2.2; o=[cyl([[0,-.55,0],[0,.4,0],[0,1.35,0]],[.026,.030,.032],'Wood',10),cyl([[0,-.60,0],[0,-.52,0]],[.034,.034],'Gold',10),cyl([[0,1.02,0],[0,1.42,0]],[.046,.046],'Gold',12)]
    for sg in(1,-1): z=.02+.40*a; o.append(cyl([[0,1.22,sg*q] for q in z],list(R*(1 if sg>0 else .82)),'Dark',22)); o.append(ringp(np.array([0,1.22,sg*.415]),.292*(1 if sg>0 else .82),.018,'Gold',ax='z')); o.append(ringp(np.array([0,1.22,sg*.30]),.235*(1 if sg>0 else .82),.010,'Gold',ax='z')); o.append(cry([0,1.22,sg*.36],[0,0,sg],.16,.07,'Ember',7,3))
    return o+[cry([.10*np.cos(i*1.3),1.22+.20*np.sin(i*1.3),.1*(i%3-1)],[np.cos(i*1.3),np.sin(i*1.3),.2],.16,.026,'Ember',5,i) for i in range(9)]
def bike():
    """hovering ember bike: two floating rings instead of wheels, a spine of blackened bone, one burning core. Forward is +Z, origin on the hover plane."""
    o=[]; sp=lambda *q:list(q)
    # spine: from tail to nose, thick at the tank
    P=np.array([[0,.62,-.95],[0,.66,-.62],[0,.60,-.28],[0,.70,.10],[0,.74,.42],[0,.66,.72],[0,.52,.98],[0,.40,1.12]]); R=np.array([.035,.085,.105,.150,.165,.125,.070,.012]); o.append(cyl(P,R,'Dark',14,rz=R*.86))
    for x in(-1,1): # cowl plates sweeping along the tank, gold edged
        Q=np.array([[.10*x,.60,-.55],[.165*x,.66,-.10],[.185*x,.70,.30],[.150*x,.62,.68],[.055*x,.46,1.02]]); o.append(cyl(Q,np.array([.02,.075,.095,.075,.010]),'BladeH',8,rz=np.array([.010,.022,.026,.022,.006]))); o.append(cyl(Q+[.012*x,.075,0],[.004,.008,.010,.008,.003],'Gold',6)); o.append(cyl(Q+[.014*x,-.05,.02],[.003,.007,.009,.007,.002],'Ember',6))
        o.append(cyl([[.07*x,.60,-.62],[.16*x,.72,-.92],[.20*x,.90,-1.22]],[.030,.024,.003],'Dark',7,rz=[.05,.05,.004])); o.append(cyl([[.10*x,.50,-.30],[.17*x,.34,-.20],[.24*x,.30,-.18]],[.020,.016,.020],'Steel',8)) # tail fin, foot peg
        o.append(cyl([[0,.80,.52],[.16*x,.90,.46],[.29*x,.88,.34]],[.016,.014,.016],'Steel',8)); o.append(cyl([[.27*x,.882,.36],[.36*x,.872,.26]],[.021,.020],'Lea',8)) # bars
        for (z,y,r) in((.95,.34,.30),(-.78,.36,.33)): o.append(cyl([[.03*x,.62,z*.55],[.115*x,.50,z*.78],[.115*x,y,z]],[.026,.022,.026],'Dark',8,rz=[.05,.045,.04])); o.append(cyl([[.095*x,y,z],[.135*x,y,z]],[.070,.050],'Gold',14))
    for (z,y,r) in((.95,.34,.30),(-.78,.36,.33)): # the rings
        c=np.array([0,y,z]); o.append(ringp(c,r,.046,'Dark',ax='x',n=40)); o.append(ringp(c,r*.985,.018,'Ember',ax='x',n=40)); o.append(ringp(c,r*1.13,.012,'Gold',ax='x',n=40,a0=200,a1=520)); o.append(cry(c-[0,.0,0],[0,1,0],.11,.055,'Ember',7)); o.append(cry(c,[0,-1,0],.11,.055,'Ember',7,1))
        for i in range(6): a=i*np.pi/3; d=np.array([0,np.cos(a),np.sin(a)]); o.append(cyl([c+d*.075,c+d*(r-.03)],[.012,.006],'Steel',5))
    o.append(boxy(np.array([0,.735,-.30]),[.22,.075,.62],rot('x',4),'Root','Lea',.3)); o.append(boxy(np.array([0,.80,-.62]),[.16,.055,.20],rot('x',-14),'Root','Lea',.3)); o.append(cry([0,.52,.18],[0,-1,.1],.16,.10,'Ember',8,5)); o.append(ringp(np.array([0,.50,.18]),.135,.016,'Gold')); o.append(cry([0,.60,1.02],[0,.1,1],.10,.045,'Ember',6)); o.append(ringp(np.array([0,.60,1.02]),.060,.012,'Gold',ax='z'))
    return o
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); img,mk=atlas(); img.save(OUT+'weap.png'); mk.save(OUT+'weap_m.png'); W,Hh=W_['size']
    for fn in(katana,dagger,pistol,greatsword,staff,astrolabe,halberd,shield,lamp,bellhammer,bike):
        ps=fn(); 
        for p in ps:
            x,y,w,h=W_[p.mat]; u=p.UV.copy(); u[:,0]=np.clip(u[:,0],0,1) if p.mat.startswith('Blade') else fold(u[:,0]); u[:,1]=np.clip(u[:,1],0,1); pad=4; p.UV=np.stack([(x+pad+u[:,0]*(w-2*pad))/W,(y+pad+u[:,1]*(h-2*pad))/Hh],1)
        m=merge(ps); w=Writer(); j=w.j; j['materials']=[{'name':'weap'}]; j['meshes']=[{'name':fn.__name__,'primitives':[{'attributes':{'POSITION':w.f(m.V,'VEC3',34962,True),'NORMAL':w.f(m.N,'VEC3',34962),'TEXCOORD_0':w.f(m.UV,'VEC2',34962),'COLOR_0':w.f(np.clip(m.C,0,1),'VEC4',34962)},'indices':w.add(m.F.astype(np.uint32).ravel(),'SCALAR',5125,34963),'material':0}]}]; j['nodes']=[{'name':fn.__name__,'mesh':0}]; j['scenes'][0]['nodes']=[0]
        for k in('skins',): j.pop(k,None)
        w.save(OUT+'w_'+fn.__name__+'.glb'); print(fn.__name__,len(m.F),np.ptp(m.V,0).round(2))
