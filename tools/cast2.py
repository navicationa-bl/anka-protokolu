"""Story characters, townsfolk and enemies: built from the hero builders, then re-dressed (hair, cloth, ears, crystals)."""
import sys, heroes
from heroes import *
from common import *
BIG=lambda t:t if isinstance(t,np.ndarray) else np.asarray(t).astype(float)/255.
def tx(s,k): t=s.tex[k]; return np.asarray(t).astype(float)/255. if isinstance(t,Image.Image) else np.array(t,float)
def re(s,keys,stops,gamma=1.,keep=0.):
    for k in keys.split():
        if k in s.tex: a=tx(s,k); r=ramp(a,stops,gamma); r[...,:3]=r[...,:3]*(1-keep)+a[...,:3]*keep; s.tex[k]=r
def hair(s,c,seed=1,**kw):
    for k in('Hair1','Hair2'):
        if k in s.tex: s.tex[k]=hair_tex(*c,seed=seed,**kw)
    if 'HairBack' in s.tex: b=tx(s,'HairBack'); b[...,:3]=hexc(c[0])*.35+hexc(c[1])*.6; s.tex['HairBack']=b
def drop(s,mats='',springs=(),where='hf'):
    ms=mats.split()
    if 'h' in where: s.hd[:]=[p for p in s.hd if p.mat not in ms]
    if 'f' in where: s.fur[:]=[p for p in s.fur if p.mat not in ms]
    s.springs[:]=[q for q in s.springs if not q['j'][0].startswith(tuple(springs))] if springs else s.springs
def dropo(s,mats): s.o[:]=[p for p in s.o if p.mat not in mats.split()]
def skin(s,mul=(1,1,1),ash=0.,ashc='#8b8490',body=True):
    for k in(['Face']+(['Body'] if body else[])):
        a=tx(s,k); sk=(a[...,0]>a[...,2]+.02)&(a[...,0]>.45); m=ndi.gaussian_filter(sk.astype(float),1.5)[...,None]; l=lum(a)[...,None]; t=a[...,:3]*np.array(mul); t=t*(1-ash)+hexc(ashc)*(.35+.85*l)*ash; a[...,:3]=a[...,:3]*(1-m)+t*m; s.tex[k]=a
def veins(s,col='#ff5a1e',amt=1.,seed=3,where=lambda x,y:np.ones_like(x),keys=('Face',),th=.012,f=9):
    """glowing cracks painted into skin / cloth, also written to the glow channel"""
    for k in keys:
        a=tx(s,k); h,w=a.shape[:2]; yy,xx=np.mgrid[0:h,0:w]/np.array([h,w],float)[:,None,None]; n=fbm((h,w),f,4,seed); c=np.exp(-(np.abs(n-.5)/th)**2)*where(xx,yy)*amt; a[...,:3]=a[...,:3]*(1-c[...,None])+hexc(col)*c[...,None]; s.tex[k]=a
        m=s.msk.get(k); m=np.zeros((h,w,3)) if m is None else np.array(Image.fromarray((np.clip(m,0,1)*255).astype(np.uint8)).resize((w,h)))/255.; m[...,1]=np.clip(m[...,1]+c,0,1); s.msk[k]=m
def kor(s,spots,seed=1,where='o',mat=None):
    mat=mat or getattr(s,'gm','Gem'); r=np.random.RandomState(seed); H=s.h
    for j,o,n,L,sp,up in spots:
        c=s.P[j]+np.array(o)*H
        for i in range(n): d=np.array(up,float)+r.uniform(-.75,.75,3); s.add(crystal(c+r.uniform(-sp,sp,3)*H,d/np.linalg.norm(d),L*H*r.uniform(.45,1.1),L*H*r.uniform(.11,.19),j,mat,seed=i+seed),where)
