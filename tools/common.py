"""Reusable character pieces built on Hero: face, body, long hair, tail, fur ears, belts."""
from build import *
SK=lambda s:s.P['Head']
def face(s,f,iris=None,skin=None,brow=None,lash='#1a1016',blush=.0,mark=None,mdl=None):
    """head skin, eyes, brows; iris = (outer, inner, glow) recolour"""
    md=s.m(f)
    for q in('L_Eye','R_Eye'): s.P[q]=s.P['Head']+(md.pos[q]-md.pos['Head'])*s.h*s.head
    for k in('Face','EyeWhite','EyeIris','EyeHighlight','FaceMouth','FaceEyeline','FaceEyelash','FaceBrow'):
        p=s.take(f,k); p.C[:,0]=.55 if k=='Face' else 0; p.C[:,2]={'EyeIris':1.,'EyeHighlight':1.,'EyeWhite':.6}.get(k,0)
        if k=='Face': # rounded shading normals keep the face clean under any light
            c=SK(s)+np.array([0,.085*s.h,-.03]); d=p.V-c; d[:,1]*=.55; d/=np.linalg.norm(d,axis=1,keepdims=True); fr=ss(-.02,.05,p.V[:,2]-SK(s)[2])*ss(-.01,.03,p.V[:,1]-(SK(s)[1]-.02)); n=p.N*(1-.86*fr[:,None])+d*.86*fr[:,None]; p.N=n/np.linalg.norm(n,axis=1,keepdims=True)
        s.add(p,'h'); s.tex[k]=s.m(f).tex(k)
    a=arr(s.tex['Face'],1024); md0=np.median(a[500:700,300:700,:3].reshape(-1,3),0); sf=(lum(a)>.72)[...,None]; a[...,:3]=np.where(sf,md0+(a[...,:3]-md0)*.62,a[...,:3])
    
    if skin is not None: # move the skin hue, keep the painted details
        ref=np.median(a[500:700,300:700,:3].reshape(-1,3),0); g=hexc(skin)/ref; a[...,:3]=np.clip(a[...,:3]*g,0,1)
    if mark: a=mark(a)
    s.tex['Face']=a; s.msk['Face']=flat([0,0,1.])
    if iris:
        e=arr(s.tex['EyeIris'],(1024,512)); c1,c2,c3=[hexc(c) for c in iris]; o=np.zeros_like(e); yy,xx=np.mgrid[0:512,0:1024]
        al=e[...,3]>.4; lb,n=ndi.label(al); sz=ndi.sum(al,lb,range(1,n+1)); big=np.argsort(sz)[-2:]+1
        for b in big:
            ys,xs=np.where(lb==b); cx,cy=xs.mean(),ys.mean(); rx,ry=(xs.max()-xs.min())/2,(ys.max()-ys.min())/2; dx,dy=(xx-cx)/rx,(yy-cy)/ry; r=np.hypot(dx,dy); m=r<1.0; ang=np.arctan2(dy,dx); st=.5+.5*np.sin(ang*46+3*np.sin(ang*7)); c=mix(np.broadcast_to(c1,o.shape[:2]+(3,)),np.broadcast_to(c2,o.shape[:2]+(3,)),ss(-.45,.75,dy)); glow=np.exp(-((dy-.62)/.34)**2-((dx)/.62)**2); c=c+(c3-c)*(glow*.95)[...,None]; c=c*(1-.20*st*ss(.35,.7,r)*(1-ss(.8,.9,r)))[...,None]; c=c*(1-.80*ss(.84,.97,r))[...,None]; pu=ss(1.0,.82,np.hypot(dx/.30,(dy-.0)/.46)); c=c*(1-.90*pu)[...,None]; c=c+c3*(np.exp(-((r-.42)/.07)**2)*ss(-.1,.5,dy)*.45)[...,None]; c=c*(1-.52*ss(-.18,-.95,dy))[...,None]; o[m,:3]=np.clip(c,0,1)[m]; o[...,3]=np.maximum(o[...,3],ss(1.0,.965,r))
        s.tex['EyeIris']=o; s.msk['EyeIris']=np.stack([np.zeros_like(yy,float),.30*o[...,3],np.zeros_like(yy,float)],2)
    s.msk['EyeHighlight']=flat([0,.5,0]); w=arr(s.tex['EyeWhite']); w[...,:3]=w[...,:3]*np.array([.97,.96,1.]); s.tex['EyeWhite']=w
    for k,c in(('FaceBrow',brow or '#2a1c22'),('FaceEyelash',lash),('FaceEyeline',lash)): t=arr(s.tex[k]); t[...,:3]=hexc(c); t[...,3]=np.clip(t[...,3]*1.6,0,1); s.tex[k]=t
def cap(s,f,color):
    p=s.take(f,'HairBack'); s.add(p,'h'); t=arr(s.m(f).tex('HairBack'),512); t=tint(t,color,color); t[...,3]=np.where(arr(s.m(f).tex('HairBack'),512)[...,3]>.3,1,0); s.tex['HairBack']=t; p.C[:,0]=.6
def front(s,f,keys=('Hair1',),mat='Hair1',sel=None,vs=.80,spring=True,scale=1.0):
    """hair locks from a source model; sel(V)->bool picks locks to keep (tested per connected lock)"""
    for k in keys:
        p=s.take(f,k); 
        if scale!=1.0: c=SK(s)+np.array([0,.11*s.h,0]); p.V=(p.V-c)*scale+c
        if sel is not None:
            import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
            q=np.unique((p.V*1e5).round().astype(np.int64),axis=0,return_inverse=True)[1].ravel(); n=q.max()+1; e=q[p.F]; g=sp.coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,2]])),shape=(n,n)); _,l=cc(g,False); lab=l[q]; keep=np.zeros(lab.max()+1,bool)
            for i in range(lab.max()+1): m=lab==i; keep[i]=m.any() and bool(sel(p.V[m]-SK(s)))
            F=p.F[keep[lab[p.F[:,0]]]]; u,inv=np.unique(F.ravel(),return_inverse=True); p=Part(p.V[u],p.N[u],p.UV[u],inv.reshape(-1,3),p.J[u],p.W[u],p.mat,{},p.C[u])
        p.mat=mat; p.UV[:,1]=np.clip(p.UV[:,1],0,1)*vs; p.C[:,0]=.8; p.T={}; s.add(p,'h')
        if spring:
            md=s.m(f); js=[b for b in np.unique(p.J.astype(str)) if b.startswith('HairJoint')]; done=set()
            for b in js:
                r=b
                while s.par.get(r,'').startswith('HairJoint'): r=s.par[r]
                if r in done: continue
                done.add(r); 
                def walk(r):
                    c=[r]; 
                    while True:
                        k2=[x for x in js if s.par.get(x)==c[-1]]
                        if not k2: break
                        c.append(k2[0])
                    return c
                c=walk(r); 
                if len(c)>=2: d=s.P[c[-1]]-s.P[c[-2]]; s.springs.append(dict(j=c,end=(d*.8).round(4).tolist(),k='hair',st=.9,dr=.45,g=.05,r=.02))
