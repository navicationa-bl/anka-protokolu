"""Retargets the CC0 Mesh2Motion clips to the canonical hero skeleton and bakes game-ready strike clips."""
import sys,os,json,glob; sys.path.insert(0,'/home/user/pipeline2')
from build import *; from scipy.spatial.transform import Rotation as R, Slerp
SRC='/home/user/src_assets/m2mx/human/'; FPS=30
MAP={'Hips':'pelvis','Spine':'spine_01','Chest':'spine_02','UpperChest':'spine_03','Neck':'neck_01','Head':'head'}
for S,s in(('L','l'),('R','r')):
    MAP.update({S+'_Shoulder':'clavicle_'+s,S+'_UpperArm':'upperarm_'+s,S+'_LowerArm':'lowerarm_'+s,S+'_Hand':'hand_'+s,S+'_UpperLeg':'thigh_'+s,S+'_LowerLeg':'calf_'+s,S+'_Foot':'foot_'+s,S+'_ToeBase':'ball_'+s})
    for a,b in(('Thumb','thumb'),('Index','index'),('Middle','middle'),('Ring','ring'),('Little','pinky')):
        for i in(1,2,3): MAP[S+'_'+a+str(i)]='%s_0%d_%s'%(b,i,s)
toe=[b for b in BODY if 'Toe' in b][:1]; TOE=toe[0].split('_',1)[1] if toe else None
MAP={k.replace('ToeBase',TOE or 'x'):v for k,v in MAP.items()}; MAP={k:v for k,v in MAP.items() if k in BODY}
B_=[b for b in BODY if b in MAP]; IX={b:i for i,b in enumerate(B_)}
def slerp(t,q,T):
    if len(t)==1: return R.from_quat(np.repeat(q,len(T),0))
    return Slerp(t,R.from_quat(q))(np.clip(T,t[0],t[-1]))
_rest=None
def clip(f,fps=60):
    """global rotation deltas from the T-pose, (frames, bones) quats, and hip offset in hip heights"""
    global _rest
    j,B=load(SRC+f+'.glb'); par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}; nm={n.get('name'):i for i,n in enumerate(j['nodes'])}
    if _rest is None: rj,rB=load(SRC+'rest-pose.glb'); G,_=globals_(rj); _rest={n['name']:G[i] for i,n in enumerate(rj['nodes'])}
    an=j['animations'][0]; tr={}; end=0
    for c in an['channels']:
        s=an['samplers'][c['sampler']]; t=acc(j,B,s['input']).astype(float).ravel(); v=acc(j,B,s['output']).astype(float)
        if s.get('interpolation')=='CUBICSPLINE': v=v.reshape(len(t),3,-1)[:,1]
        tr[(c['target']['node'],c['target']['path'])]=(t,v); end=max(end,t[-1])
    n=max(2,int(round(end*fps))+1); T=np.linspace(0,end,n); cache={}
    def g(i):
        if i not in cache:
            nd=j['nodes'][i]; k=(i,'rotation'); l=slerp(*tr[k],T) if k in tr else R.from_quat(np.repeat([nd.get('rotation',[0,0,0,1])],n,0)); cache[i]=(g(par[i])*l) if i in par else l
        return cache[i]
    Q=np.stack([(g(nm[MAP[b]])*R.from_matrix(_rest[MAP[b]][:3,:3]).inv()).as_quat() for b in B_],1)
    # pelvis position in world space
    p=nm['pelvis']; k=(p,'translation'); tv=tr[k][1] if k in tr else np.array([j['nodes'][p]['translation']]); tt=tr[k][0] if k in tr else np.array([0.]); L=np.stack([np.interp(T,tt,tv[:,i]) for i in range(3)],1); W=g(par[p]).apply(L); r=par[p]; rk=(r,'translation')
    if rk in tr: W+=np.stack([np.interp(T,tr[rk][0],tr[rk][1][:,i]) for i in range(3)],1)
    W0=_rest['pelvis'][:3,3]; hh=W0[1]; H=(W-W0)/hh; return T,Q,H
# leg data of the canonical body, in hip heights
_h=Hero('ref','AvatarSample_D_Darkness'); PB={b:_h.P[b]/_h.P['Hips'][1] for b in BODY}
def fk(Q,H):
    """bone positions in hip heights for global rotations"""
    P={}; 
    for b in B_:
        p=PARENT[b]
        while p is not None and p not in IX: p=PARENT[p]
        P[b]=PB['Hips']+H if p is None else P[p]+R.from_quat(Q[:,IX[p]]).apply(PB[b]-PB[p])
    return P
