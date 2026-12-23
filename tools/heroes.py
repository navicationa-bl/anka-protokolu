from common import *
def lal():
    """Lâl: wolf-kin, dirge singer of the Order of Last Breath. Mourning coat, ember veins, bell choker."""
    s=Hero('lal','AvatarSample_D_Darkness',h=1.0,shoulder=1.05); D='AvatarSample_D_Darkness'
    def mark(a): # ember cracks creeping over the left cheek
        yy,xx=np.mgrid[0:1024,0:1024]/1024.; n=fbm((1024,1024),10,4,3); c=np.abs(n-.5)<.010; m=np.exp(-(((xx-.70)/.075)**2+((yy-.66)/.10)**2)*1.2)>.30; k=ndi.gaussian_filter((c&m).astype(float),1.0); a[...,:3]=a[...,:3]*(1-.0)+0; q=np.clip(k*1.7,0,1)[...,None]; a[...,:3]=a[...,:3]*(1-q)+hexc('#ff6a22')*q; s.fm=q; return a
    face(s,'Shino',iris=('#3a0f10','#c8371a','#ffc45a'),skin='#fbeae2',brow='#241a22',mark=mark); s.msk['Face'][...,:]=0; ms=np.zeros((1024,1024,3)); ms[...,2]=1; ms[...,1]=s.fm[...,0]*.9; s.msk['Face']=ms
    s.tex['Hair1']=hair_tex('#0d0b10','#241f2a','#d2431a',seed=4,tipv=.95,shine=.9); s.tex['Hair2']=hair_tex('#5a1512','#c23c18','#ffa040',seed=5,tipv=.7)
    cap(s,D,'#141116'); front(s,'Shino',('Hair1',))
    longhair(s,n=28,length=.66,wave=.030,width=.055,seed=3,vary=.24,flare=.07)
    s.tex['Fur']=hair_tex('#141116','#2a242e','#d8491a',seed=8,tipv=.80,streak=.5,w=256,h=512); s.tex['EarIn']=hair_tex('#8d5a58','#e8c4b4','#2a242c',seed=9,streak=.35,tipv=.85,w=256,h=512)
    fur_ears(s,'wolf'); tail(s,length=.92,r=.088)
    body(s,'AvatarSample_D_Darkness','AvatarSample_D_Darkness',skirt=1.22,chest=1.0)
    # coat: deep black wool, ember piping along every edge
    a=arr(s.m(D).tex('Tops')); l=lum(a); P,N,mk=posmap([s.tops],1024); up=lambda x:ndi.zoom(x,(2,2)+(1,)*(x.ndim-2),order=1); Y=up(P[...,1]); a[...,:3]=np.clip(hexc('#17141b')*(.55+2.6*l[...,None])+np.clip(l-.45,0,1)[...,None]*1.3,0,1); al=a[...,3]; e=edge(al,5,13); e2=edge(al,20,23); a=over(a,'#8f2415',ss(.86,.70,Y)*.35*ss(.02,.2,l+.1)); a=over(a,'#c9a25e',e*(Y<1.18)); a=over(a,'#7a5a34',e2*(Y<1.18)*.8); s.tex['Tops']=a; m=np.zeros((2048,2048,3)); m[...,0]=np.maximum(e*(Y<1.18),ss(.55,.8,l)*.8); s.msk['Tops']=m
    b=arr(s.m(D).tex('Body')); P,N,mk=posmap([s.body],1024); Y=up(P[...,1]); X=up(P[...,0]); Z=up(P[...,2]); leg=(Y<s.P['Hips'][1]-.05)&(abs(X)<.3); b[...,:3]=np.where(leg[...,None],hexc('#1d1920')*(.75+.5*fbm((2048,2048),30,3,2)[...,None]),b[...,:3]*np.array([1.0,.965,.95])); ln=leg*np.exp(-((abs(X)-abs(np.interp(Y,[0,.6,1],[.075,.095,.13])))/.0022)**2); b=over(b,'#c03a16',ln*(Z<.03)); s.tex['Body']=b; m=flat([0,0,1.],2048); m[leg]=[0,0,0]; m[...,1]=ln*(Z<.03)*.8; s.msk['Body']=m
    s.tex['Shoes']=tint(arr(s.m(D).tex('Shoes')),'#0d0b0f','#8a7a80',1.2); s.tex['Leather']=fabric('#2a1c1a',seed=2,var=.25,f=60); s.tex['Metal']=metal('#c7a35c'); s.msk['Metal']=flat([1,0,0]); s.tex['Metal2']=metal('#9ba0ad',seed=3); s.msk['Metal2']=flat([1,0,0]); s.tex['Gem']=gem('#5a0a06','#ff7a28'); s.msk['Gem']=flat([.4,.85,0]); s.tex['Cloth2']=fabric('#6d1a14',seed=5)
    # choker with a small bell, belt with pouch, thigh straps, crystals growing from the collar bone
    ny=s.P['Neck'][1]+.028; c=np.array([0,ny,s.P['Neck'][2]]); R=section([s.body],1,ny-.012,ny+.012,c,n=32,sel=lambda p:abs(p.V[:,0])<.09); s.add(band(R,1,c,ny-.009,ny+.009,.003,.003,'Neck','Leather')); fz=c[2]+R[8]+.012; s.add(tube([[0,ny-.004,fz],[0,ny-.012,fz+.003],[0,ny-.024,fz+.004],[0,ny-.030,fz+.004]],[.004,.0095,.012,.0135],12,'Neck','Metal')); s.add(tube([[0,ny-.026,fz+.004],[0,ny-.036,fz+.004]],[.004,.0045],8,'Neck','Metal2'))
    wy=s.P['Spine'][1]+.045; p,R,c=belt(s,wy,.036,.004,.006); s.add(boxy([0,wy,c[2]+R[12]+.012],[.052,.044,.010],None,'Spine','Metal')); p,R,c=belt(s,wy-.075,.022,.010,.005,slant=lambda a:.030*np.cos(a)); s.add(boxy([.135,wy-.075,c[2]-.02],[.030,.075,.060],rot('z',-8),'Hips','Leather')); s.add(boxy([.150,wy-.062,c[2]-.02],[.008,.020,.030],rot('z',-8),'Hips','Metal'))
    for sd in'LR': limb(s,sd+'_UpperLeg',sd+'_LowerLeg',.42,.018)
    limb(s,'L_UpperLeg','L_LowerLeg',.50,.012,mat='Metal')
    r=np.random.RandomState(2)
    for i in range(9): q=s.P['L_Shoulder']+np.array([.050+.055*r.rand(),.030+.012*r.rand(),.030-.05*r.rand()]); s.add(crystal(q,[.25+r.uniform(-.4,.5),1,r.uniform(-.5,.5)],r.uniform(.022,.060),r.uniform(.005,.009),'L_Shoulder',seed=i))
    return s