def skull(s): h=s.h*s.head/.95; return SK(s)+np.array([0,.105*h,-.012*h]),np.array([.108,.122,.122])*h
def longhair(s,n=26,length=.62,spread=92,wave=.02,width=.052,th=.014,el0=14,jit=.10,chains=7,layers=2,mat='Hair1',tipcurl=.05,back=.055,k=None,vary=.18,seed=1,flare=.05,u=2.0):
    """back hair falling from the crown over neck and back, grouped into spring chains"""
    r=np.random.RandomState(seed); C,Rr=skull(s); H=s.h; ybk=lambda y:np.interp(y,[SK(s)[1]-.75*H,SK(s)[1]-.35*H,SK(s)[1]-.15*H,SK(s)[1]],[.150*H,.142*H,.108*H,.095*H]) # clearance behind the back
    groups=[]
    cs=np.linspace(-spread,spread,chains)
    for g,c in enumerate(cs):
        a=np.radians(c); L=length*H*(1-.10*abs(c)/spread); y0=C[1]-.03; pts=[]
        for i in range(6): 
            y=y0-L*i/5; rr=max(Rr[2]*1.02,ybk(y)); rx=max(Rr[0]*1.05,(ybk(y)+.02)*1.05); fl=flare*(i/5)**1.5; pts.append([np.sin(a)*(rx+fl),y,C[2]-np.cos(a)*(rr*.92+fl)])
        groups.append(s.chain('H%s%d_'%(mat[-1],g),pts,'Head',k='hair',st=1.1,dr=.42,g=.12,r=.028))
    for ly in range(layers):
        m=n if ly==0 else n-3
        for i in range(m):
            f=(i+(.5 if ly else 0))/(m-1)*2-1; az=f*spread+r.uniform(-3,3); a=np.radians(az); L=length*H*(1+r.uniform(-vary,vary*.4))*(1-.16*abs(f)**2)*(1-.10*ly); pts=[];o=[]; ph=r.uniform(0,6.28); off=-.012-.008*ly
            for q in range(5): e=np.radians(el0-q*(el0+16)/4); pts.append([np.sin(a)*np.cos(e)*(Rr[0]+off),C[1]+np.sin(e)*(Rr[1]+off),C[2]-np.cos(a)*np.cos(e)*(Rr[2]+off)]); o.append([np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)])
            y0=pts[-1][1]; N=12
            for q in range(1,N+1):
                t=q/N; y=y0-L*t; b=ybk(y); fl=flare*t**1.6+tipcurl*max(t-.75,0)**1.5*4; rr=max(Rr[2]+off,b+off)+fl; rx=max(Rr[0]+off,b*1.05+off)+fl; w=wave*np.sin(ph+t*7+az*.05)*t; aa=a+w*3.; k0=np.clip(t*3.2,0,1); rr=rr*k0+(Rr[2]+off)*(1-k0); rx=rx*k0+(Rr[0]+off)*(1-k0); pts.append([np.sin(aa)*rx,y,C[2]-np.cos(aa)*rr+w*.6]); o.append([np.sin(a),0,-np.cos(a)])
            gi=int(np.argmin(abs(cs-az))); nm=['Head','Head']+groups[gi]; p=strand(np.array(pts),width*H*r.uniform(.85,1.15),th*H,np.array(o),nm,mat,u0=r.uniform(0,u),u1=0,n=16,prof=lambda t:np.clip(.25+t*5,0,1)*np.power(np.clip(1-t**2.6,0,1),.75)); p.UV[:,0]=np.tile(np.array([0,.22,.5,.78,1,.5])*.55,16)+r.uniform(0,u); p.UV[:,1]=np.clip(p.UV[:,1]*r.uniform(.86,1.0),0,1); s.add(p,'h')
def tail(s,length=.85,r=.085,curl=1.0,sides=14,rings=22,fur=.045,layers=12,base=None,prof=None,drop=.55,back=.38,up=.35,thin=.02,n=7,dens=(13,16),name='Tail',yaw=0.,lift=0.,furry=True,mat='Fur'):
    """big soft tail with fur shells and a spring chain"""
    H=s.h; b=s.P['Hips']+np.array([0,.035,-.088])*H if base is None else np.asarray(base,float); t=np.linspace(0,1,n+1); L=length*H
    ctrl=np.array([b,b+np.array([0,-.02,-.10])*L*1.2,b+np.array([0,-.22*drop*2,-back*.62])*L,b+np.array([0,-drop*.82,-back*1.0])*L,b+np.array([0,-drop,-back*1.45])*L,b+np.array([0,-drop+up*.45,-back*1.80])*L,b+np.array([0,-drop+up,-back*1.75*curl])*L])
    ctrl=(ctrl-b)@np.array([[1,0,0],[0,np.cos(np.radians(lift)),-np.sin(np.radians(lift))],[0,np.sin(np.radians(lift)),np.cos(np.radians(lift))]]).T@rot('y',yaw).T+b; P=resample(ctrl,rings); J=resample(ctrl,n+1); ns=s.chain(name,J,'Hips',k='tail',st=1.6,dr=.35,g=.03,r=.05); tt=np.linspace(0,1,rings); pf=prof(tt) if prof else (thin/r+(1-thin/r)*np.power(np.sin(np.pi*np.clip(tt**.82*.93+.07,0,1)),.72))*np.power(np.clip((1-tt)/.16,0,1),.6)
    pf=np.maximum(pf,.012); p=tube(P,r*H*pf,sides,ns,mat,(0,1),(0,1)); 
    if not furry: s.add(p,'h'); return ns
    fl=np.repeat(fur*H*np.clip(.35+pf*.8,.2,1.15),sides+1); q=shells(p,layers,fl,dens,.35); s.add(q,'f'); return ns
