"""Score of the Ash Age. Everything grows out of one tune: Mina's lullaby (D minor, 3/4)."""
import sys; sys.path.insert(0,'/home/user/pipeline')
import music_gen as mg
from music_gen import *
O='/home/user/kul/assets/music/'
NIN=[(69,2),(65,1),(67,2),(64,1),(65,1),(64,1),(62,1),(61,3),(69,2),(70,1),(67,2),(69,1),(65,1),(64,1),(61,1),(62,3)]       # 24 beats
NI2=[(74,2),(72,1),(70,2),(69,1),(70,1),(69,1),(67,1),(69,3),(74,2),(77,1),(76,2),(72,1),(70,1),(67,1),(64,1),(65,1.5),(64,1.5),(62,3)]
HAR=[[50,57,65],[48,55,64],[46,53,62],[45,57,61],[43,55,62],[46,55,62],[45,57,61],[50,57,62]]
def box(m,d,vel=.5): return np.asarray(bell(m,2.6,vel*.9))*.6+np.asarray(harp(m,2.0,vel))[:int(2.6*SR)][:len(bell(m,2.6,.5))].mean() if False else bell(m,2.8,vel)
def up(L,k): return [(n+k if n is not None else None,l) for n,l in L]
def tema():
    bt=60/72; B=3*bt; M=Mix(40*B)
    for b in range(40):
        t=b*B; c=HAR[b%8]
        if b<8 or b>=36:
            if b%2==0: ch(M,'pad',t,[38,45,50],pad,2*B,.6,vel=.5,cut=480)
        else:
            for i,n in enumerate([c[0],c[1],c[2],c[1]+12,c[2],c[1]]): M.add('pno',t+i*bt/2,piano(n,2.6,.34+.12*(i==0)),.75,pan=(i%3-1)*.2)
        if b>=16 and b<36: ch(M,'str',t,[c[0]-12,c[0]]+c[1:],strings,B,.40+.22*(b>=24),vel=.55,bright=.65,att=.5,rel=.9)
        if 24<=b<36: ch(M,'chr',t,[c[1]+12,c[2]+12],choir,B,.55,vel=.55); M.add('dr',t,taiko(.75,50),.8); M.add('dr',t+2*bt,taiko(.4,62),.6)
        if b in(16,24): M.add('fx',t-1.8,rev_noise(1.8),.7); M.add('fx',t,boom(.8),.9)
        if b in(0,4,36): M.add('bl',t,bell(38,6,.6),.5)
    mel(M,'box',0,bt,up(NIN,12),lambda n,d,**k: bell(n,2.8,.45),.55); mel(M,'ney',8*B,bt,NIN,ney,.8,vel=.65,slide=-.7); mel(M,'vln',16*B,bt,NI2,strings,.7,vel=.75,bright=1.1,att=.1); mel(M,'vln',24*B,bt,up(NIN,12),strings,.85,vel=.85,bright=1.35,att=.06); mel(M,'chm',28*B,bt,NI2[8:],choir,.7,vel=.8); mel(M,'box',32*B,bt,up(NI2,12),lambda n,d,**k: bell(n,2.8,.4),.5)
    return M.render({'pad':(.8,3.6,.4),'pno':(1,2.8,.34),'str':(.85,3,.4),'chr':(.8,3.6,.5),'chm':(.7,3.6,.5),'dr':(.9,2.8,.28),'fx':(.7,3,.4),'bl':(.8,4,.6),'box':(.8,3.4,.5),'ney':(.85,3.2,.45),'vln':(.8,3,.4)},lufs=.115)
