"""New sound effects of the Ash Age (synthesised here, no samples)."""
import sys; sys.path.insert(0,'/home/user/pipeline')
import sfx_gen as g
from sfx_gen import *
O='/home/user/kul/assets/sfx/'; S={}
R=lambda d,k=2: (T(d)/d)**k
def crackle(d,s,rate=300,k=3): return grit(d,rate,1500,11000,s,k)
def toll(p,d=5,k=.8): t=T(d); return sum(a*np.sin(2*np.pi*p*q*t+i)*np.exp(-t*k*(1+.6*i)) for i,(q,a) in enumerate([(.5,.6),(1,1),(1.19,.55),(1.5,.4),(2,.6),(2.52,.3),(3.01,.25),(4.2,.12)]))
S.update({
'bell':lambda: V(lay((0,toll(138,4.5),.55),(0,click(.04,600,5000,1),.4),(0,thud(70,.3,12),.3)),3.2,.45),
'charge':lambda: lay((0,sweep(.55,160,640,1.6)*R(.55,1.5),.25),(0,nsweep(.55,500,5200,.5,3,lambda t:t**1.6),.7),(0,choir(62,.5,.4),.2)),
'dash_cut':lambda: V(lay((0,whoosh(.20,900,7500,31,.45,.25),1),(.03,metal(3100,.4,14,4),.10),(.06,click(.05,3000,14000,2),.5),(.05,thud(90,.12,30),.4)),1.0,.18),
'breath':lambda: V(lay((0,nsweep(.9,900,420,.5,4,lambda t:np.sin(np.pi*t)**1.5),.8),(.15,choir(74,.7,.35),.25)),1.8,.35),
'sheath':lambda: V(lay((0,nsweep(.16,5200,7800,.25,5),.6),(.14,metal(2350,.5,13,5),.22),(.14,click(.03,1800,9000,6),.8),(.145,thud(170,.06,50),.4)),1.0,.16),
'reload':lambda: lay((0,click(.03,1200,7000,7),.7),(.10,nsweep(.09,1500,3200,.4,8),.5),(.21,click(.035,900,6000,9),.9),(.21,thud(140,.07,45),.5)),
'reload_ok':lambda: V(lay((0,click(.03,1500,9000,7),.9),(0,thud(130,.09,35),.6),(.01,bell(91,.9,.7),.55),(.05,bell(98,.8,.5),.4)),1.1,.2),
'rail':lambda: V(lay((0,sweep(.35,2600,90,.5)*np.exp(-T(.35)*6),.5),(0,zap(.45,11,8),.5),(0,boom(.6,1.2),.8),(0,click(.06,1200,15000,12),1.0),(.02,whoosh(.5,6000,500,13,.6,.05),.5)),1.8,.28),
'trap':lambda: lay((0,metal(680,.4,14,3),.22),(0,click(.03,900,6000,14),.9),(.06,ice(.4,15),.35)),
'bloom':lambda: V(lay((0,nsweep(.6,300,2200,.7,16,lambda t:np.sin(np.pi*t)**1.2),.5),*[(.05*i,bell(n,1.3,.5),.32) for i,n in enumerate([74,77,81,86,89])]),2.2,.4),
'beam':lambda: V(lay((0,(np.sin(2*np.pi*(440*T(.9)+3*np.sin(2*np.pi*31*T(.9))))+.5*np.sin(2*np.pi*883*T(.9)))*np.sin(np.pi*T(.9)/.9)**.6,.22),(0,nsweep(.9,3000,7000,.4,17),.35),(0,choir(76,.8,.5),.35)),2.0,.35),
'star':lambda: V(lay((0,whoosh(.35,7000,1500,18,.4,.15),.45),(.10,bell(93,1.4,.6),.5),(.13,bell(100,1.2,.4),.35),(.10,boom(.35,.8),.5)),2.0,.35),
'time':lambda: V(lay((0,sweep(1.0,900,70,.5)*np.exp(-T(1.0)*2.4),.4),*[(.16*i,click(.02,2500,8000,i),.6) for i in range(4)],(0,nsweep(1.0,4000,300,.6,19),.5),(.0,toll(196,2,2),.18)),2.4,.4),
'ice':lambda: V(ice(.6,21),1.6,.28),
'block':lambda: V(lay((0,metal(420,.8,8,7),.32),(0,metal(930,.5,12,8),.18),(0,thud(75,.25,16),.9),(0,click(.05,800,7000,22),.8)),1.3,.2),
'guard':lambda: V(lay((0,metal(330,.7,8,9),.25),(0,thud(88,.18,20),.7),(.02,nsweep(.3,1200,3200,.5,23),.4)),1.2,.2),
'meow':lambda: (lambda d:(lambda t:(lambda fr:filt(sawp(np.cumsum(fr)/SR)+.4*sawp(np.cumsum(fr*2)/SR),500,3400)*np.sin(np.pi*np.clip(t/d,0,1))**.7*.5)(620+340*np.sin(np.pi*t/d)**1.4-160*t/d))(T(d)))(.42),
'ignite':lambda: V(lay((0,fire(.8,24,4),1),(0,sweep(.35,70,260,1.5)*np.sin(np.pi*T(.35)/.35),.5),(.12,boom(.5,1),.7)),1.4,.2),
'glide':lambda: whoosh(.7,350,1300,25,.7,.4)*.8,
'quake':lambda: V(lay((0,filt(noise(int(2.4*SR),26),28,170)*np.sin(np.pi*T(2.4)/2.4)**.8*3,1),(.1,grit(2.0,500,120,2400,27,1.2),1.3),(0,boom(.8,2.4),.7)),2.2,.25),
'open':lambda: V(lay((0,nsweep(1.3,180,520,.4,28)*1.5,.8),(0,grit(1.2,180,200,1800,29,1.5),.8),(1.05,thud(58,.4,11),1),(1.05,metal(260,.7,8,2),.12)),2.0,.3),
'close':lambda: V(lay((0,nsweep(.7,520,200,.4,30)*1.5,.7),(.6,thud(52,.5,9),1.1),(.6,metal(210,.8,8,3),.14),(.6,click(.06,300,3500,31),.8)),2.0,.3),
'shatter':lambda: V(lay((0,ice(.7,32),.9),(0,click(.08,1500,15000,33),1),(0,boom(.5,1),.6),(.05,crackle(.7,34,500,6),1)),1.8,.28),
'wail':lambda: V(lay((0,choir(58,1.6,.6),.5),(0,choir(59,1.6,.5),.4),(0,nsweep(1.6,500,220,.6,35),.6)),3,.5),
})
def beds(n):
    d=22.0; N=int(d*SR); r=rng(len(n)*7+3); W=lambda s,lo,hi: np.stack([filt(noise(N,s),lo,hi),filt(noise(N,s+1),lo,hi)],1); x=np.zeros((N,2))
    def put(y,a,p,v): k=int(a*SR); y=st(y)*v; e=min(len(y),N-k); x[k:k+e]+=(y*np.array([np.sqrt(1-p),np.sqrt(p)]))[:e]
    if n=='amb_forest': # glass trees: creaks, far chimes, drips and a whispering wind
        x+=W(1,250,1100)*(.10+.16*slow(N,.35,2))[:,None]+W(5,2600,5200)*(.016*np.clip(slow(N,1.6,6)*2-1,0,1))[:,None]
        for i in range(16): put(verb(st(bell(r.choice([86,89,91,93,98]),2.5,.3)),3,.7),r.uniform(0,d-5),r.random(),r.uniform(.02,.055))
        for i in range(12): L=r.uniform(.25,.7); t=T(L); fr=r.uniform(180,420); put(filt(sawp(np.cumsum(fr*(1+.35*t/L+.05*np.sin(40*t)))/SR),300,2600)*np.sin(np.pi*t/L)**2,r.uniform(0,d-1),r.random(),r.uniform(.012,.04))
        for i in range(22): t=T(.12); put(np.sin(2*np.pi*(r.uniform(900,1900)*t+900*t*t))*np.exp(-t*45),r.uniform(0,d-1),r.random(),r.uniform(.02,.07))
    if n=='amb_night': # low, almost human breathing under the wind
        x+=W(1,110,480)*(.12+.1*slow(N,.3,2))[:,None]
        for i in range(5): put(verb(st(filt(noise(int(1.8*SR),40+i),260,900)*np.sin(np.pi*T(1.8)/1.8)**2),2.4,.6),r.uniform(0,d-6),r.random(),.06)
        for i in range(3): put(verb(st(np.concatenate([np.sin(2*np.pi*330*T(.4))*np.sin(np.pi*T(.4)/.4)**2,np.zeros(6000),np.sin(2*np.pi*(311-20*T(.8))*T(.8))*np.sin(np.pi*T(.8)/.8)**2])),3,.8),r.uniform(1,d-7),r.random(),.05)
    if n=='amb_city': # murmur, chains, a hammer far away, bells
        x+=W(1,120,520)*.10+W(3,300,1100)*(.045*slow(N,2.2,4))[:,None]
        for i in range(9): put(verb(st(metal(r.uniform(300,900),.7,9,i)),2.6,.7),r.uniform(0,d-4),r.random(),r.uniform(.01,.03))
        put(verb(st(toll(110,5,.7)),4,.8),4,.35,.07); put(verb(st(toll(146.8,5,.7)),4,.8),13,.65,.05)
        for i in range(10): put(crackle(.6,50+i,120,4),r.uniform(0,d-1),r.random(),.10)
    return norm(loopify(x,2.0),.5)