def fur_ears(s,kind='wolf',**kw):
    D=dict(wolf=dict(h=.115,w=.082,at=(.064,.176,-.012),tilt=(20,-6),depth=.030,fold=16),fox=dict(h=.140,w=.092,at=(.066,.172,-.010),tilt=(24,-4),depth=.034,fold=20,curve=.95),cat=dict(h=.095,w=.090,at=(.062,.180,-.008),tilt=(24,-4),depth=.026,fold=20),bear=dict(h=.060,w=.070,at=(.080,.178,-.01),tilt=(38,-4),depth=.02,fold=16,tip=.5,curve=.7),rabbit=dict(h=.270,w=.070,at=(.045,.195,-.02),tilt=(12,-14),depth=.022,fold=12,tip=.55,curve=1.1),lop=dict(h=.25,w=.075,at=(.070,.190,-.02),tilt=(38,-8),depth=.02,fold=10,tip=.55,flop=.42),deer=dict(h=.105,w=.058,at=(.092,.128,-.01),tilt=(76,-4),depth=.022,fold=10,tip=.7))[kind]|kw
    H=s.h*s.head/.95; D['h']*=H; D['w']*=H; D['at']=tuple(np.array(D['at'])*H)
    for sd,n in((1,'L'),(-1,'R')):
        o,i,org,R=ear(None,SK(s),sd,joint=n+'_Ear1',**D); up=R@np.array([0,1.,0]); s.chain(n+'_Ear',[org,org+up*D['h']*.5,org+up*D['h']],'Head',k='ear',st=3.2,dr=.5,g=0,r=.01)
        for p in(o,i):
            t=np.clip(((p.V-org)@up)/D['h'],0,1); p.J[:,1]=n+'_Ear2'; p.W[:,1]=ss(.3,.8,t); p.W[:,0]=1-p.W[:,1]
        s.add(shells(o,8,.012*H*(1-.55*np.clip(((o.V-org)@up)/D['h'],0,1)),(5,7),.1),'f'); i.C[:,0]=.5; s.add(i,'h')
        r=np.random.RandomState(5+sd)
        ti=np.clip(((i.V-org)@up)/D['h'],0,1); s.add(shells(i,7,.015*H*np.power(1-ti,.45)*(.45+.55*np.abs(i.UV[:,0]*2-1)),(4,7),.0),'f') # soft fuzz inside the ear
        nq=13 if kind!='rabbit' else 9
        for q in range(nq): # long thin wisps growing from the lower rim
            a=(q-(nq-1)/2)/((nq-1)/2); e=abs(a); b0=org+R@np.array([a*D['w']*.36,D['h']*(.02+.10*e),-.006*H]); ln=D['h']*(.50-.16*e)*(.45 if kind=='rabbit' else 1)*r.uniform(.7,1.15); tp=b0+R@np.array([-a*D['w']*.10+r.normal()*.004*H,ln,r.uniform(.004,.014)*H]); s.add(strand(np.array([b0,(b0+tp)/2+R@np.array([0,0,.007*H]),tp]),r.uniform(.0055,.0085)*H,.002*H,np.tile(R@np.array([0,0,1.]),(3,1)),['Head',n+'_Ear1',n+'_Ear1'],'EarIn',u0=r.uniform(0,.8),u1=r.uniform(0,.8)+.1,v0=.55,v1=1.0,n=6),'h')
def body(s,f='AvatarSample_G',tops='AvatarSample_D_Darkness',waist=1.0,hipw=1.0,chest=1.0,shoes=True,skirt=1.0,tk=None):
    kw=dict(waist=waist,hipw=hipw,chest=chest); b=s.take(f,'Body',**kw); b.C[:,0]=.8; s.add(b); s.body=b; s.tops=None
    if tops:
        t=s.take(tops,'Tops',**kw); t.C[:,0]=.9
        if skirt!=1.0: y0=s.P['Hips'][1]+.02; m=t.V[:,1]<y0; t.V[m,1]=y0+(t.V[m,1]-y0)*skirt
        s.add(t); s.tops=t
    if shoes: q=s.take(f if shoes is True else shoes,'Shoes'); q.C[:,0]=.8; s.add(q); s.shoes=q
    s.sk=sorted({x for p in s.o for x in np.unique(p.J.astype(str)) if x.startswith('S_')}); roots=[x for x in s.sk if x.endswith('1')]
    for r in roots:
        c=[r]+[x for x in s.sk if x==r[:-1]+'2']; tp=s.P[c[-1]]+(np.array([0,-.22,0])*s.h*skirt); s.springs.append(dict(j=c,end=(tp-s.P[c[-1]]).round(4).tolist(),k='skirt',st=1.3,dr=.5,g=.06,r=.03))
def belt(s,y,h=.03,off=.004,th=.006,mat='Leather',names=None,sel=None,parts=None,slant=None,flare=0,tight=True):
    parts=parts or [p for p in(s.body,s.tops) if p is not None]; c=np.array([0,y,s.P['Hips'][2] if y<s.P['Chest'][1] else s.P['UpperChest'][2]]); arm=lambda p:abs(p.V[:,0])<s.P['L_UpperArm'][0]*1.08; R=section(parts,1,y-h*.6,y+h*.6,c,sel=arm); 
    def wf(V): 
        ys=[(s.P[b][1],b) for b in('Hips','Spine','Chest','UpperChest','Neck')]; J=np.empty((len(V),2),object); W=np.zeros((len(V),2))
        for i,v in enumerate(V):
            k=max([q for q in range(5) if ys[q][0]<=v[1]] or [0]); k2=min(k+1,4); t=np.clip((v[1]-ys[k][0])/max(ys[k2][0]-ys[k][0],1e-6),0,1); J[i]=[ys[k][1],ys[k2][1]]; W[i]=[1-t*.5,t*.5]
        return J,W
    p=band(R,1,c,y-h/2,y+h/2,off,th,names,mat,wfn=None if names else wf,slant=slant,flare=flare); s.add(p); return p,R,c
