"""Puts every building, tree and point of interest on the land. Result: place.pkl (static chunks, instances, lights, hulls, occluders) and pts.json"""
import numpy as np, json, pickle, scipy.ndimage as ndi, sys
from props import *; from bones import skull,carcass
O='/home/user/lab/w/'; q=np.load(O+'land.npz'); HM=q['H']; D=1.25; rd,f,s,cut,lk,p,slope,land=[q[k] for k in('rd','f','s','cut','lk','p','slope','land')]; RP=json.load(open(O+'roads.json')); R_=np.random.RandomState(7)
def at(A,x,z): return ndi.map_coordinates(A,[(np.atleast_1d(z)+640)/D,(np.atleast_1d(x)+640)/D],order=1,mode='nearest')
def hy(x,z): return float(at(HM,x,z)[0])
CH={}; INST={}; LT=[]; HU=[]; OC=[]; P={'lamps':[],'chests':[],'feathers':[],'ores':[],'zips':[],'camps':[],'npc':{},'spots':{}}; taken=[] # taken: x,z,r
def put(m,x,z,yaw=0.,y=None,R=None,sc=1.,cell=48.,name=None,tint=None,hull=True):
    if isinstance(m,tuple): m=m[0]
    y=hy(x,z) if y is None else y; R=(RY(yaw) if R is None else RY(yaw)@R); k=name or 's_%d_%d'%(np.floor(x/cell),np.floor(z/cell)); c=CH.setdefault(k,M()); n0=len(c.lights); h0=len(c.col); c.add(m,R,(x,y,z),sc,tint); LT.extend(c.lights[n0:]); HU.extend(c.col[h0:] if hull else [])
    if hasattr(m,'occ'): o,z_=m.occ; OC.append((np.array(o)@R.T+[x,y,z],z_,yaw))
    return y
def inst(t,x,z,yaw=None,sc=1.,dy=0.,y=None): INST.setdefault(t,[]).append([round(float(v),3) for v in(x,(hy(x,z) if y is None else y)+dy,z,R_.uniform(0,6.283) if yaw is None else yaw,sc)])
def free(x,z,r): return all((x-a)**2+(z-b)**2>(r+c)**2 for a,b,c in taken)
def take(x,z,r): taken.append((x,z,r))
def face(x,z,tx=0,tz=0): return np.arctan2(tx-x,tz-z) # yaw so that +z looks at the target
LAKE=5.6; road=np.vstack([np.array(r)[::2] for r in RP])
def mkh(a): return house(*a)
# ================================================================ CITY
G_=[(0,178,0.),(177,9,np.pi/2),(-177,13,np.pi/2),(3,-178,0.)]; gates=[(0,178),(177,9),(-177,13),(3,-178)]
RIB=[(sx*(128+34*np.sin(k/9*np.pi)+e),z) for k,z in enumerate(np.linspace(168,-168,10)) for sx in(-1,1) for e in(0,9,16)]
def blocked(x,z,r):
    if np.hypot(x,z-46)<31+r*.75: return True
    if abs(x)<9.5+r and z>0: return True
    if abs(x)<69+r and -141-r<z<-6: return True
    if abs(x)<10+r and z<-130: return True
    for a in RAD: 
        d=abs(-np.sin(a)*z+np.cos(a)*x) if False else abs(x*np.cos(a)-z*np.sin(a)); 
        if x*np.sin(a)+z*np.cos(a)>0 and d<4.2+r: return True
    return any(np.hypot(x-a,z-b)<9+r for a,b in RIB)
