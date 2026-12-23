"""Story sets kept far above the map: the Lower Cellar (coffins that feed the Lamp) and the Beyond (arena on black water)."""
import numpy as np, json, os, sys, time
from kit import *; from nature import *; from gothic import lantern; import dump, bones, props
O='/home/user/lab/w/'; t0=time.time(); os.makedirs(O+'sets',exist_ok=True)
HOT=np.array([1.,.34,.09])
def coffin(m,x,z,sd,n):
    """glass coffin standing in an alcove; opens towards the aisle"""
    rs=np.random.RandomState(sd); s=-np.sign(x); R=RY(s*np.pi/2); q=lambda p:np.array(p,float)@R.T+[x,0,z]
    def bx(c,sz,l,**k): m.box(q(c),sz,l,R=R,**k)
    bx((0,.14,0),(1.36,.28,1.05),'iron',m=1.4); bx((0,2.62,0),(1.36,.24,1.05),'iron',m=1.4); bx((0,1.4,-.46),(1.30,2.4,.10),'iron',m=1.4)
    for a in(-1,1): bx((a*.62,1.4,.42),(.09,2.4,.09),'iron',m=1.); bx((a*.62,1.4,-.38),(.09,2.4,.09),'iron',m=1.)
    # the sleeper: a dark standing shape with crystal grown through the chest
    h=rs.uniform(1.42,1.78); b=[(.0,0),(.15,.02),(.17,.35),(.15,.72),(.21,1.02),(.23,1.28),(.13,1.44),(.07,1.49),(.10,1.55),(.115,1.66),(.07,1.76),(0,1.78)]; m.lathe([(r*(h/1.78)*.95,y*h/1.78) for r,y in b],'leather',q((0,.30,-.05)),9,m=1.,tint=(.30,.26,.28))
    if n!=47:
        c,_=crystals(sd+90,7,rs.uniform(.55,1.0),.22,(1.2,.95,.8),rs.uniform(.8,1.5)); c.lights=[]; m.add(c,R=R@RX(.9),t=q((0,1.15,.05)))
        c,_=crystals(sd+190,5,rs.uniform(.4,.8),.35,(1.2,.95,.8),1.0); c.lights=[]; m.add(c,R=R,t=q((rs.uniform(-.3,.3),.28,.0)))
        m.lights.append((q((0,1.3,.75)),HOT*rs.uniform(1.6,3.2),7.))
    P=curve([q((0,2.7,-.2)),q((rs.normal()*.2,3.6,-.1)),q((rs.normal()*.3,4.7,.5)),np.array([x*.62,6.1,z+rs.normal()])],10); m.strip(P,.055,'iron',5,m=1.,cap=False); m.strip(P+[.12,0,.1],.03,'crystal',4,m=1.,cap=False,e=.8)
    bx((0,2.62,.54),(.44,.16,.02),'rust',m=.7); return [float(v) for v in q((0,1.4,.44))]+[float(s*np.pi/2)]