def nihan():
    """Nihan: fox-kin mirror thief. Crimson brocade dress, open haori, three tails."""
    B='Darkness_Shibu'; s=Hero('nihan',B,h=1.03,leg=1.06,shoulder=1.03,head=.93)
    def mark(a):
        yy,xx=np.mgrid[0:1024,0:1024]/1024.; k=np.zeros((1024,1024))
        for sx in(-1,1):
            for dy in(0,.035): k=np.maximum(k,ss(.0085,.004,abs((yy-(.655+dy))-(abs(xx-.5)-.24)*.30))*ss(.0,.02,abs(xx-.5)-.195)*ss(.0,.03,.285-abs(xx-.5))*(np.sign(xx-.5)==sx))
        a[...,:3]=a[...,:3]*(1-k[...,None]*.85)+hexc('#c22a2a')*k[...,None]*.85; return a
    face(s,B,iris=('#3b1a05','#e08a1c','#ffe28a'),skin='#fde9dd',brow='#5a2412',mark=mark)
    s.tex['Hair1']=hair_tex('#5e1f0c','#c4531c','#f6c98a',seed=14,tipv=.93,shine=.7); s.tex['Hair2']=hair_tex('#8a2010','#d8431c','#ffd9a0',seed=15); cap(s,B,'#7c2c10'); front(s,B,('Hair1',),vs=.85)
    longhair(s,n=24,length=.50,wave=.045,width=.056,seed=23,vary=.25,flare=.09)
    s.tex['Fur']=hair_tex('#8e3413','#d0652a','#fff1e2',seed=18,tipv=.74,streak=.4,w=256,h=512); s.tex['EarIn']=hair_tex('#a86a56','#fff0e2','#3a1a14',seed=19,streak=.3,tipv=.88,w=256,h=512); s.tex['Orn']=metal('#d9a94a'); s.msk['Orn']=flat([1,0,0]); s.tex['Horn']=metal('#d9a94a'); s.msk['Horn']=flat([1,0,0])
    fur_ears(s,'fox')
    for i,(y,l) in enumerate(((0,8),(-34,0),(34,0))): tail(s,length=.80 if i else .92,r=.070 if i else .080,name='Tail'+'ABC'[i],yaw=y,lift=l,layers=10,sides=12,rings=20,n=6)
    body(s,B,B,skirt=1.12); s.sleeves=None
    a=arr(s.m(B).tex('Tops')); l=lum(a); red=np.clip((a[...,0]-np.maximum(a[...,1],a[...,2]))*4,0,1); P,N,_=upmaps(s,s.tops); Y=P[...,1]; X=P[...,0]; hy=s.P['Hips'][1]; al=a[...,3]; n=fbm((2048,2048),6,5,4); base=np.where((Y>s.P['Spine'][1]+.06)[...,None],hexc('#241016'),mix(np.broadcast_to(hexc('#8c1420'),a.shape[:2]+(3,)),np.broadcast_to(hexc('#1c0d14'),a.shape[:2]+(3,)),ss(hy-.10,hy-.36,Y))); f=np.clip(.50+1.5*np.clip(l,0,.75),0,1.5); arm=abs(X)>s.P['L_UpperArm'][0]*1.1; base=np.where(arm[...,None],mix(np.broadcast_to(hexc('#a31b22'),a.shape[:2]+(3,)),np.broadcast_to(hexc('#2a0d14'),a.shape[:2]+(3,)),ss(s.P['L_LowerArm'][0]-.02,s.P['L_Hand'][0],abs(X))),base); a[...,:3]=np.clip(base*f[...,None],0,1); fl=red*(~arm)*ss(.03,.12,l+.05); gold=hexc('#e0b050'); a=over(a,gold,np.clip(fl,0,1)*.9*(Y<hy+.02)); q=ndi.gaussian_filter(np.clip(fl,0,1)*(Y<hy+.02),.8); orn=(Y>s.P['Spine'][1]+.08)&~arm; ac=np.arctan2(X,P[...,2]-s.P['Chest'][2]); g2=filigree((ac/np.pi*1.0+.5)%1,np.clip((s.P['Neck'][1]+.05-Y)/.42,0,1),6)*orn*ss(1.75,1.55,abs(ac)); g2=np.maximum(g2,orn*lines(abs(ac)-1.68,.02)); a=over(a,gold,g2*.85); m=np.zeros((2048,2048,3)); m[...,0]=np.maximum(q*.9,g2*.8); al2=np.where(al>.35,1.,0.); a[...,3]=al2; s.tex['Tops']=a; s.msk['Tops']=m
    skinbody(s,legs='#170f14',trim='#d9a94a',skin='#fde9dd',top=.06); s.tex['Shoes']=ramp(arr(s.m(B).tex('Shoes')),[(0,'#14090c'),(.5,'#5a1219'),(1,'#d9a94a')])
    swatches(s,'#dcae52','#8a8f9c','#1c1013','#7c1019','#1a1016',('#3b0a4a','#d56bff'),'#e8d8c0')
    s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#a51a22','#1d0c14','#dcae52',3,pat=lambda u,v:filigree(u,v,3)*ss(.35,.7,v))
    coat_tail(s,58,170,s.P['Spine'][1]+.03,s.P['L_LowerLeg'][1]-.05,(.150,.120),(.30,.33),name='CoatL',nu=14,wave=.14,point=.12); coat_tail(s,190,302,s.P['Spine'][1]+.03,s.P['L_LowerLeg'][1]-.05,(.150,.120),(.30,.33),name='CoatR',nu=14,wave=.14,point=.12)
    wy=s.P['Spine'][1]+.045; belt(s,wy,.075,.006,.008,mat='Cloth3'); belt(s,wy,.020,.015,.005,mat='Metal'); p,R,c=belt(s,wy+.033,.010,.013,.004,mat='Metal'); s.add(tube(np.array([[0,wy,c[2]+R[12]+.020],[0,wy,c[2]+R[12]+.034]]),[.024,.018],8,'Spine','Gem')); s.add(tube(np.array([[0,wy,c[2]+R[12]+.016],[0,wy,c[2]+R[12]+.028]]),[.031,.029],16,'Spine','Metal'))
    for sd in'LR':
        x=1 if sd=='L' else -1; e=SK(s)+np.array([.080*x*s.h,.045*s.h,-.012]); s.add(tube(np.array([e,e+[0,-.012,0],e+[0,-.04,0]]),[.002,.006,.0035],6,'Head','Orn'),'h')
        limb(s,sd+'_UpperLeg',sd+'_LowerLeg',.5,.016,mat='Metal')
    # fox mask worn on the side of the head
    o=SK(s)+np.array([-.104,.135,.020])*s.h; R=rot('z',14)@rot('y',-62)@rot('x',-10)
    def mk(u,v): x=u*2-1; w=.052*np.power(max(1-v**2.2,0.02),.55); return o+R@np.array([x*w,(.5-v)*.125,.030*np.cos(x*1.3)*(1-.2*v)+.030*np.exp(-((v-.68)/.2)**2-(x*2.2)**2)])
    s.add(sheet(mk,11,12,'Ribbon',lambda V,U:('Head',None))); 
    for x in(-1,1): b=o+R@np.array([x*.032,.058,.012]); s.add(tube(np.array([b,b+R@np.array([x*.012,.026,-.004]),b+R@np.array([x*.018,.052,-.010])]),[.017,.011,.001],7,'Head','Ribbon'))
    yy,xx=np.mgrid[0:512,0:512]/512.; t=s.tex['Ribbon']; k=np.zeros((512,512))
    for x in(.27,.73): k=np.maximum(k,ss(1,.8,np.hypot((xx-x)/.10,(yy-.42-(abs(xx-.5)-.23)*-.35)/.05)))
    t=over(t,'#1a0a0c',k); r2=lines(abs(xx-.5)*1.0-.36+yy*.2,.022)*(yy>.5)*(yy<.85)+lines(xx-.5,.02)*(yy<.25)+ss(1,.7,np.hypot((xx-.5)/.05,(yy-.74)/.03)); s.tex['Ribbon']=over(t,'#b3161e',np.clip(r2,0,1)); return s
