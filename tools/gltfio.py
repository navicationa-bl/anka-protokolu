import json,struct,numpy as np
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return j,(b[28+n:] if len(b)>28+n else b'')
def acc(j,B,i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; n=NC[a['type']]; dt=np.dtype(CT[a['componentType']])
    o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0)
    if st and st!=n*dt.itemsize:
        r=np.zeros((a['count'],n),dt)
        for k in range(a['count']): r[k]=np.frombuffer(B,dt,n,o+k*st)
    else: r=np.frombuffer(B,dt,a['count']*n,o).reshape(a['count'],n)
    if a.get('normalized'): r=r.astype(np.float32)/np.iinfo(dt).max
    return r
def q2m(q):
    x,y,z,w=np.asarray(q,float)/np.linalg.norm(q)
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def m2q(m):
    t=np.trace(m)
    if t>0: s=np.sqrt(t+1)*2; q=[(m[2,1]-m[1,2])/s,(m[0,2]-m[2,0])/s,(m[1,0]-m[0,1])/s,.25*s]
    elif m[0,0]>m[1,1] and m[0,0]>m[2,2]: s=np.sqrt(1+m[0,0]-m[1,1]-m[2,2])*2; q=[.25*s,(m[0,1]+m[1,0])/s,(m[0,2]+m[2,0])/s,(m[2,1]-m[1,2])/s]
    elif m[1,1]>m[2,2]: s=np.sqrt(1+m[1,1]-m[0,0]-m[2,2])*2; q=[(m[0,1]+m[1,0])/s,.25*s,(m[1,2]+m[2,1])/s,(m[0,2]-m[2,0])/s]
    else: s=np.sqrt(1+m[2,2]-m[0,0]-m[1,1])*2; q=[(m[0,2]+m[2,0])/s,(m[1,2]+m[2,1])/s,.25*s,(m[1,0]-m[0,1])/s]
    q=np.array(q); return q/np.linalg.norm(q)
def local(n):
    M=np.eye(4)
    if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
    R=q2m(n.get('rotation',[0,0,0,1])); s=np.array(n.get('scale',[1,1,1])); M[:3,:3]=R*s; M[:3,3]=n.get('translation',[0,0,0]); return M
def globals_(j):
    par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}; G={}
    def g(i):
        if i not in G: G[i]=(g(par[i]) if i in par else np.eye(4))@local(j['nodes'][i])
        return G[i]
    for i in range(len(j['nodes'])): g(i)
    return G,par
class Writer:
    def __init__(s): s.j={'asset':{'version':'2.0','generator':'anka-pipeline'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'accessors':[],'bufferViews':[],'buffers':[],'materials':[]}; s.b=bytearray()
    def add(s,a,typ,ct,target=None,mm=False):
        a=np.ascontiguousarray(a); 
        while len(s.b)%4: s.b.append(0)
        o=len(s.b); s.b+=a.tobytes(); bv={'buffer':0,'byteOffset':o,'byteLength':a.nbytes}
        if target: bv['target']=target
        s.j['bufferViews'].append(bv); d={'bufferView':len(s.j['bufferViews'])-1,'componentType':ct,'count':len(a),'type':typ}
        if mm: d['min']=np.atleast_1d(a.min(0)).astype(float).tolist(); d['max']=np.atleast_1d(a.max(0)).astype(float).tolist()
        s.j['accessors'].append(d); return len(s.j['accessors'])-1
    def f(s,a,typ,target=None,mm=False): return s.add(np.asarray(a,np.float32),typ,5126,target,mm)
    def save(s,p):
        s.j['buffers']=[{'byteLength':len(s.b)}]
        for k in('materials','meshes','accessors','bufferViews'):
            if not s.j[k]: del s.j[k]
        js=json.dumps(s.j,separators=(',',':')).encode(); js+=b' '*((4-len(js)%4)%4)
        while len(s.b)%4: s.b.append(0)
        with open(p,'wb') as f:
            f.write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(s.b))); f.write(struct.pack('<I4s',len(js),b'JSON')); f.write(js); f.write(struct.pack('<I4s',len(s.b),b'BIN\0')); f.write(s.b)