def limb(s,bone,child,t,h,off=.003,th=.005,mat='Leather',flare=0,parts=None):
    """cuff / strap around an arm or leg at fraction t between two joints"""
    a,b=s.P[bone],s.P[child]; ax=0 if 'Arm' in bone or 'Hand' in bone else 1; c=a+(b-a)*t; parts=parts or [p for p in(s.body,) if p is not None]; sg=np.sign(a[0]); R=section(parts,ax,c[ax]-h*.6,c[ax]+h*.6,c,n=28,sel=lambda p:(np.sign(p.V[:,0])==sg)&(np.hypot(*(p.V-c)[:,[i for i in range(3) if i!=ax]].T)<.16*s.h)); p=band(R,ax,c,c[ax]-h/2,c[ax]+h/2,off,th,bone,mat,flare=flare); s.add(p); return p,R,c

def upmaps(s,part,size=2048):
    P,N,mk=posmap([part],size//2); z=lambda x:np.stack([np.array(Image.fromarray(x[...,i].astype(np.float32)).resize((size,size),Image.BILINEAR)) for i in range(3)],-1); return z(P),z(N),np.array(Image.fromarray(mk).resize((size,size)))
def shell(s,src,pick,off,mat,cyl=False):
    """garment layer: a copy of the picked body triangles pushed outwards"""
    m=pick(src.V); F=src.F[m[src.F].all(1)]; u,inv=np.unique(F.ravel(),return_inverse=True); o=off(src.V[u]) if callable(off) else off; o=np.asarray(o)
    p=Part(src.V[u]+src.N[u]*(o[:,None] if o.ndim else o),src.N[u],src.UV0[u] if hasattr(src,'UV0') else src.UV[u],inv.reshape(-1,3),src.J[u],src.W[u],mat); p.C[:,0]=.9; s.add(p); return p
def cape(s,r0=(.075,.06),r1=(.20,.155),y0=None,y1=None,mat='Cloth2',a0=0,a1=360,nu=48,nv=9,scallop=0,ns=12,flare=1.4,wave=.0,where='UpperChest',zoff=0.):
    """shoulder capelet draped around the neck; angle 0 = front, clockwise"""
    n=s.P['Neck']; y0=n[1]+.012 if y0 is None else y0; y1=n[1]-.14 if y1 is None else y1; c=np.array([0,0,n[2]+zoff]); sh=s.P['L_UpperArm'][0]
    def fn(u,v):
        a=np.radians(a0+(a1-a0)*u); q=v**(1/flare); rx=r0[0]+(r1[0]-r0[0])*q; rz=r0[1]+(r1[1]-r0[1])*q; y=y0+(y1-y0)*(v**flare)-(scallop*abs(np.sin(a*ns/2)) if v>.99 else scallop*abs(np.sin(a*ns/2))*v**6); w=1+wave*np.sin(a*ns)*v; return [np.sin(a)*rx*w,y,c[2]+np.cos(a)*rz*w]
    def wf(V,U):
        t=np.clip((np.abs(V[:,0])-sh*.35)/(sh*1.0),0,1)*.55; J=np.empty((len(V),2),object); J[:,0]=where; J[:,1]=np.where(V[:,0]>0,'L_Shoulder','R_Shoulder'); return J,np.stack([1-t,t],1)
    p=sheet(fn,nu,nv,mat,wf); s.add(p); return p
def coat_tail(s,a0,a1,y0,y1,r0,r1,mat='Cloth2',name='Coat',segs=4,nu=12,nv=14,wave=.10,taper=.0,k='coat',point=0.):
    """hanging coat panel from the waist with its own spring chains"""
    c=np.array([0,0,s.P['Hips'][2]]); am=np.radians((a0+a1)/2); H=s.h; f=lambda a,v:np.array([np.sin(a)*(r0[0]+(r1[0]-r0[0])*v),y0+(y1-y0)*v,c[2]+np.cos(a)*(r0[1]+(r1[1]-r0[1])*v)]); nc=max(1,int(round(abs(a1-a0)/50))); an=[np.radians(a0+(a1-a0)*(i+.5)/nc) for i in range(nc)]; ch=[s.chain('%s%d_'%(name,i),[f(a,v) for v in np.linspace(.04,1,segs+1)],'Hips',k=k,st=1.0,dr=.45,g=.12,r=.03) for i,a in enumerate(an)]
    def fn(u,v):
        uu=(u-.5)*(1-taper*v)+.5; a=np.radians(a0+(a1-a0)*uu); p=f(a,v+point*v**4*(1-abs(u*2-1))-.0); o=1+wave*np.sin(u*np.pi*5)*v*.35; p[0]*=o; p[2]=c[2]+(p[2]-c[2])*o; return p
    def wf(V,U):
        J=np.empty((len(V),4),object); J[:]='Hips'; W=np.zeros((len(V),4)); x=np.clip(U[:,0]*nc-.5,0,nc-1); i0=np.floor(x).astype(int); i1=np.minimum(i0+1,nc-1); fx=x-i0
        for q in range(len(V)):
            j,w=chainw(np.array([U[q,1]]),['Hips']+ch[i0[q]]); j2,w2=chainw(np.array([U[q,1]]),['Hips']+ch[i1[q]]); J[q]=[*j[0],*j2[0]]; W[q]=[*(w[0]*(1-fx[q])),*(w2[0]*fx[q])]
        return J,W
    p=sheet(fn,nu,nv,mat,wf); s.add(p); return p
def plate(s,c,R,size,j,mat,curve=.6,nu=12,nv=9,pt=.35,layers=1,rim='Metal'):
    """curved armour plate (pauldron, greave, knee) facing local +z, pointed at the bottom"""
    w,h,d=size; R=np.asarray(R)
    for l in range(layers):
        sc=1-.16*l; oy=-h*.42*l
        def fn(u,v,e=0.):
            x=(u*2-1); a=x*curve*np.pi*.5; t=1-pt*v**2*abs(x); return c+R@np.array([np.sin(a)*w*.5*sc*(1-.25*v*pt),(.5-v)*h*sc*(1 if True else 1)-pt*h*.30*(1-abs(x))*v**2*-1*-1+oy-(.0),np.cos(a)*d*sc*(1-.22*(v-.3)**2)+e+l*-.006])
        wf=lambda V,U:(j,None)
        def wj(V,U): J=np.empty((len(V),1),object); J[:]=j; return J,np.ones((len(V),1))
        s.add(sheet(fn,nu,nv,mat,wj,double=.006))
        if rim: E=np.array([fn(u,1.0,.004) for u in np.linspace(0,1,17)]); s.add(tube(E,.0042*s.h,6,j,rim)); E=np.array([fn(u,0.0,.004) for u in np.linspace(0,1,13)]); s.add(tube(E,.0034*s.h,6,j,rim))
def horn(s,sd,base,pts,r,mat='Horn',sides=10,rings=26,ridge=.0,joint='Head',tip=.0):
    P=resample(np.array(pts,float)*[sd,1,1]+base*[sd,1,1],rings); t=np.linspace(0,1,rings); rr=r*(1-t**1.25)*(1+ridge*np.sin(t*rings*1.55))+tip; s.add(tube(P,rr,sides,joint,mat,out=[sd,0,0]),'h')
def feather(pts,w,out,names,mat,**kw): return strand(pts,w,w*.10,out,names,mat,n=9,prof=lambda t:np.clip(t*6,0,1)*np.power(np.clip(1-t**3.2,0,1),.6),**kw)
def feather_cape(s,rows=3,n=26,length=.13,w=.040,r=(.098,.078),mat='Orn',front_gap=22,y=None):
    rs=np.random.RandomState(7); nk=s.P['Neck']; y=nk[1]+.02 if y is None else y; sh=s.P['L_UpperArm'][0]
    for k in range(rows):
        for i in range(n+k*4):
            u=(i+.5*(k%2))/(n+k*4-1); a=np.radians(front_gap+(360-2*front_gap)*u); q=(rows-1-k)/max(rows-1,1); ry=y-.030-q*.052; rx=r[0]+q*.048; rz=r[1]+q*.030; d=np.array([np.sin(a),0,np.cos(a)]); b=np.array([d[0]*rx*.80,ry+.030,nk[2]+d[2]*rz*.80]); L=length*rs.uniform(.86,1.12); p1=np.array([d[0]*(rx+.018),ry-.012,nk[2]+d[2]*(rz+.016)]); p2=np.array([d[0]*(rx+.038+L*.12),ry-L*.62,nk[2]+d[2]*(rz+.026+L*.10)]); p3=np.array([d[0]*(rx+.036+L*.16),ry-L,nk[2]+d[2]*(rz+.022+L*.10)]); t=np.clip((abs(p2[0])-sh*.4)/sh,0,1)*.6; f=feather(np.array([b,p1,p2,p3]),w*rs.uniform(.9,1.1),np.tile(d+[0,.35,0],(4,1)),'UpperChest' if False else ['UpperChest'],mat,u0=rs.uniform(0,.5),u1=1,v0=0,v1=1); f.J[:,1]='L_Shoulder' if d[0]>0 else 'R_Shoulder'; f.W[:,0]=1-t; f.W[:,1]=t; f.J[:,0]='UpperChest'; s.add(f,'h')
def feather_tex(c1,c2,c3,seed=0,w=256,h=512):
    v=np.linspace(0,1,h)[:,None]; u=np.linspace(-1,1,w)[None,:]; b=.5+.5*np.sin((v*90+abs(u)*26)*1.0+3*fbm((h,w),4,3,seed)); bars=ss(.55,.8,np.sin(v*22+abs(u)*2.4+1)); c=mix(np.broadcast_to(hexc(c1),(h,w,3)),np.broadcast_to(hexc(c2),(h,w,3)),np.broadcast_to(v,(h,w))); c=mix(c,np.broadcast_to(hexc(c3),(h,w,3)),bars*.55); c=c*(.84+.22*b)[...,None]; q=np.exp(-(u/.045)**2)*np.ones((h,1)); c=c*(1-q[...,None]*.0)+hexc(c3)*q[...,None]*.35; return np.concatenate([np.clip(c,0,1),np.ones((h,w,1))],2)

def ramp(a,stops,gamma=1.):
    l=np.clip(lum(a),0,1)**gamma; xs=[x for x,_ in stops]; cs=np.array([hexc(c) for _,c in stops]); o=a.copy(); o[...,:3]=np.stack([np.interp(l,xs,cs[:,i]) for i in range(3)],-1); return o
def ponytail(s,base,length=.7,n=15,r=.055,width=.05,th=.014,mat='Hair1',arch=(.06,.10),seed=3,name='Pony',wave=.03,vary=.2,ring='Metal',spread=1.0,yaw=0.,u=2.):
    rs=np.random.RandomState(seed); b=SK(s)+np.array(base)*s.h; H=s.h; Ry=rot('y',yaw); c=[np.array([0,0,0]),np.array([0,arch[0],-arch[1]*.6]),np.array([0,arch[0]*.2,-arch[1]*1.25])]+[np.array([0,-length*k,-arch[1]*(1.35+.25*np.sin(k*3))]) for k in(.25,.5,.75,1.)]; c=np.array(c)*H@Ry.T+b; J=s.chain(name,resample(c,7),'Head',k='hair',st=1.1,dr=.4,g=.12,r=.035)
    for i in range(n):
        a=2*np.pi*i/n*1.0+rs.uniform(-.2,.2); q=r*H*(1. if i%3 else .45)*spread; o=np.array([np.cos(a),0,np.sin(a)]); P=resample(c,9); t=np.linspace(0,1,9); L=1+rs.uniform(-vary,.08); P=b+(P-b)*np.array([1,1,1])*(L if True else 1); sw=np.clip(t*3.2,0.12,1)*(1-.35*t); w=wave*H*np.sin(t*7+a*2)*t; T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); S=np.cross(T,Ry@np.array([1.,0,0])); X=Ry@np.array([1.,0,0]); off=(np.cos(a)*X[None]+np.sin(a)*S)*(q*sw)[:,None]+X[None]*w[:,None]; p=strand(P+off,width*H*rs.uniform(.85,1.2),th*H,off+1e-5,J,mat,u0=0,u1=0,n=18,prof=lambda t:np.clip(.4+t*3,0,1)*np.power(np.clip(1-t**2.4,0,1),.75)); p.UV[:,0]=np.tile(np.array([0,.22,.5,.78,1,.5])*.55,18)+rs.uniform(0,u); s.add(p,'h')
    if ring: P=np.array([b+Ry@np.array([0,arch[0]*.35*H*k,-arch[1]*.42*H*k]) for k in(.15,.5,.85)]); p=tube(P,[r*.62*H*spread]*3,14,'Head','Horn' if ring=='Horn' else 'Orn'); s.add(p,'h')