def yaren():
    """Yaren: rabbit-kin courier gunslinger. Storm-lit running suit and cropped jacket."""
    F='AvatarSample_F'; s=Hero('yaren',F,h=1.0,leg=1.06,shoulder=1.04,head=.93); face(s,F,iris=('#0b2c5a','#2fb4ff','#d8fbff'),skin='#fbe7dd',brow='#8b93ad')
    s.tex['Hair1']=hair_tex('#8d96b8','#dfe6f6','#53d6ff',seed=24,tipv=.95,shine=.35,streak=.28); s.tex['Hair2']=hair_tex('#1c5fae','#49c8ff','#d8fbff',seed=25); cap(s,F,'#a9b1cf'); front(s,F,('Hair1',),vs=.84); front(s,F,('Hair2',),mat='Hair2')
    s.tex['Fur']=hair_tex('#c3cbe4','#f4f7ff','#8fdcff',seed=28,tipv=.93,streak=.25,w=256,h=512); s.tex['EarIn']=hair_tex('#e8a9ae','#ffe3e2','#ffffff',seed=29,streak=.2,w=256,h=512); s.tex['Orn']=metal('#aeb9cc'); s.msk['Orn']=flat([1,0,0]); s.tex['Horn']=s.tex['Orn']; s.msk['Horn']=s.msk['Orn']
    fur_ears(s,'rabbit',h=.255); tail(s,length=.16,r=.072,fur=.040,rings=9,sides=12,n=2,drop=.1,back=.32,up=.18,layers=12,dens=(12,5),prof=lambda t:np.sin(np.pi*np.clip(t*.92+.06,0,1))**.6)
    body(s,F,F); s.tex['Shoes']=ramp(arr(s.m(F).tex('Shoes')),[(0,'#10131f'),(.55,'#2a3350'),(1,'#d8fbff')])
    a=arr(s.m(F).tex('Tops')); g=ss(.70,.95,lum(a)); s.tex['Tops']=ramp(a,[(0,'#10131f'),(.35,'#1b2440'),(.62,'#25457e'),(.85,'#4fb6e6'),(1,'#aef0ff')]); m=np.zeros((2048,2048,3)); m[...,1]=g*.16; s.msk['Tops']=m
    tightsuit(s,'#171b2b','#2b3554','#8fa2c8',glow='#66e4ff',hands=True,neck=True,skin='#fbe7dd',seed=3)
    swatches(s,'#c4ccd9','#39415a','#1b1e2b','#eef2fb','#f1c232',('#0a3a8a','#7be9ff'),'#f1c232')
    # cropped flight jacket
    yc=s.P['Spine'][1]+.085
    def jt(u,v): c=fabric('#eef2fb',1024,4,.05,.05,f=200); c=over(c,'#1c2236',np.clip(ss(.86,.87,v)+((v>.415)&(v<.48)),0,1)); c=over(c,'#f1c232',((v>.60)&(v<.625)|(v>.835)&(v<.85)|(v>.40)&(v<.413)).astype(float)); c=over(c,'#1c2236',lines(v-.25,.003)*(v<.4)*(u<.5)); return c,None
    of=lambda V,d:.013+.012*d+.010*np.exp(-((V[:,1]-yc)/.03)**2)*(d<=0); c,m,e=jacket(s,yc,.040,'Cloth2',jt,of,lambda v:.150-.035*v+.03*np.exp(-(v/.1)**2)); v=np.mgrid[0:1024,0:1024][0]/1024.; c=over(c,'#1c2236',(ss(.022,.018,e)*(v<.49))); c=over(c,'#66e4ff',lines(e-.024,.003)*(v<.49)); s.tex['Cloth2']=c; s.msk['Cloth2']=np.stack([v*0,lines(e-.024,.003)*(v<.49)*.8,v*0],-1)
    nk=s.P['Neck']; cape(s,(.062,.058),(.086,.084),nk[1]+.055,nk[1]-.012,'Cloth3',a0=28,a1=332,nu=30,nv=5,flare=1.0); s.tex['Cloth3']=fabric('#1c2236',512,3)
    y=s.P['Hips'][1]+.055; belt(s,y,.028,.005,.006); 
    for x in(-1,1): s.add(boxy([x*.155,y-.075,.0],[.040,.115,.070],rot('z',x*8),'Hips','Leather')); s.add(boxy([x*.170,y-.040,.0],[.014,.020,.076],rot('z',x*8),'Hips','Metal')); limb(s,('L' if x>0 else 'R')+'_UpperLeg',('L' if x>0 else 'R')+'_LowerLeg',.30,.020); limb(s,('L' if x>0 else 'R')+'_LowerArm',('L' if x>0 else 'R')+'_Hand',.62,.05,off=.004,th=.010,mat='Metal2')
    # headset
    for x in(-1,1): e=SK(s)+np.array([.094*x*s.h,.075*s.h,-.012]); s.add(tube(np.array([e-[.006*x,0,0],e+[.014*x,0,0],e+[.020*x,0,0]]),[.030,.030,.022],16,'Head','Orn',out=[0,1,0]),'h')
    return s