def gemtex(s,a='#5a0a06',b='#ff7a28',g=.42):
    k=getattr(s,'gm','Gem'); v,u=np.mgrid[0:512,0:512]/512.; n=fbm((512,512),7,4,9); f=np.abs(((u*5+n*.6)%1)-.5)*2; t=np.clip(.10+.55*v+.35*(n-.5)+.45*ss(.86,1.,f),0,1); c=mix(np.broadcast_to(hexc(a),(512,512,3)),np.broadcast_to(hexc(b),(512,512,3)),t); c=mix(c,np.broadcast_to(hexc('#ffe2a8'),(512,512,3)),ss(.90,1.,f)*.8*v); s.tex[k]=c; m=np.zeros((512,512,3)); m[...,0]=.25; m[...,1]=np.clip((.12+.75*v*v+.5*ss(.9,1.,f))*g*2,0,1); s.msk[k]=m
def deadeyes(s): a=tx(s,'EyeWhite'); a[...,:3]=a[...,:3]*0+hexc('#1c0a0c'); s.tex['EyeWhite']=a
def eyes(s,col,glow=1.):
    a=tx(s,'EyeIris'); l=lum(a); a[...,:3]=ramp(a,[(0,'#120403'),(.45,col),(1,'#fff2d0')])[...,:3]; s.tex['EyeIris']=a; s.msk['EyeIris']=np.repeat(np.repeat((l>.18)[...,None]*np.array([0,glow,0.]),1,0),1,1)
# ------------------------------------------------------------------ story
def mina():
    s=heroes.lal(); s.name='mina'; hair(s,('#6d6468','#e6dcd8','#ff6a24'),seed=14,tipv=.80,shine=.6); s.tex['Fur']=hair_tex('#6d6468','#e2d8d4','#ff6a24',seed=18,tipv=.72,w=256,h=512); s.tex['EarIn']=hair_tex('#8d6a68','#f0dcd4','#b8a8a8',seed=19,w=256,h=512)
    b=tx(s,'FaceBrow'); b[...,:3]=hexc('#8a7c80'); s.tex['FaceBrow']=b; re(s,'Tops',[(0,'#3a3236'),(.10,'#8d8288'),(.35,'#d8cfcc'),(.7,'#f6efe8'),(1,'#ffffff')],.8,.12); re(s,'Shoes',[(0,'#2a2226'),(1,'#d8cfcc')]); skin(s,(.98,.95,.97),.28,'#d8ccd2'); eyes(s,'#ff5a1e',1.)
    veins(s,where=lambda x,y:np.exp(-(((x-.34)/.10)**2+((y-.62)/.16)**2)),seed=6); veins(s,keys=('Body',),amt=.8,seed=9,f=22,th=.010); a=tx(s,'Body'); m=s.msk['Body']; gemtex(s); s.tex['Cloth2']=fabric('#8d2a18',seed=2); s.tex['Leather']=fabric('#5a4a4c',seed=3)
    kor(s,[('L_Shoulder',(.07,.03,-.01),16,.17,.05,(.8,1,-.3)),('Head',(.07,.20,-.03),9,.10,.03,(.6,1,-.2)),('UpperChest',(.02,.06,-.10),14,.26,.07,(.3,.8,-1)),('L_UpperArm',(.10,.02,0),8,.10,.05,(.2,1,-.2))],4); return s
