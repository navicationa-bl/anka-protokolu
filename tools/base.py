"""Anime character base: loads CC0 VRoid parts, moves them onto one shared skeleton, bakes UV position maps and exports GLB."""
import sys, io, os, json, numpy as np
from gltfio import *
from PIL import Image
from scipy import ndimage as ndi
SRC='/home/user/lab/m/'; TX='/home/user/lab/tx/'
FLIP=np.diag([-1.,1.,-1.])
MORPH={'angry':'ALL_Angry','joy':'ALL_Joy','sad':'ALL_Sorrow','surprised':'ALL_Surprised','fun':'ALL_Fun','blink':'EYE_Close','soft':'EYE_Joy','A':'MTH_A','I':'MTH_I','U':'MTH_U','E':'MTH_E','O':'MTH_O','brow_sad':'BRW_Sorrow','brow_angry':'BRW_Angry','smile':'MTH_Fun','frown':'MTH_Sorrow','fang':'HA_Fung1_Up'}
BODY=['Hips','Spine','Chest','UpperChest','Neck','Head','L_Eye','R_Eye']+[s+'_'+b for s in 'LR' for b in ['Shoulder','UpperArm','LowerArm','Hand']+[f+str(i) for f in ('Thumb','Index','Middle','Ring','Little') for i in (1,2,3)]+['UpperLeg','LowerLeg','Foot','Toe']]
PARENT={'Hips':None,'Spine':'Hips','Chest':'Spine','UpperChest':'Chest','Neck':'UpperChest','Head':'Neck','L_Eye':'Head','R_Eye':'Head'}
for s in 'LR':
    PARENT.update({s+'_Shoulder':'UpperChest',s+'_UpperArm':s+'_Shoulder',s+'_LowerArm':s+'_UpperArm',s+'_Hand':s+'_LowerArm',s+'_UpperLeg':'Hips',s+'_LowerLeg':s+'_UpperLeg',s+'_Foot':s+'_LowerLeg',s+'_Toe':s+'_Foot'})
    for f in('Thumb','Index','Middle','Ring','Little'):
        for i in(1,2,3): PARENT[s+'_'+f+str(i)]=s+'_Hand' if i==1 else s+'_'+f+str(i-1)
def canon(n):
    if n.startswith('J_Bip_'): n=n[6:]; n=n[2:] if n.startswith('C_') else n; return n.replace('ToeBase','Toe').replace('_end','')
    if n.startswith('J_Adj_'): return n[6]+'_Eye'
    if n.startswith('J_Sec_'):
        b=n[6:].replace('_end','')
        if 'Skirt' in b: return 'S_'+b
        if 'Bust' in b: return 'UpperChest'
        if 'TipSleeve' in b: return b[0]+'_Hand'
        if 'LowerSleeve' in b: return b[0]+'_LowerArm'
        if 'HoodString' in b or 'Hood' in b: return 'UpperChest'
        return b[0]+'_'+b[2:].replace('1','').replace('2','')
    return n
class Part:
    """one mesh piece; weights are a dense (n, 4) index + weight pair over the joint name list"""
    def __init__(s,V,N,UV,F,J,W,mat,T=None,C=None): s.V=np.asarray(V,float); s.N=np.asarray(N,float); s.UV=np.asarray(UV,float); s.F=np.asarray(F,int).reshape(-1,3); s.J=J; s.W=np.asarray(W,float); s.mat=mat; s.T=T or {}; s.C=np.zeros((len(s.V),4)) if C is None else C
    def copy(s): return Part(s.V.copy(),s.N.copy(),s.UV.copy(),s.F.copy(),s.J.copy(),s.W.copy(),s.mat,{k:v.copy() for k,v in s.T.items()},s.C.copy())
