"""Machines of the Order's foundry: rusted iron, bone ribs and ember glass. Every moving part is a mesh of its own."""
import os,sys,time
from gothic import *
from nature import *
import dump
O='/home/user/lab/w/mach/'; os.makedirs(O,exist_ok=True); PI=np.pi; HOT=np.array([1.,.36,.12])
def ribs(m,c,r,h,n=6,l='bone',th=.13,a0=0.,top=.35,sy=1.):
    for k in range(n): a=a0+k*2*PI/n; q=np.array([np.sin(a),0,np.cos(a)]); m.strip(curve([c+q*r*1.05,c+q*r*1.16+[0,h*.4*sy,0],c+q*r*.95+[0,h*.78*sy,0],c+q*r*top+[0,h*sy,0]],7),np.linspace(th,th*.45,7),l,6,m=1.4)
def feet(m,w,y=.5,l='iron'):
    for a in(-1,1):
        for b in(-1,1): m.box((a*w,y/2,b*w),(.34,y,.34),l,m=1.,taper=.8); m.lathe([(.26,0),(.26,.06),(.12,.10)],'rust',(a*w,0,b*w),6,m=1.)
def bolts(m,c,r,n,y,s=.06):
    for k in range(n): a=k*2*PI/n; m.lathe([(s,0),(s,s*.8),(0,s)],'rust',(c[0]+np.sin(a)*r,y,c[2]+np.cos(a)*r),6,m=.6)
def slab(m,w,h=.28,l='deck'): m.box((0,h/2,0),(w,h,w),'block',m=2.,taper=.97); m.box((0,h+.03,0),(w*.9,.07,w*.9),l,m=1.6)
def eye(m,c,r,R=None,e=2.2,d=.1): # ember window in an iron ring
    c=np.asarray(c,float); R=np.eye(3) if R is None else R; a=np.linspace(0,2*PI,13); P=np.stack([np.cos(a)*r,np.sin(a)*r,np.zeros(13)],1)@R.T+c; m.strip(P,.07,'iron',5,m=1.,cap=False); n=R@np.array([0,0,1.]); V=np.vstack([c+n*d,P[:-1]]); F=np.array([[0,1+(k+1)%12,1+k] for k in range(12)]); m.raw(V,np.broadcast_to(n,V.shape),np.vstack([[.5,.5],np.stack([np.cos(a[:-1])*.5+.5,np.sin(a[:-1])*.5+.5],1)]),F,'crystal',e=e)
def pipe(m,P,r=.10,l='rust'): m.strip(curve(P,10),r,l,7,m=1.); [m.lathe([(r*1.5,-.05),(r*1.5,.05)],'iron',p,7,m=.6) for p in(P[0],P[-1])]
def conveyor():
    m=M()
    for s in(-1,1): m.box((s*.80,.52,0),(.14,.34,2.),'iron',m=1.2); m.box((s*.80,.70,0),(.18,.05,2.),'rust',m=1.); [m.box((s*.78,.2,z),(.12,.40,.14),'rust',m=1.) for z in(-.7,.7)]
    for k in range(5): m.strip([[-.74,.60,-.8+k*.4],[.74,.60,-.8+k*.4]],.085,'iron',6,m=.8,cap=False)
    m.box((0,.665,0),(1.42,.03,2.),'leather',m=1.,faces='Y',tint=(.55,.5,.5)); m.quad((-.16,.684,-.30),(.16,.684,-.30),(.02,.684,.12),(-.02,.684,.12),'crystal',e=.7,tint=(1,.8,.6),flip=True); return {'conveyor':m}
def turn(): # enters from +x side... belt bends: from local right to forward
    m=M(); c=np.array([1.,0,1.]); a=np.linspace(PI,1.5*PI,9)
    for r,h in((.2,1),(1.8,1)): P=np.stack([c[0]+np.cos(a)*r,np.full(9,.54),c[2]+np.sin(a)*r],1); m.strip(P,.09,'iron',4,m=1.,rz=.19); P=P.copy(); P[:,1]=.71; m.strip(P,.10,'rust',4,m=1.,rz=.03)
    V=[];F=[];U=[]
    for k in range(9): V+=[[c[0]+np.cos(a[k])*.27,.665,c[2]+np.sin(a[k])*.27],[c[0]+np.cos(a[k])*1.73,.665,c[2]+np.sin(a[k])*1.73]]; U+=[[0,k*.2],[1,k*.2]]
    for k in range(8): i=k*2; F+=[[i,i+1,i+3],[i,i+3,i+2]]
    V=np.array(V); F=np.array(F); N=np.broadcast_to([0,1.,0],V.shape); F=F[:,[0,2,1]] if _cw(V,F) else F; m.raw(V,N,U,F,'leather',(.55,.5,.5))
    for k in range(1,8,2): q=np.array([np.cos(a[k]),0,np.sin(a[k])]); m.strip([c+q*.3+[0,.60,0],c+q*1.7+[0,.60,0]],.08,'iron',6,m=.8,cap=False)
    for p in((.75,.2,.75),(-.6,.2,.6),(-.2,.2,-.2),(.6,.2,-.6)): m.box(p,(.13,.4,.13),'rust',m=1.)
    return {'conveyor_turn':m}