def tomris():
    """Tomris: dragon-kin warlord. Scaled suit, plate armour, long crimson ponytail."""
    F='AvatarSample_F'; D='AvatarSample_D_Darkness'; s=Hero('tomris',F,h=1.085,leg=1.06,shoulder=1.12,head=.90,hip=1.03)
    def mark(a): 
        yy,xx=np.mgrid[0:1024,0:1024]/1024.; u=xx*34; v=yy*30; u=u+.5*(np.floor(v)%2); d=np.hypot((u%1-.5)*1.5,(v%1)-1); m=ss(.0,.05,abs(xx-.5)-.27+.10*abs(yy-.62))*(yy>.50)*(yy<.80); k=m*ss(.7,.95,d)*.75; a[...,:3]=a[...,:3]*(1-k[...,None])+hexc('#8a1c14')*k[...,None]; return a
    face(s,D,iris=('#4a1200','#ff7a12','#ffe08a'),skin='#eec6ae',brow='#5a1210',mark=mark)
    s.tex['Hair1']=hair_tex('#3a0709','#a3161a','#ff7a2a',seed=34,tipv=.95,shine=.8); cap(s,D,'#4a090b'); front(s,D,('Hair1',),vs=.72,sel=lambda v:v[:,1].min()>-.08 or v[:,2].max()>.05); longhair(s,n=18,length=.12,wave=.0,seed=5,layers=1,chains=3,vary=.3,flare=.02); ponytail(s,(0,.215,-.075),length=.86,n=20,r=.060,width=.058,arch=(.07,.13),seed=6,wave=.035)
    s.tex['Horn']=hair_tex('#1a1214','#3a2422','#ff7a2a',seed=9,tipv=.86,streak=.6,w=256,h=512); hm=np.zeros((512,256,3)); hm[...,1]=ss(.80,1.,np.linspace(0,1,512))[:,None]*.8; s.msk['Horn']=hm
    v,u=np.mgrid[0:512,0:256]/np.array([512.,256.])[:,None,None]; q=v*34; w=u*10+.5*(np.floor(q)%2); d=np.hypot((w%1-.5)*1.7,(q%1)-1); c=mix(np.broadcast_to(hexc('#2a0b0d'),(512,256,3)),np.broadcast_to(hexc('#a81d1a'),(512,256,3)),ss(1.0,.35,d)); belly=ss(.12,.08,abs(u-.5)); c=mix(c,hexc('#d9a37a')*(.7+.4*(q%1))[...,None],belly); s.tex['Orn']=np.concatenate([c,np.ones((512,256,1))],2)
    H=s.h; o=SK(s)
    for x in(-1,1): horn(s,x,np.array([abs(o[0]+.066*H),o[1]+.165*H,o[2]+.010]),[[0,0,0],[.040*H,.045*H,-.020*H],[.075*H,.075*H,-.075*H],[.080*H,.130*H,-.140*H],[.055*H,.200*H,-.170*H]],.024*H,ridge=.10); horn(s,x,np.array([abs(o[0]+.088*H),o[1]+.120*H,o[2]-.010]),[[0,0,0],[.030*H,.010*H,-.03*H],[.048*H,.035*H,-.075*H]],.012*H,ridge=.08,rings=14)
    ns=tail(s,length=1.12,r=.078,name='Tail',furry=False,mat='Orn',sides=14,rings=34,n=8,drop=.50,back=.40,up=.12,prof=lambda t:np.power(np.clip(1-t,0,1),.8)*.97+.03)
    J=resample(np.array([s.P[n] for n in ns]),24)
    for i in range(1,22): t=i/23; j=ns[min(int(t*len(ns)),len(ns)-1)]; rr=.078*H*(np.power(1-t,.8)*.97+.03); p=J[i]+np.array([0,rr*.9,0]); s.add(tube(np.array([p-[0,rr*.3,0],p+[0,.018*H*(1.2-t),-.008],p+[0,.040*H*(1.25-t),-.028]]),[.013*H*(1.2-t),.008*H*(1.2-t),.0006],6,j,'Horn'),'h')
    body(s,F,F); s.tex['Shoes']=ramp(arr(s.m(F).tex('Shoes')),[(0,'#120a0c'),(.6,'#3a1216'),(1,'#d6a052')])
    a=arr(s.m(F).tex('Tops')); s.tex['Tops']=ramp(a,[(0,'#120a0c'),(.4,'#5a0f14'),(.65,'#a81d1a'),(.85,'#b98b46'),(1,'#d6a052')]); m=np.zeros((2048,2048,3)); m[...,0]=ss(.66,.8,lum(a)); s.msk['Tops']=m
    tightsuit(s,'#1b1215','#6a1418','#d6a052',hands=True,neck=True,scales='#ff8a4a',skin='#eec6ae',seed=5)
    swatches(s,'#d6a052','#33262a','#241416','#7c1019','#17100f',('#6a0c02','#ffb040'),'#7c1019'); s.tex['Metal2']=plate_tex('#5d4a50','#d6a052',3); armor(s,'torso',None,s.P['Spine'][1]+.075,s.P['UpperChest'][1]-.005,.008,rings=9,cut=lambda a,t:(.030*max(np.sin(a),0)**3)*(t>.8)-(.030*max(np.sin(a),0)**4)*(t<.2))
    P=s.P
    for sd,x in(('L',1),('R',-1)):
        pauldron(s,sd,.090,.055,3); armor(s,sd+'_LowerArm',sd+'_Hand',.18,.86,.007,flare=(.006,.012)); k=P[sd+'_LowerLeg']; armor(s,sd+'_LowerLeg',sd+'_Foot',.10,.84,.008,flare=(.010,.006)); plate(s,k+np.array([0,.010*H,.040*H]),rot('x',-6),(.085*H,.100*H,.034*H),sd+'_LowerLeg','Metal2',curve=1.25); c=P[sd+'_UpperArm']+np.array([.030*x,.045,0])*H
        h=P[sd+'_UpperLeg']; plate(s,h+np.array([.088*x*H,-.045*H,.0]),rot('y',x*82)@rot('x',-8),(.165*H,.21*H,.05*H),'Hips','Metal2',curve=.75,layers=2)
        s.add(crystal(c+np.array([.01*x,.052,0])*H,[.5*x,1,0],.05*H,.009*H,sd+'_UpperArm',seed=3+x))
    wy=P['Spine'][1]+.030; belt(s,wy,.050,.006,.008); p,R,c=belt(s,wy,.012,.014,.004,mat='Metal'); s.add(tube(np.array([[0,wy,c[2]+R[12]+.012],[0,wy,c[2]+R[12]+.030]]),[.036,.028],6,'Spine','Metal')); s.add(tube(np.array([[0,wy,c[2]+R[12]+.028],[0,wy,c[2]+R[12]+.040]]),[.020,.012],6,'Spine','Gem'))
    s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#7c1019','#1d0a0c','#d6a052',3,pat=lambda u,v:filigree(u,v,2)*ss(.4,.7,v)); coat_tail(s,118,242,wy-.01,P['L_LowerLeg'][1]-.12,(.140,.112),(.20,.30),name='Coat',nu=16,wave=.16,point=.10); coat_tail(s,-20,20,wy-.015,P['L_LowerLeg'][1]+.10,(.135,.118),(.16,.20),name='Tab',nu=9,wave=.05,point=.12)
    return s