def mahzen():
    m=M(); rs=np.random.RandomState(2); W=13.; L=78.; T=(.92,.88,.90); z1=8.; z0=z1-L; glass=[]
    m.quad((-W/2-3,0,z1),(W/2+3,0,z1),(W/2+3,0,z0-8),(-W/2-3,0,z0-8),'cob',m=3.2,div=1.,tint=(.8,.75,.78))
    for k in range(13): # bays
        z=z1-3-k*6.
        for sx in(-1,1):
            m.box((sx*(W/2+.1),3.,z),(1.5,6.4,1.5),'block',faces='xXzZ',div=1.2,m=2.6,tint=T); m.box((sx*(W/2+.1),5.0,z),(1.8,.4,1.8),'trim',uv=(0,.14,.5,.24)); m.box((sx*(W/2+.1),.25,z),(1.9,.5,1.9),'block',m=2.)
            m.solid_box((sx*(W/2+.4),3,z),(2.1,8,1.6)); lantern(m,(sx*(W/2-.95),3.5,z),1.6,.9,col=np.array([1.,.36,.12]),pw=.8)
            t=np.linspace(0,np.pi/2,9); P=np.stack([sx*(W/2*np.cos(t)**.8),5.+4.4*np.sin(t),np.full(9,z)],1); m.strip(P,.34,'block',6,m=2.,cap=False,tint=T) # rib
            Q=np.stack([sx*(W/2*np.cos(t)**.8),5.+4.4*np.sin(t),z-6*np.sin(t)],1); m.strip(Q,.16,'block',5,m=2.,cap=False,tint=T)
            Q=np.stack([sx*(W/2*np.cos(t)**.8),5.+4.4*np.sin(t),z-6+6*np.sin(t)],1); m.strip(Q,.16,'block',5,m=2.,cap=False,tint=T)
            # vault skin
            t2=np.linspace(0,np.pi/2,9); A=np.stack([sx*(W/2*np.cos(t2)**.8),5.2+4.6*np.sin(t2)],1)
            for i in range(8):
                a,b=A[i],A[i+1]; q=((a[0],a[1],z),(a[0],a[1],z-6),(b[0],b[1],z-6),(b[0],b[1],z)); m.quad(*(q if sx<0 else (q[1],q[0],q[3],q[2])),'brick',m=2.6,div=1.4,tint=(.62,.55,.58))
            # alcove
            xb=sx*(W/2+2.9); q=((xb,0,z),(xb,0,z-6),(xb,5.2,z-6),(xb,5.2,z)); m.quad(*(q if sx<0 else (q[1],q[0],q[3],q[2])),'wall',m=3.,div=1.2,tint=(.6,.52,.55)); q=((xb,5.2,z),(xb,5.2,z-6),(sx*W/2,5.2,z-6),(sx*W/2,5.2,z)); m.quad(*(q if sx<0 else (q[1],q[0],q[3],q[2])),'wall',m=3.,div=1.5,tint=(.5,.45,.48))
            for j in range(3):
                zz=z-1.5-j*1.5; n=k*6+j+(3 if sx>0 else 0)+1
                if n<=60 and k<11: glass.append(coffin(m,sx*(W/2+1.55),zz,n*7+(1 if sx>0 else 0),n)+[n])
            m.solid_box((sx*(W/2+1.9),2.5,z-3),(2.3,6,5))
        # letters pinned over the piers, a few on the floor
        for j in range(16):
            sx=rs.choice([-1,1]); y=rs.uniform(.7,4.2); a=rs.normal()*.35; x=sx*(W/2-.68); w,h=.17,.12; U=np.array([0,np.sin(a),np.cos(a)*-sx]); V_=np.array([0,np.cos(a),np.sin(a)*sx]); c=np.array([x,y,z+rs.uniform(-.62,.62)]); m.quad(c-U*w-V_*h,c+U*w-V_*h,c+U*w+V_*h,c-U*w+V_*h,'plaster',m=1.2,tint=np.array([1.25,1.15,.95])*rs.uniform(.75,1.05))
        for j in range(5): c=np.array([rs.uniform(-5.5,5.5),.02+.002*j,z-rs.uniform(0,6)]); a=rs.uniform(0,6.28); U=np.array([np.cos(a),0,np.sin(a)])*.17; V_=np.array([np.sin(a),0,-np.cos(a)])*.12; m.quad(c-U-V_,c+U-V_,c+U+V_,c-U+V_,'plaster',m=1.2,tint=np.array([1.2,1.1,.9])*rs.uniform(.6,1.))
    for x,w in((-1.5,.16),(1.5,.16),(0,.10)): # grooves of glowing blood running to the heart
        m.box((x,.012,(z0+z1)/2),(w,.03,L),'crystal',faces='Y',m=1.6,div=1.5,e=.9,tint=(1.1,.8,.7)); m.box((x-w*.8,.03,(z0+z1)/2),(.07,.07,L),'iron',faces='YxX',m=1.4,div=3.); m.box((x+w*.8,.03,(z0+z1)/2),(.07,.07,L),'iron',faces='YxX',m=1.4,div=3.)
    for z in np.arange(z1-4,z0,-7.): m.lights.append((np.array([0,.8,z]),HOT*1.1,7.))
    # entrance stair wall and far chamber with the heart of the Lamp
    m.quad((W/2+3,0,z1),(-W/2-3,0,z1),(-W/2-3,11,z1),(W/2+3,11,z1),'wall',m=3.,div=1.5,tint=T); m.arch_panel((0,0,z1-.05),3.4,5.2,'door',(0,0,1,1),RY(np.pi),.15); m.solid_box((0,5,z1+.6),(30,14,1.4)); m.solid_box((0,-1,(z0+z1)/2-4),(30,2,L+20))
    cz=z0-2; m.quad((-W/2-3,0,z0-8),(W/2+3,0,z0-8),(W/2+3,14,z0-8),(-W/2-3,14,z0-8),'wall',m=3.,div=1.5,tint=(.6,.5,.52)); m.solid_box((0,5,z0-8.5),(30,20,1.4))
    m.lathe([(4.6,0),(4.6,.35),(4.0,.35),(4.0,.7),(3.4,.7),(3.4,1.0),(0,1.0)],'block',(0,0,cz),16,m=2.,flat=True); m.solid_box((0,.5,cz),(7,1.,7))
    m.lathe([(0,1.2),(1.1,1.8),(2.0,3.4),(1.8,5.2),(.8,7.6),(0,9.4)],'crystal',(0,0,cz),8,m=5.,e=2.4,flat=True,tint=(1.3,1.0,.8)); m.solid_box((0,4,cz),(3.4,8,3.4))
    for k in range(8): a=k*np.pi/4+.2; c,s=np.cos(a),np.sin(a); m.strip(curve([[c*3.5,.8,cz+s*3.5],[c*3.3,4,cz+s*3.3],[c*2.4,7.6,cz+s*2.4],[c*.7,9.8,cz+s*.7]],9),[.26,.24,.22,.2,.18,.17,.16,.15,.14],'bone',6,m=2.)
    m.lights.append((np.array([0,4.5,cz+4.5]),HOT*22,38.))
    m.quad((-W/2-3,9.75,z1),(-W/2-3,9.75,z0-8),(W/2+3,9.75,z0-8),(W/2+3,9.75,z1),'brick',m=3.,div=4.,tint=(.3,.28,.3)); m.quad((-W/2-3,14,z0-8),(W/2+3,14,z0-8),(W/2+3,9.7,z0),(-W/2-3,9.7,z0),'brick',m=3.,div=3.,tint=(.35,.3,.32))
    return m,dict(glass=glass)
