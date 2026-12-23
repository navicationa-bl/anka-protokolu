"""Lantern-city architecture: houses, lamps, walls, gates, bridges, the cathedral of the Lamp."""
import numpy as np
from kit import *
WARM=np.array([1.,.52,.20]); EMB=np.array([1.,.26,.06])
def lantern(m,p,sc=1.,chain=0.,col=WARM,pw=1.,hood=True):
    p=np.asarray(p,float); 
    if chain: m.box(p+[0,.30*sc+chain/2,0],(.025,chain,.025),'iron',faces='xXzZ')
    m.lathe([(0,-.02),(.10,0),(.115,.03),(.095,.05)],'iron',p,6,a0=.5); m.lathe([(.075,.04),(.10,.22),(.0,.30)] if not hood else [(.075,.04),(.098,.24)],'crystal',p,6,m=.6,e=2.2*pw,tint=(1.25,1.05,.8),flat=False)
    if hood: m.lathe([(.15,.24),(.10,.31),(.03,.37),(.012,.44)],'iron',p,6,a0=.5)
    m.lights.append((p+[0,.15,0],col*2.0*pw,8.*sc**.5))
def win(m,c,w,h,R,lit=True,j=None,rs=None,kind='window',depth=.10): i=int(rs.randint(4)); m.arch_panel(c,w,h,kind,(i,int(rs.randint(2)) if j is None else j,4,2),R,depth,e=(1.35 if lit else .04)); 
def house(seed,w=8.,d=9.,fl=3,style=0,rich=.5):
    """style 0 stone town house, 1 timber framed, 2 tower house. origin: ground centre of the facade line, building extends to -z"""
    rs=np.random.RandomState(seed); m=M(); H=[3.6]+[3.0+.3*rs.rand() for _ in range(fl-1)]; g=lambda a,b:a+(b-a)*rs.rand(); wall=['block','wall','brick','sandstone'][rs.choice(4,p=[.36,.30,.16,.18])] if style!=1 else 'plaster'; T=np.array([1,1,1.])*g(.80,1.12)*np.array([g(.96,1.06),1,g(.94,1.06)]); base='wall' if rs.rand()<.6 else 'block'
    jet=(.42 if style==1 else .0 if rs.rand()<.6 else .25); y=0.; ww,dd=w,d; zf=0.; m.box((0,-2.6,-d/2),(w+.12,5.4,d+.12),base,faces='xXzZ',div=2.6,m=3.,tint=T*.75) ; beams=[]
    I=np.eye(3); B=RY(np.pi); Lr=RY(-np.pi/2); Rr=RY(np.pi/2); door_x=(rs.randint(2)*2-1)*g(.12,.24)*w; tr=lambda a,b,l,z,r0,r1,h,sd=I:None
    for f in range(fl):
        h=H[f]; l=wall if f or style!=1 else base; cz=-d/2+(zf)/2; m.box((0,y+h/2,cz),(ww,h,dd),l,faces='xXzZ',div=2.4,m=2.6 if l!='plaster' else 3.2,tint=T)
        fz=cz+dd/2; bz=cz-dd/2; n=max(2,int(ww/2.6)); xs=(np.arange(n)+.5)/n*ww-ww/2
        for k,x in enumerate(xs):
            wh=1.9 if f else 2.0; wy=y+(.85 if f else 1.0)
            if f==0 and abs(x-door_x)<1.5: continue
            win(m,(x,wy,fz),g(.95,1.2),wh,I,rs.rand()<(.62 if f else .75),0 if rs.rand()<.6 else 1,rs)
            if style!=1 and f and rs.rand()<.35: m.box((x,wy-.10,fz+.16),(1.35,.14,.34),'trim',uv=(0,.27,.3,.36),faces='ZYxXy')
        for sd,Rm,L_ in((1,Rr,dd),(-1,Lr,dd)):
            for q in range(max(1,int(L_/4.2))): 
                if rs.rand()<.55: win(m,(sd*ww/2,y+.95,cz+(q+.5)/max(1,int(L_/4.2))*L_-L_/2),.9,1.6,Rm,rs.rand()<.5,None,rs,depth=.07)
        for x in xs[::2]: win(m,(x,y+.95,bz),.9,1.6,B,rs.rand()<.45,None,rs,depth=.07)
        if style==1 and f: # timber frame
            b=.17; ty=(.72,.80,.82)
            for x in np.linspace(-ww/2,ww/2,n+1): m.box((x*.985,y+h/2,fz+.02),(b,h,.14),'timber',faces='xXZ',m=1.4)
            for yy in(y+.10,y+h-.12): m.box((0,yy,fz+.03),(ww+.1,.20,.16),'timber',faces='yYZxX',m=1.4)
            for k in range(n):
                if rs.rand()<.55: x0=xs[k]; s_=rs.choice([-1,1]); L_=np.hypot(ww/n,.75); m.box((x0,y+.48,fz+.015),(L_,.13,.10),'timber',R=RZ(s_*np.arctan2(.55,ww/n)),faces='yYZ',m=1.4)
            for sd in(-1,1):
                for z in np.linspace(cz-dd/2,cz+dd/2,4): m.box((sd*(ww/2+.02),y+h/2,z),(.14,h,b),'timber',faces='xXzZ',m=1.4)
        y+=h
        if f<fl-1:
            m.box((0,y,cz),(ww+.26,.24,dd+.26),'trim',uv=(0,.02 if style!=1 else .635,ww/6,.11 if style!=1 else .74),faces='xXzZ'); m.box((0,y+.121,cz),(ww+.26,.0,dd+.26),'trim',uv=(0,.3,.1,.34),faces='Y')
            if jet: 
                for x in np.linspace(-ww/2+.3,ww/2-.3,n+1): m.box((x,y-.28,fz+jet*.45),(.18,.55,jet*.9),'timber',faces='xXyZ',m=1.)
                ww+=jet*.5; dd+=jet; zf+=jet*.5 if False else jet
    cz=-d/2+zf/2; fz=cz+dd/2; bz=cz-dd/2; m.top=y
    # corner quoins
    if style!=1 and rs.rand()<.7:
        for sx in(-1,1):
            for k in range(int(H[0]/.55)): m.box((sx*(w/2-.02),.28+k*.55,-.02),(.50 if k%2 else .34,.46,.50 if not k%2 else .34),'sandstone',faces='xXZY',m=2.,tint=T*.85)
    # --- roof: steep, facing gable or parallel
    slate=['slate','slate','timber'][rs.randint(3)] if style==1 else 'slate'; rt=np.array([1,1,1.])*g(.8,1.25); ov=.38
    if style==2: # spire
        k=max(ww,dd); m.box((0,y+.12,cz),(ww+.5,.3,dd+.5),'trim',uv=(0,.02,.8,.11)); hh=k*g(1.25,1.7); 
        P=[(-ww/2-ov,y+.27,cz+dd/2+ov),(ww/2+ov,y+.27,cz+dd/2+ov),(ww/2+ov,y+.27,cz-dd/2-ov),(-ww/2-ov,y+.27,cz-dd/2-ov)]; ap=np.array([0,y+hh,cz]); md=[np.array(p)*.55+ap*.45+np.array([0,-hh*.10,0]) for p in P]
        for a in range(4): b=(a+1)%4; m.quad(P[a],P[b],md[b],md[a],slate,m=2.6,div=2.6,tint=rt); m.quad(md[a],md[b],ap,ap,slate,m=2.6,tint=rt)
        m.lathe([(.12,0),(.05,.5),(.16,.7),(.04,.9),(0,2.0)],'iron',ap-[0,.2,0],6); m.ridge=y+hh
    else:
        front=rs.rand()<.72; A=ww if front else dd; hh=A*.5*np.tan(np.radians(g(52,61))); m.ridge=y+hh; L_=dd if front else ww; Rg=I if front else RY(np.pi/2); c=np.array([0,0,cz]); q=lambda a,b,zz:np.array([a,b,zz])@Rg.T+c; hw=A/2+ov; e0=y-ov*np.tan(np.radians(56))*.62; zz=L_/2+ov
        for sx in(-1,1):
            a,b_,c_,d_=q(sx*hw,e0,sx*zz),q(sx*hw,e0,-sx*zz),q(0,y+hh,-sx*zz),q(0,y+hh,sx*zz); mid1=(b_*.62+c_*.38)+[0,-.18,0]; mid0=(a*.62+d_*.38)+[0,-.18,0]; m.quad(a,b_,mid1,mid0,slate,m=2.6,div=2.6,tint=rt); m.quad(mid0,mid1,c_,d_,slate,m=2.6,div=2.6,tint=rt); 
            for zs in(1,-1): 
                E=[q(sx*hw,e0,zs*zz),(q(sx*hw,e0,zs*zz)*.62+q(0,y+hh,zs*zz)*.38)+[0,-.18,0],q(0,y+hh,zs*zz)]; m.strip(np.array(E)+[0,-.10,0],.12,'timber',4,m=1.2,cap=False)
            m.quad(a+[0,-.02,0],d_+[0,-.12,0],c_+[0,-.12,0],b_+[0,-.02,0],'timber',m=2.,tint=(.6,.6,.6))
        m.strip([q(0,y+hh+.05,zz+.05),q(0,y+hh+.05,-zz-.05)],.14,'slate',5,m=1.,tint=rt*.8)
        for zs in(1,-1): # gable walls
            aa=q(-A/2,y,zs*L_/2); bb=q(A/2,y,zs*L_/2); tt=q(0,y+hh-.1,zs*L_/2); m.quad(*( (aa,bb,tt,tt) if zs>0 else (bb,aa,tt,tt)),wall,m=2.6,div=2.4,tint=T); Rz=Rg if zs>0 else Rg@B; win(m,q(0,y+.55,zs*L_/2),1.1,min(2.2,hh*.42),Rz,rs.rand()<.7,0,rs)
            if style==1:
                for k in(.33,.62): hwk=A/2*(1-k); m.box(q(0,y+hh*k,zs*(L_/2+.03)),(hwk*2,.17,.12) if front else (.12,.17,hwk*2),'timber',m=1.4)
            m.lathe([(.10,0),(.04,.35),(.12,.5),(0,1.2)],'iron',q(0,y+hh,zs*zz),5)
        if hh>4.2 and not front: # dormers on the street side
            for x in ((-ww*.24,ww*.24) if ww>7.5 else (0,)): zd=fz-1.0; yy=y+.55; m.box((x,yy+.8,zd-.4),(1.5,1.9,2.6),wall,faces='xXZ',m=2.6,tint=T); win(m,(x,yy+.15,zd+.9),1.0,1.55,I,rs.rand()<.7,0,rs); ap=np.array([x,yy+3.0,0]); 
            for x in ((-ww*.24,ww*.24) if ww>7.5 else (0,)):
                for sx in(-1,1): z0,z1=zd+1.25,zd-3.2; a,b_=(x+sx*1.0,yy+1.45,z0),(x+sx*1.0,yy+1.45,z1); t0,t1=(x,yy+3.1,z0),(x,yy+3.1,z1); m.quad(*((a,b_,t1,t0) if sx>0 else (b_,a,t0,t1)),'slate',m=2.6,tint=rt)
                m.quad((x-.75,yy+1.7,zd+.9),(x+.75,yy+1.7,zd+.9),(x,yy+2.95,zd+.9),(x,yy+2.95,zd+.9),wall,m=2.6,tint=T)
        # chimneys
        for k in range(rs.randint(1,3)): x=g(-.3,.3)*ww; z=cz+g(-.35,.1)*dd; hc=y+hh+g(-.6,.9); m.box((x,(y+hc)/2,z),(.75,hc-y,.6),'brick',faces='xXzZ',m=2.,tint=T*.7); m.box((x,hc,z),(.95,.22,.8),'sandstone',m=2.,tint=T*.6); [m.lathe([(.11,0),(.09,.5)],'rust',(x+q_*.2,hc+.1,z),6) for q_ in(-1,1)]
    if style==2: m.solid(np.array(P+[ap]))
    else: m.solid(np.array([q(a_*A/2,y,b__*L_/2) for a_ in(-1,1) for b__ in(-1,1)]+[q(0,y+hh,b__*L_/2) for b__ in(-1,1)]))
    # --- door with steps, hood and lantern
    x=door_x; m.arch_panel((x,.35,0),1.7,2.75,'door',(rs.randint(2),0,2,1),I,.12); 
    for k in range(2): m.box((x,.10+.13*k-.05,.55-.28*k),(2.1-.3*k,.26,.75-.1*k),'sandstone',faces='xXYZ',m=2.)
    if rs.rand()<.5: # pent roof over the door
        for sx in(-1,1): m.quad(*(((x-1.15,3.15,0),(x-1.15,3.15,.95),(x,3.95,.95),(x,3.95,0)) if sx<0 else ((x+1.15,3.15,.95),(x+1.15,3.15,0),(x,3.95,0),(x,3.95,.95))),'slate',m=2.); m.box((x+sx*.95,2.9,.4),(.12,.6,.75),'timber',m=1.)
        m.quad((x-1.15,3.14,.95),(x+1.15,3.14,.95),(x,3.94,.95),(x,3.94,.95),'timber',m=1.)
    sx=-np.sign(x) or 1; lx=x+sx*1.35; m.box((lx,2.92,.42),(.05,.05,.9),'iron',m=1.); m.box((lx,2.72,.18),(.04,.42,.04),'iron',m=1.); lantern(m,(lx,2.30,.80),1.25,.18,pw=1.)
    if rs.rand()<.34: # awning + crates: a shop
        ax=-x; m.quad((ax-1.7,2.35,1.55),(ax+1.7,2.35,1.55),(ax+1.7,3.05,.02),(ax-1.7,3.05,.02),'banner',uv=((rs.randint(4)+.06)/4,.93,0,.99),tint=(1.2,1.2,1.2)); u=(rs.randint(4)+.06)/4; m.quad((ax-1.7,2.35,1.55),(ax+1.7,2.35,1.55),(ax+1.7,3.05,.02),(ax-1.7,3.05,.02),'leather',m=1.6,tint=(1.6,.7,.6)); m.quad((ax+1.7,2.33,1.55),(ax-1.7,2.33,1.55),(ax-1.7,3.03,.02),(ax+1.7,3.03,.02),'leather',m=1.6,tint=(.8,.4,.35))
        for sx2 in(-1,1): m.box((ax+sx2*1.6,1.18,1.45),(.09,2.36,.09),'timber',m=1.)
        m.box((ax,.62,.95),(2.8,.10,1.0),'deck',m=1.6); [m.box((ax+a*1.2,.3,.95),(.1,.6,.8),'timber',m=1.) for a in(-1,1)]
        for k in range(6): m.box((ax+g(-1.2,1.2),.80,.95+g(-.3,.3)),(g(.2,.4),g(.18,.35),g(.2,.35)),['deck','leather','rust'][rs.randint(3)],RY(g(0,3)),m=.8)
    if rs.rand()<.40 and fl>2: # balcony
        yb=H[0]+H[1]+.12; bx=0; m.box((bx,yb,fz+.65),(3.2,.18,1.3),'sandstone',m=2.); [m.box((bx+a*1.2,yb-.4,fz+.35),(.22,.65,.7),'sandstone',m=2.) for a in(-1,1)]; m.box((bx,yb+1.0,fz+1.26),(3.2,.07,.07),'iron',m=1.); [m.box((bx+a,yb+.55,fz+1.26),(.035,.9,.035),'iron',faces='xXzZ') for a in np.linspace(-1.58,1.58,12)]; [m.box((bx+a*1.58,yb+1.0,fz+.64),(.07,.07,1.25),'iron') for a in(-1,1)]
    if rs.rand()<.30: u=rs.randint(4)/4; bx=-x*.9; yb=H[0]+2.4; m.quad((bx-.55,yb-2.3,fz+.20),(bx+.55,yb-2.3,fz+.20),(bx+.55,yb,fz+.14),(bx-.55,yb,fz+.14),'banner',uv=(u+.01,.02,u+.24,.98),div=1.2); m.box((bx,yb+.02,fz+.12),(1.3,.06,.10),'iron')
    m.solid_box((0,m.top/2-1.,cz),(ww,m.top+2.,dd)); m.occ=((0,m.top/2-1.,cz),(ww-.4,m.top+1.,dd-.4)); 
    if style!=2: A=ww/2 if True else 0; 
    m.size=(w,d,m.ridge); return m
