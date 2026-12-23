"""Terrain textures and the packed world data for the engine."""
import numpy as np, json, pickle
from PIL import Image
import scipy.ndimage as ndi
from nz import *
O='/home/user/lab/w/'; W='/home/user/kul/assets/world/'; q=np.load(O+'land.npz'); H=q['H']; A=q['A']; rd,f,s,cut,lk,p,slope=[q[k] for k in('rd','f','s','cut','lk','p','slope')]
K=['ash','mud','rock','forest','moss','scorch','gravel','cob','pave']
Image.fromarray(np.uint8(np.clip(A[...,1:5],0,1)*255+.5),'RGBA').save(W+'w0.png'); Image.fromarray(np.uint8(np.clip(A[...,5:9],0,1)*255+.5),'RGBA').save(W+'w1.png')
gz,gx=np.gradient(H,1.25); n=np.stack([-gx,np.ones_like(gx),-gz],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
# grass densities: r ash tufts, g glowing forest grass, b red spider lilies ; a: baked occlusion must not hide inside houses
D=pickle.load(open(O+'place.pkl','rb')); X,Z=np.meshgrid(np.linspace(-640,640,1025),np.linspace(-640,640,1025)); r=np.hypot(X,Z); out=ss(188,196,r)*ss(1.5,3.,H)*(slope<.8)*(lk<.3); rdm=ss(3.4,6.5,rd); nn=fbm((1025,1025),40,3,9); big=fbm((1025,1025),11,3,19)
ash=out*rdm*(1-f)*(1-cut)*(.10+.9*ss(.44,.62,nn)+.42*p)*(.25+.75*p)*(1-s*.7); glow=out*ss(3.0,5.,rd)*f*(.42+.58*ss(.34,.55,nn)); edge=ss(3.2,5.,rd)*ss(15.,7.,rd); start=ss(70,30,np.hypot(X+96,Z-452)); lily=out*ss(3.0,4.6,rd)*np.clip(p*ss(.50,.60,big+.10*(nn-.5))+p*edge*.55*ss(.40,.55,nn)+start*.5*ss(.45,.6,nn),0,1); fac=ss(46,56,np.hypot(X+250,Z-118)); sk=ss(44,50,np.hypot(X,Z+452)); ash*=fac*sk; hf=np.ones((1025,1025),bool)
for h in D['HU']:
    if len(h)<4: continue
    a=((h.min(0)+640)/1.25); b=((h.max(0)+640)/1.25); 
    if (b-a)[[0,2]].max()<30: hf[int(a[2]):int(np.ceil(b[2]))+1,int(a[0]):int(np.ceil(b[0]))+1]=False
Image.fromarray(np.uint8(np.clip(np.stack([ash,glow,lily],-1)*hf[...,None],0,1)*255),'RGB').save(W+'grass.png')
Image.fromarray(np.uint8(np.clip(np.stack([n[...,0]*.5+.5,n[...,2]*.5+.5,ss(.42,.60,nn)],-1),0,1)*255+.5),'RGB').save(W+'tnorm.png')
sf=A.argmax(-1).astype(np.uint8); L=D['LT']
with open(W+'world.dat','wb') as o:
    o.write(H.astype('<f4').tobytes()); o.write(sf.tobytes()); keep=[l for l in L if l[2]>4]; o.write(np.int32(len(keep)).tobytes()); o.write(np.array([[*l[0],*l[1],l[2]] for l in keep],'<f4').tobytes()); o.write(open(O+'hulls.bin','rb').read())
j=json.load(open(O+'inst.json')); j['pts']=json.load(open(O+'pts.json')); json.dump(j,open(W+'world.json','w'),ensure_ascii=False,separators=(',',':')); print('lights',len(keep)); Image.open(W+'grass.png').resize((900,900)).save('/tmp/claude-0/s/745991232482/scratchpad/gr.jpg')
imp=lambda n,mode,mip:open(W+n+'.png.import','w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/world/%s.png"\n\n[params]\n\ncompress/mode=%d\nmipmaps/generate=%s\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n'%(n,mode,mip))
for n_ in('w0','w1','tnorm','light_map','grass'): imp(n_,0,'true' if n_!='grass' else 'false')
