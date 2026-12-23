# ================================================================ everything outside the walls (runs inside place.py)
def ok(x,z,r=2.,rdmin=6.5,sl=.55): return at(rd,x,z)[0]>rdmin and at(slope,x,z)[0]<sl and at(HM,x,z)[0]>1.5 and np.hypot(x,z)>196 and free(x,z,r)
def scatter(n,mask,r,fn,rdmin=6.5,sl=.55,seed=1,tries=30):
    rs=np.random.RandomState(seed); c=0
    for _ in range(n*tries):
        if c>=n: break
        x,z=rs.uniform(-600,600,2)
        if rs.rand()<at(mask,x,z)[0] and ok(x,z,r,rdmin,sl): fn(x,z,rs); take(x,z,r); c+=1
    return c
Zg,Xg=np.meshgrid(np.linspace(-640,640,1025),np.linspace(-640,640,1025),indexing='ij'); near=lambda c,r:ss(r,r*.8,np.hypot(Xg-c[0],Zg-c[1]))
def camp(i,x,z,t,lv,dress=None): P['camps'].append({'id':i,'p':[x,round(hy(x,z),2),z],'t':t,'lv':lv}); take(x,z,9)
def chest(x,z,yaw=0,y=None): P['chests'].append([x,round(hy(x,z) if y is None else y,2),z,yaw]); take(x,z,1.6)
def feath(x,z,dy=1.6): P['feathers'].append([x,round(hy(x,z)+dy,2),z])
def ore(t,x,z): P['ores'].append([t,x,round(hy(x,z),2),z]); take(x,z,2.2)
SH=shrine()
def lamp(i,n,x,z,yaw,y=None): y=put(SH,x,z,0,y); P['lamps'].append({'id':i,'n':n,'p':[x,round(y,2),z],'y':yaw}); take(x,z,4); LT.append((np.array([x,y+3.2,z]),np.array([1.,.55,.25])*.0,1.))
# ---- points of interest first, nature fills the rest
lamp('kiyi','Kül Kıyısı',-84,452,0); lamp('ova','Mezar Ovası',-52,352,180); lamp('kapi','Güney Kapısı',11,196,180); lamp('meydan','Kandil Meydanı',-13,33,180,27.); lamp('ocak','Tarikat Ocağı',-226,112,-90); lamp('yarik','Kor Yarığı',-344,2,60); lamp('orman','Fısıltı Ormanı',330,-52,150); lamp('agac','Ana Ağaç',372,-128,0); lamp('manastir','Batık Manastır',262,384,120); lamp('yuva','Anka\'nın Boynu',34,-250,180); lamp('taht','Kafatası Tahtı',8,-420,180)
# START: burned fishing village on the shore of the ash sea
for k,(x,z,a) in enumerate(((-122,474,1.2),(-72,480,-1.4),(-128,444,1.6),(-62,436,-1.9),(-110,424,.6))): put(ruin(k+3),x,z,a); take(x,z,7)
put(wagon(3,.35),-78,462,.7); put(wagon(5),-108,452,2.2); take(-78,462,3); take(-108,452,3)
f_,_=feather(20.,2); put(f_,-104,488,.6); take(-104,488,4)
# PLAIN: rows of graves around the road, dead trees, spider lilies
GR=[grave(k)[0] for k in range(7)]; ng=0
for cx,cz,a,nx,nz in((-104,372,.35,12,7),(-24,392,-.5,9,6),(-150,356,.1,8,6),(6,338,.2,7,5)):
    for i in range(nx):
        for j in range(nz):
            u,v=(i-nx/2)*3.1+R_.normal()*.25,(j-nz/2)*4.3+R_.normal()*.3; x,z=cx+u*np.cos(a)+v*np.sin(a),cz-u*np.sin(a)+v*np.cos(a)
            if R_.rand()<.84 and at(rd,x,z)[0]>4.5: inst('grave%d'%R_.randint(7),x,z,a+R_.normal()*.10,R_.uniform(.9,1.25)); ng+=1
    take(cx,cz,max(nx*1.6,nz*2.1))