def ote():
    m=M(); rs=np.random.RandomState(8); R0=24.
    m.lathe([(0,0),(3,.0),(8,0),(13,0),(18,0),(R0,0),(R0+.6,-.25),(R0+.2,-1.6),(R0-5,-4.5),(R0-14,-8),(0,-11)][::-1],'cob',sides=48,m=3.4,tint=(.55,.55,.68)); m.solid_box((0,-1,0),(60,2,60))
    for r in(7.2,15.5,22.6): m.lathe([(r+.12,.012),(r-.12,.012)],'crystal',sides=48,m=2.,e=.55,tint=(.8,1.1,1.6)); 
    for k in range(7): # seven feathers, seven suns that were
        a=k/7*2*np.pi+.2; f,_=feather(rs.uniform(11,17),k); f.col=[]; m.add(f,R=RY(-a+rs.normal()*.4),t=(np.sin(a)*(R0+1.),-1.2,np.cos(a)*(R0+1.)))
        g,_=grave(1 if k%2 else 3); g.col=[]; b=a+.22; m.add(g,R=RY(b+np.pi),t=(np.sin(b)*(R0-1.4),0,np.cos(b)*(R0-1.4)))
        m.lights.append((np.array([np.sin(a)*(R0-1),2.6,np.cos(a)*(R0-1)]),np.array([1.,.40,.14])*3.4,16.))
    for k in range(16): # drifting broken masonry
        a=rs.uniform(0,6.28); d=rs.uniform(30,70); y=rs.uniform(-10,26); r_,_=rock(k+30,rs.uniform(1.5,5),'rock',(1,.8,1),(.6,.6,.75)); r_.col=[]; m.add(r_,R=RZ(rs.uniform(-1,1)),t=(np.sin(a)*d,y,np.cos(a)*d))
        if k%2==0: q,_=ruin(k+3); q.col=[]; m.add(q,R=RY(rs.uniform(0,6))@RX(rs.normal()*.25),t=(np.sin(a)*d,y+2.4,np.cos(a)*d))
    for k in range(5): # doors that lead nowhere
        a=k/5*2*np.pi+.9; d=36+k*5; c=np.array([np.sin(a)*d,rs.uniform(-1,7),np.cos(a)*d]); R=RY(a+np.pi); m.arch_panel(c,3.2,6.,'door',(k%2,0,2,1),R,.2,tint=(.8,.8,1.)); m.box(c+np.array([0,-.4,0]),(5.,.7,3.),'block',R=R,m=2.,tint=(.6,.6,.8)); m.lights.append((c+np.array([0,3,-3])@R.T*0+[0,4,0],np.array([.45,.6,1.4])*4,14.))
    for k in range(48): # invisible wall
        a=k/48*2*np.pi; m.solid_box((np.sin(a)*(R0+.4),4,np.cos(a)*(R0+.4)),(3.4,10,.5),RY(a))
    m.lights.append((np.array([0,9,0]),np.array([.55,.62,1.2])*7,34.)); return m,{}