def _cw(V,F): a,b,c=V[F[0]]; return np.cross(b-a,c-a)[1]>0 # godot fronts are clockwise
def splitter():
    m=M(); m.box((0,.35,0),(1.7,.6,1.7),'iron',m=1.2,taper=.94); m.lathe([(.78,.64),(.78,.72),(.66,.74),(.0,.74)],'rust',sides=12,m=1.2); 
    for k in range(3): a=k*2*PI/3; m.strip([[0,.80,0],[np.sin(a)*.62,.78,np.cos(a)*.62]],[.09,.05],'bone',6,m=.8)
    m.lathe([(.14,.74),(.12,.95),(0,1.02)],'crystal',sides=6,m=1.,e=1.6,flat=True); return {'splitter':m}
def miner():
    m=M(); slab(m,3.7,.24); feet(m,1.55,.7); 
    for a in(-1,1):
        for b in(-1,1): m.strip(curve([[a*1.55,.2,b*1.55],[a*1.65,1.9,b*1.65],[a*1.1,3.5,b*1.1],[a*.35,4.35,b*.35]],8),np.linspace(.17,.09,8),'bone',7,m=1.4)
    for y,r in((1.5,1.75),(2.9,1.42)): a=np.linspace(PI/4,2*PI+PI/4,5); m.strip(np.stack([np.sin(a)*r*1.22,np.full(5,y),np.cos(a)*r*1.22],1),.075,'rust',4,m=1.,cap=False)
    m.lathe([(.55,3.7),(.62,4.0),(.62,4.55),(.35,4.8),(0,4.85)],'iron',sides=10,m=1.4); eye(m,(0,4.27,.60),.2); pipe(m,[[.5,4.2,-.2],[1.5,3.6,-1.4],[1.6,1.2,-1.75],[1.3,.4,-1.6]],.11); lantern(m,(1.35,3.0,1.35),.9,.25,pw=.6)
    s=M(); s.strip([[0,.1,0],[0,3.7,0]],.12,'iron',8,m=1.); 
    for k in range(3): # auger blade
        t=np.linspace(0,2*PI,9)+k*2*PI/1.; P=np.stack([np.sin(t)*.34,.55+(k*8+np.arange(9))*.075,np.cos(t)*.34],1); s.strip(P,.24,'rust',4,m=1.,rz=.035,cap=True)
    s.lathe([(0,-.1),(.22,.45),(.12,.62)],'bone',sides=7,m=1.); s.lathe([(.85,2.45),(.95,2.5),(.95,2.72),(.85,2.76),(.2,2.7)],'iron',sides=12,m=1.); s.lathe([(.88,2.40),(.2,2.42)],'crystal',sides=12,m=1.,e=1.2); return {'miner':m,'miner_spin':s}
def smelter():
    m=M(); slab(m,3.8); m.lathe([(1.45,.3),(1.62,.9),(1.55,2.0),(1.15,3.0),(.62,3.7),(.60,5.0),(.74,5.1),(.74,5.35),(.52,5.35),(.48,4.6)],'brick',sides=14,m=2.,tint=(.8,.68,.66)); ribs(m,np.array([0,.25,0]),1.62,4.2,8,th=.12,a0=PI/8,top=.42)
    for y,r in((.95,1.66),(2.05,1.60)): m.lathe([(r,y-.09),(r+.06,y),(r,y+.09)],'iron',sides=14,m=1.)
    m.arch_panel((0,.55,1.48),1.15,1.35,'crystal',(0,0,1,1),None,.12,e=2.4); m.strip(curve([[-.62,.5,1.62],[-.64,1.35,1.66],[0,2.05,1.62],[.64,1.35,1.66],[.62,.5,1.62]],11),.10,'iron',6,m=1.); eye(m,(-1.52,1.55,.5),.22,RY(-1.25)); eye(m,(1.52,1.55,.5),.22,RY(1.25)); pipe(m,[[1.2,2.6,-.6],[1.9,2.4,-1.1],[1.75,1.0,-1.5],[1.3,.4,-1.5]],.14); m.box((0,.42,1.78),(1.0,.18,.5),'iron',m=1.); return {'smelter':m}