def bodypaint(s,fn,base='AvatarSample_G',skin=None,size=2048):
    """paints the body from 3D positions. fn(X,Y,Z,N,sh) -> (cover 0..1, colour, metal, glow); uncovered parts keep painted skin"""
    P,N,mk=upmaps(s,s.body,size); a=arr(s.m(base).tex('Body'),size); l=lum(a); sh=np.clip(l/(ndi.gaussian_filter(l,60)+1e-4),.75,1.2); X,Y,Z=P[...,0],P[...,1],P[...,2]; cov,col,mt,gl=fn(X,Y,Z,N,sh)
    sk=hexc(skin or '#fbe6dc'); ss0=np.clip(1+(a[...,:3]/np.array([.99,.90,.84])-1)*.55,.70,1.06); S=sk*ss0; c=np.asarray(col)*(sh**1.6)[...,None]; o=np.ones((size,size,4)); o[...,:3]=np.clip(S*(1-cov[...,None])+c*cov[...,None],0,1); s.tex['Body']=o; s.msk['Body']=np.stack([mt*cov,gl*cov,1-cov],-1); return P,N
def lines(d,w): return np.exp(-(d/w)**2)
def regions(s,X,Y,Z):
    """named masks on the T-pose body"""
    P=s.P; H=s.h; hy=P['Hips'][1]; ky=P['L_LowerLeg'][1]; ay=P['L_Foot'][1]; sx=P['L_UpperArm'][0]; ex=P['L_LowerArm'][0]; wx=P['L_Hand'][0]; ax=abs(X); arm=(ax>sx*1.02)&(Y>P['Chest'][1]); lx=np.interp(Y,[ay,ky,hy],[P['L_Foot'][0],P['L_LowerLeg'][0],P['L_UpperLeg'][0]]); r=dict(arm=arm,hand=arm&(ax>wx-.004),fore=arm&(ax>ex),leg=(Y<hy-.03*H)&~arm,torso=(Y>=hy-.03*H)&~arm&(Y<P['Neck'][1]+.0),neck=(Y>=P['Neck'][1]-.004)&(ax<.10),hy=hy,ky=ky,ay=ay,sx=sx,ex=ex,wx=wx,ax=ax,out=np.arctan2((ax-lx),Z-np.interp(Y,[ay,ky,hy],[P['L_Foot'][2],P['L_LowerLeg'][2],P['L_UpperLeg'][2]])),lx=lx,ta=np.arctan2(ax,Z-P['Spine'][2])); return r
