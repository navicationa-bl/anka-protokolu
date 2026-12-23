"""Foliage atlas 2048x1024, 8 cells of 512: 0 teal leaves 1 violet leaves 2 dead twigs 3 ash grass 4 glow grass 5 red spider lily 6 fern 7 hanging vines. alpha = coverage; second image rgb = glow"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from nz import hexc
S=1024; C=[]; G=[]
def cv(h,f=1.): a=np.clip(np.array(lin2(h))*f,0,1); return tuple(int(x*255) for x in a)
def lin2(h): h=h.lstrip('#'); return [int(h[i:i+2],16)/255 for i in(0,2,4)]
def cell(): return Image.new('RGBA',(S,S),(0,0,0,0)),Image.new('RGB',(S,S),(0,0,0))
def leaf(d,g,x,y,a,L,w,c,glow=None,vein=True):
    t=np.linspace(0,1,9); p=np.stack([t*L,np.sin(t*np.pi)**.8*w*(1-.35*t)],1); q=np.vstack([p,(p*[1,-1])[::-1]]); r=np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]]); q=q@r+[x,y]; d.polygon([tuple(z) for z in q],fill=c+(255,)); e=np.array([[0,0],[L*.95,0]])@r+[x,y]
    if vein: d.line([tuple(e[0]),tuple(e[1])],fill=tuple(min(255,int(v*1.6+20)) for v in c)+(255,),width=3)
    if glow: g.line([tuple(e[0]),tuple(e[1])],fill=glow,width=4)
def cluster(cols,gl,seed,n=900):
    r=np.random.RandomState(seed); I,J=cell(); d,g=ImageDraw.Draw(I),ImageDraw.Draw(J)
    for k in range(9): a=r.uniform(0,6.28); d.line([(S/2,S/2),(S/2+np.cos(a)*S*.38,S/2+np.sin(a)*S*.38)],fill=(28,24,30,255),width=8)
    P=[(np.sqrt(r.rand())*S*.43,r.uniform(0,6.28)) for _ in range(n)]; P.sort(key=lambda z:-z[0])
    for i,(q,a) in enumerate(P): f=.42+.75*i/n; x,y=S/2+np.cos(a)*q,S/2+np.sin(a)*q; L=r.uniform(60,104); x=np.clip(x,70,S-70); y=np.clip(y,70,S-70); leaf(d,g,x,y,a+r.normal()*.7,L*.8,L*.20,cv(cols[r.randint(len(cols))],f),cv(gl,.30+.5*(r.rand()>.72)) if r.rand()<.7 else None)
    return I,J
def twigs():
    r=np.random.RandomState(3); I,J=cell(); d=ImageDraw.Draw(I)
    def br(x,y,a,L,w):
        if w<1.5: return
        for k in range(6): a+=r.normal()*.16; nx,ny=x+np.cos(a)*L/6,y-np.sin(a)*L/6; d.line([(x,y),(nx,ny)],fill=(46,40,46,255),width=int(max(w,2))); x,y=nx,ny; w*=.95
        for s in(-1,1): br(x,y,a+s*r.uniform(.2,.65),L*r.uniform(.6,.8),w*.62)
    for a in(1.1,1.57,2.0): br(S/2,S-6,a,S*.30,16)
    return I,J
def blades(cols,n,seed,glow=None,h=.92,w=15,tips=None):
    r=np.random.RandomState(seed); I,J=cell(); d,g=ImageDraw.Draw(I),ImageDraw.Draw(J)
    for k in range(n):
        x=S/2+r.normal()*S*.13; H=S*h*r.uniform(.45,1); b=r.normal()*S*.16; t=np.linspace(0,1,10); px=x+b*t**2+(x-S/2)*t*.9; py=S-H*t; ww=w*(1-t**1.6)*r.uniform(.6,1.1); L=[(a-c,e) for a,c,e in zip(px,ww,py)]+[(a+c,e) for a,c,e in zip(px[::-1],ww[::-1],py[::-1])]; c=cv(cols[r.randint(len(cols))],r.uniform(.6,1.15)); d.polygon(L,fill=c+(255,))
        if glow: [g.line([(px[i],py[i]),(px[i+1],py[i+1])],fill=cv(glow,max(0,t[i]-.35)*1.3),width=7) for i in range(4,9)]
        if tips and r.rand()<.4: q=(px[-1],py[-1]); d.ellipse([q[0]-13,q[1]-13,q[0]+13,q[1]+13],fill=cv(tips)+(255,)); g.ellipse([q[0]-11,q[1]-11,q[0]+11,q[1]+11],fill=cv(tips))
    return I,J
def lily():
    r=np.random.RandomState(9); I,J=cell(); d,g=ImageDraw.Draw(I),ImageDraw.Draw(J)
    for (fx,fy,s) in((.5,.24,1.),(.25,.42,.72),(.76,.46,.66)):
        x,y=S*fx,S*fy; d.line([(S*(.5+(fx-.5)*.35),S),(x*.6+S*.2,S*.7),(x,y)],fill=(30,46,34,255),width=11)
        for k in range(13): a=np.pi*k/12; b=1 if a<np.pi/2 else -1; t=np.linspace(0,1,14); L=150*s; px=x+np.cos(a)*L*np.sin(t*1.9)*1.25; py=y-np.sin(a)*L*t*(1.7-1.2*t)-L*.5*t*(1-t); [d.line([(px[i],py[i]),(px[i+1],py[i+1])],fill=cv('#d8142a',.6+.55*t[i])+(255,),width=int(16*(1-t[i]*.6)*s)+2) for i in range(13)]; [g.line([(px[i],py[i]),(px[i+1],py[i+1])],fill=cv('#ff2038',.20+.35*t[i]),width=5) for i in range(4,13)]
        for k in range(11): a=np.pi*(k+.5)/11; t=np.linspace(0,1,10); L=265*s; px=x+np.cos(a)*L*t; py=y-np.sin(a)*L*t*1.0-L*.28*np.sin(t*np.pi)+0*t; [d.line([(px[i],py[i]),(px[i+1],py[i+1])],fill=(196,40,52,255),width=4) for i in range(9)]; d.ellipse([px[-1]-9,py[-1]-6,px[-1]+9,py[-1]+6],fill=(255,196,120,255)); g.ellipse([px[-1]-9,py[-1]-6,px[-1]+9,py[-1]+6],fill=(255,130,50))
    return I,J
def fern():
    r=np.random.RandomState(5); I,J=cell(); d,g=ImageDraw.Draw(I),ImageDraw.Draw(J)
    for a in np.linspace(.35,np.pi-.35,8):
        L=S*.60*r.uniform(.8,1.05); t=np.linspace(0,1,26); px=S/2+np.cos(a)*L*t*.86; py=S-np.sin(a)*L*t*1.5+L*.55*t**2.2; 
        for i in range(1,25):
            q=np.arctan2(py[i-1]-py[i],px[i]-px[i-1]); w=80*np.sin(t[i]*np.pi)**.7*(1-.35*t[i])
            for s in(-1,1): leaf(d,g,px[i],py[i],q+s*1.15,w,w*.17,cv(['#1c4a45','#23605a','#184038'][r.randint(3)],.7+.5*t[i]),None,False)
        d.line(list(zip(px,py)),fill=(60,120,110,255),width=5); g.line(list(zip(px[8:],py[8:])),fill=cv('#2ad8c0',.28),width=3)
    return I,J
def vines():
    r=np.random.RandomState(6); I,J=cell(); d,g=ImageDraw.Draw(I),ImageDraw.Draw(J)
    for k in range(17):
        x=S*(.06+.88*k/16)+r.normal()*8; H=S*r.uniform(.45,.98); t=np.linspace(0,1,30); px=x+np.sin(t*5+k)*10; py=H*t; d.line(list(zip(px,py)),fill=(26,54,52,255),width=5)
        for i in range(2,30): [leaf(d,g,px[i],py[i],s*r.uniform(.2,.9)-(np.pi if s<0 else 0)-.5*s,r.uniform(20,38),8,cv('#2a6a62',r.uniform(.5,1.1)),None,False) for s in(-1,1)]
        q=(px[-1],py[-1]); d.ellipse([q[0]-10,q[1]-14,q[0]+10,q[1]+14],fill=(120,255,230,255)); g.ellipse([q[0]-10,q[1]-14,q[0]+10,q[1]+14],fill=(110,255,225))
    return I,J
L=[cluster(['#1d5f5c','#2a8078','#1a4a55','#38a08c'],'#4affd8',1),cluster(['#3a2f78','#5a3f9a','#2a3a80','#7a55b0'],'#b080ff',2),twigs(),blades(['#6a6468','#57525a','#7d7478'],64,4),blades(['#1c5a55','#247068','#174850'],58,5,'#3affd0',tips='#7affdc'),lily(),fern(),vines()]
A=Image.new('RGBA',(2048,1024)); B=Image.new('RGB',(2048,1024))
for i,(a,g) in enumerate(L):
    a=a.resize((512,512),Image.LANCZOS); g=g.filter(ImageFilter.GaussianBlur(3)).resize((512,512),Image.LANCZOS); f=np.array(a).astype(float); q=f[...,3:]/255; rgb=f[...,:3]; b=np.array(Image.fromarray(np.uint8(rgb*q)).filter(ImageFilter.GaussianBlur(9))).astype(float); w=np.array(Image.fromarray(np.uint8(q[...,0]*255)).filter(ImageFilter.GaussianBlur(9))).astype(float)/255; mean=(rgb*q).sum((0,1))/q.sum(); fill=np.where(w[...,None]>.02,b/np.maximum(w[...,None],.02),mean); f[...,:3]=np.where(q>.5,rgb,fill); p=((i%4)*512,(i//4)*512); A.paste(Image.fromarray(np.uint8(np.clip(f,0,255)),'RGBA'),p); B.paste(g,p)
A.save('/home/user/kul/assets/world/folia.png'); B.save('/home/user/kul/assets/world/folia_g.png'); bg=Image.new('RGB',(2048,1024),(60,60,70)); bg.paste(A,(0,0),A); bg.save('/tmp/claude-0/s/745991232482/scratchpad/fol.jpg')