def lamp_post(h=4.2,arms=1,seed=0):
    m=M(); m.lathe([(.30,0),(.30,.25),(.16,.40),(.10,.9),(.075,h*.6),(.06,h)],'iron',sides=8,m=1.); m.lathe([(.11,h*.5),(.15,h*.52),(.11,h*.54)],'iron',sides=8); 
    if arms==1: t=np.linspace(0,1,8); m.strip(np.stack([np.sin(t*np.pi*.55)*.75,h+np.sin(t*np.pi*.9)*.42,0*t],1),.032,'iron',5,m=1.); lantern(m,(.75,h-.45,0),1.7,.30,pw=1.4)
    else:
        for k in range(arms): a=k*2*np.pi/arms; t=np.linspace(0,1,7); m.strip(np.stack([np.cos(a)*np.sin(t*np.pi*.5)*.8,h+np.sin(t*np.pi*.9)*.35,np.sin(a)*np.sin(t*np.pi*.5)*.8],1),.03,'iron',5,m=1.); lantern(m,(np.cos(a)*.8,h-.50,np.sin(a)*.8),1.5,.20,pw=1.1)
    m.solid_box((0,h/2,0),(.3,h,.3)); return m
def wall_seg(L=12.,h=9.,t=2.2,seed=0):
    m=M(); rs=np.random.RandomState(seed); m.box((0,h/2-3,0),(L,h+6,t),'wall',faces='zZ',div=3.,m=3.6); m.box((0,h/2-3,0),(L,h+6,t),'wall',faces='xX',m=3.6); m.box((0,h+.08,0),(L,.16,t+.3),'pave',m=3.); m.box((0,h-.25,0),(L,.4,t+.36),'trim',uv=(0,.14,L/5,.23),faces='zZy')
    for s in(1,-1):
        n=int(L/2.0)
        for k in range(n): m.box(((k+.5)/n*L-L/2,h+.75,s*(t/2+.02)),(L/n*.55,1.3,.42),'wall',m=3.)
        for k in(-1,1): m.box((k*L*.25,h*.42-2,s*(t/2+.35)),(1.0,h*.84+4,.8),'block',faces='xXzZY',m=3.,div=3.); m.quad((k*L*.25-.5,h*.84,s*(t/2+.75)),(k*L*.25+.5,h*.84,s*(t/2+.75)),(k*L*.25+.5,h*.84+1.2,s*(t/2)),(k*L*.25-.5,h*.84+1.2,s*(t/2)),'sandstone',m=2.) if s>0 else m.quad((k*L*.25+.5,h*.84,s*(t/2+.75)),(k*L*.25-.5,h*.84,s*(t/2+.75)),(k*L*.25-.5,h*.84+1.2,s*(t/2)),(k*L*.25+.5,h*.84+1.2,s*(t/2)),'sandstone',m=2.)
    m.solid_box((0,h/2-2,0),(L,h+6.6,t+.5)); return m