RAD=[np.pi/2-.05,-np.pi/2+.07,np.radians(38),np.radians(-40),np.radians(128),np.radians(-126)]
nh=0; fronts=[]; JOB=[]
for ring,(rr,wd) in enumerate(((52,7),(88,7),(125,7),(160,6))):
    for side in(1,-1):
        a=R_.uniform(0,.1); 
        while a<2*np.pi-.02:
            w=R_.uniform(6.4,10.6); d=R_.uniform(8.,9.6) if ring!=3 or side<0 else 8.6; r0=rr+side*(wd/2+.6); da=(w+.25)/r0; am=a+da/2; x,z=np.sin(am)*r0,np.cos(am)*r0; cx,cz=np.sin(am)*(r0+side*d/2),np.cos(am)*(r0+side*d/2)
            if a+da>2*np.pi+.01: break
            if blocked(cx,cz,w*.46): a+=.02; continue
            st=R_.choice(3,p=[.46,.44,.10]); fl=R_.choice([2,3,4],p=[.18,.55,.27]) if st!=2 else R_.choice([4,5]); 
            if st==2: w=min(w,7.2)
            yaw=am+(np.pi if side>0 else 0); h=None; y=min(hy(x,z),hy(cx,cz)+.4); JOB.append(((1000+nh,w,d,int(fl),int(st)),(x,z,yaw,y))); nh+=1; fronts.append((x,z,yaw,y,0,w)); take(cx,cz,max(w,d)*.62); a+=da
# plaza frontage: grand houses around the circle
for k in range(26):
    a=k/26*2*np.pi; r0=31.; x,z=np.sin(a)*r0,46+np.cos(a)*r0; cx,cz=np.sin(a)*(r0+5),46+np.cos(a)*(r0+5)
    if abs(cx)<13 or cz<14 or any(cx*np.sin(b)+cz*np.cos(b)>0 and abs(cx*np.cos(b)-cz*np.sin(b))<7 for b in RAD) or not free(cx,cz,3.2): continue
    y=hy(x,z)-.05; JOB.append(((500+k,7.2,8.5,[3,4,3,5][k%4],[0,1,0,2][k%4]),(x,z,a+np.pi,y))); fronts.append((x,z,a+np.pi,y,0,7.2)); take(cx,cz,5.4)
print('houses',nh,len(fronts))
# boulevard frontage
for side in(-1,1):
    z=80.
    while z<168:
        w=R_.uniform(7.5,9.5); x=side*10.2; zz=z+w/2; 
        if free(side*15,zz,3.6) and not any(np.hypot(side*15-a,zz-b)<14 for a,b in RIB): y=hy(x,zz); JOB.append(((int(700+z*3+side),w,9.,int(R_.choice([3,4])),int(R_.choice([0,1]))),(x,zz,-side*np.pi/2,y))); fronts.append((x,zz,-side*np.pi/2,y,0,w)); take(side*15,zz,5.2)
        z+=w+.4
from concurrent.futures import ProcessPoolExecutor as PX
import multiprocessing as mp
with PX(4,mp_context=mp.get_context('fork')) as px: HS=list(px.map(mkh,[j[0] for j in JOB],chunksize=8))
for h,j in zip(HS,JOB): put(h,*j[1])
C=cathedral(); put(C,0,-45.,0,38.,name='s_cath'); take(0,-85,46)
put(fountain(),0,46,0,27.); 
for a in np.radians([35,-35,145,-145]): put(saint(6.,1),np.sin(a)*21,46+np.cos(a)*21,face(np.sin(a)*21,46+np.cos(a)*21,0,46),27.)
# terrace: retaining wall crest, balustrade, saints
for sx in(-1,1):
    for k in range(6): x=sx*(14.5+k*9.4); put(wall_seg(9.4,10.4,1.4,k),x,-32.2,0,27.4,sc=1.)
    for z in range(-128,-30,12): put(wall_seg(12,10.4,1.4,z+200),sx*66,z-6,np.pi/2,27.4 if z>-90 else 26.)
    for z in(-40,-60,-82,-104): put(saint(5.4),sx*30,z,-sx*np.pi/2,38.); put(lamp_post(4.6,4),sx*40,z-8,0,38.)
    st=M(); 
    for k in range(3): st.lathe([(.9,-1),(.9,1.2),(1.05,1.35),(1.05,1.6),(0,1.62)],'sandstone',(0,0,0),4,flat=True,a0=np.pi/4)
    for k,t in enumerate(np.linspace(0,1,6)): z=-10.5-24*t; yy=27+11*max(0,(-12-z)/22) if z<-12 else 27; put(st,sx*7.2,z,0,yy); put(lamp_post(3.6,1,0),sx*7.2,z,np.pi/2 if sx<0 else -np.pi/2,yy+1.55,hull=False) if k%2==0 else None
