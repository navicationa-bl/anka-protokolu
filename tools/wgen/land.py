"""Height field, splat weights and region masks of the Ash Age. x east, z south, metres. Grid 1025x1025 at 1.25 m."""
import numpy as np, scipy.ndimage as ndi, sys, json, os
from nz import *
from PIL import Image
S=1280.; N=1025; D=S/(N-1); OUT='/home/user/lab/w/'; os.makedirs(OUT,exist_ok=True)
ax=np.linspace(-S/2,S/2,N); Z,X=np.meshgrid(ax,ax,indexing='ij') # H[z,x]
CITY=(0,0); FOREST=(368,-110); SCAR=(-372,-40); MON=(330,318); PLAIN=(-70,360); SKULL=(0,-452); FACT=(-250,118); START=(-96,470)
def dist(c): return np.hypot(X-c[0],Z-c[1])
W1=(fbm((N,N),5,4,11)-.5); W2=(fbm((N,N),5,4,23)-.5); XW=X+W1*150; ZW=Z+W2*150
def dw(c): return np.hypot(XW-c[0],ZW-c[1])
def seg(p,q,wx=None): # distance to a segment, parameter
    px,pz=(XW,ZW) if wx else (X,Z); d=np.array(q,float)-p; t=np.clip(((px-p[0])*d[0]+(pz-p[1])*d[1])/(d@d),0,1); return np.hypot(px-p[0]-t*d[0],pz-p[1]-t*d[1]),t
def poly(P,wx=None):
    b=np.full((N,N),1e9); tt=np.zeros((N,N)); n=len(P)-1
    for i in range(n): d,t=seg(np.array(P[i],float),np.array(P[i+1],float),wx); m=d<b; b[m]=d[m]; tt[m]=(i+t[m])/n
    return b,tt