def tower(h=17.,r=3.6,seed=0,roof=True,lit=True):
    m=M(); rs=np.random.RandomState(seed); m.lathe([(r*1.18,-5),(r*1.12,1.2),(r,2.0),(r*.97,h-1.6),(r*1.22,h-.4),(r*1.22,h+.4)],'block',sides=12,m=3.6); m.lathe([(r*1.02,h*.5),(r*1.10,h*.5+.2),(r*1.02,h*.5+.45)],'sandstone',sides=12,m=3.)
    for k in range(6): a=k*np.pi/3; R=RY(a); [win(m,np.array([0,y,r*1.0 if y<h*.5 else r*.985])@R.T,1.1,2.3,R,rs.rand()<.6 and lit,0,rs) for y in(h*.28,h*.68)]
    for k in range(12): R=RY(k*np.pi/6); m.box(np.array([0,h+.95,r*1.12])@R.T,(.9,1.1,.4),'block',R=R,m=3.)
    if roof: hh=r*3.1; m.lathe([(r*1.45,h+.9),(r*.92,h+hh*.36),(r*.42,h+hh*.70),(.05,h+hh)],'slate',sides=8,m=2.6,flat=True); m.lathe([(.10,0),(.05,.6),(.22,.85),(.04,1.1),(0,2.6)],'iron',(0,h+hh-.1,0),6); m.lathe([(r*1.42,h+.88),(0,h+1.6)],'timber',sides=8,m=2.)
    a=np.linspace(0,2*np.pi,9)[:-1]; m.solid(np.vstack([np.stack([np.cos(a)*r*1.1,np.full(8,y),np.sin(a)*r*1.1],1) for y in(-5,h+1.4)])); return m