def press():
    m=M(); slab(m,3.8); m.box((0,.62,0),(2.3,.6,2.3),'iron',m=1.4,taper=.92); m.box((0,.96,0),(1.6,.10,1.6),'rust',m=1.)
    for a in(-1,1): m.strip(curve([[a*1.45,.3,0],[a*1.6,2.0,0],[a*1.25,3.7,0],[a*.5,4.5,0]],8),np.linspace(.24,.17,8),'bone',8,m=1.4); m.strip([[a*.95,.9,.0],[a*.95,3.9,0]],.09,'iron',8,m=1.)
    m.box((0,4.05,0),(2.5,.55,1.0),'iron',m=1.4); m.lathe([(.5,4.3),(.5,4.75),(.3,4.95),(0,4.98)],'rust',sides=10,m=1.); eye(m,(0,4.05,.53),.2); eye(m,(0,.62,1.18),.18,RX(-.08)); pipe(m,[[-.5,4.6,0],[-1.5,4.6,-.8],[-1.75,2.4,-1.4],[-1.5,.4,-1.5]],.10)
    s=M(); s.lathe([(.30,3.95),(.30,2.6)][::-1],'iron',sides=10,m=1.); s.box((0,2.42,0),(2.1,.42,1.5),'rust',m=1.2); s.box((0,2.16,0),(1.5,.14,1.3),'iron',m=1.); s.box((0,2.43,.77),(1.2,.06,.03),'crystal',e=1.6); return {'press':m,'press_move':s}
def refinery():
    m=M(); slab(m,3.8)
    for p,r,h in(((-.85,0,.5),.82,2.9),((.95,0,-.45),.70,3.7)):
        p=np.array(p); m.lathe([(r*.9,.3),(r,.5),(r,h*.35)],'iron',p,12,m=1.4); m.lathe([(r*.97,h*.35),(r*.97,h*.75)],'crystal',p,12,m=1.6,e=.95,tint=(.55,1.2,.85) if r<.8 else (1,.8,.7)); m.lathe([(r,h*.75),(r,h*.9),(r*.55,h*1.02),(.16,h*1.06),(.16,h*1.25),(0,h*1.26)],'rust',p,12,m=1.4); ribs(m,p+[0,.3,0],r*1.02,h*.86,5,th=.08,a0=.3,top=.5)
        for q in(.35,.75): m.lathe([(r*1.0,h*q-.06),(r*1.07,h*q),(r*1.0,h*q+.06)],'iron',p,12,m=1.)
    pipe(m,[[-.85,3.6,.5],[-.6,4.3,.4],[.5,4.7,-.2],[.95,4.5,-.45]],.11); pipe(m,[[-.2,1.0,.8],[.6,.9,1.2],[1.3,.8,.9],[1.2,.7,.2]],.11); pipe(m,[[.4,1.8,-1.0],[-.6,1.7,-1.5],[-1.2,1.2,-1.2],[-1.0,.8,-.3]],.09); m.box((1.0,.85,1.15),(1.1,1.1,.6),'iron',m=1.2); eye(m,(1.0,.95,1.46),.2); return {'refinery':m}