def sera():
    """Sera: deer-kin gardener of the drowned monastery. Ivory robe, blooming antlers."""
    G='AvatarSample_G'; s=Hero('sera',G,h=1.01,leg=1.06,shoulder=1.0,head=.93); face(s,G,iris=('#0d3a26','#3fae6a','#f2ffb0'),skin='#fdebdf',brow='#8a6a48')
    s.tex['Hair1']=hair_tex('#8a6238','#e2bd82','#a9d8a0',seed=44,tipv=.93,shine=.5); s.tex['Hair2']=hair_tex('#5a8a5a','#a9d8a0','#eaffd8',seed=45); cap(s,G,'#a87c4c'); front(s,G,('Hair1',),vs=.84,sel=lambda v:(v[:,2].max()>.03 or v[:,1].min()>-.02) and not(abs(v[:,0]).max()>.118 and v[:,1].max()>.10)); longhair(s,n=26,length=.70,wave=.075,width=.060,seed=43,vary=.25,flare=.10)
    s.tex['Fur']=hair_tex('#8a5a34','#d9a870','#fff0dc',seed=48,tipv=.7,streak=.3,w=256,h=512); s.tex['EarIn']=hair_tex('#c98f7a','#ffe9d8','#8a5a34',seed=49,streak=.3,w=256,h=512); s.tex['Horn']=hair_tex('#5a3c28','#a87c55','#f5dcae',seed=50,tipv=.80,streak=.5,w=256,h=512); s.tex['Orn']=hair_tex('#ffe9a8','#fff6ee','#f3a6b8',seed=51,tipv=.62,streak=.12,shine=0,w=256,h=512); om=np.zeros((512,256,3)); om[...,1]=.18; s.msk['Orn']=om
    fur_ears(s,'deer'); tail(s,length=.17,r=.055,fur=.034,rings=9,sides=10,n=2,drop=.18,back=.30,up=.05,layers=10,dens=(10,5),prof=lambda t:np.sin(np.pi*np.clip(t*.9+.08,0,1))**.7)
    H=s.h; o=SK(s); rs=np.random.RandomState(4)
    for x in(-1,1):
        b=np.array([.050*H,o[1]+.195*H,o[2]-.004]); M=[[0,0,0],[.035*H,.055*H,-.030*H],[.085*H,.110*H,-.050*H],[.105*H,.190*H,-.035*H],[.085*H,.270*H,-.010*H]]; horn(s,x,b,M,.0125*H,ridge=.05); Q=resample(np.array(M),20)
        for k,d,l in((5,[.010,.055,.055],1.),(9,[.070,.055,.0],1.),(13,[.055,.060,-.03],.9),(15,[-.045,.060,.02],.8)): d=np.array(d)*H*l; horn(s,x,b+Q[k],[[0,0,0],d*.5+np.array([.006*H,0,0]),d+np.array([0,.018*H,0])],.0085*H,ridge=.04,rings=12)
        for k in(4,7,10,14,17): q=(b+Q[k])*[x,1,1]; flower(s,q+np.array([0,.004,.010*H]),[rs.uniform(-.6,.6),rs.uniform(.2,1),1],rs.uniform(.016,.026)*H,'Head',petals=5)
    for i in range(9): a=np.radians(-80+20*i); C,R=skull(s); q=C+np.array([np.sin(a)*(R[0]+.006),.058*H+.012*np.cos(a*2),np.cos(a)*(R[2]+.010)]); flower(s,q,[np.sin(a),.7,np.cos(a)],(.016+.012*(i%2))*H,'Head',petals=5)
    body(s,G,G,skirt=1.55); P,N,_=upmaps(s,s.tops); Y=P[...,1]; a=arr(s.m(G).tex('Tops')); l=lum(a); al=a[...,3]; pk=np.clip((a[...,0]-a[...,1])*3.2,0,1); hy=s.P['Hips'][1]; gold=np.clip((a[...,0]-a[...,2])*2.4-.55,0,1)*(l<.88); c=mix(np.broadcast_to(hexc('#f4efe2'),a.shape[:2]+(3,)),np.broadcast_to(hexc('#2f6b4a'),a.shape[:2]+(3,)),np.clip(pk*1.4,0,1)); c=mix(c,np.broadcast_to(hexc('#dfe9cf'),c.shape),.55*ss(hy-.05,hy-.45,Y)*(1-np.clip(pk*1.4,0,1))); c=c*(.55+.5*l)[...,None]; c=mix(c,np.broadcast_to(hexc('#d9b45a'),c.shape),np.clip(gold*1.6,0,1)); e=edge(al,4,12); c=mix(c,np.broadcast_to(hexc('#d9b45a'),c.shape),e*(Y<hy)); vine=ss(.50,.53,fbm((2048,2048),14,3,8))*(1-ss(.55,.58,fbm((2048,2048),14,3,8)))*ss(hy-.14,hy-.34,Y); c=mix(c,np.broadcast_to(hexc('#6aa06a'),c.shape),vine*.75); a[...,:3]=np.clip(c,0,1); s.tex['Tops']=a; m=np.zeros((2048,2048,3)); m[...,0]=np.maximum(np.clip(gold*1.6,0,1),e*(Y<hy))*.9; s.msk['Tops']=m
    skinbody(s,legs='#e9e2d0',trim='#d9b45a',skin='#fdebdf',top=.05); s.tex['Shoes']=ramp(arr(s.m(G).tex('Shoes')),[(0,'#5a4a30'),(.6,'#cbbf9a'),(1,'#fff8e6')])
    swatches(s,'#dcb95e','#b9c4b0','#5a4630','#2f6b4a','#f4efe2',('#0d5a3a','#b8ff8a'),'#7fb27a'); s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#2f6b4a','#17402c','#dcb95e',3,pat=lambda u,v:filigree(u,v,5)*ss(.35,.6,v)); cape(s,(.060,.058),(.215,.165),s.P['Neck'][1]+.022,s.P['Neck'][1]-.155,'Cloth2',a0=14,a1=346,scallop=.020,ns=16,flare=1.35)
    wy=s.P['Spine'][1]+.050; belt(s,wy,.030,.005,.006,mat='Cloth2'); p,R,c=belt(s,wy,.008,.012,.004,mat='Metal'); nk=s.P['Neck']; f=c[2]+R[12]; s.add(tube(np.array([[0,nk[1]-.030,nk[2]+.082],[0,nk[1]-.030,nk[2]+.098]]),[.020,.014],8,'UpperChest','Gem')); s.add(tube(np.array([[0,nk[1]-.030,nk[2]+.078],[0,nk[1]-.030,nk[2]+.092]]),[.026,.024],16,'UpperChest','Metal'))
    return s