def sehir_gece(): # the city that whispers: cello, slow pulse, a tired tune in the chimneys
    bt=60/70; bars=32; M=Mix(bars*4*bt); P=[[38,53,57,62],[38,53,58,62],[36,52,55,60],[33,52,57,61],[34,53,58,62],[31,50,55,58],[33,52,57,61],[38,53,57,62]]; r=rng(3)
    for b in range(bars):
        t=b*4*bt; c=P[b%8]; ch(M,'pad',t,c[1:],pad,4*bt,.40,vel=.45,cut=760); M.add('cel',t,strings(c[0],4*bt,vel=.55,bright=.6,att=.35,rel=.8),.75); M.add('hb',t,kick(.45,42,.6),.7); M.add('hb',t+.34*bt,kick(.28,42,.5),.6)
        if b>=4:
            for i in range(8): 
                if (i*3+b)%8<5: M.add('hrp',t+i*bt/2,harp([c[1],c[3],c[2]+12,c[1]+12,c[3]][(i*2+b)%5],2.2,.34+.08*(i==0)),.55,pan=.45*np.sin(i*1.7+b))
        if b>=12: [M.add('per',t+x*bt,tek(.32,i),.5,pan=.3) for i,x in enumerate((1.5,3,3.25))]; M.add('per',t+2*bt,dum(.45),.7)
        if b%8==0: M.add('bl',t,bell(50,6,.5),.45)
        if b>=20 and b<28: ch(M,'chr',t,[c[1]+12,c[2]+12],choir,4*bt,.42,vel=.5)
    A=[(69,3),(65,1),(67,3),(64,1),(65,2),(64,1),(62,1),(61,4),(None,2),(69,2),(70,3),(67,1),(69,2),(65,1),(64,1),(62,6),(None,2)]; mel(M,'ney',8*4*bt,bt,A,ney,.62,vel=.6,slide=-1); mel(M,'vln',20*4*bt,bt,up(A,0),strings,.6,vel=.7,bright=1.0,att=.15)
    return M.render({'pad':(.8,3.4,.4),'cel':(.8,2.8,.35),'hb':(.8,1,.1),'hrp':(.75,2.8,.4),'per':(.6,2.2,.35),'bl':(.8,4,.65),'chr':(.7,3.6,.55),'ney':(.8,3.4,.5),'vln':(.75,3,.45)},lufs=.105)
def orman(): # glass forest: chimes that almost spell the lullaby, voices behind them
    bt=60/58; bars=20; M=Mix(bars*4*bt); P=[[38,57,64,69],[41,60,64,71],[36,55,64,67],[40,59,62,67],[34,58,62,69],[41,57,60,67],[33,57,61,64],[38,57,62,69]]; r=rng(8)
    for b in range(bars):
        t=b*4*bt; c=P[b%8]; ch(M,'pad',t,c,pad,4.6*bt,.42,vel=.45,cut=1500); 
        for i in range(8):
            if r.random()<.62: M.add('gls',t+(i/2+r.uniform(-.03,.03))*bt,bell(c[1+i%3]+12*(1+(i+b)%2),3.4,.22+.12*r.random()),.55,pan=r.uniform(-.7,.7))
        if b%2==1: ch(M,'chr',t,[c[1]+12,c[2]+12],choir,3.6*bt,.36,vel=.42,vow='o' if False else 'a',seed=b)
        if b%4==0: M.add('low',t,boom(.35,3.5),.6); M.add('low',t,strings(c[0],8*bt,vel=.4,bright=.4,att=1.5,rel=2),.6)
        if b%4==3: M.add('fx',t+2*bt,rev_noise(1.8,1500,8000),.35)
    mel(M,'ney',6*4*bt,bt,[(69,3),(65,2),(67,3),(None,2),(64,2),(65,2),(62,1),(61,5),(None,4),(69,3),(70,2),(67,3),(None,1),(65,2),(64,2),(62,6)],ney,.55,vel=.5,slide=-1.2)
    return M.render({'pad':(.8,4,.5),'gls':(.8,4,.55),'chr':(.8,4,.6),'low':(.8,3,.3),'fx':(.7,3.5,.5),'ney':(.8,3.8,.6)},lufs=.10)