def assembler():
    m=M(); slab(m,5.7,.3); m.lathe([(2.1,.33),(2.1,.95),(1.95,1.05),(0,1.05)],'iron',sides=16,m=1.6); m.lathe([(1.5,1.06),(1.42,1.10),(0,1.10)],'rust',sides=16,m=1.4); m.lathe([(1.0,1.115),(.86,1.115)],'crystal',sides=16,m=1.,e=1.5); ribs(m,np.array([0,.3,0]),2.55,4.4,6,th=.17,a0=PI/6,top=.30); m.lathe([(.75,4.35),(.85,4.6),(.6,5.0),(0,5.1)],'iron',sides=10,m=1.4); lantern(m,(0,4.3,0),1.3,.3,pw=1.)
    for a in(-1,1): m.box((a*2.35,.75,-1.9),(.9,.9,1.2),'iron',m=1.2); eye(m,(a*2.35,.8,-1.28),.2); m.lathe([(.42,.33),(.42,1.0),(.30,1.15),(0,1.15)],'rust',(a*1.65,0,1.65),9,m=1.)
    bolts(m,(0,0,0),1.78,12,1.05); o={'assembler':m}
    for n,a in(('arm1',-1),('arm2',1)):
        s=M(); s.lathe([(.26,-.05),(.26,.35),(0,.42)],'iron',sides=9,m=1.); s.strip(curve([[0,.3,0],[-a*.1,1.5,-.15],[-a*.55,2.1,-.65],[-a*1.05,1.7,-1.1]],8),np.linspace(.16,.08,8),'bone',7,m=1.); s.lathe([(.14,-.12),(.17,0),(.14,.12)],'iron',(-a*.55,2.1,-.65),8,m=.6); s.strip([[-a*1.05,1.75,-1.1],[-a*1.1,1.15,-1.15]],[.09,.03],'iron',6,m=.6); s.lathe([(.05,0),(.09,.05),(0,.1)],'crystal',(-a*1.1,1.08,-1.15),6,m=.4,e=2.6); o['assembler_'+n]=s
    return o
def generator():
    m=M(); slab(m,3.8); 
    for s in(-1,1): m.box((s*1.35,1.05,0),(.5,1.5,1.9),'iron',m=1.4,taper=.9); m.lathe([(.55,-.0),(.55,.12),(.3,.18),(0,.18)],'rust',sides=12,m=1.) if 0 else None; m.strip(curve([[s*1.5,.3,-1.3],[s*1.75,2.2,-.9],[s*1.3,3.6,-.2],[s*.4,4.1,0]],8),np.linspace(.2,.10,8),'bone',7,m=1.4); m.strip(curve([[s*1.5,.3,1.3],[s*1.75,2.2,.9],[s*1.3,3.6,.2],[s*.4,4.1,0]],8),np.linspace(.2,.10,8),'bone',7,m=1.4)
    m.lathe([(.5,3.9),(.6,4.15),(.35,4.5),(.1,4.9),(0,5.3)],'iron',sides=8,m=1.2,flat=True); m.box((0,.55,0),(2.2,.5,2.4),'iron',m=1.4); eye(m,(1.62,1.1,0),.3,RY(PI/2)); eye(m,(-1.62,1.1,0),.3,RY(-PI/2)); pipe(m,[[1.3,1.7,-.5],[1.0,2.6,-1.5],[-.6,2.6,-1.6],[-1.3,1.7,-.6]],.10)
    s=M(); a=np.linspace(0,2*PI,17)
    s.strip(np.stack([np.zeros(17),np.sin(a)*1.05,np.cos(a)*1.05],1),.16,'rust',6,m=1.,cap=False); s.strip([[-1.2,0,0],[1.2,0,0]],.12,'iron',8,m=1.); s.lathe([(0,-.42),(.36,-.1),(.36,.1),(0,.42)],'crystal',sides=8,m=1.,e=2.6,flat=True)
    for k in range(6): b=k*PI/3; s.strip([[0,np.sin(b)*.3,np.cos(b)*.3],[0,np.sin(b)*1.0,np.cos(b)*1.0]],[.10,.07],'bone',6,m=.8)
    return {'generator':m,'generator_spin':s} # rotor centre at y=2.15
def pole():
    m=M(); m.lathe([(.42,0),(.42,.22),(.24,.32),(0,.32)],'block',sides=8,m=1.4,flat=True); m.strip([[0,.2,0],[.02,3.2,0],[0,6.2,0]],[.15,.12,.08],'bone',8,m=1.4); m.strip(curve([[-.95,5.9,0],[-.5,6.25,0],[0,6.05,0],[.5,6.25,0],[.95,5.9,0]],11),[.04,.05,.06,.07,.08,.09,.08,.07,.06,.05,.04],'iron',6,m=.8); [m.lathe([(.05,0),(.10,.08),(.05,.2),(.09,.28),(0,.34)],'plaster',(x,5.9 if abs(x)>.6 else 6.1,0),7,m=.6) for x in(-.92,0,.92)]; m.lathe([(0,0),(.10,.12),(0,.30)],'crystal',(0,4.7,.16),6,m=.6,e=1.6,flat=True); m.solid_box((0,3,0),(.4,6,.4)); return {'pole':m}