def leyl():
    """Leyl: owl-kin astronomer of the dead sun. Midnight gown with a star map, feather mantle, moon halo."""
    B='HairSample_Female'; s=Hero('leyl',B,h=1.05,leg=1.08,shoulder=1.0,head=.92); face(s,'Shino',iris=('#1a1450','#7a6cff','#e8e2ff'),skin='#f7e6e4',brow='#8f8fb2')
    s.tex['Hair1']=hair_tex('#6a6f9c','#cfd4ee','#4a55b8',seed=54,tipv=.90,shine=.4,streak=.3); s.tex['Hair2']=s.tex['Hair1']; cap(s,'AvatarSample_D_Darkness','#7a80a8'); front(s,'Shino',('Hair1',),vs=.84); longhair(s,n=28,length=.82,wave=.02,width=.058,seed=53,vary=.16,flare=.06)
    s.tex['Fur']=hair_tex('#4a4f7a','#b4b9d8','#eef0ff',seed=58,tipv=.7,w=256,h=512); s.tex['Orn']=feather_tex('#20244a','#7f88b8','#eef0ff',4); s.tex['Horn']=metal('#cfd2e6',seed=2)[:512]; s.msk['Horn']=flat([1,.10,0]); s.tex['EarIn']=s.tex['Fur']
    H=s.h; o=SK(s)
    for x in(-1,1): # feather tufts of an owl
        for k in range(5): b=o+np.array([x*(.060+.008*k),.185-.012*k,.030-.024*k])*H; t=b+np.array([x*(.045+.020*k),.085-.018*k,-.045-.012*k])*H; s.add(feather(np.array([b,(b+t)/2+np.array([x*.004,.018,0])*H,t]),.034*H,np.tile([x*.6,.3,.7],(3,1)),['Head'],'Orn',u0=0,u1=1),'h')
    body(s,B,B,skirt=1.72); P,N,_=upmaps(s,s.tops); X,Y,Z=P[...,0],P[...,1],P[...,2]; a=arr(s.m(B).tex('Tops')); l=lum(a); hy=s.P['Hips'][1]; f=(.42+.75*l); g=ss(hy+.05,hy-.55,Y); c=mix(np.broadcast_to(hexc('#1a1c44'),a.shape[:2]+(3,)),np.broadcast_to(hexc('#5a3f9c'),a.shape[:2]+(3,)),g*.9)*f[...,None]; rs=np.random.RandomState(3); st=np.zeros((2048,2048)); th=np.arctan2(X,Z); low=Y<hy+.02
    pts=[]
    for i in range(150):
        yy,xx=rs.randint(1090,2000),rs.randint(20,2030); r=rs.choice([2.,3.,4.5,8.],p=[.45,.3,.18,.07]); pts.append((xx,yy,r)); y0,y1,x0,x1=max(yy-40,0),yy+40,max(xx-40,0),xx+40; gy,gx=np.mgrid[y0:min(y1,2048),x0:min(x1,2048)]; d=np.hypot(gx-xx,gy-yy); sp=np.exp(-(d/r)**2)+(r>4)*(np.exp(-(abs(gx-xx)/1.4)-(abs(gy-yy)/(r*2.2)))+np.exp(-(abs(gy-yy)/1.4)-(abs(gx-xx)/(r*2.2)))); st[y0:min(y1,2048),x0:min(x1,2048)]=np.maximum(st[y0:min(y1,2048),x0:min(x1,2048)],sp)
    im=Image.new('L',(2048,2048)); d=ImageDraw.Draw(im); big=[p for p in pts if p[2]>4]; big.sort()
    for p,q in zip(big,big[1:]): 
        if np.hypot(p[0]-q[0],p[1]-q[1])<330: d.line([p[0],p[1],q[0],q[1]],fill=255,width=3)
    ln=np.array(im)/255.; st=np.clip(st,0,1); gold=hexc('#f0d890'); c=mix(c,np.broadcast_to(gold,c.shape),ln*.55); c=mix(c,np.broadcast_to(hexc('#fff6d8'),c.shape),st); al=np.where(a[...,3]>.35,1.,0.); hem=np.clip(lines(Y-(Y[al>0].min()+.022),.004)+lines(Y-(Y[al>0].min()+.036),.0018),0,1)*al; cuff=lines(abs(X)-(s.P['L_Hand'][0]-.050),.005); k=np.clip(hem+cuff*(Y>1.1),0,1); c=mix(c,np.broadcast_to(gold,c.shape),k); a[...,:3]=np.clip(c,0,1); a[...,3]=al; s.tex['Tops']=a; m=np.zeros((2048,2048,3)); m[...,1]=np.clip(st*.9+ln*.25,0,1); m[...,0]=k; s.msk['Tops']=m
    skinbody(s,legs='#14153a',trim='#f0d890',skin='#f7e6e4',top=.05); s.tex['Shoes']=ramp(arr(s.m(B).tex('Shoes')),[(0,'#0d0e24'),(.8,'#23265a'),(1,'#5a5f9c')])
    swatches(s,'#e9d08a','#cfd2e6','#1a1b38','#20224e','#cfd4ee',('#241a7a','#b8b0ff'),'#cfd4ee'); feather_cape(s,rows=4,n=26,length=.125,w=.046)
    ny=s.P['Neck'][1]; cape(s,(.058,.056),(.110,.092),ny+.040,ny-.040,'Cloth2',a0=0,a1=360,nu=40,nv=6,flare=1.2); s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#20224e','#14153a','#e9d08a',3,edge_w=.12)
    s.add(tube(np.array([[0,ny-.012,s.P['Neck'][2]+.088],[0,ny-.012,s.P['Neck'][2]+.106]]),[.024,.015],8,'UpperChest','Gem')); wy=s.P['Spine'][1]+.055; belt(s,wy,.030,.005,.006,mat='Cloth2'); belt(s,wy,.008,.012,.004,mat='Metal')
    # crescent halo behind the head
    C,R=skull(s); ct=C+np.array([0,.045,-.165])*H; A=np.radians(np.linspace(-58,238,44)); P1_=np.stack([np.cos(A)*.185*H,np.sin(A)*.185*H,np.zeros_like(A)],1)+ct; w=.004+.013*np.sin(np.linspace(0,np.pi,44))**1.3; s.add(tube(P1_,w*H,8,'Head','Horn',out=[0,0,1.],rz=np.full(44,.0035*H)),'h')
    for i in range(7): t=np.radians(-20+36.6*i); q=ct+np.array([np.cos(t),np.sin(t),0])*.222*H; s.add(crystal(q,[np.cos(t),np.sin(t),0],.026*H,.0055*H,'Head','Horn',sides=4,seed=i),'h')
    return s