for k,(x,z,s_) in enumerate(((-136,398,1.3),(20,372,1.),(-190,330,1.5),(44,420,.9),(-40,300,.8),(-168,410,1.),(96,372,1.2))): q_,_=feather(13.*s_,k+4); put(q_,x,z,R_.uniform(0,6)); take(x,z,3)
put(saint(9.,2),-66,398,.5); take(-66,398,3); put(saint(6.5,2),-22,268,1.2); take(-22,268,3); put(wagon(8,.5),-52,322,1.); put(wagon(9),-46,330,2.6); put(wagon(10,-.3),-58,334,.3); take(-52,328,8)
for k,(x,z,a) in enumerate(((60,340,.3),(-200,300,1.2),(-140,300,2.),(110,330,.8),(130,284,-.4),(-216,226,.5))): put(ruin(k+20),x,z,a); take(x,z,7)
# FACTORY shelf
for sx,sz in((-1,-1),(1,-1),(-1,1)): put(crane(),-250+sx*40,118+sz*32,face(-250+sx*40,118+sz*32,-250,118),hy(-250+sx*40,118+sz*32)); take(-250+sx*40,118+sz*32,6)
for k in range(10): a=k*.628+.2; x,z=-250+np.cos(a)*46,118+np.sin(a)*42; (at(rd,x,z)[0]>5) and put(lp,x,z,-a+np.pi)
for x,z,a in((-292,132,1.6),(-290,108,1.5),(-262,160,3.),(-236,160,3.2)): put(hut(int(-x)),x,z,a); take(x,z,6)
# SCAR: the wound. rails, scaffolds, Kor clusters on the walls
RL=np.array(RP[2]); seg_=RL[30:150]; off=n_(np.cross(np.gradient(seg_,axis=0),[0,1.,0]))*3.4; q_=seg_+off; q_[:,1]=at(HM,q_[:,0],q_[:,2])+.04
for k in range(0,len(q_)-13,12): put(rail(q_[k:k+13]),0,0,0,0.,name='s_%d_%d'%(np.floor(q_[k+6,0]/48),np.floor(q_[k+6,2]/48)),hull=False)
for k in(8,33,52,76,97): v=q_[k+1]-q_[k]; put(cart(k!=33),q_[k,0],q_[k,2],np.arctan2(v[0],v[2]),q_[k,1]+.12)
CR=[crystals(40+k,9+k%3*3,[5,8,12,16,6][k],[1.6,2.2,3.4,4.,2.6][k])[0] for k in range(5)]
def bigc(x,z,rs): k=rs.randint(5); put(CR[k],x,z,rs.uniform(0,6),hy(x,z)-.4,sc=rs.uniform(.7,1.15)); HU.append(np.array([[x+a*1.3,hy(x,z)+y,z+b*1.3] for a in(-1,1) for b in(-1,1) for y in(-1,4)]))
print('scar crystals',scatter(74,cut*ss(1.4,.9,slope)+ss(.7,1.2,slope)*s*.35,4.5,bigc,5.2,1.35,11),scatter(30,s*(1-cut)*.7,4.,bigc,6,.8,12))
for k,(x,z,a) in enumerate(((-330,-22,1.1),(-398,-66,.6),(-440,-112,.9),(-300,26,2.0))): put(scaffold(9.4,7.),x,z,a); take(x,z,5)
for x,z in((-318,-30),(-452,-96),(-396,-108)): put(crane(),x,z,R_.uniform(0,6)); take(x,z,5)
for x,z,a in((-286,44,2.5),(-300,56,2.2),(-316,40,1.)): put(hut(int(-x)+3),x,z,a); take(x,z,6)
# FOREST: the mother tree in the middle of a clearing
MT=tree(77,64.,0,1.3); put(MT[0],386,-150,.5,hull=False); CH.setdefault('f_mother',M()).add(MT[1],RY(.5),(386,hy(386,-150),-150)); HU.append(np.array([[386+np.cos(a)*4.4,hy(386,-150)+y,-150+np.sin(a)*4.4] for a in np.arange(8)*np.pi/4 for y in(-2,18)])); take(386,-150,11); LT.append((np.array([386,hy(386,-150)+9,-141.]),np.array([.25,1.,.85])*9,34.)); LT.append((np.array([372,hy(372,-150)+5,-150.]),np.array([.25,1.,.85])*5,22.))
def tr(x,z,rs): inst('tree%d'%rs.randint(6),x,z,None,rs.uniform(.62,1.18),-.2)
take(368,-120,17); print('trees',scatter(270,f**1.5,5.2,tr,7.,.75,3))
print('mush',scatter(150,f*.9,1.8,lambda x,z,rs:(inst('mush%d'%rs.randint(4),x,z,None,rs.uniform(.35,1.35)),LT.append((np.array([x,hy(x,z)+2.6,z]),np.array([.18,.85,1.])*1.7,8.))) if rs.rand()<1 else None,4.4,.8,4))
for k in range(26): a=k*2.4; r=9+k*.62; x,z=386+np.cos(a)*r,-150+np.sin(a)*r; (at(rd,x,z)[0]>5) and inst('mush%d'%(k%4),x,z,None,R_.uniform(.25,.7))
print('ferns',scatter(900,f,.7,lambda x,z,rs:inst('fern',x,z,None,rs.uniform(.7,1.6),-.05),3.6,.9,5))
for k,(x,z,a) in enumerate(((410,-96,.4),(320,-128,1.4),(430,-190,2.),(352,-210,.2),(300,-60,1.2))): put(ruin(k+40),x,z,a); take(x,z,7)
put(saint(8.,4),356,-108,1.2); take(356,-108,3)
# MONASTERY on the black lake
put(bell(3.6),338,318,.6,hy(338,318)-.35,RZ(.16)); take(338,318,5)
for (x,z,a,n,b) in((330,302,0,8,0),(330,343,0,7,1),(309,322,np.pi/2,8,1),(351,322,np.pi/2,7,1)): put(cloister(n,int(x+z),True),x,z,a,LAKE+.75)
for k,(x,z,h,t,r) in enumerate(((292,300,26,.13,4.2),(372,300,20,-.20,3.8),(352,372,30,.10,4.4),(286,356,15,.28,3.6),(392,366,18,-.16,3.6))): put(tower(h,r,k+60,k!=3,True),x,z,k*1.1,LAKE-2.,RZ(t)); take(x,z,7)
for k in range(40): a=R_.uniform(0,6.28); r=R_.uniform(36,104); x,z=330+np.cos(a)*r,322+np.sin(a)*r; (at(rd,x,z)[0]>5 and free(x,z,1.5)) and (inst('grave%d'%R_.randint(7),x,z,None,R_.uniform(1.,1.7),.05),take(x,z,1.5))
for k in range(16): a=k*.3927; x,z=330+np.cos(a)*30,322+np.sin(a)*30; (at(rd,x,z)[0]>5) and put(lp4 if k%4==0 else barrel(),x,z,0) if k%4==0 else None
for k,(x,z) in enumerate(((276,376),(300,350),(316,336),(336,300),(334,276),(318,244),(364,332),(390,338))): put(lamp_post(3.4,1,k),x+2.6,z+1.4,R_.uniform(0,6),max(hy(x+2.6,z+1.4),LAKE-.3))
put(saint(10.,4),330,352,np.pi,LAKE+.6); take(330,352,3)
# SKULL plateau: ring of leaning feathers and crystals around the arena, thrones of bone
for k in range(18): 
    a=k*2*np.pi/18; x,z=np.sin(a)*46,-452+np.cos(a)*46
    if at(rd,x,z)[0]<9 or z<-478: continue
    q_,_=feather(R_.uniform(11,19),k+60); put(q_,x,z,a+np.pi/2,hy(x,z)-1,RZ(R_.uniform(-.1,.2))); take(x,z,4)