def suveyda():
    s=heroes.leyl(); s.name='suveyda'; hair(s,('#0a0a10','#1d1c28','#3a3550'),seed=24,tipv=.95,shine=1.0,streak=.5); s.tex['Fur']=hair_tex('#0a0a10','#1d1c28','#3a3550',seed=8,w=256,h=512); s.tex['Orn']=feather_tex('#08080d','#1c1a28','#4a4468',5); s.tex['Horn']=metal('#e2b45a',seed=2)[:512]; s.msk['Horn']=flat([1,.12,0])
    b=tx(s,'FaceBrow'); b[...,:3]=hexc('#17151e'); s.tex['FaceBrow']=b; re(s,'Tops',[(0,'#060609'),(.16,'#121019'),(.36,'#241a2c'),(.62,'#8a5a2c'),(.9,'#e2b45a'),(1,'#fff0c4')],1.,.06); re(s,'Body',[(0,'#08070c'),(.2,'#121019'),(.55,'#8d6a5a'),(1,'#ffeede')],1.,.55); re(s,'Shoes',[(0,'#060609'),(1,'#4a3a4c')]); eyes(s,'#e02a3a',.55)
    s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#14111c','#0a090e','#e2b45a',3,edge_w=.10); s.tex['Cloth3']=fabric('#0d0c14',seed=4); s.tex['Metal']=metal('#e2b45a'); gemtex(s,'#3a0510','#ff3a4a',.9)
    drop(s,'Horn'); C,R=skull(s); H=s.h; ct=C+np.array([0,.055,-.15])*H # candle rays behind the head: the last lamp
    for i in range(15): t=np.radians(-64+22*i); L=(.34 if i%2==0 else .235)*H; d=np.array([np.cos(t),np.sin(t),0]); s.add(crystal(ct+d*.135*H,d,L-.135*H,.0062*H,'Head','Horn',sides=4,seed=i),'h')
    A=np.radians(np.linspace(-66,246,46)); s.add(tube(np.stack([np.cos(A)*.150*H,np.sin(A)*.150*H,0*A],1)+ct,np.full(46,.0055*H),8,'Head','Horn',out=[0,0,1.]),'h')
    ex=s.P['UpperChest']; # long feather train
    s.tex['Cloth3'],s.msk['Cloth3']=cloth_trim('#0d0b13','#050508','#e2b45a',5,edge_w=.05); coat_tail(s,96,264,s.P['Spine'][1]+.05,.10,(.130,.105),(.40,.62),mat='Cloth3',name='Coat',nu=20,wave=.18,point=.16); return s
def aras():
    s=heroes.boran(); s.name='aras'; drop(s,'EarIn'); s.fur[:]=[]; hair(s,('#6a5a44','#d9c49a','#fff2cc'),seed=31,tipv=.9,shine=.7); b=tx(s,'FaceBrow'); b[...,:3]=hexc('#7a6240'); s.tex['FaceBrow']=b; s.hd[:]=[p for p in s.hd if p.mat not in('Fur','EarIn')]
    re(s,'Tops',[(0,'#16130f'),(.3,'#5a5348'),(.55,'#cfc6b4'),(1,'#fbf6ea')],.85); s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#ece4d4','#7c1019','#e2b45a',3,edge_w=.05); s.tex['Metal2']=plate_tex('#e8dcc0','#e2b45a',11); s.tex['Metal']=metal('#e2b45a'); s.tex['Orn']=metal('#e2b45a'); eyes(s,'#d8a03a',.25)
    s.tex['Cloth3'],s.msk['Cloth3']=cloth_trim('#7c1019','#3a060a','#e2b45a',7,edge_w=.05,pat=lambda u,v:filigree(u,v,2)*ss(.5,.8,v)); coat_tail(s,100,260,s.P['UpperChest'][1]+.05,.16,(.150,.12),(.42,.46),mat='Cloth3',name='Coat',nu=20,wave=.14); coat_tail(s,-24,24,s.P['Chest'][1]+.10,s.P['L_LowerLeg'][1]+.06,(.175,.150),(.17,.20),mat='Cloth3',name='Tab',nu=10,wave=.0); return s
def ferhun():
    s=heroes.boran(); s.name='ferhun'; s.fur[:]=[]; drop(s,'EarIn Fur'); hair(s,('#6b6a70','#c9c8cf','#f2f1f6'),seed=41,tipv=.9,shine=.4); b=tx(s,'FaceBrow'); b[...,:3]=hexc('#a8a6ae'); s.tex['FaceBrow']=b
    s.tex['Horn']=hair_tex('#1a1614','#4a4038','#8a7a66',seed=9,tipv=.8,streak=.7,w=256,h=512); s.msk['Horn']=flat([0,0,0]); H=s.h; o=SK(s)
    for x in(-1,1): horn(s,x,np.array([abs(o[0]+.070*H),o[1]+.160*H,o[2]+.0]),[[0,0,0],[.045*H,.055*H,-.03*H],[.10*H,.05*H,-.09*H],[.125*H,-.02*H,-.10*H],[.115*H,-.075*H,-.03*H]],.028*H,ridge=.16)
    re(s,'Tops',[(0,'#0a090b'),(.4,'#1d1a1e'),(.75,'#4a2320'),(1,'#a3856a')]); s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#1a171b','#4a0f0c','#8a7248',3,edge_w=.05); s.tex['Metal2']=plate_tex('#2c282c','#8a7248',12); s.tex['Metal']=metal('#8a7248'); eyes(s,'#a8402a',.2)
    s.tex['Cloth3'],s.msk['Cloth3']=cloth_trim('#141115','#2a0a08','#8a7248',7,edge_w=.04); cape(s,(.095,.08),(.235,.19),s.P['Neck'][1]+.03,s.P['UpperChest'][1]-.08,'Cloth3',a0=8,a1=352,flare=1.5,wave=.05); coat_tail(s,96,264,s.P['UpperChest'][1]+.0,.14,(.17,.13),(.38,.42),mat='Cloth3',name='Coat',nu=20,wave=.14); return s