def legik(Q,H,side,foot,pole_keep=True):
    """moves one foot to the wanted position, keeps the knee plane"""
    P=fk(Q,H); u,l,f=[side+'_'+x for x in('UpperLeg','LowerLeg','Foot')]; a,b,c=P[u],P[l],P[f]; L1=np.linalg.norm(PB[l]-PB[u]); L2=np.linalg.norm(PB[f]-PB[l]); d=foot-a; D=np.clip(np.linalg.norm(d,axis=1),.2,(L1+L2)*.9985); dn=d/np.linalg.norm(d,axis=1,keepdims=True); kn=b-a; ax=(c-a)/np.linalg.norm(c-a,axis=1,keepdims=True); po=kn-(kn*ax).sum(1,keepdims=True)*ax; bad=np.linalg.norm(po,axis=1)<.01; po[bad]=R.from_quat(Q[bad][:,IX['Hips']]).apply([0,0,1.]) if bad.any() else po[bad]
    po=po-(po*dn).sum(1,keepdims=True)*dn; po/=np.linalg.norm(po,axis=1,keepdims=True)+1e-9; ca=np.clip((L1**2+D**2-L2**2)/(2*L1*D),-1,1); K=a+dn*(L1*ca)[:,None]+po*(L1*np.sqrt(1-ca**2))[:,None]; F=a+dn*D[:,None]
    def aim(q,v0,v1): v0=v0/np.linalg.norm(v0,axis=1,keepdims=True); v1=v1/np.linalg.norm(v1,axis=1,keepdims=True); x=np.cross(v0,v1); w=1+(v0*v1).sum(1); r=np.concatenate([x,w[:,None]],1); r/=np.linalg.norm(r,axis=1,keepdims=True); return (R.from_quat(r)*R.from_quat(q)).as_quat()
    Q[:,IX[u]]=aim(Q[:,IX[u]],b-a,K-a); Q[:,IX[l]]=aim(Q[:,IX[l]],c-b,F-K); return Q
def narrow(Q,H,k):
    P=fk(Q,H); cx=(P['L_Foot'][:,0]+P['R_Foot'][:,0])/2; H=H.copy()
    for s in'LR': t=P[s+'_Foot'].copy(); t[:,0]=cx+(t[:,0]-cx)*k; Q=legik(Q,H,s,t)
    return Q,H
def feminine(Q,amt=.10,sway=0.):
    """brings the elbows closer to the body"""
    for s,x in(('L',1),('R',-1)):
        r=R.from_euler('z',-amt*x)
        for b in B_:
            if b.startswith(s+'_') and any(k in b for k in('UpperArm','LowerArm','Hand','Thumb','Index','Middle','Ring','Little')): Q[:,IX[b]]=(r*R.from_quat(Q[:,IX[b]])).as_quat()
    return Q
def mirror(Q,H):
    q=Q.copy(); 
    for b in B_: m=b.replace('L_','R_',1) if b.startswith('L_') else b.replace('R_','L_',1) if b.startswith('R_') else b; q[:,IX[b]]=Q[:,IX[m]]*np.array([1,-1,-1,1.])
    return q,H*np.array([-1,1,1.])
def resamp(T,Q,H,T2):
    q=np.stack([slerp(T,Q[:,i],T2).as_quat() for i in range(len(B_))],1); return q,np.stack([np.interp(T2,T,H[:,i]) for i in range(3)],1)