def bake(name,m,extra):
    global SC
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh; from scipy.spatial import cKDTree
    q=m.soup(); V,N,U,L,T,E,F=q; SC=rs.EmbreeScene(); TriangleMesh(SC,V.astype(np.float32),F.astype(np.int32)); occ=lambda o,d,L_:np.asarray(SC.run(o.astype(np.float32),d.astype(np.float32),dists=np.asarray(L_,np.float32),query='OCCLUDED'))!=-1
    key=np.round(np.concatenate([V,N],1),2); _,a,b=np.unique(key,axis=0,return_index=True,return_inverse=True); b=b.ravel(); P,Q=V[a],N[a]; r=np.random.RandomState(1); s=np.zeros(len(P))
    for k in range(16): s+=occ(P+Q*.05,n_(Q*1.02+n_(r.normal(size=Q.shape))),np.full(len(P),4. if k%2 else 1.4))
    A=np.clip(1-s/16*1.0,.06,1); out=np.zeros((len(P),3)); K=cKDTree(P); per={'mahzen':1,'ote':1}[name]
    for p,c,rr in m.lights:
        ix=np.array(K.query_ball_point(p,rr))
        if not len(ix): continue
        v=p-P[ix]; dd=np.linalg.norm(v,axis=1)+1e-4; dr=v/dd[:,None]; f=(1-(dd/rr)**2).clip(0)**2/(1+(dd/rr*2.6)**2)*np.clip((Q[ix]*dr).sum(1)*.82+.18,0,1); h=occ(P[ix]+Q[ix]*.06+dr*.05,dr,np.maximum(dd-.45,.01)); out[ix]+=(f*np.where(h,.14,1.))[:,None]*c
    dump.write(O+'sets/%s.bin'%name,q,A[b],out[b]); print(name,len(F),'tris',len(m.lights),'lights',len(m.col),'hulls %.1fs'%(time.time()-t0))
    return dict(hull=[np.round(c,3).tolist() for c in m.col],light=[[*np.round(p,2).tolist(),*np.round(c,2).tolist(),round(float(r_),1)] for p,c,r_ in m.lights],**extra)
if __name__=='__main__': json.dump({n:bake(n,*f()) for n,f in(('mahzen',mahzen),('ote',ote))},open('/home/user/kul/assets/world/sets.json','w'),separators=(',',':'))
