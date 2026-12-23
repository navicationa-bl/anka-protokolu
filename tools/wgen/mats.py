"""Builds the shared texture arrays: 32 layers of 1024 px. albedo.rgb + a: emission mask, normal.xy + b: roughness, a: ao*cavity"""
import numpy as np, os, sys
from PIL import Image, ImageDraw
from nz import *
P='/home/user/src_assets/polyhaven/tex/'; R=1024; OUT='/home/user/lab/w/'
L=['ash','sand','rock','forest','moss','scorch','gravel','cob','pave','mud','wall','block','sandstone','plaster','slate','deck','marble','rust','iron','bone','bark','window','stained','rose','trim','door','banner','crystal','brick','timber','snow','leather']
IX={n:i for i,n in enumerate(L)}
def im(d,f): return np.array(Image.open(P+d+'/'+f).convert('RGB').resize((R,R),Image.LANCZOS)).astype(float)/255.
def scan(d,mean,sat=.5,con=1.,rgh=0.,nk=1.,ao=1.):
    a=im(d,'Diffuse.jpg'); m=im(d,'arm.jpg'); n=im(d,'nor_gl.jpg'); l=a.mean(-1,keepdims=True); a=l+(a-l)*sat; a=a/a.mean((0,1)); a=np.clip(1+(a-1)*con,.05,3)*np.array(hexc(mean)); xy=(n[...,:2]-.5)*nk+.5
    return a,np.zeros((R,R)),xy,np.clip(m[...,1]+rgh,.05,1),np.clip(1-(1-m[...,0])*ao,0,1)
def nrm(h,k,wrap=True): 
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*k; z=1/np.sqrt(1+gx**2+gy**2); return np.stack([-gx*z*.5+.5,gy*z*.5+.5],-1)
def cav(h,s=12): b=ndi.gaussian_filter(h,s,mode='wrap'); return np.clip(1-(b-h)*2.6,.25,1)
def tn(f,o,seed): # tileable fbm
    r=np.random.RandomState(seed); s=0; a=1; q=0
    for i in range(o): n=int(f*2**i); g=r.rand(n,n); g=np.pad(g,3,mode='wrap'); y=np.linspace(3,n+3,R,endpoint=False); s=s+a*ndi.map_coordinates(g,np.meshgrid(y,y,indexing='ij'),order=3); q+=a; a*=.5
    return s/q
V,U=np.mgrid[0:R,0:R]/R
def cells(nx,ny): return (U*nx)%1,(V*ny)%1,np.floor(U*nx).astype(int),np.floor(V*ny).astype(int)
def arch(x,y,w,s): # signed distance-ish to a pointed arch; y up, springing at s
    c=np.maximum(np.hypot(x+w*.5,np.maximum(y-s,0))-w,np.hypot(x-w*.5,np.maximum(y-s,0))-w); r=np.abs(x)-w*.5; return np.where(y>s,c,np.maximum(r,-y))
def bev(d,w): return np.clip(1-np.abs(d)/w,0,1)
def bone():
    h=.55*tn(4,6,1)+.25*tn(24,3,2); st=np.sin((U*46+tn(6,4,5)*5)*2*np.pi)*.5+.5; h=h+.10*st; cr=np.abs(tn(7,5,9)-.5); c=ss(.018,.0,cr); pit=ss(.80,.92,tn(60,2,12)); h=h-c*.35-pit*.18; t=tn(3,6,20)[...,None]; a=mix(hexc('#80776c'),hexc('#cfc5b2'),np.clip(h*1.35,0,1)[...,None]); a=mix(a,hexc('#6a5c50'),ss(.45,.80,t)*.38); a=a*(1-.6*np.maximum(c,pit*.6)[...,None]); return a,np.zeros((R,R)),nrm(h,7),np.clip(.62+.25*t[...,0],0,1),cav(h)
