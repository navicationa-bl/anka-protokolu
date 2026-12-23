"""Noise and small math helpers for the world generator."""
import numpy as np, scipy.ndimage as ndi
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a+(b-a)*t
def grid_noise(shape,f,seed): # value noise, f cells across, cubic
    r=np.random.RandomState(seed); g=r.rand(int(f)+4,int(f)+4); y=np.linspace(1,f+1,shape[0]); x=np.linspace(1,f+1,shape[1]); return ndi.map_coordinates(g,np.meshgrid(y,x,indexing='ij'),order=3,mode='nearest')
def fbm(shape,f=4,o=5,seed=0,gain=.5,lac=2.0):
    s=0; a=1; n=0
    for i in range(o): s=s+a*grid_noise(shape,f*lac**i,seed+i*17); n+=a; a*=gain
    return s/n
def ridged(shape,f=4,o=5,seed=0,gain=.5):
    s=0; a=1; n=0
    for i in range(o): s=s+a*(1-abs(2*grid_noise(shape,f*2**i,seed+i*13)-1)); n+=a; a*=gain
    return s/n
def blur(a,s): return ndi.gaussian_filter(a,s)
def hexc(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16) for i in(0,2,4)])/255.
def lin(c): c=np.asarray(c,float); return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