def corak(): # open ash plains: a drone, a far drum, a voice nobody answers
    bt=60/60; bars=20; M=Mix(bars*4*bt); r=rng(12)
    for b in range(bars):
        t=b*4*bt
        if b%2==0: ch(M,'drn',t,[26,38,45],pad,8.5*bt,.7,vel=.6,cut=380); M.add('drn',t,strings(38+[0,0,-2,-4,0,1,-2,0,0,0][b//2%10],8*bt,vel=.45,bright=.45,att=2,rel=2.5),.7)
        if b%2==1: M.add('dr',t,taiko(.6,44,2),.8); M.add('dr',t+.75*bt,taiko(.35,48,1.6),.7)
        if b%4==2: M.add('dr',t+3*bt,taiko(.4,58,1.4),.6)
        if b>=10 and b%2==0: ch(M,'chr',t,[50,57,58 if b%4 else 60],choir,7*bt,.35,vel=.5,seed=b)
        if b%5==4: M.add('ice',t+r.uniform(0,2),bell(r.choice([81,82,86]),4,.3),.3,pan=r.uniform(-.6,.6))
    mel(M,'ney',2*4*bt,bt,[(69,4),(70,1),(69,1),(65,2),(67,4),(None,2),(64,2),(65,1),(64,1),(62,2),(61,6),(None,6),(74,4),(72,1),(70,1),(69,4),(None,2),(67,2),(65,2),(64,1),(61,1),(62,8)],ney,.75,vel=.7,slide=-1.8)
    return M.render({'drn':(.85,3.5,.35),'dr':(.8,3.2,.4),'chr':(.75,4,.6),'ice':(.7,4,.7),'ney':(.8,4,.6)},lufs=.10)
def saray(): # drowned monastery: organ and a procession of voices
    bt=60/54; bars=16; M=Mix(bars*4*bt); P=[[38,50,57,62,65],[34,50,58,62,65],[43,50,55,62,70],[45,52,57,61,64],[41,53,57,60,69],[43,50,58,62,67],[45,52,57,61,64],[38,50,57,62,66]]
    for b in range(bars):
        t=b*4*bt; c=P[b%8]
        for n in c: x=T(4*bt+.4); e=np.clip(x/.12,0,1)*np.clip((4*bt+.4-x)/.4,0,1); y=sum(np.sin(2*np.pi*f(n)*h*x+h)*a for h,a in((.5,.35),(1,.6),(2,.45),(3,.18),(4,.22),(8,.08)))*e; M.add('org',t,np.stack([y,y],1),.085)
        ch(M,'chr',t,[c[1],c[2]] if b%2==0 else [c[2],c[3]],choir,3.8*bt,.5,vel=.55,seed=b)
        if b%4==0: M.add('bl',t,bell(38,7,.7),.6)
        if b>=8: ch(M,'chh',t,[c[3]+12,c[4]+12],choir,3.6*bt,.35,vel=.45); M.add('low',t,taiko(.4,42,2.2),.7)
    mel(M,'sol',4*4*bt,bt,[(69,2),(65,1),(67,1),(64,2),(65,1),(64,1),(62,2),(61,4),(None,2),(69,2),(70,1),(67,1),(69,2),(65,1),(64,1),(61,2),(62,6)],choir,.75,vel=.7); mel(M,'vln',10*4*bt,bt,up(NI2,0),strings,.6,vel=.65,bright=.9,att=.2)
    return M.render({'org':(1,4.5,.5),'chr':(.8,4.5,.6),'chh':(.7,4.5,.6),'bl':(.8,5,.7),'low':(.8,3,.4),'sol':(.75,4.5,.6),'vln':(.7,4,.5)},lufs=.105)
def ote(): # the Phoenix's dream: the lullaby backwards over a wrong chord
    bt=60/48; bars=14; M=Mix(bars*4*bt); r=rng(21); rv=[(n,l) for n,l in NIN[::-1]]
    for b in range(bars):
        t=b*4*bt
        if b%2==0: ch(M,'pad',t,[26,33,44,50,51],pad,9*bt,.5,vel=.6,cut=620); ch(M,'chr',t+bt,[56,57,63],choir,6*bt,.34,vel=.5,seed=b)
        M.add('hb',t,kick(.55,38,.8),.8); M.add('hb',t+.42*bt,kick(.35,38,.7),.7); M.add('fx',t+2*bt,rev_noise(2.2,200,3500),.5)
        for i in range(3): M.add('bx',t+r.uniform(0,3.6)*bt,bell(r.choice([74,75,80,81,86,87]),4,.25),.4,pan=r.uniform(-.8,.8))
    mel(M,'bx2',2*4*bt,bt,up(rv,12),lambda n,d,**k: bell(n,3.4,.4)[::-1]*.9 if n%2 else bell(n,3.4,.4),.55); mel(M,'sol',8*4*bt,bt,rv,choir,.55,vel=.6)
    return M.render({'pad':(.85,4,.4),'chr':(.8,5,.7),'hb':(.85,1.4,.15),'fx':(.7,4,.5),'bx':(.7,5,.7),'bx2':(.8,5,.65),'sol':(.75,5,.7)},lufs=.10)
def battle(): # 150 bpm, low strings and drums, the lullaby as a war cry
    bt=60/150; bars=40; M=Mix(bars*4*bt); P=[38,38,34,33,38,38,43,45]; C=[[50,57,62,65],[50,57,62,65],[50,58,62,65],[52,57,61,64],[50,57,62,69],[50,57,62,65],[50,55,62,67],[52,57,61,67]]
    for b in range(bars):
        t=b*4*bt; r0=P[b%8]; c=C[b%8]; hv=b>=16
        for i in range(16):
            if i%4!=1 or hv: M.add('ost',t+i*bt/4,strings([c[0],c[0],c[1],c[0],c[2],c[1],c[0],c[1]][i%8],bt*.18,vel=.9 if i%4==0 else .5,bright=1.5,att=.01,rel=.07),.7,pan=.2 if i%2 else -.2)
        for i in range(8): M.add('bas',t+i*bt/2,growl(r0-(12 if r0>40 else 0),bt*.40,.85),.62)
        if b>=4: drums(M,t,bt,b,hv)
        if b>=8 and b%2==0: ch(M,'brs',t,[c[0]-12,c[1]-12,c[2]-12],brass,1.4*bt,.5)
        if b>=16: ch(M,'chr',t,[c[2],c[3],c[2]+12],choir,3.7*bt,.5,vel=.75,seed=b)
        if b%8==0: M.add('fx',t,crash(.9),.7); M.add('fx',t,boom(.9),.8); M.add('fx',t-1.4 if t>2 else t,rev_noise(1.4),.6)
        if b%8==7: [M.add('tk',t+(2+i/4)*bt,taiko(.5+.06*i,82-i*3,.6,i),.8) for i in range(8)]
    L=[(n,l*4/3) for n,l in NIN]; mel(M,'ld',8*4*bt,bt,up(L,12),strings,.85,vel=.95,bright=2.0,att=.03); mel(M,'ld',16*4*bt,bt,up(L,12),strings,.95,vel=1,bright=2.2,att=.03); mel(M,'ld2',16*4*bt,bt,L,brass,.6); mel(M,'chm',24*4*bt,bt,[(n+0,l*4/3) for n,l in NI2],choir,.9,vel=.95); mel(M,'ld',32*4*bt,bt,[(n,l*4/3) for n,l in NI2],strings,.9,vel=1,bright=2.2,att=.03)
    return M.render({'bas':(.72,0,0),'ost':(.85,1.4,.2),'tk':(.8,1.8,.22),'db':(.65,1,.12),'kk':(.85,0,0),'sn':(.7,1.4,.2),'hh':(.5,0,0),'fx':(.8,2.6,.3),'brs':(.8,2.2,.3),'ld':(.8,2.2,.32),'ld2':(.7,2.2,.32),'chr':(.75,3,.45),'chm':(.75,3,.45)},lufs=.155)
def go(n):
    try: x=globals()[n](); save(O+n+'.ogg',x,.6); return n,round(len(x)/SR,1),os.path.getsize(O+n+'.ogg')//1024,round(float(np.abs(x).max()),2)
    except Exception as e: import traceback; return n,traceback.format_exc()[-500:]
if __name__=='__main__':
    L=['tema','sehir_gece','corak','saray','orman','ote','battle']; L=[a for a in L if len(sys.argv)<2 or a in sys.argv[1:]]
    with mp.Pool(3) as p:
        for r in p.imap_unordered(go,L,chunksize=1): print(*r,flush=True)