def buttress(m,x,z,h,R,t=np.zeros(3),l='block',tint=(1,1,1)):
    for (hh,dz,wz) in((h*.45,1.7,1.0),(h*.75,1.05,1.0),(h,.5,1.0)): 
        c=np.array([x,hh/2-1,z+dz/2]); m.box(c@R.T+t,(1.25,hh+2,dz),l,R=R,faces='xXZ',m=3.,div=4.,tint=tint); a=[(x-.62,hh,z+dz),(x+.62,hh,z+dz),(x+.62,hh+dz*1.1,z),(x-.62,hh+dz*1.1,z)]; m.quad(*[np.array(q)@R.T+t for q in a],'sandstone',m=2.,tint=tint)
    m.lathe([(.55,0),(.5,1.2),(.62,1.4),(.25,3.),(0,4.4)],l,np.array([x,h+.2,z+.1])@R.T+t,4,m=2.,flat=True,a0=np.pi/4,tint=tint)
def cathedral():
    """origin: centre of the front steps, nave runs to -z (90 m), front towers 66 m"""
    m=M(); I=np.eye(3); rs=np.random.RandomState(5); W=20.; H=25.; L=74.; T=(1.06,1.03,1.02); z0=-6.; T2=(.98,.96,.98)
    for sx in(-1,1):
        m.box((sx*W/2,H/2-2,z0-L/2),(.9,H+4,L),'block',faces='xX',div=3.6,m=3.6,tint=T); m.box((sx*(W/2+5.6),5.5,z0-L/2-3),(.8,15,L-14),'block',faces='xXzZ',div=3.6,m=3.6,tint=T); 
        a=(sx*(W/2+6.2),12.7,z0-10); b=(sx*(W/2+6.2),12.7,z0-L+3.4); c=(sx*W/2,17.2,z0-L+3.4); d=(sx*W/2,17.2,z0-10); m.quad(*((a,b,c,d) if sx>0 else (b,a,d,c)),'slate',m=2.8,div=4.)
        R=RY(sx*np.pi/2)
        for k in range(8): 
            z=z0-13-k*7.2; m.arch_panel((sx*(W/2+.45),17.6,z),3.0,7.4,'stained',(k%4,0,4,2),R,.16,e=1.5); m.arch_panel((sx*(W/2+6.0),2.6,z),2.6,8.2,'stained',((k+1)%4,0,4,2),R,.16,e=1.5); m.lights.append((np.array([sx*(W/2+8.5),6,z]),np.array([1.,.42,.22])*3.0,12.))
            if k<8: zz=z-3.6; buttress(m,0,0,13.5,R,np.array([sx*(W/2+5.9),0,zz])); t=np.linspace(0,1,9); P=np.stack([sx*(W/2+6.8-6.6*t),13.6+8.6*np.sin(t*np.pi/2),np.full(9,zz)],1); m.strip(P,.55,'block',4,m=2.4,rz=.42,tint=T) # flying buttress
        m.box((sx*W/2,H+.2,z0-L/2),(1.5,.6,L),'trim',uv=(0,.14,12,.24)); 
        for k in range(24): m.box((sx*(W/2+.55),H+1.0,z0-(k+.5)*L/24),(.22,1.2,1.7),'trim',uv=(0,.51,.25,.61))
    hr=17.; 
    for sx in(-1,1): a=(sx*(W/2+.9),H-.2,z0); b=(sx*(W/2+.9),H-.2,z0-L); c=(0,H+hr,z0-L); d=(0,H+hr,z0); m.quad(*((a,b,c,d) if sx>0 else (b,a,d,c)),'slate',m=3.,div=4.5)
    for k in range(18): m.lathe([(.12,0),(.05,.8),(0,1.5)],'iron',(0,H+hr,z0-2-k*4.1),4)
    # apse
    A=np.linspace(-np.pi/2,np.pi/2,7)+np.pi; ap=lambda r,y:[np.array([np.sin(a)*r,y,z0-L+np.cos(a)*r]) for a in A]; r=W/2; lo,hi,rf=ap(r,-4),ap(r,H),ap(r+.9,H-.2)
    for k in range(6): m.quad(lo[k+1],lo[k],hi[k],hi[k+1],'block',m=3.6,div=4.,tint=T); m.quad(rf[k+1],rf[k],(0,H+hr,z0-L),(0,H+hr,z0-L),'slate',m=3.); a=(A[k]+A[k+1])/2; R=RY(a); m.arch_panel(np.array([np.sin(a)*r*.968,5,z0-L+np.cos(a)*r*.968]),3.0,15,'stained',(k%4,0,4,2),R,.2,e=1.5)
    # crossing: the great Lamp
    cz=z0-L*.60; m.lathe([(8.5,H+4),(8.5,H+12),(9.6,H+12.6),(9.6,H+13.6)],'block',(0,0,cz),8,m=3.4,flat=True,a0=np.pi/8,tint=T); 
    for k in range(8): R=RY(k*np.pi/4); m.arch_panel(np.array([0,H+5.0,7.86])@R.T+[0,0,cz],3.6,6.6,'stained',(k%4,0,4,2),R,.2,e=2.); q=np.array([0,0,8.9])@RY(k*np.pi/4+np.pi/8).T; m.strip([[q[0],H+13.4,cz+q[2]],[q[0]*.96,H+21,cz+q[2]*.96],[q[0]*.55,H+31,cz+q[2]*.55],[0,H+37,cz]],[.55,.42,.34,.2],'bone',6,m=2.6); m.lathe([(.5,0),(.4,1.5),(.7,1.7),(0,5.5)],'block',(q[0]*1.05,H+13.5,cz+q[2]*1.05),4,m=2.,flat=True)
    m.lathe([(0,H+13.2),(2.6,H+15),(4.3,H+19),(3.6,H+24.5),(1.6,H+29.5),(0,H+34)],'crystal',(0,0,cz),9,m=7.,e=2.6,flat=True,tint=(1.3,1.1,.85)); m.lathe([(.6,H+36.5),(.25,H+38),(1.0,H+39),(.2,H+40.4),(0,H+50)],'iron',(0,0,cz),6); m.lights.append((np.array([0,H+22,cz]),np.array([1.,.46,.16])*26.,120.))
    # front towers and portal
    for sx in(-1,1):
        x=sx*11.5; w=10.; 
        for (y0,y1,s_) in((-5,16,1.),(16,31,.96),(31,45,.88)): m.box((x,(y0+y1)/2,z0+.5),(w*s_,y1-y0,w*s_),'block',faces='xXzZ',div=3.6,m=3.6,tint=T); m.box((x,y1,z0+.5),(w*s_+.9,.8,w*s_+.9),'trim',uv=(0,.14,1.6,.24)); 
        for R in(I,RY(np.pi),RY(np.pi/2),RY(-np.pi/2)):
            for (y,h,wd,q) in((4,9.5,2.6,1.),(18,10.5,2.8,.96),(33,9.5,2.6,.88)): [m.arch_panel(np.array([a,y,w*q/2])@R.T+[x,0,z0+.5],wd,h,'stained' if y>10 else 'window',(rs.randint(4),0,4,2),R,.18,e=1.2) for a in(-2.0,2.0)]
        for a in(-1,1):
            for b in(-1,1):
                for (y0,y1,s_) in((-5,17,1.),(17,32,.96),(32,46,.88)): m.box((x+a*w*s_/2,(y0+y1)/2,z0+.5+b*w*s_/2),(1.7*s_,y1-y0,1.7*s_),'block',faces='xXzZY',m=3.,div=4.,tint=T2)
                m.lathe([(.95,0),(.8,2.4),(1.1,2.8),(.4,5.6),(0,8.6)],'block',(x+a*w*.44,46,z0+.5+b*w*.44),4,m=2.4,flat=True,a0=np.pi/4)
        m.lathe([(6.6,45.4),(3.6,53),(1.6,62),(.06,73)],'slate',(x,0,z0+.5),8,m=3.,flat=True,a0=np.pi/8); m.lathe([(.35,0),(.12,1.6),(.5,2.2),(.1,2.8),(0,7)],'iron',(x,72,z0+.5),6)
        for k in range(4): a=k*np.pi/2; m.lathe([(.0,0),(.7,.2),(.5,1.5),(0,2.6)],'crystal',(x+np.sin(a)*3.7,49,z0+.5+np.cos(a)*3.7),5,m=3.,e=2.); 
        m.lights.append((np.array([x,40,z0+9]),np.array([1.,.45,.2])*5,26.)); m.solid_box((x,18,z0+.5),(w+1.7,46,w+1.7))
    m.box((0,H/2-2,z0+1.),(13.2,H+4,1.6),'block',faces='Zz',div=3.6,m=3.6,tint=T); m.quad((-6.6,H,z0+1.8),(6.6,H,z0+1.8),(0,H+13,z0+1.8),(0,H+13,z0+1.8),'block',m=3.6,div=4.,tint=T)
    c=np.array([0,19.6,z0+1.98]); m.quad(c+[-5.2,-5.2,0],c+[5.2,-5.2,0],c+[5.2,5.2,0],c+[-5.2,5.2,0],'rose',uv=(.03,.03,.97,.97),e=1.7); m.lights.append((c+[0,0,7],np.array([1.,.40,.18])*7,30.))
    for k,(w,h) in enumerate(((8.6,12.6),(7.6,11.6),(6.6,10.6),(5.6,9.6))): # receding portal arches
        t=np.linspace(0,1,13); sp=.55; P=[]
        for q in np.linspace(0,1,4): P.append([-w/2,q*h*sp,0])
        for q in t[1:-1]: 
            u=q*2; P.append([-w/2*np.cos(min(u,1)*np.pi/2)**.85,h*sp+h*(1-sp)*np.sin(min(u,1)*np.pi/2),0]) if u<=1 else P.append([w/2*np.cos((2-u)*np.pi/2)**.85,h*sp+h*(1-sp)*np.sin((2-u)*np.pi/2),0])
        for q in np.linspace(1,0,4): P.append([w/2,q*h*sp,0])
        m.strip(np.array(P)+[0,-.2,z0+4.6-.85*k],.52,'sandstone',7,m=1.6,cap=False,up=(0,0,1),tint=(1.15,1.1,1.05))
    for sx in(-1,1): m.arch_panel((sx*1.42,.1,z0+2.0),2.8,7.0,'door',(0 if sx<0 else 1,0,2,1),I,.1); m.box((sx*4.6,2,z0+3.2),(2.4,12,3.4),'block',faces='xXZY',m=3.,tint=T)
    m.quad((-3.4,5.6,z0+2.05),(3.4,5.6,z0+2.05),(0,9.4,z0+2.05),(0,9.4,z0+2.05),'rose',uv=(.3,.3,.7,.7),e=1.2)
    for k in range(6): m.box((0,-.35+.18*k-.6,5.6-.75*k),(17-1.1*k,1.2,1.6),'sandstone',faces='xXYZ',m=2.6)
    for sx in(-1,1): u=.25*(sx>0); m.quad((sx*11.5-1.9,15.5,z0+6.3),(sx*11.5+1.9,15.5,z0+6.3),(sx*11.5+1.9,30.5,z0+6.1),(sx*11.5-1.9,30.5,z0+6.1),'banner',uv=(.01,.02,.24,.98),div=4.)
    m.solid_box((0,12,z0-L/2),(W+13,32,L)); m.solid_box((0,12,z0-L-5),(12,32,10)); m.solid(np.array([(sx*(W/2+1),H-.2,z) for sx in(-1,1) for z in(z0,z0-L)]+[(0,H+hr,z) for z in(z0,z0-L)])); m.solid_box((0,H+16,cz),(10,36,10)); [m.solid_box((sx*11.5,56,z0+.5),(6,30,6)) for sx in(-1,1)]; return m