def mirsa():
    """Mirsa: cat-kin pit fighter with nine lives. Bodysuit, oversized jacket, claws."""
    F='AvatarSample_F'; B='Darkness_Shibu'; s=Hero('mirsa',F,h=1.01,leg=1.07,shoulder=1.02,head=.93); face(s,'HairSample_Female',iris=('#124a30','#5fe08a','#f4ffb0'),skin='#e9bf9f',brow='#1a1420')
    s.tex['Hair1']=hair_tex('#121019','#2b2436','#ff3f8e',seed=64,tipv=.90,shine=.8); s.tex['Hair2']=hair_tex('#a01858','#ff4f9a','#ffc4de',seed=65); cap(s,B,'#16121e'); front(s,B,('Hair1',),vs=.93); longhair(s,n=16,length=.20,wave=.03,seed=66,layers=1,chains=3,vary=.4,flare=.05,mat='Hair2')
    s.tex['Fur']=hair_tex('#121019','#2a2434','#ff4f9a',seed=68,tipv=.95,w=256,h=512); s.tex['EarIn']=hair_tex('#a85a6a','#ffd0d4','#2a2434',seed=69,streak=.25,tipv=.88,w=256,h=512); s.tex['Orn']=metal('#c9ced8'); s.msk['Orn']=flat([1,0,0]); s.tex['Horn']=s.tex['Orn']; s.msk['Horn']=s.msk['Orn']
    fur_ears(s,'cat'); tail(s,length=1.0,r=.030,fur=.020,layers=8,sides=10,rings=26,n=9,drop=.50,back=.36,up=.50,curl=1.15,dens=(7,24),prof=lambda t:np.power(np.clip((1.02-t)/.10,0,1),.5)*(.85+.15*t))
    H=s.h; o=SK(s)
    for y in(.05,.075): e=o+np.array([-.052,.250+y*-.55,-.004])*H
    body(s,F,F); s.tex['Shoes']=ramp(arr(s.m(F).tex('Shoes')),[(0,'#0e0c14'),(.6,'#2a2434'),(1,'#ff4f9a')])
    a=arr(s.m(F).tex('Tops')); s.tex['Tops']=ramp(a,[(0,'#0e0c14'),(.4,'#241c30'),(.66,'#5a1a42'),(.86,'#c0367a'),(1,'#f27ab0')]); m=np.zeros((2048,2048,3)); m[...,1]=ss(.75,.95,lum(a))*.12; s.msk['Tops']=m
    tightsuit(s,'#15121c','#2a2236','#6a5a7a',glow='#ff4f9a',hands=True,neck=True,skin='#e9bf9f',seed=7)
    swatches(s,'#c9ced8','#2c2834','#171219','#2c3a34','#15121c',('#7a0a40','#ff7ab8'),'#ff4f9a')
    yc=s.P['Spine'][1]+.045
    def jt(u,v): c=fabric('#3c4a3e',1024,4,.05,.12,f=180); n=fbm((1024,1024),9,4,5); c[...,:3]*=(.85+.3*n)[...,None]; c=over(c,'#17131b',np.clip(ss(.76,.77,v)+((v>.42)&(v<.48)),0,1)); c=over(c,'#ff4f9a',((v>.565)&(v<.58)|(v>.60)&(v<.612)).astype(float)); return c,None
    of=lambda V,d:.017+.020*np.clip(d*2,0,1)*(1+.30*np.sin(V[:,0]*95))+.012*np.exp(-((V[:,1]-yc)/.03)**2)*(d<=0); c,m,e=jacket(s,yc,.065,'Cloth2',jt,of,lambda v:.165-.030*v+.03*np.exp(-(v/.1)**2)); v=np.mgrid[0:1024,0:1024][0]/1024.; c=over(c,'#c9ced8',lines(e-.012,.004)*(v<.49)); c=over(c,'#17131b',lines(e-.004,.004)*(v<.49)); s.tex['Cloth2']=c
    nk=s.P['Neck']; cape(s,(.066,.062),(.112,.100),nk[1]+.050,nk[1]-.030,'Fur' if False else 'Cloth3',a0=34,a1=326,nu=30,nv=6,flare=.9)
    s.tex['Metal2']=plate_tex('#3a3548','#ff4f9a',5,k=2); y=s.P['Hips'][1]+.050; belt(s,y,.026,.005,.006); belt(s,y-.030,.016,.010,.005,slant=lambda a:.030*np.cos(a)); s.add(boxy([-.150,y-.075,-.01],[.036,.085,.070],rot('z',-8),'Hips','Leather'))
    limb(s,'L_UpperLeg','L_LowerLeg',.28,.018); limb(s,'L_UpperLeg','L_LowerLeg',.42,.018); limb(s,'R_UpperLeg','R_LowerLeg',.55,.030,mat='Metal2'); ch=s.P['Neck'][1]+.024; c=np.array([0,ch,nk[2]]); R=section([s.body],1,ch-.012,ch+.012,c,n=32,sel=lambda p:abs(p.V[:,0])<.09); s.add(band(R,1,c,ch-.010,ch+.010,.003,.004,'Neck','Leather'))
    for sd,x in(('L',1),('R',-1)): # clawed gauntlets
        armor(s,sd+'_LowerArm',sd+'_Hand',.56,.96,.007,flare=(.004,.010)); w=s.P[sd+'_Hand']
        for k in range(3): z=(k-1)*.020*H; b=w+np.array([.030*x*H,.018*H,z]); s.add(tube(np.array([b,b+np.array([.060*x,.020,0])*H,b+np.array([.115*x,.014,0])*H,b+np.array([.160*x,-.010,0])*H]),[.0065*H,.006*H,.004*H,.0004],6,sd+'_Hand','Metal',out=[0,1,0]))
    return s