class Model:
    def __init__(s,f):
        j,B=load(SRC+f+'.glb'); G,par=globals_(j); s.name=f; s.pos={}; s.parts={}; s.par={}
        for i,n in enumerate(j['nodes']):
            c=canon(n['name'])
            if n['name'].endswith('_end') or c in s.pos and not n['name'].startswith('J_Bip_'): continue
            s.pos[c]=FLIP@G[i][:3,3]; p=par.get(i); s.par[c]=canon(j['nodes'][p]['name']) if p is not None else None
        for me in j['meshes']:
            node=[n for n in j['nodes'] if n.get('mesh')==j['meshes'].index(me)][0]; jn=[canon(j['nodes'][k]['name']) for k in j['skins'][node['skin']]['joints']]
            tn=(me.get('extras') or me['primitives'][0].get('extras') or {}).get('targetNames',[])
            p0=me['primitives'][0]; at=p0['attributes']; V=acc(j,B,at['POSITION']).astype(float)@FLIP; N=acc(j,B,at['NORMAL']).astype(float)@FLIP; U=acc(j,B,at['TEXCOORD_0']).astype(float); JJ=np.array(jn,object)[acc(j,B,at['JOINTS_0']).astype(int)]; WW=acc(j,B,at['WEIGHTS_0']).astype(float)
            TT={}
            for k,v in MORPH.items():
                m=[i for i,t in enumerate(tn) if t.endswith('Fcl_'+v)]
                if m: TT[k]=acc(j,B,p0['targets'][m[0]]['POSITION']).astype(float)@FLIP
            by={}
            for p in me['primitives']: by.setdefault(j['materials'][p['material']]['name'],[]).append(acc(j,B,p['indices']).astype(int).reshape(-1,3))
            for mn,fs in by.items():
                F=np.concatenate(fs); u,inv=np.unique(F.ravel(),return_inverse=True); key=mn.split('_00_')[-1] if '_00_' in mn else mn
                for q in ('FaceMouth','EyeWhite','FaceEyeline','FaceEyelash','FaceBrow','EyeIris','EyeHighlight','EyeExtra','HairBack','Body','Tops','Onepi','Accessory','Bottoms','Shoes'):
                    if q in mn: key=q; break
                else: key='Hair'+mn[-1] if 'Hair' in mn else 'Face'
                if key=='Hair0' or key=='HairR': key='Hair1'
                if key in('Onepi',): key='Tops'
                s.parts[key]=Part(V[u],N[u],U[u],inv.reshape(-1,3),JJ[u],WW[u],key,{k:v[u] for k,v in TT.items()})
    def tex(s,k):
        q={'Tops':('Tops','Onepiece')}.get(k,(k,))
        if k.startswith('Hair') and k!='HairBack': c=[x for x in sorted(os.listdir(TX+s.name)) if '_Hair_00' in x and not x.endswith(('nml.png','spe.png'))]; return Image.open(TX+s.name+'/'+c[min(int(k[4:])-1,len(c)-1)]).convert('RGBA')
        for x in sorted(os.listdir(TX+s.name)):
            if any(y in x for y in(q if k!='Face' else ('_Face_00',))) and not x.endswith(('nml.png','out.png','spe.png')): return Image.open(TX+s.name+'/'+x).convert('RGBA')
# ---------------------------------------------------------------- shared skeleton
def target(ref,h=1.0,leg=1.0,shoulder=1.04,head=.95,hip=1.0,arm=1.0):
    """new joint positions built from a reference model: h total scale, leg / arm length, shoulder width, head size"""
    P={}
    def off(b):
        p=PARENT[b]; o=ref.pos[b]-(ref.pos[p] if p else 0); o=o.copy()
        if b.endswith(('LowerLeg','Foot')) : o[1]*=leg
        if b.endswith('_Shoulder') or b.endswith('_UpperArm'): o[0]*=shoulder
        if b.endswith('_UpperLeg'): o[0]*=hip
        if b.endswith(('_LowerArm','_Hand')): o[0]*=arm
        if b.endswith('_Eye'): o*=head
        return o
    for b in BODY: P[b]=(P[PARENT[b]] if PARENT[b] else 0)+off(b)
    lift=(leg-1)*(ref.pos['L_UpperLeg'][1]-ref.pos['L_Foot'][1]); 
    for b in P: P[b]=P[b]+[0,lift,0]
    return {b:P[b]*h for b in P}