def bark():
    w=tn(4,5,3)*.35; r=np.abs(((U*9+w*3)%1)-.5)*2; r2=np.abs(((U*21+w*5+.2*np.sin(V*2*np.pi*3))%1)-.5)*2; h=.6*(1-r**2)+.25*(1-r2**2)+.35*tn(10,5,8); a=mix(hexc('#15151b'),hexc('#5a5660'),np.clip(h*.85,0,1)[...,None]**1.4); m=ss(.62,.8,tn(6,5,31))[...,None]; a=mix(a,hexc('#2c5a58'),m*.55); return a,np.zeros((R,R)),nrm(h,6),np.full((R,R),.86),cav(h)
def window(kind='plain'):
    a=np.zeros((R,R,3)); e=np.zeros((R,R)); h=np.zeros((R,R)); x,y,i,j=cells(4,2); xx=x-.5; yy=(1-y)*2.; rs=np.random.RandomState(4); W=np.array([.62,.66,.58,.70])[i%4]; sp=np.array([1.15,1.05,1.2,1.0])[i%4]
    yb=yy-.10; d=arch(xx,yb,W,sp); stone=tn(20,4,2); a[:]=hexc('#5d5a62')*(.75+.5*stone[...,None]); fr=ss(.075,.0,d)*ss(-.028,.0,d); h+=.5*fr+.35*ss(.125,.075,d)*ss(.05,.075,d)+.05*stone; glass=d<-.02
    dg=np.abs((((xx*9+yb*9))%1)-.5); dg2=np.abs(((xx*9-yb*9)%1)-.5); lead=np.maximum(ss(.42,.47,dg),ss(.42,.47,dg2)); mul=ss(.022,.012,np.abs(xx))*(yb<sp+.10)
    tr=np.abs(np.hypot(xx,yb-(sp+.24))-.115); trac=ss(.026,.012,tr); bar=ss(.02,.01,np.abs(yb-sp+.02))+ss(.016,.008,np.abs(yb-sp*.5)); m=np.clip(np.maximum.reduce([mul,trac,bar]),0,1)
    if kind=='plain':
        q=np.floor(xx*9+yb*9)*7+np.floor(xx*9-yb*9)*13+i*31+j*57; v=.72+.28*np.sin(q*12.9898)*np.cos(q*3.1); gl=mix(hexc('#ff9a3a'),hexc('#ffd98a'),np.clip(v,0,1)[...,None]); glow=(.35+.65*np.exp(-((yb-.75)/.55)**2))*np.clip(v,.2,1); cur=ss(.10,.16,np.abs(np.abs(xx)-W*.42)+0*x)*.5+.5; lit=np.where(j==0,1.,.55); c=gl; E=glow*cur*lit
        sh=(np.hypot(xx-.06,yb-.62)<.10)|((np.abs(xx-.06)<.15)&(yb<.50)); sh=sh&(i==1)&(j==0); E=np.where(sh,E*.12,E) # somebody stands behind one of them
    else:
        q=np.floor(xx*7+yb*2.2)+np.floor(yb*7)*5+i*3; pal=np.array([hexc(z) for z in('#ff5a2a','#ffb23a','#c22a3a','#7a3aff','#2a8aff','#ffe08a')]); c=pal[(np.abs(q*7+np.floor(np.hypot(xx,yb-sp+.35)*9)*3).astype(int))%6]; E=(.55+.45*np.sin(q*5.1))*.9; dg=np.abs(((xx*7+yb*2.2)%1)-.5); dg2=np.abs(((yb*7)%1)-.5); rr=np.abs((np.hypot(xx,yb-sp+.35)*9%1)-.5); lead=np.maximum.reduce([ss(.44,.48,dg),ss(.44,.48,dg2),ss(.42,.47,rr)])
    a=np.where(glass[...,None],c*.55,a); e=np.where(glass,E*(1-lead),0); a=np.where((glass&(lead>.4))[...,None],hexc('#17151a'),a); a=np.where((glass&(m>.4))[...,None],hexc('#5a565e'),a); e=np.where(m>.3,0,e); h=np.where(glass,.02+.10*lead+.32*m,h+.25)
    ro=np.where(glass&(lead<.4),.18,.8); sill=ss(.10,.06,np.abs(yy-.06)); h+=sill*.3; return a,np.clip(e,0,1),nrm(ndi.gaussian_filter(h,1.1),9),ro,cav(h,16)