def pylon():
    m=M(); m.lathe([(.95,0),(.95,.35),(.6,.5),(0,.5)],'block',sides=8,m=1.6,flat=True)
    for k in range(3): a=k*2*PI/3; q=np.array([np.sin(a),0,np.cos(a)]); m.strip(curve([q*.75+[0,.3,0],q*.55+[0,4.,0],q*.28+[0,7.6,0],q*.5+[0,9.6,0],q*.95+[0,10.4,0]],11),np.linspace(.17,.05,11),'bone',7,m=1.4)
    for y,r in((2.6,.66),(5.4,.48)): m.lathe([(r,y-.07),(r+.05,y),(r,y+.07)],'iron',sides=9,m=1.)
    m.lathe([(0,8.5),(.30,9.0),(.26,9.5),(0,10.1)],'crystal',sides=7,m=1.4,e=2.4,flat=True); a=np.linspace(0,2*PI,15); m.strip(np.stack([np.sin(a)*.62,np.full(15,9.2),np.cos(a)*.62],1),.07,'rust',6,m=1.,cap=False); return {'pylon':m}
def storage():
    m=M(); slab(m,3.8); m.box((0,1.35,0),(3.1,2.1,3.1),'iron',m=1.8,taper=.94); m.box((0,2.5,0),(3.25,.24,3.25),'rust',m=1.4); 
    for a in(-1,1):
        for b in(-1,1): m.strip(curve([[a*1.65,.25,b*1.65],[a*1.72,1.6,b*1.72],[a*1.2,2.9,b*1.2],[a*.4,3.4,b*.4]],8),np.linspace(.17,.08,8),'bone',7,m=1.4)
    for k in range(4): R=RY(k*PI/2); m.box(R@np.array([0,1.35,1.52]),(1.4,1.2,.10),'deck',R=R,m=1.2); m.box(R@np.array([0,1.35,1.60]),(.34,.34,.06),'crystal',R=R@RZ(PI/4),m=1.,e=1.6)
    m.lathe([(.6,2.6),(.5,2.9),(.3,3.35),(0,3.4)],'iron',sides=8,m=1.); return {'storage':m}
def turret():
    m=M(); m.lathe([(.85,0),(.85,.25),(.55,.45),(.42,1.35),(.6,1.5),(0,1.52)],'iron',sides=8,m=1.4,flat=True); ribs(m,np.array([0,.1,0]),.72,1.4,4,th=.09,a0=PI/4,top=.55)
    s=M(); s.box((0,.30,-.1),(.72,.52,1.0),'iron',m=1.,taper=.85); s.strip(curve([[-.42,.2,-.5],[-.6,.6,-.1],[-.35,.85,.5]],7),np.linspace(.09,.04,7),'bone',6,m=.8); s.strip(curve([[.42,.2,-.5],[.6,.6,-.1],[.35,.85,.5]],7),np.linspace(.09,.04,7),'bone',6,m=.8)
    for x in(-.16,.16): s.strip([[x,.32,.3],[x,.32,1.7]],[.10,.075],'rust',8,m=.8); s.lathe([(.11,-.05),(.11,.05)],'iron',(x,.32,1.6),8,m=.6)
    eye(s,(0,.36,.42),.12,e=3.); s.lathe([(.22,0),(.26,.1),(.1,.35),(0,.36)],'crystal',(0,.55,-.3),6,m=.8,e=1.6,flat=True); return {'turret':m,'turret_head':s} # head sits at y=1.52
def depot(): # the hearth of the Order: central store and core of the raids
    m=M(); m.lathe([(5.0,-1.2),(5.0,.35),(4.6,.45),(4.6,.75),(4.1,.85),(0,.85)],'block',sides=8,m=2.6,flat=True,a0=PI/8); m.lathe([(2.6,.85),(2.4,1.6),(1.9,2.0),(1.8,3.2),(0,3.2)],'iron',sides=12,m=2.)
    m.lathe([(0,3.0),(1.0,3.7),(1.25,5.0),(.8,6.6),(0,8.0)],'crystal',sides=9,m=3.,e=2.4,flat=True); ribs(m,np.array([0,.8,0]),3.4,8.2,8,th=.30,a0=PI/8,top=.30)
    for y,r in((3.4,3.42),(6.0,2.95)): a=np.linspace(0,2*PI,25); m.strip(np.stack([np.sin(a)*r,np.full(25,y),np.cos(a)*r],1),.11,'rust',6,m=1.4,cap=False)
    m.lathe([(1.1,8.9),(1.25,9.2),(.7,9.9),(.16,11.6),(0,11.8)],'iron',sides=8,m=1.6,flat=True)
    for k in range(4): R=RY(k*PI/2+PI/4*0); m.box(R@np.array([0,1.15,4.0]),(2.2,.62,1.4),'iron',R=R,m=1.4); m.quad(*[R@np.array(p,float) for p in((-.8,1.48,3.5),(-.8,1.48,4.5),(.8,1.48,4.5),(.8,1.48,3.5))],'leather',m=1.,tint=(.5,.45,.45)); m.box(R@np.array([0,1.25,4.72]),(1.3,.16,.05),'crystal',R=R,e=1.8)
    m.lights.append((np.array([0,5.2,0]),HOT*16,26.)); return {'depot':m}