for k in range(14): a=k*.4488+.2; r=R_.uniform(43,50); x,z=np.sin(a)*r,-452+np.cos(a)*r; (at(rd,x,z)[0]>8) and (put(CR[k%5],x,z,k,sc=.7),take(x,z,4))
# neck pass: vertebra lying on the ground, feathers
for k,(x,z) in enumerate(((58,-232),(-8,-306),(-74,-318),(22,-362))): put(CR[(k*2)%5],x,z,k,sc=.8); take(x,z,4); q_,_=feather(15.,k+90); put(q_,x+7,z+5,k); take(x+7,z+5,3)
# floating islands with zip lines, one long line down from the skull
FI=[(-62,96,-404,9.,3),(-104,104,-350,11.,4),(66,102,-388,10.,5),(110,96,-330,12.,6),(-150,86,-286,10.,7),(168,78,-268,9.,8)]
for x,y,z,r,sd in FI: put(floatrock(sd,r),x,z,sd,y-r*.10,cell=120.,name='i_%d'%sd); q_,qf=deadtree(sd,6.); put(q_,x+r*.35,z,0,y,name='i_%d'%sd,hull=False)
def zl(a,b): P['zips'].append([round(float(v),2) for v in(*a,*b)]); g=M(); [g.strip([[p_[0],p_[1]-3.4,p_[2]],[p_[0],p_[1]+.5,p_[2]]],[.16,.09],'iron',6) for p_ in(a,b)]; t=np.linspace(0,1,12)[:,None]; L=np.array(a)*(1-t)+np.array(b)*t; g.strip(L+[0,.12,0],.035,'crystal',4,m=4.,e=1.7,cap=False); put(g,0,0,0,0.,name='z_%d'%len(P['zips']),hull=False)
gz=lambda x,z,h=3.0:(x,hy(x,z)+h,z); iz=lambda i,dx=0,dz=0:(FI[i][0]+dx,FI[i][1]+3.0,FI[i][2]+dz)
zl(gz(-30,-428),iz(0,4,-3)); zl(iz(0,-4,3),iz(1,4,-4)); zl(iz(1,-5,4),iz(4,3,-5)); zl(iz(4,-3,5),gz(-196,-206)); zl(gz(30,-430),iz(2,-4,-4)); zl(iz(2,4,4),iz(3,-4,-5)); zl(iz(3,5,4),iz(5,-3,-4)); zl(iz(5,4,4),gz(262,-228)); zl((24,41.2,-126),gz(60,-214)); zl(gz(-206,110),gz(-182,30)); zl(gz(-352,-14,4.),gz(-300,70))
# feathers to collect, chests, ores, camps
for x,z,dy in((-104,492,2.),(-66,404,2.),(-150,360,1.6),(20,376,2.),(-36,46,2.),(36,60,1.6),(0,150,1.6),(-52,-60,1.6),(52,-60,1.6),(0,-140,1.6),(150,-60,1.6),(-150,60,1.6),(118,96,1.6),(-90,-150,1.6),(-344,-20,1.6),(-430,-94,1.6),(-470,-160,1.6),(-286,56,1.6),(-256,150,1.6),(318,-90,1.6),(386,-134,2.),(420,-200,1.6),(352,-240,1.6),(300,20,1.6),(330,336,1.6),(300,230,1.6),(398,344,1.6),(240,320,1.6),(-30,-300,1.6),(30,-440,1.6)): feath(x,z,dy)
for i in range(6): P['feathers'].append([FI[i][0],FI[i][1]+1.8,FI[i][2]])
for x,z,yaw in((-118,480,140),(-166,372,60),(34,398,-60),(-206,304,30),(120,322,200),(-50,62,130),(58,-120,0),(-58,-112,90),(140,70,-120),(-138,-60,60),(-306,40,140),(-462,-140,120),(-404,-60,30),(-270,-226,0),(-292,96,90),(404,-150,-90),(300,-120,80),(440,-90,-120),(344,-262,10),(250,-250,20),(318,312,130),(346,336,-140),(402,350,-100),(272,262,40),(-70,-334,60),(40,-280,-60),(-24,-478,20),(24,-478,-20)): chest(x,z,yaw)
for i in(1,3): P['chests'].append([FI[i][0]-2,FI[i][1]+.02,FI[i][2]+2,40])
# veins inside the build area of the Hearth, so the first production line fits next to the depot
for t,a0 in(('demir',.3),('demir',1.5),('kor',2.4),('akim',3.6),('kristal',4.5),('kor',5.3)):
    done=False
    for r_ in np.arange(24,54,3.):
        for da in np.linspace(-.5,.5,9):
            x,z=round(-250+r_*np.sin(a0+da),1),round(118+r_*np.cos(a0+da),1)
            if at(slope,x,z)[0]<.08 and at(rd,x,z)[0]>4.5 and all((x-a)**2+(z-b)**2>(min(c,8)+4.5)**2 for a,b,c in taken if c<20): ore(t,x,z); take(x,z,5); done=True; break
        if done: break
    if not done: print('no room for base vein',t)
