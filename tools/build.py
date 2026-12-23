"""Assembles one hero: atlases, skeleton, surfaces, morphs, spring data -> glb + webp + json."""
from parts import *
from PIL import ImageDraw
OUT='/home/user/lab/c/'
AT_O=dict(size=(4096,2560),Body=(0,0,2048,2048),Tops=(2048,0,2048,2048),Shoes=(0,2048,512,512),Shoes2=(3072,2048,512,512),Leather=(512,2048,512,512),Metal=(1024,2048,512,512),Metal2=(1536,2048,512,512),Cloth2=(2048,2048,512,512),Cloth3=(2560,2048,512,512),Gem=(3072,2048,512,512),Ribbon=(3584,2048,512,512))
AT_H=dict(size=(2048,2048),Face=(0,0,1024,1024),EyeIris=(1024,0,1024,512),EyeHighlight=(1024,512,512,256),EyeWhite=(1536,512,512,256),FaceBrow=(1024,768,512,128),FaceEyelash=(1536,768,512,128),FaceEyeline=(1024,896,512,128),FaceMouth=(1024,1024,512,512),HairBack=(1536,1024,512,512),Hair1=(0,1024,512,1024),Hair2=(512,1024,512,1024),EarIn=(1024,1536,256,512),Fur=(1280,1536,256,512),Horn=(1536,1536,256,512),Orn=(1792,1536,256,512))
def fold(u): return 1-np.abs(np.mod(u,2)-1)
class Hero:
    def __init__(s,name,ref='AvatarSample_D_Darkness',h=1.,**kw): s.name=name; s.ref=Model(ref); s.h=h; s.kw=kw; s.head=kw.pop('head',.95); s.P=target(s.ref,h=h,head=s.head,**{k:v for k,v in kw.items() if k in('leg','shoulder','hip','arm')}); s.par=dict(PARENT); s.o=[]; s.hd=[]; s.fur=[]; s.tex={}; s.msk={}; s.springs=[]; s.models={ref:s.ref}; s.meta={}
    def m(s,f):
        if f not in s.models: s.models[f]=Model(f)
        return s.models[f]
    def take(s,f,k,**kw):
        """copy a named part from a source model onto our skeleton, register its extra joints"""
        md=s.m(f); p=md.parts[k].copy(); ex=remap(p,md,s.P,s.h,s.head,**kw); 
        for b,pos in ex.items():
            if b not in s.P:
                q=md.par.get(b); 
                while q is not None and q not in s.P and q not in ex: q=md.par.get(q)
                s.P[b]=pos; s.par[b]=q or 'Head'
        return p
    def joint(s,n,p,par): s.P[n]=np.asarray(p,float); s.par[n]=par
    def chain(s,pre,pts,par,**sp):
        ns=[]
        for i,p in enumerate(pts[:-1]): n='%s%d'%(pre,i+1); s.joint(n,p,par); par=n; ns.append(n)
        s.springs.append(dict(j=ns,end=(np.asarray(pts[-1])-np.asarray(pts[-2])).round(4).tolist(),**sp)); return ns
    def add(s,p,where='o'): {'o':s.o,'h':s.hd,'f':s.fur}[where].append(p); return p
    # ---------------------------------------------------------------- export
    def atlas(s,at,keys,parts):
        W,Hh=at['size']; img=Image.new('RGBA',(W,Hh),(0,0,0,0)); mk=Image.new('RGB',(W//2,Hh//2),(0,0,0))
        for k in keys:
            if k not in s.tex: continue
            x,y,w,h=at[k]; t=s.tex[k]; t=t if isinstance(t,Image.Image) else Image.fromarray((np.clip(t,0,1)*255).astype(np.uint8)); t=t.convert('RGBA').resize((w,h),Image.LANCZOS); a=np.array(t).astype(float)
            al=a[...,3]>20
            if not al.all() and al.any(): # bleed colour into transparent texels so mip levels keep clean edges
                i=ndi.distance_transform_edt(~al,return_distances=False,return_indices=True); a[...,:3]=a[i[0],i[1],:3]
            img.paste(Image.fromarray(a.astype(np.uint8)),(x,y))
            if k in s.msk: q=s.msk[k]; mk.paste(Image.fromarray((np.clip(q,0,1)*255).astype(np.uint8)).resize((w//2,h//2),Image.BILINEAR),(x//2,y//2))
        for p in parts:
            x,y,w,h=at[p.mat]; u=p.UV.copy(); u[:,0]=fold(u[:,0]) if p.mat.startswith(('Hair','Fur','Horn','Orn','Metal','Leather','Cloth','Ribbon','Gem')) else np.clip(u[:,0],0,1); u[:,1]=fold(u[:,1]) if p.mat.startswith(('Metal','Leather','Cloth','Ribbon')) else np.clip(u[:,1],0,1); pad=2.; p.UV=np.stack([(x+pad+u[:,0]*(w-2*pad))/W,(y+pad+u[:,1]*(h-2*pad))/Hh],1)
        return img,mk
    def save(s):
        os.makedirs(OUT,exist_ok=True); used=set()
        io_,mo=s.atlas(AT_O,[k for k in AT_O if k!='size'],s.o); ih,mh=s.atlas(AT_H,[k for k in AT_H if k!='size'],s.hd+s.fur)
        io_.save(OUT+s.name+'_o.png'); mo.save(OUT+s.name+'_om.png'); ih.save(OUT+s.name+'_h.png'); mh.save(OUT+s.name+'_hm.png')
        for p in s.o+s.hd+s.fur: used|=set(np.unique(p.J[p.W>1e-4].astype(str)))
        for sp in s.springs: used|=set(sp['j'])
        keep=set(BODY)
        for b in used:
            while b and b not in keep: keep.add(b); b=s.par.get(b)
        ORD=list(BODY); rest=[b for b in s.P if b in keep and b not in BODY]
        while rest:
            for b in list(rest):
                if s.par[b] in ORD: ORD.append(b); rest.remove(b)
        ix={b:i for i,b in enumerate(ORD)}; w=Writer(); j=w.j; nodes=j['nodes']; nodes.append({'name':s.name,'children':[1]}); nodes.append({'name':'Armature','children':[2]})
        for b in ORD:
            p=s.par[b]; n={'name':b,'translation':(s.P[b]-(s.P[p] if p else 0)).round(6).tolist()}; ch=[ix[c]+2 for c in ORD if s.par[c]==b]
            if ch: n['children']=ch
            nodes.append(n)
        ib=np.stack([np.r_[np.eye(4)[0],np.eye(4)[1],np.eye(4)[2],np.r_[-s.P[b],1.]] for b in ORD]); j['skins']=[{'joints':[ix[b]+2 for b in ORD],'inverseBindMatrices':w.f(ib,'MAT4'),'skeleton':2}]
        prims=[]; tn=sorted({k for p in s.hd for k in p.T}); st={}
        for nm,ps in(('outfit',s.o),('head',s.hd),('fur',s.fur)):
            if not ps: continue
            for p in ps:
                if not hasattr(p,'U2'): p.U2=np.zeros((len(p.V),2))
            u2=np.concatenate([p.U2 for p in ps]); m=merge(ps); bad=~np.isfinite(m.N).all(1)|(np.linalg.norm(m.N,axis=1)<1e-6); m.N[bad]=[0,1,0]; assert np.isfinite(m.V).all(); W=np.where(m.W<1e-4,0,m.W); W/=W.sum(1,keepdims=True); J=np.vectorize(lambda b:ix.get(b,0),otypes=[int])(np.where(W>0,m.J,'Hips')); at={'POSITION':w.f(m.V,'VEC3',34962,True),'NORMAL':w.f(m.N,'VEC3',34962),'TEXCOORD_0':w.f(m.UV,'VEC2',34962),'COLOR_0':w.f(np.clip(m.C,0,1),'VEC4',34962),'JOINTS_0':w.add(J.astype(np.uint16),'VEC4',5123,34962),'WEIGHTS_0':w.f(W,'VEC4',34962)}
            if nm=='fur': at['TEXCOORD_1']=w.f(u2,'VEC2',34962)
            j['materials'].append({'name':nm}); pr={'attributes':at,'indices':w.add(m.F.astype(np.uint32).ravel(),'SCALAR',5125,34963),'material':len(j['materials'])-1}; st[nm]=len(m.F)
            me={'name':nm,'primitives':[pr]}
            if nm=='head': pr['targets']=[{'POSITION':w.f(m.T.get(k,np.zeros_like(m.V)),'VEC3',34962,True)} for k in tn]; me['extras']={'targetNames':tn}; me['weights']=[0]*len(tn)
            j['meshes'].append(me); nodes.append({'name':nm,'mesh':len(j['meshes'])-1,'skin':0}); nodes[1]['children'].append(len(nodes)-1)
        j['scenes'][0]['nodes']=[0]; w.save(OUT+s.name+'.glb'); V=np.concatenate([p.V for p in (s.hd or s.o)]); json.dump(dict(springs=s.springs,height=float(V[:,1].max()),bones=len(ORD),tris=st,**s.meta),open(OUT+s.name+'.json','w')); print(s.name,'tris',st,'bones',len(ORD),'morphs',len(tn),'h %.2f'%V[:,1].max())
# ---------------------------------------------------------------- texture painting
def arr(im,size=None): 
    im=im if size is None else im.resize((size,size) if np.isscalar(size) else size,Image.LANCZOS); return np.array(im.convert('RGBA')).astype(float)/255
def lum(a): return a[...,:3]@np.array([.3,.59,.11])
def hair_tex(root,mid,tip,seed=0,streak=.35,tipv=.72,shine=.5,w=512,h=1024):
    """painted anime hair: vertical strands, gradient, soft shade at the root and a broken highlight band"""
    r=np.random.RandomState(seed); v=np.linspace(0,1,h)[:,None]; g=np.zeros((h,w)); 
    for f,a in((14,.5),(40,.35),(110,.25)): n=r.rand(f+1); n[-1]=n[0]; g+=a*np.interp(np.linspace(0,f,w),np.arange(f+1),n)[None,:]
    g=(g-g.min())/(g.max()-g.min()); g=ndi.gaussian_filter(np.repeat(g[:1],h,0)+.12*fbm((h,w),3,3,seed),(6,.7)); root,mid,tip=[hexc(c) if isinstance(c,str) else c for c in(root,mid,tip)]
    c=mix(np.broadcast_to(root,(h,w,3)),np.broadcast_to(mid,(h,w,3)),np.broadcast_to(ss(.0,.42,v),(h,w))); edge=ss(tipv-.22,tipv+.22,v+(g-.5)*.5); c=mix(c,np.broadcast_to(tip,(h,w,3)),edge); c=c*(1-streak*.5+streak*g[...,None]); dark=ss(.80,.97,g)*0+ss(.16,.0,g); c=c*(1-.35*dark[...,None]); band=np.exp(-((v-.23-(g-.5)*.10)/.045)**2)*ss(.35,.75,g); c=c+(c*.9+.06)*band[...,None]*shine; return np.concatenate([np.clip(c,0,1),np.ones((h,w,1))],2)
def fabric(c,size=512,seed=0,weave=.06,var=.10,f=128):
    c=hexc(c) if isinstance(c,str) else c; y,x=np.mgrid[0:size,0:size]; w=(np.sin(x*2*np.pi*f/size)+np.sin(y*2*np.pi*f/size))*.5; n=fbm((size,size),4,5,seed); a=c*(1+weave*w[...,None]+var*(n[...,None]-.5)*2); return np.concatenate([np.clip(a,0,1),np.ones((size,size,1))],2)
def metal(c,size=512,seed=0):
    c=hexc(c) if isinstance(c,str) else c; n=fbm((size,size),5,5,seed); l=ndi.gaussian_filter(np.random.RandomState(seed).rand(size,size),(.4,18)); l=(l-l.min())/(l.max()-l.min()); y=np.linspace(0,1,size)[:,None]; g=.72+.5*np.exp(-((y-.32)/.16)**2)+.18*np.exp(-((y-.8)/.08)**2); a=c*(g*(.86+.2*l+.12*n))[...,None]; return np.concatenate([np.clip(a,0,1),np.ones((size,size,1))],2)
def gem(c1,c2,size=512,seed=0):
    c1,c2=hexc(c1),hexc(c2); n=fbm((size,size),5,4,seed); v=np.linspace(0,1,size)[:,None]; a=mix(np.broadcast_to(c1,(size,size,3)),np.broadcast_to(c2,(size,size,3)),np.clip(v*.8+n*.5-.15,0,1)); cr=np.abs(fbm((size,size),6,4,seed+9)-.5)<.012; a=np.where(cr[...,None],np.clip(a*1.8+.15,0,1),a); return np.concatenate([a,np.ones((size,size,1))],2)
def flat(m,s=512): return np.broadcast_to(np.array(m,float),(s,s,3)).copy()
def tint(a,shadow,light,gamma=1.):
    """recolour by luminance between two colours, keeps alpha"""
    l=np.clip(lum(a),0,1)**gamma; o=a.copy(); o[...,:3]=mix(np.broadcast_to(hexc(shadow),a.shape[:2]+(3,)),np.broadcast_to(hexc(light),a.shape[:2]+(3,)),l); return o
def over(a,c,m):
    c=hexc(c) if isinstance(c,str) else c; a[...,:3]=a[...,:3]*(1-m[...,None])+c*m[...,None]; return a
def edge(alpha,a,b,soft=1.5):
    """mask of a line between a and b pixels inside the opaque edge"""
    d=ndi.distance_transform_edt(alpha>.5); return ss(a-soft,a+soft,d)*(1-ss(b-soft,b+soft,d))