# ---------------------------------------------------------------- land mass
edge=np.hypot(XW*1.0,ZW*.98); land=ss(610,520,edge+ (fbm((N,N),9,4,5)-.5)*120)
n1=fbm((N,N),7,6,1); n2=fbm((N,N),18,5,2); rid=ridged((N,N),6,6,3)
H=14+ (n1-.5)*26 + (n2-.5)*7
# far rim: jagged black mountains that frame the horizon, open towards the ash sea in the south
ang=np.arctan2(X,-Z); rim=ss(430,560,edge)*ss(655,585,edge)*ss(2.6,1.7,abs(ang)); H+=rim*(26+95*rid**2)
# north massif for the skull
d=dist(SKULL); H+=ss(300,60,d+W1*90)*52*(.65+.7*rid); 
# plains: flat dunes
p=ss(255,150,dw(PLAIN)); dune=np.sin((X*.045+Z*.10+W1*26))*.5+.5; H=mix(H,9+dune**2*4.2+(n1-.5)*8,p)
# forest: soft hills
f=ss(270,170,dw(FOREST)); H=mix(H,15+(fbm((N,N),14,4,41)-.5)*17,f)
# scar plateau, then the wound itself
s=ss(265,180,dw(SCAR)); H=mix(H,27+(n1-.5)*15+rid*5,s)
SCP=[(-214,72),(-262,30),(-318,8),(-352,-52),(-420,-86),(-468,-150),(-520,-168)]; dc,tc=poly(SCP,1); wd=26+14*np.sin(tc*9)+9*(n2-.5); cut=ss(wd+17,wd,dc); step=ss(wd+34,wd+14,dc); H=H-step*4-cut*(17+7*tc); 
# city hill
r=dist(CITY); hill=13+17*ss(178,12,r); cm=ss(232,176,r); H=mix(H,hill,cm)
# cathedral terrace (z<-28) raised by 9 m; retaining wall in front, ramp stairs on the axis
CT=ss(70,64,abs(X))*ss(-32.6,-33.6,Z)*ss(-139,-133,Z); H=mix(H,38.0,CT); PZ=ss(33,27,np.hypot(X,Z-46)); H=mix(H,27.0,PZ)
bl=ss(9,6,abs(X))*ss(-12,6,Z)*ss(196,176,Z); H=mix(H,np.interp(Z,[-20,20,46,72,176,200],[27.0,27.0,27.0,27.0,15.0,14.2]),bl)
FL=ss(36,28,abs(X))*ss(-34,-33.4,Z)*ss(32,20,Z); H=mix(H,27.0,FL*(Z>-32.6)) # flat forecourt between the plaza and the steps
st=ss(12.5,11.5,abs(X))*ss(-46,-45,Z)*ss(-8,-10,Z); H=mix(H,np.interp(Z,[-34,-12],[38.0,27.0]),st*ss(-36,-34.5,Z)); H=np.where((abs(X)<30)&(Z<-8)&(Z>-32),mix(H,27.0,ss(30,26,abs(X))*(1-st)),H)
# monastery basin: black shallow lake
m=ss(212,140,dw(MON)); H=mix(H,7.6+(n2-.5)*2.4,m); LAKE=5.6; H=mix(H,np.maximum(H,LAKE+1.3+n2*1.2),ss(204,172,dist(MON))); lk=ss(128,112,dist(MON)+W2*40); H=mix(H,LAKE-.38+(n2-.5)*.28,lk)
for (a,b,w) in [((262,392),(330,322),3.4),((330,322),(338,262),3.4),((338,262),(300,224),3.6),((330,322),(398,340),3.0)]: q,_=seg(np.array(a,float),np.array(b,float)); H=mix(H,np.maximum(H,LAKE+.42),ss(w+1.6,w,q))
isl=ss(33,27,np.hypot(X-330,Z-322)); H=mix(H,LAKE+.75,isl)
# factory shelf
fc=ss(66,50,np.hypot((X-FACT[0])*.9,Z-FACT[1])); H=mix(H,25.0,fc)
# skull plateau + winding ascent
pl=ss(50,42,np.hypot(X-SKULL[0],Z-SKULL[1])); H=mix(H,72.0,pl); 
ROADS=[ # x,z,(y) : smooth paths that connect every region
 [(-96,470),(-84,420),(-60,372),(-34,318),(-14,262),(0,210),(0,178)],
 [(-60,372),(-120,330),(-190,268),(-236,196),(-250,130)],[(-250,118),(-232,92),(-214,72),(-262,30),(-318,8),(-352,-52),(-420,-86),(-468,-150)],
 [(-34,318),(60,318),(150,300),(232,300),(262,392)],[(232,300),(268,250),(300,224),(318,150),(330,70),(340,-10),(362,-92),(392,-160),(350,-236)],
 [(0,-133),(4,-170),(40,-206),(30,-262),(-34,-292),(-58,-344),(-20,-378),(14,-398),(0,-424)],[(350,-236),(280,-262),(190,-250),(110,-222),(40,-206)],[(-468,-150),(-420,-214),(-330,-236),(-220,-228),(-110,-222),(4,-170)],[(176,10),(230,-20),(290,-50),(340,-70)],[(-176,14),(-214,40),(-240,70)]]
def road(P,H,w=4.6,smooth=26):
    P=np.array(P,float); T=[]; 
    for i in range(len(P)-1): # catmull-rom
        a=P[max(i-1,0)]; b=P[i]; c=P[i+1]; e=P[min(i+2,len(P)-1)]; t=np.linspace(0,1,max(int(np.hypot(*(c-b))/2.0),2),endpoint=False)[:,None]; T.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-e)*t**2+(-a+3*b-3*c+e)*t**3))
    T=np.vstack(T+[P[-1:]]); h=ndi.map_coordinates(H,[(T[:,1]+S/2)/D,(T[:,0]+S/2)/D],order=1); hs=ndi.gaussian_filter1d(h,smooth/2,mode='nearest'); k=np.minimum(np.linspace(0,1,len(h))*len(h)/6,1)*np.minimum(np.linspace(1,0,len(h))*len(h)/6,1); hs=h+(hs-h)*k
    g=.42*2.0; # limit the grade so roads stay ridable
    for _ in range(3):
        for i in range(1,len(hs)): hs[i]=np.clip(hs[i],hs[i-1]-g,hs[i-1]+g)
        for i in range(len(hs)-2,-1,-1): hs[i]=np.clip(hs[i],hs[i+1]-g,hs[i+1]+g)
    best=np.full((N,N),1e9); hh=np.zeros((N,N)); R=int(30/D)
    for q,y in zip(T,hs):
        cx=int((q[0]+S/2)/D); cz=int((q[1]+S/2)/D); a,b,c,e=max(cz-R,0),min(cz+R,N),max(cx-R,0),min(cx+R,N)
        if a>=b or c>=e: continue
        dd=np.hypot(X[a:b,c:e]-q[0],Z[a:b,c:e]-q[1]); mm=dd<best[a:b,c:e]; best[a:b,c:e][mm]=dd[mm]; hh[a:b,c:e][mm]=y
    return best,hh,T,hs