def gate(w=9.,h=13.):
    m=M(); T=(1.,.98,1.)
    for sx in(-1,1): t=tower(21,4.2,3+sx); m.add(t,t=(sx*(w/2+4.0),0,0))
    m.box((0,h+2.4,0),(w+2,5.2,5.0),'block',faces='zZyY',div=3.,m=3.4,tint=T); m.box((0,h+5.1,0),(w+2,.5,5.6),'trim',uv=(0,.14,1.4,.24)); [m.box((a,h+5.9,b*2.5),(.9,1.2,.5),'block') for a in np.linspace(-w/2,w/2,6) for b in(-1,1)]
    for z in(2.6,-2.6):
        t=np.linspace(0,1,11); P=[[-w/2,q*h*.55,z] for q in(0,.33,.66)]+[[-w/2*np.cos(q*np.pi/2),h*.55+h*.45*np.sin(q*np.pi/2),z] for q in t[:-1]]+[[w/2*np.sin(q*np.pi/2),h*.55+h*.45*np.cos(q*np.pi/2),z] for q in t]+[[w/2,q*h*.55,z] for q in(.66,.33,0)]; m.strip(P,.62,'sandstone',7,m=1.6,cap=False,up=(0,0,1))
    m.quad((-3,h+.9,2.55),(3,h+.9,2.55),(3,h+4.6,2.55),(-3,h+4.6,2.55),'rose',uv=(.03,.03,.97,.97),e=1.3) if False else None
    for sx in(-1,1): m.quad((sx*3.0-.9,h-1.0,2.75),(sx*3.0+.9,h-1.0,2.75),(sx*3.0+.9,h+4.4,2.7),(sx*3.0-.9,h+4.4,2.7),'banner',uv=(.01,.02,.24,.98),div=2.); lantern(m,(sx*(w/2-.4),6.2,3.4),2.6,.5,pw=2.2)
    m.solid_box((0,h+2.4,0),(w+2,5.2,5)); return m