def go(n):
    try:
        if n.startswith('amb_'): save(O+n+'.ogg',beds(n),.35); return n,20
        x=st(S[n]()); a=np.abs(x).max(1); x=x[:np.nonzero(a>a.max()*.002)[0][-1]+1]; k=min(400,len(x)//4); x[-k:]*=np.linspace(1,0,k)[:,None]; x=norm(x,.85)
        if n not in('bell','time','bloom','quake','breath','wail'): x=x.mean(1,keepdims=True)
        save(O+n+'.ogg',x,.5); return n,round(len(x)/SR,1)
    except Exception as e: import traceback; return n,'FAIL '+traceback.format_exc()[-300:]
def hum():
    d=3.0; t=T(d+.5); x=np.sin(2*np.pi*58*t)*.5+np.sin(2*np.pi*116*t+.6*np.sin(2*np.pi*4*t))*.4+np.sin(2*np.pi*174*t)*.25+.18*np.sin(2*np.pi*696*t+1.5*np.sin(2*np.pi*58*t))+filt(noise(len(t),3),300,1500)*.10; save(O+'hum.ogg',norm(loopify(np.tanh(x),.5),.7)[:,None],.4); return 'hum',3
if __name__=='__main__':
    L=[a for a in list(S)+['amb_forest','amb_night','amb_city'] if len(sys.argv)<2 or a in sys.argv[1:]]
    with mp.Pool(3) as p: r=p.map(go,L,chunksize=1)
    print(hum()); print([x for x in r if isinstance(x[1],str)]); print(' '.join('%s:%s'%q for q in r))