rd=np.full((N,N),1e9); RP=[]
for P in ROADS:
    b,hh,T,hs=road(P,H); w=ss(13,4.2,b); H=mix(H,hh,w); rd=np.minimum(rd,b); RP.append(np.column_stack([T[:,0],hs,T[:,1]]).round(2).tolist())
H=mix(H,hill*0+H,1); H=mix(H,72.0,pl)
seat=ss(120,58,np.hypot((X-SKULL[0])*1.15,Z+592)); H=mix(H,66+rid*6,seat); H=mix(H,72.0,pl); land=np.maximum(land,seat)
# shore: everything falls below the ash sea
SEA=0.; H=mix(-16+(n1-.5)*4,H,land); coast=ss(2.,9.,H)
H=blur(H,.55)
# ---------------------------------------------------------------- derived maps
gy,gx=np.gradient(H,D); slope=np.hypot(gx,gy); steep=ss(.62,1.05,slope+(n2-.5)*.35)
city=ss(196,176,r); 
w={}
w['rock']=steep*(1-city*.6); road_=ss(5.4,3.2,rd+(n2-.5)*5)*(1-lk)
w['pave']=np.maximum(ss(190,180,r)*(1-steep),0); w['cob']=road_*(1-w['pave'])
w['moss']=f*ss(.50,.62,fbm((N,N),26,4,71)+.10)*(1-road_); w['forest']=f*(1-w['moss'])*(1-road_)
w['scorch']=np.clip(cut*1.2+ss(wd+40,wd+10,dc)*.7,0,1)*s*(1-road_*.6); w['gravel']=np.clip(s*(1-w['scorch'])*.8+rim+ss(250,120,d)*.8,0,1)*(1-road_)*(1-f)
w['ash']=np.ones((N,N))*.55; w['mud']=np.clip(m*1.1+ss(6,2,H),0,1)*(1-road_*.5)
K=['ash','mud','rock','forest','moss','scorch','gravel','cob','pave']
A=np.stack([w['ash'],w['mud']*1.6,w['rock']*4,w['forest']*2,w['moss']*2.2,w['scorch']*2,w['gravel']*1.4,w['cob']*3,w['pave']*4],-1); A/=A.sum(-1,keepdims=True)
if __name__=='__main__':
    H.astype('<f4').tofile(OUT+'height.f32'); np.savez_compressed(OUT+'land.npz',H=H.astype(np.float32),A=A.astype(np.float32),rd=rd.astype(np.float32),city=city.astype(np.float32),f=f.astype(np.float32),s=s.astype(np.float32),cut=cut.astype(np.float32),lk=lk.astype(np.float32),m=m.astype(np.float32),p=p.astype(np.float32),land=land.astype(np.float32),slope=slope.astype(np.float32)); json.dump(RP,open(OUT+'roads.json','w'))
    L=np.clip(.55+.5*(-gx*.7-gy*.5)/np.sqrt(1+slope**2),0,1); C=np.array([[.62,.60,.60],[.30,.29,.33],[.25,.24,.28],[.16,.30,.30],[.2,.48,.42],[.5,.16,.08],[.42,.40,.40],[.7,.62,.5],[.8,.72,.6]]); im=(A@C)*L[...,None]*1.3; im[H<SEA]=[.07,.07,.10]; im[(H<LAKE)&(lk>.5)]=[.10,.12,.2]; Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save('/tmp/claude-0/s/745991232482/scratchpad/land.png')
    print('H',H.min().round(1),H.max().round(1),'steep land %.2f'%((slope>.9)&(H>0)).mean()); 
    for n,q in dict(CITY=CITY,FOREST=FOREST,SCAR=SCAR,MON=MON,PLAIN=PLAIN,SKULL=SKULL,FACT=FACT,START=START).items(): print(n,q,'y=%.1f'%H[int((q[1]+S/2)/D),int((q[0]+S/2)/D)])
    for i,P in enumerate(RP): h=np.array(P); gr=np.abs(np.diff(h[:,1]))/2; print('road',i,'len',len(P)*2,'grade max %.2f'%gr.max(),'y %.0f..%.0f'%(h[:,1].min(),h[:,1].max()))
