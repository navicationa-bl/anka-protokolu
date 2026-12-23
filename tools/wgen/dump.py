"""Raw chunk files for the engine-side mesh baker."""
import numpy as np, struct, json
from kit import *
def write(path,q,ao=None,lt=None):
    V,N,U,L,T,E,F=q; k=len(V); ao=np.ones(k) if ao is None else ao; lt=np.zeros((k,3)) if lt is None else lt
    c=np.clip(np.concatenate([T*.5,ao[:,None]],1),0,1); b=np.clip(np.concatenate([np.sqrt(np.clip(lt,0,8)/8),E[:,None]/3.],1),0,1)
    with open(path,'wb') as f: f.write(struct.pack('<ii',k,len(F)*3)); f.write(V.astype('<f4').tobytes()); f.write(N.astype('<f4').tobytes()); f.write(U.astype('<f4').tobytes()); f.write(L.astype('<f4').tobytes()); f.write((c*255).astype(np.uint8).tobytes()); f.write((b*255).astype(np.uint8).tobytes()); f.write(F.astype('<i4').tobytes())