def rose():
    x=U*2-1; y=V*2-1; r=np.hypot(x,y); t=np.arctan2(y,x); h=np.zeros((R,R)); st=tn(20,4,2); a=np.ones((R,R,3))*hexc('#625e66')*(.75+.5*st[...,None]); e=np.zeros((R,R)); pal=np.array([hexc(z) for z in('#ff4a1a','#ffb23a','#ffe39a','#c2203a','#ff7a2a','#7a3aff')]); G=np.zeros((R,R),bool)
    for k,(n,r0,rr,ci) in enumerate([(1,0,.13,2),(8,.27,.105,1),(16,.48,.085,0),(16,.66,.075,3),(24,.835,.066,4)]):
        a0=np.pi/n*(k%2); s=np.round((t-a0)/(2*np.pi/n))*(2*np.pi/n)+a0; d=np.hypot(x-r0*np.cos(s),y-r0*np.sin(s))-rr; g=d<0; G|=g; idx=np.round(s/(2*np.pi/n)).astype(int); a[g]=pal[(ci+(idx[g]%2)*2)%6]*.6; e=np.where(g,.75+.25*np.cos(d*60),e); h+=.4*bev(d-.012,.022); e=np.where(np.abs(d+rr*.45)<.010,0,e)
    sp=np.abs(((t/(2*np.pi)*8)%1)-.5); lead=ss(.012,.006,np.abs(np.sin(t*4))*r)*(r>.14)*(r<.92); e=e*(1-lead); h+=lead*.2+.6*bev(r-.94,.05); e[r>.92]=0; return a,np.clip(e,0,1),nrm(ndi.gaussian_filter(h+.04*st,1.1),9),np.where(G,.2,.8),cav(h,14)
def trim():
    a=np.zeros((R,R,3)); h=np.zeros((R,R)); st=tn(26,5,2); q=V*8; k=np.floor(q).astype(int); y=q%1; x=U
    base=bev(y-.10,.10)*.6+bev(y-.90,.10)*.6; g=[lambda:np.where((x*16%1)<.6,1,.2)*ss(.2,.3,y)*ss(.8,.7,y), lambda:.9*ss(.03,-.0,np.abs(arch(((x*10)%1)-.5,(1-y)*1.5-.25,.72,.35))-.05), lambda:ss(.0,.5,y)*ss(1.,.6,y), lambda:np.sin((x*24+y*1.2)*2*np.pi)*.35*np.sqrt(np.clip(1-((y-.5)/.42)**2,0,1))+.6*np.sqrt(np.clip(1-((y-.5)/.42)**2,0,1)),
       lambda:.9*ss(.04,.0,np.minimum.reduce([np.abs(np.hypot((x*8)%1-.5+dx,(y-.5)*1.0+dy)-.17) for dx,dy in((.17,0),(-.17,0),(0,.17),(0,-.17))])-.03), lambda:.5+.2*tn(8,5,6), lambda:.4+.5*ss(.10,.07,np.hypot((x*12)%1-.5,(y-.5)*1.5)), lambda:ss(.15,.4,y)*ss(.85,.6,y)]
    for i,f in enumerate(g): m=k==i; z=f()+(base if i not in(5,) else 0); h[m]=z[m]
    wd=(k==5); ir=(k==6); a=mix(hexc('#353239'),hexc('#6a656c'),np.clip(h*.7+.25*st,0,1)[...,None]); a[wd]=mix(hexc('#1c1412'),hexc('#4a3428'),np.clip(tn(5,5,6)[wd]*1.2,0,1)[...,None]); a[ir]=hexc('#1b1b20')*(.7+.6*st[ir][...,None]); return a,np.zeros((R,R)),nrm(ndi.gaussian_filter(h+.08*st,1.),8),np.where(ir,.45,.82),cav(h,10)