rs=np.random.RandomState(5)
for t,n,mk in(('demir',9,near((-250,118),110)),('demir',8,s),('kor',14,s),('akim',7,near((330,318),190)),('akim',6,near((-70,360),200)),('kristal',12,f),('kristal',5,near((0,-330),110)),('demir',6,near((-70,360),210)),('kor',4,near((0,-330),120))): scatter(n,mk,2.4,lambda x,z,r:ore(t,round(x,1),round(z,1)),7.,.6,rs.randint(999))
for c_ in(('k_kiyi',-70,410,['yanki_er','yanki_er'],1),('k_ova1',-130,346,['yanki_er','yanki_er','yanki_er2'],2),('k_ova2',28,310,['yanki_er','yanki_er2','yanki_dokuyan'],3),('k_ova3',-196,276,['orumcek','orumcek','yanki_er'],4),('k_kervan',96,312,['yanki_er2','yanki_er2','yanki_dokuyan'],5),('k_yarik1',-300,14,['fenerci','muhafiz'],6),('k_yarik2',-368,-62,['yanki_er2','yanki_dev','yanki_er'],8),('k_yarik3',-446,-126,['yanki_dokuyan','yanki_er2','yanki_er2','yanki_dokuyan'],9),('k_orman1',340,-20,['orumcek','orumcek','orumcek'],7),('k_orman2',334,-160,['yanki_dokuyan','orumcek','orumcek'],9),('k_orman3',412,-214,['yanki_dev','yanki_dokuyan'],10),('k_orman4',300,-246,['orumcek','orumcek','yanki_dokuyan','orumcek'],10),('k_gol1',238,306,['yanki_er2','yanki_er2','yanki_er'],9),('k_gol2',306,236,['yanki_dokuyan','yanki_dokuyan','yanki_er2'],11),('k_gol3',396,338,['yanki_dev','yanki_er2'],12),('k_boyun1',22,-214,['muhafiz','muhafiz','fenerci'],12),('k_boyun2',-46,-312,['yanki_dev','yanki_er2','yanki_dokuyan'],14),('k_boyun3',-14,-382,['muhafiz','fenerci','muhafiz','muhafiz'],15),('k_bati',-330,-232,['yanki_er2','orumcek','yanki_dokuyan'],11),('k_dogu',240,-22,['muhafiz','fenerci'],8)): camp(*c_)
P['start']=[-96,round(hy(-96,470),2)+.1,470,180]; P['factory']=[-250,25.0,118,0]; P['raid0']=[-206,round(hy(-206,98),2),98,0]; P['raid1']=[-238,round(hy(-238,182),2),182,0]
# nature fill
DT=0; print('dead',scatter(170,np.clip(p*.55+near((0,-330),150)*.4+land*(1-f)*(1-s)*.18,0,1),3.,lambda x,z,rs:inst('dead%d'%rs.randint(4),x,z,None,rs.uniform(.6,1.5)),6.,.7,6)); print('rocks',scatter(420,np.clip(.35+slope*.6,0,1)*land*(1-lk),1.8,lambda x,z,rs:inst('rock%d'%rs.randint(5),x,z,None,rs.choice([.35,.6,1.,1.7,2.6],p=[.3,.3,.22,.13,.05]),-.15),5.6,1.3,7)); print('small crystals',scatter(150,np.clip(s*.9+near((0,-400),110)*.7+p*.05,0,1),1.4,lambda x,z,rs:(inst('cry%d'%rs.randint(4),x,z,None,rs.uniform(.4,1.1),-.1),LT.append((np.array([x,hy(x,z)+1,z]),np.array([1.,.28,.07])*1.8,8.))),4.4,1.2,8))
print('lake dead',scatter(26,lk,3.5,lambda x,z,rs:inst('dead%d'%rs.randint(4),x,z,None,rs.uniform(.8,1.3)),6.,.6,9))