def azra(): # snake-kin physician
    s=heroes.yaren(); s.name='azra'; drop(s,'EarIn'); s.fur[:]=[]; s.hd[:]=[p for p in s.hd if p.mat not in('Fur','EarIn','Orn')]; s.springs[:]=[q for q in s.springs if not q['j'][0].startswith(('Ear','L_Ear','R_Ear','Tail'))]
    hair(s,('#0d2a24','#1f5a4a','#8ad8a8'),seed=51,tipv=.9,shine=.9); longhair(s,n=22,length=.50,wave=.05,width=.055,seed=52,vary=.2,flare=.05); b=tx(s,'FaceBrow'); b[...,:3]=hexc('#17352c'); s.tex['FaceBrow']=b; eyes(s,'#d8c02a',.2)
    v,u=np.mgrid[0:512,0:256]/np.array([512.,256.])[:,None,None]; q=v*40; w=u*10+.5*(np.floor(q)%2); d=np.hypot((w%1-.5)*1.7,(q%1)-1); c=mix(np.broadcast_to(hexc('#0f2f28'),(512,256,3)),np.broadcast_to(hexc('#2f8a6a'),(512,256,3)),ss(1.0,.35,d)); c=mix(c,hexc('#e2d8a0')*(.75+.35*(q%1))[...,None],ss(.12,.08,abs(u-.5))); s.tex['Orn']=c; s.msk['Orn']=flat([.1,0,0])
    tail(s,length=1.35,r=.070,name='Tail',furry=False,mat='Orn',sides=14,rings=40,n=9,drop=.62,back=.42,up=.10,prof=lambda t:np.power(np.clip(1-t,0,1),.7)*.97+.03); re(s,'Tops',[(0,'#101a18'),(.5,'#2c5a4c'),(1,'#d8efe4')],1.,.2)
    s.tex['Cloth3'],s.msk['Cloth3']=cloth_trim('#f1efe8','#c8d2cc','#2f8a6a',7,edge_w=.03); coat_tail(s,40,320,s.P['Spine'][1]+.03,s.P['L_LowerLeg'][1]-.10,(.140,.110),(.23,.25),mat='Cloth3',name='Coat',nu=22,wave=.08); return s