def door(): # 2x1 doors: heavy planks, iron straps, arched
    x,y,i,j=cells(2,1); xx=x-.5; yy=(1-y)*2; st=tn(20,4,3); d=arch(xx,yy-.02,.74,1.15); a=np.ones((R,R,3))*hexc('#56525a')*(.7+.6*st[...,None]); h=.45*ss(.10,.02,d)*ss(-.02,.02,d)+.05*st+.2; pl=np.abs(((xx*7)%1)-.5); wood=d<-.01; n=tn(6,5,6); a=np.where(wood[...,None],mix(hexc('#1d1210'),hexc('#5a3a26'),np.clip(n+.2*np.sin(xx*7*3),0,1)[...,None]),a); h=np.where(wood,.10-.12*ss(.44,.5,pl)+.05*n,h); 
    s=wood&((np.abs(yy-.45)<.05)|(np.abs(yy-1.15)<.05)|(np.abs(xx)<.012)); a[s]=hexc('#1a1a1e'); h[s]+=.12; b=wood&(np.hypot(((xx*9)%1-.5)/9*1.,np.minimum(np.abs(yy-.45),np.abs(yy-1.15)))<.018); h[b]+=.15; a[b]=hexc('#6a5a3a'); return a,np.zeros((R,R)),nrm(ndi.gaussian_filter(h,1.),9),np.where(s,.4,.75),cav(h,12)
def banner():
    x,y,i,j=cells(4,1); C=['#5c0f14','#17131a','#7a4a16','#2a1c3a']; a=np.zeros((R,R,3)); 
    for k in range(4): a[i==k]=hexc(C[k])
    we=.5+.5*np.sin(U*R*1.4)*np.sin(V*R*1.4); f=np.sin((x*3+.4*np.sin(y*5))*2*np.pi)*.5+.5; a*=(.65+.45*f*(.6+.4*we))[...,None]; xx=(x-.5)*1.; yy=(y-.42)*4; g=np.zeros((R,R)); r=np.hypot(xx,yy*.25*1.0*1.0+0*xx); r=np.hypot(xx,(y-.40)*4*.25*4*.25); rr=np.hypot(xx,(y-.40)); t=np.arctan2(y-.40,xx)
    g=np.maximum(g,ss(.012,.004,np.abs(rr-.20))); g=np.maximum(g,ss(.010,.003,np.abs(rr-.12))); g=np.maximum(g,ss(.03,.01,np.abs(np.sin(t*8))*rr)*(rr>.21)*(rr<.21+.10*(1+.5*np.cos(t*16)))); w=np.abs(xx)*1.; wing=ss(.014,.004,np.abs((y-.40)+.09-.9*w*(1-w*2.2)))*(w<.11); g=np.maximum(g,wing); g=np.maximum(g,ss(.012,.004,np.abs(xx))*(rr<.11)); g=np.maximum(g,ss(.010,.004,np.abs(np.abs(xx)-.42))); g=np.maximum(g,ss(.006,.003,np.abs(y-.93))+ss(.004,.002,np.abs(y-.91))); a=mix(a,hexc('#c99a4a')*(.6+.5*f)[...,None],np.clip(g,0,1)[...,None]*.9); return a,np.zeros((R,R)),nrm(f*.5+.06*we,4),np.full((R,R),.85),np.clip(.6+.4*f,0,1)
def crystal():
    n=tn(5,5,4); s=np.abs(((U*4+n*1.6)%1)-.5)*2; s2=np.abs(((U*7-V*3+n*2.4)%1)-.5)*2; f=ss(.80,1.,s)+.6*ss(.86,1.,s2); g=np.clip(.12+.9*(1-V)**1.6*.0+.35*n+.7*f,0,1); a=mix(hexc('#3a0503'),hexc('#ff5a18'),np.clip(g,0,1)[...,None]); a=mix(a,hexc('#ffe0a0'),ss(.85,1.1,g)[...,None]*.7); return a,np.clip(.16+g*.8,0,1),nrm(ndi.gaussian_filter(n+.15*f,2),5),np.full((R,R),.16),np.ones((R,R))
