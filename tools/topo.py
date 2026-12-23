"""Paints the map: render from above + hillshade + ink contours on burnt parchment."""
import numpy as np, json
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi
S='/tmp/claude-0/s/745991232482/scratchpad/'; W='/home/user/lab/w/'; N=2048
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
im=Image.new('RGB',(4096,4096)); [im.paste(Image.open(S+'m_%d%d.png'%(j,i)).convert('RGB'),(i*1024,j*1024)) for j in range(4) for i in range(4)]
R=np.asarray(im.resize((N,N),Image.LANCZOS)).astype(float)/255; L=R@[.3,.59,.11]
Z=np.load(W+'land.npz'); H=Z['H']; up=lambda a:ndi.zoom(a.astype(np.float32),(N/a.shape[0],N/a.shape[1]),order=1)
h=ndi.gaussian_filter(up(H),2); gy,gx=np.gradient(h,1280/N); nrm=1/np.sqrt(1+(gx*1.6)**2+(gy*1.6)**2); hs=(nrm*(.62)+(-gx*1.6*nrm)*-.48+(-gy*1.6*nrm)*-.62); hs=np.clip(hs,0,1.2)
r=np.random.RandomState(3); fb=sum(ndi.zoom(r.rand(2**k+3,2**k+3),N/(2**k+2),order=1)[:N,:N]*.6**k for k in range(2,9)); fb=(fb-fb.min())/(fb.max()-fb.min())
base=np.array([.150,.118,.112]); col=np.ones((N,N,3))*base; T={k:up(np.minimum(Z[k],99)) for k in Z.files if Z[k].shape==H.shape}
def tint(m,c,a): global col; col=col*(1-(m*a)[...,None])+np.array(c)*(m*a)[...,None]
tint(np.clip(T['f'],0,1),(.055,.130,.145),.85); tint(np.clip(T['s'],0,1),(.185,.085,.070),.85); tint(np.clip(T['cut'],0,1),(.62,.17,.05),.55); tint(np.clip(T['m'],0,1),(.105,.120,.185),.85); tint(np.clip(T['city'],0,1),(.205,.160,.135),.8); tint(np.clip(T['lk'],0,1),(.045,.060,.110),.85)
sea=1-np.clip(T['land'],0,1); tint(sea,(.030,.030,.045),.90)
col*=(.50+.85*hs)[...,None]*(.80+.42*fb)[...,None]
Lh=L-ndi.gaussian_filter(L,24); col=col*(1+np.clip(Lh*2.6,-.6,1.2))[...,None]; sat=R-L[...,None]; col+=np.clip(sat,0,1)*.55*ss(.10,.4,sat.max(-1))[...,None]
c=(h/4.0); f=np.abs(c-np.round(c)); g=np.hypot(gx,gy)/4.0*1280/N; ln=np.clip(1-f/(g*1.1+1e-4),0,1)*ss(.03,.10,np.hypot(gx,gy)); mj=(np.round(c)%5==0); col*=(1-ln*np.where(mj,.42,.20))[...,None]
tint(ss(4.2,2.6,np.minimum(T['rd'],99)),(.42,.33,.25),.45)
yy,xx=np.mgrid[0:N,0:N]/N-.5; rr=np.maximum(abs(xx),abs(yy))+fb*.045-.02; ed=ss(.462,.499,rr); col=col*(1-ed)[...,None]+np.array([.035,.026,.028])*ed[...,None]; burn=np.exp(-((rr-.468)/.009)**2); col+=np.array([.55,.16,.03])*(burn*.16*fb*(sea<.5))[...,None]
out=Image.fromarray((np.clip(col*1.55,0,1)**.92*255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1.2,60,2)); out.save('/home/user/kul/assets/ui/harita.webp',quality=90,method=5); out.resize((1100,1100),Image.LANCZOS).save(S+'n.jpg',quality=88)