# ------------------------------------------------------------------ enemies
def muhafiz(): # lamp-city guard: white plate, closed helm with one burning slit
    s=heroes.tomris(); s.name='muhafiz'; s.fur[:]=[]; s.springs[:]=[q for q in s.springs if q['j'][0].startswith(('Coat','Tab'))]; s.hd[:]=[]; H=s.h
    re(s,'Tops Body',[(0,'#0f0d10'),(.4,'#2a262a'),(.7,'#5a5250'),(1,'#a89c88')],1.); s.tex['Metal2']=plate_tex('#d9d0bc','#c79a48',11); s.tex['Metal']=metal('#c79a48'); s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#d8cfbe','#8a1a14','#c79a48',3,edge_w=.06); gemtex(s,'#7a2a06','#ffb04a'); s.tex['Leather']=fabric('#2a2220',seed=2)
    C,R=skull(s); c=C+np.array([0,.005,.0])*H; n=36; Y=np.array([-.150,-.128,-.085,-.030,.012,.055,.100,.135,.158,.166]); Rr=np.array([.040,.066,.090,.104,.110,.112,.101,.076,.042,.004]); ring=[]; a=np.linspace(0,2*np.pi,n+1)[:-1]
    for y,q in zip(Y,Rr): fr=np.clip(np.cos(a),0,1); bk=.046*fr**9*np.interp(y,[-.150,-.09,.0,.06,.12],[.55,1.,.62,.25,0]); ring.append(np.stack([np.sin(a)*q*.96,np.full(n,y)+.012*np.cos(a)*(y<-.1),np.cos(a)*q*1.10+bk-.006],1)*H+c)
    ring=np.array(ring); F=[]
    for i in range(len(Y)-1):
        for k in range(n): q=i*n+k; b=i*n+(k+1)%n; F+=[[q,b,b+n],[q,b+n,q+n]]
    VV=ring.reshape(-1,3); F=np.array(F); s.add(P1(VV,normals(VV,F),np.stack([np.tile(a/2/np.pi*4,len(Y)),np.repeat(np.linspace(.1,.9,len(Y)),n)],1),F,np.array([['Head']*4]*len(VV)),np.array([[1.,0,0,0]]*len(VV)),'Metal2'))
    fz=lambda x,y,z=0.:np.array([x,y,np.cos(np.arcsin(np.clip(x/.108,-1,1)))*.119+z])*H+c
    for x in(-1,1): s.add(tube(np.array([fz(q*x,.010+.16*q,.004+.020*(1-q/.085)**2) for q in(.010,.030,.052,.074,.090)]),np.array([.010,.0125,.0125,.010,.004])*H,6,'Head','Leather')); s.add(tube(np.array([fz(q*x,.010+.16*q,.013+.020*(1-q/.085)**2) for q in(.016,.034,.052,.070)]),np.array([.003,.0055,.0055,.002])*H,6,'Head','Gem'))
    s.add(tube(np.array([fz(0,-.145,-.035),fz(0,-.09,.034),fz(0,-.01,.024),fz(0,.06,.006),fz(0,.125,-.035),fz(0,.182,-.115),fz(0,.165,-.200),fz(0,.10,-.250)]),np.array([.004,.006,.007,.007,.009,.011,.009,.004])*H,8,'Head','Metal'))
    for y in(-.050,-.075,-.100): 
        for x in(-1,1): s.add(tube(np.array([fz(.020*x,y,.022),fz(.045*x,y+.006,.006),fz(.066*x,y+.014,-.004)]),np.array([.0022,.0032,.0015])*H,5,'Head','Leather'))
    for x in(-1,1):
        for k in range(3): b=c+np.array([x*.105,.05-.03*k,-.01-.02*k])*H; s.add(crystal(b,[x*.9,.75-.35*k,-.65],.115*H-.02*k,.012*H,'Head','Metal',sides=4,seed=k),'o')
    return s
def fenerci(): # lantern bearer: a coat, and a lamp where the face should be
    s=heroes.boran(); s.name='fenerci'; s.gm='Ribbon'; s.fur[:]=[]; s.hd[:]=[]; s.springs[:]=[q for q in s.springs if q['j'][0].startswith('Coat')]; H=s.h; re(s,'Tops',[(0,'#0c0a0c'),(.5,'#2a2226'),(1,'#6a5a50')]); re(s,'Shoes2',[(0,'#0a090a'),(1,'#3a3230')]); s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#2a1f22','#120d0e','#a8803a',3,edge_w=.04); s.tex['Metal2']=plate_tex('#3a3034','#a8803a',11); s.tex['Metal']=metal('#a8803a'); gemtex(s,'#c85a0a','#ffd27a',1.)
    re(s,'Body',[(0,'#0c0a0c'),(1,'#4a4040')]); C,R=skull(s); c=C+np.array([0,.02,0])*H; hexa=lambda r,y:np.array([[np.cos(t)*r,y,np.sin(t)*r] for t in np.radians(np.arange(6)*60+30)])*H+c
    s.add(tube(np.array([c+[0,-.105*H,0],c+[0,-.02*H,0],c+[0,.075*H,0]]),np.array([.055,.066,.045])*H,6,'Head','Ribbon')); s.add(tube(np.array([c+[0,-.150*H,0],c+[0,-.128*H,0],c+[0,-.108*H,0]]),np.array([.060,.120,.118])*H,6,'Head','Metal2')); s.add(tube(np.array([c+[0,.088*H,0],c+[0,.10*H,0],c+[0,.150*H,0],c+[0,.215*H,0]]),np.array([.128,.132,.060,.012])*H,6,'Head','Metal2'))
    for a,b in zip(hexa(.112,-.112),hexa(.118,.095)): s.add(tube(np.array([a,(a+b)/2,b]),[.0065*H]*3,6,'Head','Metal'))
    A=np.radians(np.linspace(0,360,20)); s.add(tube(np.stack([np.cos(A)*.030*H,np.sin(A)*.030*H+.245*H,0*A],1)+c,np.full(20,.006*H),6,'Head','Metal',out=[0,0,1.])); return s