def scorch(): a,e,n,r,o=scan('dry_riverbed_rock','#241d1f',.25,1.2); q=np.abs(tn(5,5,44)-.5); v=ss(.016,.002,q)*ss(.40,.62,tn(3,3,46)); a=mix(a,hexc('#ff5a18'),v[...,None]*.9); return a,v,n,r,o
def iron(): h=.5*tn(6,6,3)+.5*tn(40,3,5); a=mix(hexc('#17171c'),hexc('#3d3b42'),h[...,None]); q=ss(.60,.75,tn(5,5,17))[...,None]; a=mix(a,hexc('#4a2a1c'),q*.7); return a,np.zeros((R,R)),nrm(h,3),np.clip(.42+.35*q[...,0]+.2*h,0,1),cav(h)
def timber(): 
    a,e,n,r,o=scan('wood_floor_deck','#35261d',.5,1.1); return a,e,n,r,o
D={'ash':lambda:scan('mud_cracked_dry_03','#4b484d',.10,.75,nk=.8),'sand':lambda:scan('coast_sand_01','#57535a',.10,.8,.05),'rock':lambda:scan('rock_face_03','#3b3940',.20,1.15),'forest':lambda:scan('forrest_ground_01','#23302f',.55,1.1),'moss':lambda:scan('aerial_grass_rock','#22403a',.32,1.),'scorch':scorch,'gravel':lambda:scan('rocky_terrain_02','#474349',.2,1.1),'cob':lambda:scan('cobblestone_floor_08','#46424a',.25,1.1),'pave':lambda:scan('cobblestone_floor_04','#4d4950',.25,1.1),'mud':lambda:scan('aerial_rocks_02','#28272d',.2,1.1,-.15),'wall':lambda:scan('castle_wall_slates','#4c4850',.3,1.15),'block':lambda:scan('medieval_blocks_03','#565159',.3,1.15),'sandstone':lambda:scan('white_sandstone_blocks_02','#77707a',.3,1.05),'plaster':lambda:scan('grey_plaster','#756b66',.5,1.1),'slate':lambda:scan('roof_slates_03','#262a38',.35,1.2,-.15),'deck':lambda:scan('wood_floor_deck','#46362b',.5,1.1),'marble':lambda:scan('marble_01','#8d8791',.3,1.),'rust':lambda:scan('rusty_metal_02','#4a3228',.7,1.1),'iron':iron,'bone':bone,'bark':bark,'window':window,'stained':lambda:window('st'),'rose':rose,'trim':trim,'door':door,'banner':banner,'crystal':crystal,'brick':lambda:scan('red_brick','#4a3434',.5,1.1),'timber':timber,'snow':lambda:scan('snow_02','#8d8a95',.2,1.),'leather':lambda:scan('brown_leather','#3a2a22',.5,1.)}
def one(n): a,e,xy,r,o=D[n](); return np.uint8(np.clip(np.dstack([a,e]),0,1)*255),np.uint8(np.clip(np.dstack([xy,r,o]),0,1)*255)
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as X
    with X(4) as x: q=list(x.map(one,L))
    A=np.vstack([np.hstack([q[r*8+c][0] for c in range(8)]) for r in range(4)]); B=np.vstack([np.hstack([q[r*8+c][1] for c in range(8)]) for r in range(4)])
    Image.fromarray(A,'RGBA').save(OUT+'arr_a.png',compress_level=3); Image.fromarray(B,'RGBA').save(OUT+'arr_n.png',compress_level=3); s=Image.fromarray(A[...,:3]); s.resize((2048,1024)).save('/tmp/claude-0/s/745991232482/scratchpad/arr.jpg'); print(A.shape)