def tightsuit(s,main,side,trim,glow=None,hands=True,neck=True,shoulders=True,scales=None,boot=None,seed=1,skin=None,gloss=.0,extra=None):
    """full body suit with panels, seams, piping and light lines"""
    main,side,trim=[hexc(c) for c in(main,side,trim)]
    def fn(X,Y,Z,N,sh):
        r=regions(s,X,Y,Z); H=s.h; n=fbm(X.shape,24,4,seed); col=main*(.86+.28*n)[...,None]; ta=r['ta']; pan=np.zeros_like(X)
        pan=np.where(r['torso'],ss(1.02,1.10,ta)*(1-ss(2.05,2.13,ta)),pan); pan=np.where(r['leg'],ss(.95,1.05,r['out'])*(1-ss(2.1,2.2,r['out'])),pan); pan=np.where(r['arm'],ss(.35,.42,N[...,1]),pan); col=mix(col,side*(.86+.28*n)[...,None],pan)
        e=np.zeros_like(X); e=np.where(r['torso'],lines(ta-1.06,.035)+lines(ta-2.09,.035)+lines(X,.0016)*(Z>0),e); e=np.where(r['leg'],lines(r['out']-1.0,.05)+lines(r['out']-2.15,.05),e); e=np.where(r['arm'],lines(N[...,1]-.385,.03),e)
        by=[r['hy']-.115*H,r['hy']-.13*H,r['ky']+.055*H,r['ky']-.065*H]; ho=sum(lines(Y-q,.0022*H) for q in by)*r['leg']; bx=[r['sx']+.055*H,r['ex']-.035*H,r['ex']+.03*H,r['wx']-.03*H]; ho=ho+sum(lines(r['ax']-q,.0022*H) for q in bx)*r['arm']; e=np.clip(e+ho,0,1)
        if scales is not None:
            q=scales; u=np.where(r['arm'],r['ax'],Y)/(.017*H); an=np.where(r['leg'],r['out'],np.where(r['arm'],np.arctan2(N[...,1],N[...,2]),ta))*(5.2); an=an+.5*(np.floor(u)%2); fu=u%1; fa=(an%1)-.5; d=np.hypot(fa*1.9,fu-1.0); sc=ss(1.02,.55,d)*.6+.4; col=mix(col,col*sc[...,None]*1.25+hexc(q)*(lines(d-.98,.10)*.55)[...,None],np.clip(pan*1.0+.0,0,1))
        col=mix(col,trim,e*.9); m=e*.8+gloss; g=np.zeros_like(X)
        if glow is not None: gl=np.where(r['leg'],lines(r['out']-1.57,.045)*(Y<r['hy']-.14*H),0)+np.where(r['torso'],lines(ta-1.57,.03),0)+np.where(r['arm'],lines(N[...,1]-.93,.012)*(r['ax']>r['sx']+.06*H),0); gl=np.clip(gl,0,1); col=mix(col,hexc(glow),gl); g=gl*.9; m=m*(1-gl)
        if boot: b=(Y<r['ky']-.10*H)&~r['arm']; col=np.where(b[...,None],hexc(boot)*(.8+.4*n)[...,None],col)
        cov=np.ones_like(X); 
        if not hands: cov=np.where(r['hand'],0,cov)
        if neck: cov=np.where((Y>s.P['Neck'][1]+.022*H)&(r['ax']<.09),0,cov)
        else: cov=np.where((Y>s.P['Neck'][1]-.030*H)&(r['ax']<.085),0,cov)
        if extra: cov,col,m,g=extra(X,Y,Z,N,r,cov,col,m,g)
        return cov,col,np.clip(m,0,1),np.clip(g,0,1)
    return bodypaint(s,fn,skin=skin)