def _echo(s,seed=1,arm='R',heavy=1.):
    skin(s,(.8,.8,.85),.85,'#7d7880'); deadeyes(s); eyes(s,'#ff5a1e',1.); veins(s,where=lambda x,y:np.exp(-(((x-(.66 if arm=='L' else .34))/.22)**2+((y-.60)/.30)**2)),seed=seed,amt=1.); veins(s,keys=('Body','Tops'),seed=seed+3,f=18,amt=.9,th=.008); gemtex(s,'#3a0503','#ff5a18',.42); x=1 if arm=='L' else -1; q=int(heavy*10)
    kor(s,[(arm+'_Shoulder',(.08*x,.03,-.01),q+4,.18*heavy,.05,(.8*x,1,-.3)),(arm+'_UpperArm',(.12*x,.02,0),q,.13*heavy,.06,(.2*x,1,-.2)),(arm+'_LowerArm',(.10*x,.01,0),q,.14*heavy,.05,(.5*x,.7,.3)),('Head',(.065*x,.17,.0),q-3,.12*heavy,.035,(.7*x,1,-.2)),('UpperChest',(.03*x,.05,-.10),q+2,.24*heavy,.07,(.2*x,.7,-1))],seed); return s
def yanki_er():
    s=heroes.lal(); s.name='yanki_er'; drop(s,'EarIn'); s.fur[:]=[]; s.hd[:]=[p for p in s.hd if p.mat not in('Fur','EarIn')]; s.springs[:]=[q for q in s.springs if not q['j'][0].startswith('Tail')]; hair(s,('#3a363c','#8a8690','#c8c4cc'),seed=61,shine=.1); re(s,'Tops',[(0,'#1a181b'),(.12,'#38343a'),(.5,'#5e5860'),(1,'#908a92')],.9); re(s,'Shoes',[(0,'#141214'),(1,'#4a464c')]); return _echo(s,5,'R')
def yanki_er2():
    s=heroes.boran(); s.name='yanki_er2'; s.gm='Ribbon'; s.fur[:]=[]; s.hd[:]=[p for p in s.hd if p.mat not in('Fur','EarIn','Orn')]; dropo(s,'Metal2 Metal Fur'); hair(s,('#2c2a30','#6a6670','#a8a4ac'),seed=62,shine=.1); re(s,'Tops',[(0,'#141214'),(.5,'#4a444a'),(1,'#807a82')]); re(s,'Shoes2 Shoes',[(0,'#100f11'),(1,'#4a464c')]); s.tex['Cloth2']=fabric('#2c282e',seed=3,var=.4); s.msk.pop('Cloth2',None); return _echo(s,8,'L')
def yanki_dokuyan():
    s=heroes.leyl(); s.name='yanki_dokuyan'; drop(s,'Horn Orn'); hair(s,('#4a444c','#b8b2bc','#ff6a3a'),seed=63,shine=.1,tipv=.85); re(s,'Tops',[(0,'#1c181e'),(.25,'#4a424c'),(.6,'#8d8490'),(1,'#d8d0d8')],.8); s.tex['Orn']=feather_tex('#2a262c','#6a646c','#a8a2aa',4); s.tex['Cloth2']=fabric('#3a343c',seed=3); s.msk.pop('Cloth2',None); _echo(s,11,'L',.8); C,R=skull(s); H=s.h
    for i in range(9): t=np.radians(10+20*i); d=np.array([np.cos(t),np.sin(t),-.1]); s.add(crystal(C+np.array([0,.04,-.15])*H+d*.16*H,d,.13*H*(1+.4*(i%2)),.017*H,'Head','Gem',seed=i),'o')
    return s
