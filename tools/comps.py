import numpy as np,glob,sys
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def rd(p):
    b=open(p,'rb').read(); n,ni=np.frombuffer(b,'<u4',2); V=np.frombuffer(b,'<f4',n*3,8).reshape(-1,3); I=np.frombuffer(b,'<u4',ni,len(b)-ni*4).reshape(-1,3); return V,I
def comps(V,I):
    _,w=np.unique(np.round(V*200).astype(np.int64),axis=0,return_inverse=True); w=w.ravel(); T=w[I]; m=w.max()+1
    g=coo_matrix((np.ones(len(T)*2),(np.r_[T[:,0],T[:,1]],np.r_[T[:,1],T[:,2]])),shape=(m,m)); k,l=connected_components(g,directed=False); lt=l[T[:,0]]
    lo=np.full((k,3),1e9); hi=np.full((k,3),-1e9); lv=l[w]
    for a in range(3): np.minimum.at(lo[:,a],lv,V[:,a]); np.maximum.at(hi[:,a],lv,V[:,a])
    e=np.sort(hi-lo,1); return lt,e
if __name__=='__main__':
    tot=0; H=np.zeros(12); edges=[0,.1,.2,.35,.5,.8,1.2,2,3,5,8,1e9]; big=[]
    for f in sorted(glob.glob('/home/user/lab/w/chunks/*.bin')):
        V,I=rd(f); lt,e=comps(V,I); s=e[lt,1]; h,_=np.histogram(s,edges); H[:11]+=h; tot+=len(I); big.append((len(I),f.split('/')[-1],len(e)))
    print('toplam',tot); [print('%5.2f-%5.2f m  %7d ucgen %4.1f%%'%(edges[i],edges[i+1],H[i],100*H[i]/tot)) for i in range(11)]
    big.sort(reverse=True); print(big[:12])