CL={}; META={}
def put(name,Q,H,dt=1/FPS,**m): CL[name]=(Q,H,dt); META[name]=dict(len=round((len(Q)-1)*dt,4),**m)
def lib(out,f,nar=None,arms=None,rng=None,mir=False,rm=False,speed=1.,loop=False,both=False):
    T,Q,H=clip(f); 
    if nar: Q,H=narrow(Q,H,nar)
    if arms: Q=feminine(Q,arms)
    if rm: H=H.copy(); H[:,0]-=H[0,0]; H[:,2]=0; H[:,0]=0
    a,b=rng or(0,T[-1]); n=max(2,int(round((b-a)/speed*FPS))+1); T2=np.linspace(a,b,n); q,h=resamp(T,Q,H,T2)
    if loop: # close the loop exactly
        k=min(6,n//4); 
        for i in range(k): w=(i+1)/k; e=n-k+i; q[e]=np.stack([Slerp([0,1],R.from_quat([q[e,x],q[0,x]]))(w).as_quat() for x in range(len(B_))]); h[e]=h[e]*(1-w)+h[0]*w
    if mir or both: put(out+('_m' if both else ''),*mirror(q,h),dt=(b-a)/speed/(n-1),loop=loop)
    if not mir: put(out,q,h,dt=(b-a)/speed/(n-1),loop=loop)
def strike(out,f,s0,sc,s1,tc,te,both=True,settle=.0):
    """re-times a swing: quick wind-up, contact exactly at tc, follow-through that eases out until te"""
    T,Q,H=clip(f); n=int(round(te*60))+1; t=np.linspace(0,te,n); a=np.clip(t/tc,0,1); b=np.clip((t-tc)/(te-tc),0,1); S=np.where(t<=tc,s0+(sc-s0)*(a**1.35),sc+(s1-sc)*(1-(1-b)**1.9)); q,h=resamp(T,Q,H,S); h=h-np.array([1,0,1])*0
    put(out,q,h,1/60,tc=tc); 
    if both: put(out+'_m',*mirror(q,h),1/60,tc=tc)
def save(path):
    w=Writer(); j=w.j; N=j['nodes']; N.append({'name':'Rig','children':[1]}); N.append({'name':'Armature','children':[2]}); id_={b:i+2 for i,b in enumerate(BODY)}
    for b in BODY:
        p=PARENT[b]; n={'name':b,'translation':(PB[b]-(PB[p] if p else 0)).round(6).tolist()}; ch=[id_[c] for c in BODY if PARENT[c]==b]
        if ch: n['children']=ch
        N.append(n)
    ib=np.stack([np.r_[np.eye(4)[0],np.eye(4)[1],np.eye(4)[2],np.r_[-PB[b],1.]] for b in BODY]); j['skins']=[{'joints':[id_[b] for b in BODY],'inverseBindMatrices':w.f(ib,'MAT4'),'skeleton':2}]; j['materials']=[{'name':'dummy'}]
    j['meshes']=[{'name':'Dummy','primitives':[{'attributes':{'POSITION':w.f([[0,0,0],[.001,0,0],[0,.001,0]],'VEC3',34962,True),'NORMAL':w.f([[0,0,1]]*3,'VEC3',34962),'JOINTS_0':w.add(np.zeros((3,4),np.uint8),'VEC4',5121,34962),'WEIGHTS_0':w.f([[1,0,0,0]]*3,'VEC4',34962)},'indices':w.add(np.array([0,1,2],np.uint32),'SCALAR',5125,34963),'material':0}]}]; N.append({'name':'Dummy','mesh':0,'skin':0}); N[1]['children'].append(len(N)-1); j['scenes'][0]['nodes']=[0]; j['animations']=[]
    for name,(Q,H,dt) in CL.items():
        n=len(Q); t=(np.arange(n)*dt).astype(np.float32); ti=w.add(t,'SCALAR',5126,None,True); t0=w.add(t[:1],'SCALAR',5126,None,True); ch=[];sm=[]
        for b in B_:
            p=PARENT[b]
            while p is not None and p not in IX: p=PARENT[p]
            q=R.from_quat(Q[:,IX[b]]); q=(R.from_quat(Q[:,IX[p]]).inv()*q if p else q).as_quat(); 
            for i in range(1,n):
                if (q[i]*q[i-1]).sum()<0: q[i]*=-1
            c=np.abs(q-q[0]).max()<2e-3; sm.append({'input':t0 if c else ti,'output':w.f(q[:1] if c else q,'VEC4'),'interpolation':'LINEAR'}); ch.append({'sampler':len(sm)-1,'target':{'node':id_[b],'path':'rotation'}})
        sm.append({'input':ti,'output':w.f(PB['Hips']+H,'VEC3'),'interpolation':'LINEAR'}); ch.append({'sampler':len(sm)-1,'target':{'node':id_['Hips'],'path':'translation'}}); j['animations'].append({'name':name,'channels':ch,'samplers':sm})
    w.save(path); json.dump(META,open(path.replace('.glb','.json'),'w')); print(len(CL),'clips',round(os.path.getsize(path)/1e6,1),'MB')
def library():
    L=lambda *a,**k: lib(*a,**k)
    # stances, one per hero, plus combat stances
    L('idle_lal','idle-subtle',.55,.10,loop=True); L('idle_nihan','idle-foldarms',.5,loop=True); L('idle_yaren','idle-a',.5,.08,loop=True); L('idle_tomris','one-hand-weapon-idle',.75,loop=True); L('idle_sera','idle-lantern',.5,.08,loop=True); L('idle_leyl','levitate-idle',.8,loop=True); L('idle_mirsa','idle-shakeoff',.6,.06,loop=True); L('idle_boran','idle-shield',.8,loop=True)
    L('cidle_lal','idle-sword',.8,loop=True); L('cidle_nihan','fighting-idle',.8,loop=True); L('cidle_yaren','pistol-idle',.75,loop=True); L('cidle_tomris','polearm-idle',.85,loop=True); L('cidle_sera','spell-simple-idle',.7,loop=True); L('cidle_mirsa','fighting-idle',.8,loop=True); L('cidle_boran','idle-shield',.8,loop=True)
    for a,b in(('run_f','run-female'),('run_anime','run-anime'),('run_stealth','run-stealth'),('sprint','sprint'),('run_pole','polearm-run'),('run_rifle','rifle-run'),('jog','jog'),('fly','flying-forward'),('fly_super','flying-forward-super'),('zrun','zombie-run')): L(a,b,loop=True,rm=False)
    for a,b in(('walk_f','walk-female'),('walk_formal','walk-formal'),('walk','walk'),('walk_relax','walk-relaxed'),('walk_hurt','walk-injured'),('walk_large','walk-large'),('walk_caut','walk-cautious'),('walk_carry','walk-carry'),('walk_back','walk-backwards'),('strafe_l','strafe-left'),('strafe_r','strafe-right'),('pistol_walk','pistol-walk'),('zwalk','zombie-walk'),('zwalk2','zombie-walk-2'),('zwalk3','zombie-walk-3'),('zidle','zombie-idle-2'),('zidle2','zombie-idle'),('crouch_idle','crouch-idle'),('crouch_walk','crouch-walk'),('fall','freefall'),('jump_air','jump-air'),('glide','glide'),('ninja_air','ninjajump-idle'),('swim','swim-fwd'),('swim_idle','swim-idle'),('climb','climb-wall'),('ledge','ledge-hang')): L(a,b,loop=True)
    L('mount','mount-idle',loop=True); L('drive','driving',loop=True)
    for a,b,r,sp in(('jump','jump-running',(.08,.62),1.5),('jump2','ninjajump-start',(.35,.95),1.6),('flip','backflip',(.62,1.75),1.9),('land','jump-land',(.0,.75),1.5),('land_hard','land-three-point',(.0,1.3),1.2),('dodge_b','dodge-back',(.02,.80),1.7),('dodge_l','dodge-left',(.02,.80),1.7),('dodge_r','dodge-right',(.02,.80),1.7),('roll','roll',(.10,1.35),2.2),('slide','slide-start',(.0,.8),1.4),('hit','hit-chest',None,1.),('hit_h','hit-head',None,1.),('knock','hit-knockback',None,1.),('getup','laytoidle',None,1.4),('climbup','ledge-climb-up',(.8,3.2),2.6),('wallrun','wall-run',None,1.)): L(a,b,rng=r,speed=sp)
    for a,b in(('death_a','death-a'),('death_b','death-b'),('death_c','death-c'),('death_d','death-d'),('rise','zombie-rise'),('yell','zombie-yell'),('stagger','idle-shield-break'),('dizzy','dizzy'),('roar','angry')): L(a,b,loop=b in('dizzy','angry'))
    for a,b in(('talk','idle-talking'),('listen','idle-listening'),('arms','idle-foldarms'),('greet','greeting'),('nod','yes'),('nod2','head-nod'),('no','reject'),('confused','confused'),('salute','salute'),('bow','bow'),('kneel','kneel'),('tired','tired-hunched'),('tired_k','tired-kneeling'),('cry','sit-ground-crying'),('sit_g','sit-ground-idle'),('sit','sitting-idle'),('sit_talk','sitting-talking'),('sing','singing'),('pray','pray'),('meditate','meditate'),('rail','idle-rail'),('hurt','idle-hurt'),('sleep','sleeping'),('shiver','shiver'),('mining','mining'),('hammer','hammering'),('fix','fixing-kneeling'),('interact','interact'),('pickup','pick-up'),('victory','victory'),('fist','victory-fist-pump'),('cheer','cheer-two-arms'),('clap','clapping'),('insult','insult'),('torch','idle-torch'),('lantern','idle-lantern'),('write','sitting-writing'),('push','push'),('draw','weapon-draw'),('help','help-one-arm'),('drink','consume'),('chest','chest-open'),('water','farm-watering'),('seed','farm-plantseed'),('dance','dance-simple')): L(a,b,.6 if b in('idle-talking','idle-listening','idle-foldarms','greeting','yes','reject','confused','idle-rail') else None,loop=b in('idle-talking','idle-listening','idle-foldarms','singing','pray','meditate','sitting-idle','sitting-talking','sit-ground-idle','sit-ground-crying','idle-rail','idle-hurt','sleeping','shiver','mining','hammering','fixing-kneeling','idle-torch','idle-lantern','sitting-writing','push','tired-hunched','tired-kneeling','clapping','cheer-two-arms','dance-simple','farm-watering'))
    # swings: name, source, start, contact, end -> contact time, total time
    for a in(('s_a','sword-regular-a',.09,.245,.42,.085,.34),('s_b','sword-regular-b',.09,.262,.5,.085,.34),('s_c','sword-regular-c',.36,.655,1.15,.15,.58),('s_s','sword-attack',.34,.5,.95,.10,.42),('s_k','melee-hook',.06,.242,.46,.08,.32),('s_o','overhandthrow',.22,.361,.72,.10,.40),('s_j','jump-attack',.80,1.10,1.6,.16,.55),('s_ks','kick-spin',.28,.55,.98,.13,.48),('s_kr','kick-roundhouse',.14,.38,.75,.11,.44),('s_kf','kick-front',.18,.42,.85,.10,.42),('s_th','two-handed-horizontal-swing',.34,.58,1.05,.16,.58),('s_ch','chop-tree',.0,.155,.42,.12,.44),('s_to','two-handed-overhead-slam',.40,.72,1.2,.24,.72),('s_st','spear-thrust',.34,.515,.95,.11,.44),('s_gp','attack-ground-pound',.2,.5,.9,.2,.60),('s_sh','shield-oneshot',.05,.26,.75,.12,.46),('s_cross','dual-wield-cross-slash',.30,.62,1.15,.16,.56),('s_air','sword-attack-air-vertical',1.2,1.62,2.1,.18,.5),('s_jab','fighting-right-jab',.10,.28,.7,.07,.30),('s_up','punch-cross',.18,.42,.9,.08,.34),('s_stab','dagger-stab',.30,.55,1.0,.10,.40),('s_knife','knife-throw',.25,.50,.95,.10,.40),('s_grab','zombie-scratch',.45,.85,1.5,.40,1.0)): strike(*a)
    for a,b,r,sp in(('combo_sw','sword-regular-combo',(0,2.9),1.8),('combo_dual','dual-wield-combo',(0,2.1),1.7),('combo_staff','staff-combo',(0,2.9),1.9),('staff_spin','staff-spin',None,1.1),('sdash','sword-dash-rm',(.1,1.3),1.7),('shdash','shield-dash-rm',(.05,1.0),1.4),('block','weapon-block',None,1.),('guard','defend',None,1.2),('burst','power-burst',(.6,3.2),1.8),('powerup','power-up',None,1.),('spell_in','spell-simple-enter',None,1.6),('spell','spell-simple-shoot',None,1.3),('spell_out','spell-simple-exit',None,1.2),('blast','two-hand-blast',None,1.),('levit','levitate-entrance',None,1.4),('shoot','pistol-shoot',(.0,.55),1.6),('shoot2','pistol-fire',(.0,.7),1.7),('reload','pistol-reload-2',(.1,1.8),2.2),('throw','grenade-throw',(.4,1.6),1.6)): L(a,b,rng=r,speed=sp,rm=b.endswith('-rm'))
    L('aim','pistol-idle-aim',loop=True); L('aim_r','rifle-idle',loop=True)
if __name__=='__main__':
    library()
    try: import moves; moves.build(sys.modules[__name__])
    except ImportError: print('no authored moves yet')
    save(OUT+'anims.glb')