def yanki_dev():
    s=heroes.boran(); s.name='yanki_dev'; s.gm='Ribbon'; s.fur[:]=[]; s.hd[:]=[p for p in s.hd if p.mat not in('Fur','EarIn','Orn')]; hair(s,('#1c1a1e','#4a464c','#7a747c'),seed=64,shine=.1); re(s,'Tops',[(0,'#0e0c0e'),(.6,'#2c272b'),(1,'#5a5258')]); s.tex['Metal2']=plate_tex('#3c363a','#6a4a30',21,wear=.9); s.tex['Metal']=metal('#5a4636'); s.tex['Cloth2']=fabric('#2a1a18',seed=3,var=.5); s.msk.pop('Cloth2',None); _echo(s,15,'R',1.5); s.tex['Orn']=s.tex['Metal']; veins(s,keys=('Metal2',),seed=22,f=8,amt=1.,th=.014)
    kor(s,[('UpperChest',(0,.10,-.12),16,.38,.10,(0,.8,-1)),('L_Shoulder',(.10,.04,-.02),9,.24,.05,(.8,1,-.2)),('R_LowerArm',(-.12,.0,0),12,.24,.05,(-.6,.5,.2))],33); return s
# ------------------------------------------------------------------ townsfolk
def _town(fn,name,h,top,shoe=('#1a1512','#6a5642'),ears=True,fur=None,seed=1):
    s=getattr(heroes,fn)(); s.name=name; dropo(s,'Gem Metal'); hair(s,h,seed=seed,tipv=.95); re(s,'Tops',top,.9); re(s,'Shoes Shoes2',[(0,shoe[0]),(1,shoe[1])]); s.tex['Leather']=fabric('#3a2a1e',seed=2)
    if fur: s.tex['Fur']=hair_tex(*fur,seed=seed+3,w=256,h=512)
    if not ears: s.fur[:]=[]; s.hd[:]=[p for p in s.hd if p.mat not in('Fur','EarIn')]; s.springs[:]=[q for q in s.springs if not q['j'][0].startswith(('Tail','Ear'))]
    b=tx(s,'FaceBrow'); b[...,:3]=hexc(h[0]); s.tex['FaceBrow']=b; return s
def halk1(): return _town('lal','halk1',('#3a2416','#8a5a34','#c89a68'),[(0,'#17120f'),(.15,'#4a3626'),(.5,'#8a6a48'),(1,'#d8c4a0')],fur=('#3a2416','#8a5a34','#e8d8c0'),seed=71)
def halk2(): s=_town('sera','halk2',('#2a2a30','#6a6a78','#b0b0c0'),[(0,'#14161c'),(.4,'#3a4456'),(.75,'#8a94a4'),(1,'#d8dce4')],ears=False,seed=72); s.hd[:]=[p for p in s.hd if p.mat not in('Horn','Orn')]; return s
def halk3(): s=_town('boran','halk3',('#1a1412','#4a3626','#7a5a40'),[(0,'#12100e'),(.5,'#4a4034'),(1,'#8a7c68')],ears=True,fur=('#1a1412','#4a3626','#a08868'),seed=73); dropo(s,'Metal2 Metal'); return s
def halk4(): s=_town('nihan','halk4',('#4a4a52','#a8a8b4','#e8e8f0'),[(0,'#141a18'),(.4,'#2c4a42'),(.75,'#6a8a7a'),(1,'#c8d8cc')],fur=('#5a5a64','#b8b8c4','#ffffff'),seed=74); return s
if __name__=='__main__':
    import traceback
    for n in sys.argv[1:]:
        try: globals()[n]().save()
        except Exception: traceback.print_exc(limit=-3)