def remap(part,src,P,h,head=.95,hipw=1.0,waist=1.0,chest=1.0):
    """linear-blend the vertices from the source skeleton onto the target joints"""
    S={}
    def seg(b,c): a=src.pos[c]-src.pos[b]; t=P[c]-P[b]; return a,t
    for b in BODY:
        s=np.ones(3)*h; kids={'Spine':'Chest','Chest':'UpperChest','UpperChest':'Neck','Neck':'Head'}
        if b in kids: a,t=seg(b,kids[b]); s[1]=t[1]/a[1]
        if b=='Hips': s=np.array([h*hipw,h,h*hipw])
        if b=='Spine': s[0]*=waist; s[2]*=waist
        if b in('Chest','UpperChest'): s[0]*=chest; s[2]*=chest
        for sd in 'LR':
            q={sd+'_UpperArm':sd+'_LowerArm',sd+'_LowerArm':sd+'_Hand'}
            if b in q: a,t=seg(b,q[b]); s[0]=t[0]/a[0]
            q={sd+'_UpperLeg':sd+'_LowerLeg',sd+'_LowerLeg':sd+'_Foot'}
            if b in q: a,t=seg(b,q[b]); s[1]=t[1]/a[1]
        if b in('Head','L_Eye','R_Eye'): s=np.ones(3)*h*head
        S[b]=(s,src.pos[b],P[b])
    def root(b):
        while b not in S and b is not None: b=src.par.get(b)
        return b or 'Hips'
    cache={}
    def X(b):
        if b not in cache:
            r=root(b); cache[b]=S[r]
        return cache[b]
    V=np.zeros_like(part.V); Sm=np.zeros_like(part.V); us=np.unique(part.J.ravel().astype(str))
    for b in us:
        m=(part.J==b); w=(part.W*m).sum(1); k=w>0
        if not k.any(): continue
        s,o,t=X(b); V[k]+=w[k,None]*((part.V[k]-o)*s+t); Sm[k]+=w[k,None]*s
    part.V=V; n=np.nan_to_num(part.N/np.maximum(np.nan_to_num(Sm),1e-6)); l=np.linalg.norm(n,axis=1,keepdims=True); part.N=np.where(l>1e-9,n/np.maximum(l,1e-9),normals(V,part.F))
    for k in part.T: part.T[k]=part.T[k]*Sm
    return {b:(src.pos[b]-S[root(b)][1])*S[root(b)][0]+S[root(b)][2] for b in us if b not in S}
# ---------------------------------------------------------------- uv space painting helpers
def posmap(parts,size,with_n=False):
    """rasterise vertex position (and normal) into UV space -> (H,W,3) arrays and a mask"""
    P=np.full((size,size,3),np.nan); Nn=np.zeros((size,size,3)); 
    for p in parts:
        uv=p.UV%1.0000001*np.array([size,size]); 
        for f in p.F:
            a,b,c=uv[f]; x0,y0=np.floor(np.minimum(np.minimum(a,b),c)-.5).astype(int); x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)+.5).astype(int); x0=max(x0,0); y0=max(y0,0); x1=min(x1,size-1); y1=min(y1,size-1)
            if x1<x0 or y1<y0: continue
            d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
            if abs(d)<1e-9: continue
            X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); l0=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d; l1=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d; l2=1-l0-l1; e=-.02; m=(l0>=e)&(l1>=e)&(l2>=e)
            if not m.any(): continue
            L=np.stack([l0[m],l1[m],l2[m]],1); yy=(Y[m]-.5).astype(int); xx=(X[m]-.5).astype(int); P[yy,xx]=L@p.V[f]; Nn[yy,xx]=L@p.N[f]
    mask=~np.isnan(P[...,0]); idx=ndi.distance_transform_edt(~mask,return_distances=False,return_indices=True); P=P[idx[0],idx[1]]; Nn=Nn[idx[0],idx[1]]
    return P,Nn,mask
def fbm(shape,s0,oct=4,seed=0):
    r=np.random.RandomState(seed); o=np.zeros(shape); a=1
    for k in range(oct):
        n=max(2,int(s0*2**k)); g=r.rand(n+3,n+3); o+=a*ndi.zoom(g,(shape[0]/n,shape[1]/n),order=3)[:shape[0],:shape[1]]; a*=.5
    return (o-o.min())/(o.max()-o.min())
def hexc(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16)/255 for i in(0,2,4)])
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): t=np.asarray(t)[...,None] if np.ndim(t)==2 else t; return a*(1-t)+b*t
def normals(V,F):
    n=np.zeros_like(V); f=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])
    for i in range(3): np.add.at(n,F[:,i],f)
    # weld equal positions so seams stay smooth
    k=np.unique((V*2e4).round().astype(np.int64),axis=0,return_inverse=True)[1].ravel(); w=np.zeros((k.max()+1,3)); np.add.at(w,k,n); n=w[k]; l=np.linalg.norm(n,axis=1,keepdims=True); return n/np.maximum(l,1e-12)