def chest():
    m=M(); m.box((0,.30,0),(1.15,.60,.74),'deck',m=1.1,taper=1.03); 
    for x in(-.5,0,.5): m.box((x,.30,0),(.10,.63,.79),'iron',m=.8)
    m.box((0,.60,0),(1.22,.07,.80),'iron',m=.8); [m.lathe([(.09,0),(.06,.05),(0,.06)],'bone',(a*.55,0,b*.35),6,m=.5) for a in(-1,1) for b in(-1,1)]
    s=M(); t=np.linspace(0,PI,8); P=np.stack([np.zeros(8),np.sin(t)*.34,np.cos(t)*.38],1)
    for i in range(7): a,b=P[i],P[i+1]; s.quad((-.57,a[1],a[2]),(.57,a[1],a[2]),(.57,b[1],b[2]),(-.57,b[1],b[2]),'deck',m=1.1)
    for x in(-.57,.57):
        V=np.vstack([[x,0,0],np.stack([np.full(8,x),P[:,1],P[:,2]],1)]); F=np.array([[0,1+k,2+k] for k in range(7)]); F=F if x<0 else F[:,[0,2,1]]; s.raw(V,np.broadcast_to([np.sign(x),0,0.],V.shape),V[:,1:],F,'deck')
    for x in(-.5,0,.5): s.strip(np.stack([np.full(8,x),P[:,1]*1.04,P[:,2]*1.04],1),.05,'iron',4,m=.8,rz=.03)
    s.box((0,.02,.40),(.22,.26,.08),'iron',m=.6); s.lathe([(0,-.07),(.06,0),(0,.07)],'crystal',(0,.03,.45),6,m=.4,e=2.4,flat=True)
    for p in s.p: p[0]=p[0]+[0,0,.38] # hinge at the back edge
    return {'chest':m,'chest_lid':s} # lid at y=.63, z=-.38
def altar(): # the call: small bone shrine used by the map lamps' keepers
    m=M(); ribs(m,np.array([0,0,0]),1.2,3.2,5,th=.12,top=.2); return {'shrine':m}
def bake(n,m):
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
    q=m.soup(); V,N,U,L,T,E,F=q; g=2.*max(2.,np.abs(V[:,[0,2]]).max()); GV=np.array([[-g,-.02,-g],[g,-.02,-g],[g,-.02,g],[-g,-.02,g]]); SC=rs.EmbreeScene(); TriangleMesh(SC,np.vstack([V,GV]).astype(np.float32),np.vstack([F,np.array([[0,1,2],[0,2,3]])+len(V)]).astype(np.int32)); r=np.random.RandomState(1); s=np.zeros(len(V))
    for k in range(32): s+=np.asarray(SC.run((V+N*.03).astype(np.float32),n_(N*1.02+n_(r.normal(size=N.shape))).astype(np.float32),dists=np.full(len(V),1.6 if k%2 else .7,np.float32),query='OCCLUDED'))!=-1
    A=np.clip(1-s/32*.95,.08,1); lt=np.zeros((len(V),3)); gl=(E>1.01)&(L==IX['crystal']) # ember glass lights the iron around it
    if gl.any():
        for p in V[gl][::max(1,gl.sum()//24)]: d=p-V; q2=(d**2).sum(1)+.05; lt+=((np.clip((N*d).sum(1)/np.sqrt(q2)*.8+.2,0,1)/(1+q2*2.2))[:,None]*HOT*1.6)*24/min(24,gl.sum())*.12
    dump.write(O+n+'.bin',q,A,lt); return len(F)
if __name__=='__main__':
    t0=time.time(); tot={}
    for f in(conveyor,turn,splitter,miner,smelter,press,refinery,assembler,generator,pole,pylon,storage,turret,depot,chest):
        for n,m in f().items(): tot[n]=bake(n,m)
    print(tot,'%.1fs'%(time.time()-t0))