steps=M(); n=44
for k in range(n): z=-12-22*(k+.5)/n; y=27+11*(k+.5)/n; steps.box((0,y-.25,z),(12.6,.5,.62),'sandstone',faces='YZxX',m=2.6)
put(steps,0,0,0,0.,name='s_steps',hull=False)
for sx in(-1,1): t=np.array([[sx*6.4,27.6,-11.2],[sx*6.4,38.6,-34.2]]); b=M(); b.strip(t,.34,'sandstone',6,m=2.); put(b,0,0,0,0.,name='s_steps',hull=False); HU.append(np.array([[sx*6.4+a,y+b_,z] for a in(-.35,.35) for b_ in(-1.6,.5) for y,z in((27.4,-11),(38.4,-34.4))]))
# city wall, towers and four gates
gx=gate(); 
for (x,z,yaw) in((0,178,0.),(177.5,9,np.pi/2),(-177.5,13,np.pi/2),(3,-178,0.)): put(gx,x,z,yaw,hy(x,z)-.15)
n=int(2*np.pi*180/12)
for k in range(n):
    a=k*2*np.pi/n; x,z=np.sin(a)*180,np.cos(a)*180
    if min(np.hypot(x-gx_,z-gz) for gx_,gz in gates)<14.5 or any(np.hypot(x-c,z-d)<6 for c,d in RIB): continue
    put(wall_seg(12.2,9.,2.2,k),x,z,a,hy(x,z)-.4); 
    if k%4==1: put(tower(15.,3.4,k),np.sin(a+.033)*180.5,np.cos(a+.033)*180.5,a)
# street lamps, garlands, bridges, clutter
def street(r,step,off):
    for k in range(int(2*np.pi*r/step)):
        a=(k+.5)*step/r; x,z=np.sin(a)*(r+off),np.cos(a)*(r+off)
        if blocked(x,z,-2.) or abs(x)<70 and -141<z<0: continue
        yield a,x,z
lp=lamp_post(4.2,1); lp4=lamp_post(4.6,4)
for r in(52,88,125,160):
    for i,(a,x,z) in enumerate(street(r,15,2.9 if r!=160 else 2.5)): put(lp,x,z,a+np.pi/2 if i%1==0 else a)
for z in range(78,172,13): [put(lp,sx*7.6,z,0 if sx<0 else np.pi) for sx in(-1,1)]
for k in range(12): a=k*np.pi/6+.26; x,z=np.sin(a)*25.5,46+np.cos(a)*25.5; (abs(x)>7) and put(lp4,x,z,0,27.)
for i,(x,z,yaw,y,top,w) in enumerate(fronts): # garlands reach over to the facing house
    if i%3: continue
    d=np.array([np.sin(yaw),np.cos(yaw)]); b=None; bd=17.
    for (x2,z2,yaw2,y2,top2,w2) in fronts:
        v=np.array([x2-x,z2-z]); L=np.hypot(*v)
        if 5<L<bd and v@d>L*.75 and np.cos(yaw2-yaw)<-.6: b=(x2,z2,y2); bd=L
    if b: hgt=R_.uniform(5.6,7.6); put(garland((x+d[0]*.3,y+hgt,z+d[1]*.3),(b[0]-d[0]*.3,b[2]+hgt+R_.uniform(-.8,.8),b[1]-d[1]*.3),R_.uniform(.7,1.5),6),0,0,0,0.,name='s_%d_%d'%(np.floor(x/48),np.floor(z/48)),hull=False)