def boran():
    """Boran: bear-kin gate warden. Fur mantle over an iron-grey coat."""
    B='Sakurada'; s=Hero('boran',B,h=1.06,leg=1.0,shoulder=1.16,head=.92)
    def mark(a): yy,xx=np.mgrid[0:1024,0:1024]/1024.; k=ss(.007,.002,abs((xx-.655)-(yy-.55)*.22))*(yy>.44)*(yy<.72); b=np.clip(1-abs(yy-.90)/.10,0,1)*ss(.34,.2,abs(xx-.5))*fbm((1024,1024),150,2,3); a[...,:3]=a[...,:3]*(1-.45*k[...,None])+hexc('#a35a4a')*.45*k[...,None]; a[...,:3]=a[...,:3]*(1-.30*b[...,None]); return a
    face(s,B,iris=('#122838','#4f9ac0','#d8f4ff'),skin='#efcdb4',brow='#3a2a22',mark=mark); s.tex['Hair1']=hair_tex('#2a1d18','#5e4536','#a88a70',seed=74,tipv=.9,shine=.4); s.tex['Hair2']=s.tex['Hair1']; cap(s,B,'#35251e'); front(s,B,('Hair1','Hair2'),vs=.9)
    s.tex['Fur']=hair_tex('#2a1d18','#6a4f3e','#b89a80',seed=78,tipv=.75,streak=.5,w=256,h=512); s.tex['EarIn']=hair_tex('#7a5040','#c8a088','#5e4536',seed=79,w=256,h=512); fur_ears(s,'bear'); s.tex['Orn']=metal('#8d98a8'); s.msk['Orn']=flat([1,0,0]); s.tex['Horn']=s.tex['Orn']
    H=s.h; b=s.take(B,'Body'); b.C[:,0]=.8; s.add(b); s.body=b; t=s.take(B,'Tops'); t.C[:,0]=.9; s.add(t); s.tops=t; q=s.take(B,'Bottoms'); q.C[:,0]=.9; q.mat='Shoes2'; s.bot=q; s.add(q); sh=s.take(B,'Shoes'); sh.C[:,0]=.8; s.add(sh)
    a=arr(s.m(B).tex('Tops')); s.tex['Tops']=ramp(a,[(0,'#12151c'),(.25,'#2c3340'),(.55,'#5a6574'),(1,'#aeb8c4')]); a=arr(s.m(B).tex('Bottoms'),1024); s.tex['Shoes2']=ramp(a,[(0,'#0e0f14'),(.3,'#23252e'),(1,'#5a5f6c')]); s.tex['Shoes']=ramp(arr(s.m(B).tex('Shoes')),[(0,'#0d0b0b'),(.6,'#3a2c24'),(1,'#7a6450')])
    def fn(X,Y,Z,N,shd): r=regions(s,X,Y,Z); n=fbm(X.shape,24,4,3); cov=((r['arm'])|(Y<s.P['Chest'][1])).astype(float); col=np.where((r['ax']>r['ex']+.05)[...,None],hexc('#2a1f1a'),hexc('#20242e'))*(.8+.4*n)[...,None]; return cov,col,np.zeros_like(X),np.zeros_like(X)
    bodypaint(s,fn,base=B,skin='#efcdb4'); swatches(s,'#8d98a8','#4a5360','#2a1f1a','#2d3a4c','#1c222c',('#0c3a5a','#a8ecff'),'#2d3a4c'); s.tex.pop('Gem'); s.msk.pop('Gem')
    s.tex['Cloth2'],s.msk['Cloth2']=cloth_trim('#2d3a4c','#151b26','#8d98a8',3,edge_w=.04); P=s.P; wy=P['Spine'][1]-.005; coat_tail(s,62,175,wy+.02,P['L_LowerLeg'][1]-.12,(.170,.140),(.27,.27),name='CoatL',nu=14,wave=.10); coat_tail(s,185,298,wy+.02,P['L_LowerLeg'][1]-.12,(.170,.140),(.27,.27),name='CoatR',nu=14,wave=.10); belt(s,wy+.03,.050,.008,.010,parts=[t]); p,R,c=belt(s,wy+.03,.012,.018,.004,mat='Metal',parts=[t]); s.add(boxy([0,wy+.03,c[2]+R[12]+.026],[.070,.058,.012],None,'Spine','Metal2'))
    # crossed straps, breastplate, pauldron, bracers
    s.tex['Metal2']=plate_tex('#6f7f92','#c3ccd8',7); armor(s,'torso',None,P['Spine'][1]+.055,P['UpperChest'][1]+.015,.012,rings=10,parts=[t],cut=lambda a,q:(.035*max(np.sin(a),0)**3)*(q>.8)-(.035*max(np.sin(a),0)**4)*(q<.2))
    for sd,x in(('L',1),('R',-1)): pauldron(s,sd,.098,.060,3,lift=.012); armor(s,sd+'_LowerArm',sd+'_Hand',.16,.90,.010,flare=(.008,.014)); armor(s,sd+'_LowerLeg',sd+'_Foot',.08,.80,.012,flare=(.012,.004),parts=[s.bot,b]); k=P[sd+'_LowerLeg']; plate(s,k+np.array([0,.010*H,.060*H]),rot('x',-6),(.105*H,.115*H,.040*H),sd+'_LowerLeg','Metal2',curve=1.2)
    # fur mantle around the shoulders
    nk=P['Neck']; A=np.radians(np.linspace(24,336,34)); R0=np.stack([np.sin(A)*.150*H,np.full(34,nk[1]-.004)+.018*np.cos(A)*-1,nk[2]-.012+np.cos(A)*.105*H],1); m=tube(R0,.050*H*np.clip(np.sin(np.linspace(0.12,np.pi-.12,34))*1.6,.4,1),10,'UpperChest','Fur'); w=np.clip((abs(m.V[:,0])-.06)/.16,0,1)*.45; m.J[:,1]=np.where(m.V[:,0]>0,'L_Shoulder','R_Shoulder'); m.W[:,0]=1-w; m.W[:,1]=w; s.add(shells(m,14,.055*H,(9,13),.35),'f'); return s
if __name__=='__main__':
    import traceback
    for n in sys.argv[1:]:
        try: globals()[n]().save()
        except Exception: traceback.print_exc(limit=-3)