def bridge_house(L=9.,h=6.): # covered passage spanning a street
    m=M(); m.box((0,h+1.6,0),(L,3.2,3.2),'plaster',faces='zZy',div=2.4,m=3.); rs=np.random.RandomState(int(L*10))
    for s in(1,-1):
        R=np.eye(3) if s>0 else RY(np.pi)
        for x in np.linspace(-L/2+1.4,L/2-1.4,4): win(m,(x,h+.7,s*1.6),1.05,1.8,R,True,0,rs)
        for x in np.linspace(-L/2,L/2,5): m.box((x,h+1.6,s*1.62),(.17,3.2,.12),'timber')
        for y in(.1,3.1): m.box((0,h+y,s*1.63),(L,.2,.14),'timber')
        a=(-L/2,h+3.0,s*2.05); b=(L/2,h+3.0,s*2.05); c=(L/2,h+5.8,0); d=(-L/2,h+5.8,0); m.quad(*((a,b,c,d) if s>0 else (b,a,d,c)),'slate',m=2.6,div=3.)
    t=np.linspace(0,1,9); 
    for z in(-1.5,1.5): m.strip(np.stack([(t-.5)*L,h-1.6+1.6*np.sin(t*np.pi),np.full(9,z)],1),.24,'timber',4,m=1.4)
    lantern(m,(0,h-1.0,0),1.8,.6,pw=1.4); return m
def garland(p,q,sag=1.2,n=7,cols=((1.,.55,.2),(1.,.3,.1),(1.,.75,.4))):
    m=M(); p,q=np.array(p,float),np.array(q,float); t=np.linspace(0,1,n*2+1); P=p+(q-p)*t[:,None]-np.array([0,1,0])*(4*sag*t*(1-t))[:,None]; m.strip(P,.014,'iron',3,m=1.,cap=False)
    for k in range(1,n*2,2): c=cols[k%len(cols)]; m.lathe([(0,-.34),(.10,-.28),(.13,-.17),(.10,-.06),(.03,0)],'crystal',P[k],6,m=.8,e=1.7,tint=np.array(c)*1.2+.2)
    m.lights.append((P[n],np.array([1.,.5,.2])*1.6,9.)); return m