def skinbody(s,legs='#1d1920',trim='#c7a35c',skin=None,extra=None,seed=2,bodice=True,top=.0):
    """skin arms and neck, opaque tights and an under-dress for the robes"""
    def fn(X,Y,Z,N,sh):
        r=regions(s,X,Y,Z); n=fbm(X.shape,30,3,seed); cov=(~r['arm']&(Y<s.P['UpperChest'][1]+.03*s.h+top)).astype(float); col=hexc(legs)*(.75+.5*n)[...,None]; e=lines(Y-(r['hy']-.24*s.h),.004*s.h)*r['leg']; col=mix(col,hexc(trim),e); m=e*.8; g=np.zeros_like(X)
        if extra: cov,col,m,g=extra(X,Y,Z,N,r,cov,col,m,g)
        return cov,col,m,g
    return bodypaint(s,fn,skin=skin)
def swatches(s,metal1='#c7a35c',metal2='#9ba0ad',leather='#2a1c1a',c2='#6d1a14',c3='#241f2a',g=('#5a0a06','#ff7a28'),rib='#8f2415',gl=.85):
    for k,c,q in(('Metal',metal1,0),('Metal2',metal2,3)): s.tex[k]=metal(c,seed=q); s.msk[k]=flat([1,0,0])
    s.tex['Leather']=fabric(leather,seed=2,var=.25,f=60); s.tex['Cloth2']=fabric(c2,seed=5); s.tex['Cloth3']=fabric(c3,seed=6); s.tex['Ribbon']=fabric(rib,seed=7); s.tex['Gem']=gem(*g); s.msk['Gem']=flat([.4,gl,0])
def cloth_trim(c1,c2,trim,seed=0,size=512,edge_w=.05,pat=None,glow=0.):
    """cloth panel texture: gradient, woven, gold hem at the bottom and sides; pat(u,v) -> pattern mask"""
    v,u=np.mgrid[0:size,0:size]/size; n=fbm((size,size),5,5,seed); f=fabric('#ffffff',size,seed,.05,.08)[...,:3]; c=mix(np.broadcast_to(hexc(c1),(size,size,3)),np.broadcast_to(hexc(c2),(size,size,3)),ss(.2,1.,v+(n-.5)*.3))*f; e=np.maximum(ss(1-edge_w,1-edge_w*.7,v)*(1-ss(1-edge_w*.25,1-edge_w*.1,v)),lines(v-(1-edge_w*1.6),.004)); e=np.maximum(e,lines(np.minimum(u,1-u)-.03,.008)); m=np.zeros((size,size,3))
    if pat is not None: q=pat(u,v); c=mix(c,hexc(trim),q*.85); m[...,0]=q*.8; m[...,1]=q*glow
    c=mix(c,hexc(trim),e); m[...,0]=np.maximum(m[...,0],e); return np.concatenate([np.clip(c,0,1),np.ones((size,size,1))],2),m
def filigree(u,v,k=4,seed=0):
    """scrolling ornament used on robes and capes"""
    x=(u*k)%1-.5; y=(1-v)*k*1.1; q=np.zeros_like(u)
    for s0 in(-1,1):
        for r0,cy,cx in((.17,.28,.16),(.10,.55,.09),(.07,.12,.36)): d=np.hypot(x-cx*s0,y-cy); a=np.arctan2(y-cy,(x-cx*s0)*s0); q=np.maximum(q,lines(d-r0*(1-.35*(a+np.pi)/(2*np.pi)),.013))
    q=np.maximum(q,lines(x,.010)*(y<.8)); d=abs(x)*1.7+abs(y-.92); return np.maximum(q,ss(.12,.09,d))
def flower(s,c,n,r,j,mat='Orn',petals=6,where='h',seed=0,core='Horn'):
    n=np.asarray(n,float); n/=np.linalg.norm(n); a=np.cross(n,[.2,1,.1]); a/=np.linalg.norm(a); b=np.cross(n,a)
    for l in range(2):
        for i in range(petals): t=2*np.pi*(i+.5*l)/petals; d=a*np.cos(t)+b*np.sin(t); q=r*(1-.35*l); p=strand(np.array([c,c+d*q*.55+n*q*(.16+.25*l),c+d*q+n*q*(.10+.45*l)]),q*.72,q*.10,np.tile(n,(3,1)),[j],mat,u0=.05,u1=.45,v0=.0,v1=1.,n=5,prof=lambda t:np.clip(.35+t*1.6,0,1)*np.power(np.clip(1-t**4,0,1),.6)); s.add(p,where)
    s.add(tube(np.array([c,c+n*r*.22]),[r*.20,r*.14],7,j,core),where)

def torso_w(s,V):
    ys=[(s.P[b][1],b) for b in('Hips','Spine','Chest','UpperChest','Neck')]; J=np.empty((len(V),2),object); W=np.zeros((len(V),2))
    for i,v in enumerate(V): k=max([q for q in range(5) if ys[q][0]<=v[1]] or [0]); k2=min(k+1,4); t=np.clip((v[1]-ys[k][0])/max(ys[k2][0]-ys[k][0],1e-6),0,1); J[i]=[ys[k][1],ys[k2][1]]; W[i]=[1-t*.5,t*.5]
    return J,W