for z in(92,118,144): # over the boulevard
    for k in range(2): put(garland((-10,hy(0,z)+8+k,z+k*4),(10,hy(0,z)+8.4-k,z+2-k*3),1.7,9),0,0,0,0.,name='s_-1_%d'%np.floor(z/48),hull=False)
put(bridge_house(19.,8.),0,106,0,hy(0,106)); put(bridge_house(19.,8.6),0,152,0,hy(0,152))
for i,(x,z,yaw,y,top,w) in enumerate(fronts):
    t=R_.rand(); d=np.array([np.sin(yaw),np.cos(yaw)]); e=np.array([np.cos(yaw),-np.sin(yaw)]); 
    if t<.5:
        for k in range(R_.randint(1,4)): o=np.array([x,z])+d*R_.uniform(.7,1.2)+e*(w*.42-k*.8); put(barrel() if R_.rand()<.5 else crate(R_.uniform(.55,.95)),o[0],o[1],yaw+R_.uniform(-.4,.4),hy(*o))
for k,(a,r) in enumerate(((50,17),(68,18),(86,17.5),(-52,17),(-70,18),(-88,17.5),(112,18),(-113,18))): a=np.radians(a); x,z=np.sin(a)*r,46+np.cos(a)*r; put(stall(k),x,z,face(x,z,0,46),27.); take(x,z,2)
for (x,z,yw) in((-45,60,1.2),(47,30,-1.),(-60,40,2.),(118,40,.4),(-116,60,1.)): put(wagon(int(abs(x))),x,z,yw)
CC=carcass(); 
def split(m,cell,pre,axis=(0,2)): # cut a huge mesh into cells
    V,N,U,L,T,E,F=m.soup(); c=V[F].mean(1); k=np.floor(c[:,list(axis)]/cell).astype(int); 
    for u in np.unique(k,axis=0): ff=F[(k==u).all(1)]; ix,inv=np.unique(ff,return_inverse=True); CH[pre+'_%d_%d'%tuple(u)]=[V[ix],N[ix],U[ix],L[ix],T[ix],E[ix],inv.reshape(-1,3)]
split(CC,190.,'b'); 
for (x,z) in {(round(a,1),round(b,1)) for a,b in RIB}: pass
for k,z in enumerate(np.linspace(168,-168,10)):
    sp=128+34*np.sin(k/9*np.pi)
    for sx in(-1,1): HU.append(np.array([[sx*(sp+e)+a,y,z+b] for e,y in((2,hy(sx*sp,z)-4),(12,hy(sx*sp,z)+24)) for a in(-4,4) for b in(-3,3)]))
SK=skull(1.15); SKP=np.array([-56,68.,-566]); SKR=RY(.62); split(M().add(SK,SKR,SKP),300.,'k'); V=SK.soup()[0]
for a,b in((-46,-14),(-14,18),(18,50),(50,102)): HU.append(V[(np.abs(V[:,0])<30)&(V[:,2]>a)&(V[:,2]<b)&(V[:,1]>-4)&(V[:,1]<66)][::7]@SKR.T+SKP)
for pp,c,r in SK.lights: LT.append((pp@SKR.T+SKP,c,r))
exec(open('wild.py').read())
if __name__=='__main__':
    for k in list(CH): CH[k]=CH[k] if isinstance(CH[k],list) else CH[k].soup()
    CH={k:v for k,v in CH.items() if v is not None}; pickle.dump(dict(CH=CH,INST=INST,LT=LT,HU=HU,OC=OC),open(O+'place.pkl','wb'),4); json.dump(P,open(O+'pts.json','w'),ensure_ascii=False)
    print('chunks',len(CH),'tris',sum(len(v[6]) for v in CH.values()),'verts',sum(len(v[0]) for v in CH.values()),'lights',len(LT),'hulls',len(HU),'inst',{k:len(v) for k,v in INST.items()}); print({k:len(v) for k,v in P.items()})