def armor(s,bone,child,t0,t1,off,mat='Metal2',rings=9,flare=(0,0),trim='Metal',cut=None,parts=None,bulge=0.,n=36,vs=1.):
    """plate sleeve following the limb (or the torso when bone is 'torso', then t0/t1 are heights)"""
    tor=bone=='torso'; ax=1 if tor or 'Leg' in bone else 0; parts=parts or [p for p in(s.body,) if p is not None]; o=[i for i in range(3) if i!=ax]; V=[];U=[];Rs=[]
    if tor: A=np.array([0,t0,s.P['Chest'][2]]); B=np.array([0,t1,s.P['Chest'][2]]); sel=lambda p:abs(p.V[:,0])<s.P['L_UpperArm'][0]*1.02
    else: a,b=s.P[bone],s.P[child]; A=a+(b-a)*t0; B=a+(b-a)*t1; sg=np.sign(a[0]); m=(A+B)/2; sel=lambda p:(np.sign(p.V[:,0])==sg)&(np.hypot(*(p.V-m)[:,o].T)<.17*s.h)
    for k in range(rings):
        t=k/(rings-1); c=A+(B-A)*t; R=section(parts,ax,c[ax]-.006,c[ax]+.006,c,n=n,sel=sel); Rs.append(ndi.gaussian_filter1d(R,1.2,mode='wrap'))
    Rs=ndi.gaussian_filter1d(np.array(Rs),1.0,axis=0,mode='nearest')
    def ring(k,e,q=0): 
        t=k/(rings-1); c=A+(B-A)*t; fl=flare[0]*max(0,1-t*4)**2+flare[1]*max(0,t*4-3)**2+bulge*np.sin(np.pi*t); P=np.zeros((n+1,3))
        for i in range(n+1): a=2*np.pi*((i%n)+.5)/n; r=Rs[k][i%n]+off+fl+e; P[i,o[0]]=c[o[0]]+np.cos(a)*r; P[i,o[1]]=c[o[1]]+np.sin(a)*r; P[i,ax]=c[ax]+(cut(a,t) if cut else 0)
        return P
    seq=[(0,-off*.9)]+[(k,0) for k in range(rings)]+[(rings-1,-off*.9)]
    for k,e in seq: P=ring(k,e); V+=list(P); U+=[[i/n,k/(rings-1)*vs] for i in range(n+1)]
    F=[]
    for k in range(len(seq)-1):
        for i in range(n): a=k*(n+1)+i; b=a+1; c=a+n+1; d=c+1; F+=[[a,b,c],[b,d,c]]
    V=np.array(V); F=np.array(F); N=normals(V,F); q=slice(3*(n+1),4*(n+1)); ce=V[q].mean(0); 
    if (N[q]*(V[q]-ce)).sum()<0: F=F[:,::-1]; N=-N
    C=np.zeros((len(V),4)); C[:,0]=.8; J,W=torso_w(s,V) if tor else (bone,None); s.add(P1(V,N,U,F,J,W,mat,C))
    if trim:
        for k in(0,rings-1):
            P=ring(k,.002)[:n]; Q=np.concatenate([P,P[:1]]); p=tube(Q,.0045*s.h,6,'Hips',trim); J,W=torso_w(s,p.V) if tor else (None,None)
            if tor: p.J[:,:2]=J; p.W[:]=0; p.W[:,:2]=W
            else: p.J[:]=bone
            s.add(p)
def pauldron(s,sd,r=.085,L=.050,lames=3,mat='Metal2',trim='Metal',lift=.010,spike=0.):
    H=s.h; x=1 if sd=='L' else -1; c=s.P[sd+'_UpperArm']+np.array([-.012*x,-.004,0])*H
    for k in range(lames):
        x0=(k*.040-.018)*H; R0=(r-.006*k)*H
        def fn(u,v,e=0.): a=(u-.5)*2*np.radians(118-10*k); w=x0+L*H*1.25*v; q=(R0*(.80+.26*np.sin(min(v*1.25,1)*np.pi*.5)) if k==0 else R0*(.90+.13*v))+e; tp=1+.10*np.cos(a)**4*(k==0); return c+np.array([x*(w+.012*H*np.cos(a)*(k==0)),np.cos(a)*q*tp+lift*H,np.sin(a)*q*.96])
        s.add(sheet(fn,25,6,mat,lambda V,U:(sd+'_UpperArm',None),double=.005)); E=np.array([fn(u,1.,.002) for u in np.linspace(0,1,25)]); s.add(tube(E,.0042*H,6,sd+'_UpperArm',trim))
        if k==0: E=np.array([fn(u,0.,.001) for u in np.linspace(0,1,25)]); s.add(tube(E,.0035*H,6,sd+'_UpperArm',trim))
def plate_tex(c,trim,seed=0,size=512,k=3,wear=.5):
    """engraved steel: soft panel shading, border lines, scroll engraving, worn edges"""
    v,u=np.mgrid[0:size,0:size]/size; b=metal(c,size,seed)[...,:3]; n=fbm((size,size),7,5,seed+3); q=filigree(u,v,k)*.7; g=np.maximum(lines(v-.045,.007),lines(v-.955,.007)); g=np.maximum(g,lines(v-.075,.003)+lines(v-.925,.003)); o=b*(.80+.45*(1-v))[...,None]*(.80+.4*n)[...,None]; o=o*(1-.45*ndi.shift(q,(2,2))[...,None])+.35*q[...,None]*hexc(trim); o=mix(o,np.broadcast_to(hexc(trim),o.shape),np.clip(g,0,1)*.8); sc=(fbm((size,size),40,3,seed+7)>.72)*wear; o=o+sc[...,None]*.12; return np.concatenate([np.clip(o,0,1),np.ones((size,size,1))],2)
def jacket(s,yc,wrist,mat,tex_fn,off,open_fn):
    """jacket cut from the body mesh; the front opening is cut in the texture so its edge stays smooth"""
    bd=s.body; sx=s.P['L_UpperArm'][0]; wx=s.P['L_Hand'][0]; ny=s.P['Neck'][1]; V=bd.V; pk=(V[:,1]>yc-.02)&(V[:,1]<ny+.004)&(abs(V[:,0])<wx-wrist); F=bd.F[pk[bd.F].all(1)]; cx=abs(V[F].mean(1)[:,0]); parts=[]
    for arm in(0,1):
        G=F[(cx>sx)==bool(arm)]; u,inv=np.unique(G.ravel(),return_inverse=True); P=V[u]; N=bd.N[u]; ax=abs(P[:,0]); d=np.clip((ax-sx)/(wx-sx),0,1); 
        if arm: cz=np.interp(ax,[sx,wx],[s.P['L_UpperArm'][2],s.P['L_Hand'][2]]); cy=np.interp(ax,[sx,wx],[s.P['L_UpperArm'][1],s.P['L_Hand'][1]]); U=np.stack([abs(np.arctan2(P[:,2]-cz,P[:,1]-cy))/np.pi,.5+.5*d],1)
        else: U=np.stack([abs(np.arctan2(P[:,0],P[:,2]-s.P['Chest'][2]+.0))/np.pi,np.clip((ny-P[:,1])/(ny-yc),0,1)*.48],1)
        p=Part(P+N*off(P,d)[:,None],N,U,inv.reshape(-1,3),bd.J[u],bd.W[u],mat); p.C[:,0]=.9; s.add(p)
    v,u=np.mgrid[0:1024,0:1024]/1024.; c,m=tex_fn(u,v); e=u-open_fn(v/.48); al=np.where((v<.49)&(e<0),0.,1.); al=np.where((v<.49)&(v>.475),0.,al); c[...,3]=al; return c,m,e
