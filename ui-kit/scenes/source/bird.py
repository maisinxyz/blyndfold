# A herring gull built feather by feather. bird.py <first> <last> <w> <spp>; loop of 24 poses
from lib import *
A0,A1,WW,SP=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); LOOP=24
def fmat(name,base,tip=None,tipat=.7,trans=.35,edge=None,rough=.62):
    M=bpy.data.materials.new(name); M.use_nodes=True; t=M.node_tree; N=t.nodes; b=N['Principled BSDF']; L=t.links.new
    uv=N.new('ShaderNodeUVMap'); s=N.new('ShaderNodeSeparateXYZ'); L(uv.outputs[0],s.inputs[0])
    def mth(op,a,b=None):
        m=N.new('ShaderNodeMath'); m.operation=op
        for i,x in enumerate((a,b)):
            if x is None: continue
            if isinstance(x,(int,float)): m.inputs[i].default_value=x
            else: L(x,m.inputs[i])
        return m.outputs[0]
    ac=mth('ABSOLUTE',mth('SUBTRACT',s.outputs[1],.5)); oi=N.new('ShaderNodeObjectInfo')
    ph=mth('ADD',mth('MULTIPLY',s.outputs[0],330),mth('MULTIPLY',ac,-230)); barb=mth('MULTIPLY',mth('ADD',mth('SINE',ph),1),.5)
    nz=N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=9; mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.2,5,1); L(uv.outputs[0],mp.inputs[0]); L(mp.outputs[0],nz.inputs['Vector'])
    R=N.new('ShaderNodeValToRGB'); e=R.color_ramp.elements; e[0].color=(*base,1); e[1].color=(*(tip or base),1); e[0].position=tipat-.06 if tip else 0; e[1].position=tipat+.03 if tip else 1; L(mth('ADD',s.outputs[0],mth('MULTIPLY',mth('SUBTRACT',nz.outputs[0],.5),.12)),R.inputs[0])
    mx=N.new('ShaderNodeMixRGB'); mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; L(R.outputs[0],mx.inputs[1])
    val=mth('ADD',.74,mth('ADD',mth('MULTIPLY',barb,.12),mth('MULTIPLY',nz.outputs[0],.28))); shaft=mth('GREATER_THAN',.035,ac); val=mth('SUBTRACT',val,mth('MULTIPLY',shaft,.22)); val=mth('SUBTRACT',val,mth('MULTIPLY',mth('POWER',mth('MULTIPLY',ac,2),6),.18))
    cv=N.new('ShaderNodeCombineXYZ'); [L(val,cv.inputs[i]) for i in range(3)]; L(cv.outputs[0],mx.inputs[2]); L(mx.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Sheen Weight'].default_value=.25
    bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.55; bp.inputs['Distance'].default_value=.0015; L(mth('ADD',barb,mth('MULTIPLY',shaft,3)),bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
    tr=N.new('ShaderNodeBsdfTranslucent'); L(mx.outputs[0],tr.inputs[0]); ms=N.new('ShaderNodeMixShader'); ms.inputs[0].default_value=trans; L(b.outputs[0],ms.inputs[1]); L(tr.outputs[0],ms.inputs[2]); L(ms.outputs[0],N['Material Output'].inputs['Surface']); return M
class Bag:
    def __init__(s): s.v=[];s.f=[];s.uv=[]
    def feather(s,root,tip,w,up,cam=.015,pt=2.2,asym=0,rag=.03,nu=16,nv=6,seed=0):
        root=Vector(root); d=Vector(tip)-root; side=d.cross(up).normalized(); nrm=side.cross(d).normalized(); o=len(s.v); rn=random.Random(seed); ph=rn.random()*9
        for i in range(nu+1):
            u=i/nu; ww=w*min(1,(u*5+.25))*max(0,1-max(0,(u-.62)/.38)**pt)**.6
            for j in range(nv+1):
                q=j/nv*2-1; k=1+asym*q; r=1+(rag*math.sin(u*47+ph+q*3)+rag*1.6*(noise.noise(Vector((u*13,q*2,ph)))) if abs(q)>.9 else 0)
                s.v.append(tuple(root+d*u+nrm*(cam*math.sin(u*math.pi*.9)-.10*w*q*q)+side*(q*ww*.5*k*r)))
        for i in range(nu):
            for j in range(nv):
                a=o+i*(nv+1)+j; s.f.append((a,a+1,a+nv+2,a+nv+1)); s.uv.append([(i/nu,j/nv),(i/nu,(j+1)/nv),((i+1)/nu,(j+1)/nv),((i+1)/nu,j/nv)])
    def make(s,m,n): return obj(s.v,s.f,m,n,uv=s.uv) if s.v else None
S=reset(WW,int(WW*.8),SP,.12); world((.42,.32,.62),.42)
WH=fmat('white',(.86,.84,.82),trans=.25); UN=fmat('under',(.80,.78,.77),trans=.45); PR=fmat('prim',(.62,.62,.64),(.018,.017,.020),.60,trans=.30); PB=fmat('primb',(.40,.41,.44),(.015,.014,.017),.36,trans=.22); GR=fmat('grey',(.36,.39,.44),(.80,.79,.78),.90,trans=.12); BD=fmat('body',(.88,.86,.84),trans=.12,rough=.8)
skin=mat('skin',(.80,.78,.76),.9,sheen=.5,bump=.3,bs=90)
bk=mat('beak',(.86,.50,.05),.38,bump=.25,bs=70,c2=(.92,.62,.14),vs=16,sss=.15); red=mat('red',(.62,.05,.02),.45); dk=mat('dk',(.05,.03,.02),.6); iris=mat('iris',(.80,.62,.16),.15,coat=1); pup=mat('pup',(.004,.004,.004),.05,coat=1); ring=mat('ring',(.80,.22,.03),.5); leg=mat('leg',(.72,.42,.36),.55,bump=.5,bs=80)
# body profile: x, half height, half width, centre z
prof=np.array([(-.300,.010,.018,.012),(-.250,.026,.034,.008),(-.180,.047,.054,.000),(-.090,.068,.070,-.008),(.000,.079,.077,-.012),(.080,.074,.071,-.008),(.140,.060,.058,.002),(.185,.047,.045,.014),(.215,.041,.038,.023),(.245,.0385,.0345,.029),(.272,.035,.031,.030),(.294,.027,.024,.026),(.310,.016,.016,.022),(.316,.006,.008,.020)])
def P(x,a):
    h,w,z=[np.interp(x,prof[:,0],prof[:,k]) for k in(1,2,3)]; c,s=math.cos(a),math.sin(a); return Vector((x,w*c,z+h*s*(1.0 if s<0 else .94)))
def smoothprof():
    global prof
    xs=np.linspace(prof[0,0],prof[-1,0],140); q=[np.interp(xs,prof[:,0],prof[:,k]) for k in(1,2,3)]; kn=np.hanning(15); kn/=kn.sum(); q=[np.convolve(np.pad(a,7,'edge'),kn,'valid') for a in q]; prof=np.stack([xs,*q],1)
smoothprof()
xs=np.linspace(-.300,.316,110); v=[P(x,a) for x in xs for a in np.linspace(0,2*math.pi,49)[:-1]]; body=obj(v,[(i*48+j,i*48+(j+1)%48,(i+1)*48+(j+1)%48,(i+1)*48+j) for i in range(109) for j in range(48)],skin,'body')
E=bpy.data.objects.new('bird',None); bpy.context.collection.objects.link(E); fixed=[body]
# contour feathers over the body, small on the head and bigger on the breast
B=Bag(); random.seed(3); x=-.27; row=0
while x<.300:
    t=(x+.27)/.57; ln=.052-.040*t**1.4; n=int(2*math.pi*np.interp(x,prof[:,0],prof[:,1])/(ln*.30))+5
    for k in range(n):
        a=2*math.pi*(k+.5*(row%2)+random.uniform(-.25,.25))/n; p=P(x,a); nr=(P(x,a+.03)-P(x,a-.03)).cross(P(x+.006,a)-P(x-.006,a)); nr=nr.normalized(); c=Vector((x,0,np.interp(x,prof[:,0],prof[:,3]))); nr=nr if nr.dot(p-c)>0 else -nr
        if (p-Vector((.268,math.copysign(.0318,p.y),.0385))).length<.0105: continue
        fl=(P(max(-.299,x-.012),a)-p).normalized(); fl=(fl+Vector((0,random.uniform(-.10,.10),random.uniform(-.10,.10)))).normalized(); r=p-fl*ln*.35+nr*.0008; B.feather(r,r+fl*ln*random.uniform(.85,1.15)+nr*ln*random.uniform(.05,.13),ln*.62,nr,ln*.05,1.8,0,.05,6,4,k+row*999)
    x+=ln*.26; row+=1
fixed.append(B.make(BD,'contour'))
# beak: two halves with a hook, gape line and nostril
def tube(pts,m,n=24,name='b'):
    v=[Vector((x,w*math.cos(a),z+h*math.sin(a))) for x,h,w,z in pts for a in np.linspace(0,2*math.pi,n+1)[:-1]]; o=obj(v,[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(pts)-1) for j in range(n)],m,name); fixed.append(o); return o
tube([(.292,.0135,.0125,.0245),(.312,.0125,.0100,.0240),(.335,.0110,.0078,.0232),(.352,.0100,.0062,.0220),(.364,.0085,.0050,.0196),(.372,.0062,.0036,.0158),(.3755,.0030,.0018,.0110),(.376,.0004,.0004,.0078)],bk,name='up')
tube([(.292,.0085,.0108,.0120),(.315,.0072,.0084,.0118),(.338,.0066,.0064,.0112),(.350,.0062,.0052,.0108),(.360,.0040,.0034,.0122),(.366,.0008,.0008,.0135)],bk,name='lo')
for s in(-1,1):
    fixed+= [ball((.349,s*.0046,.0096),.0042,red,3,(1.5,.5,.9)),ball((.3295,s*.0078,.0262),.0022,dk,3,(3,.5,.8)),ball((.322,s*.0085,.0168),.0011,dk,3,(26,.6,.9),(0,.05,-s*.10))]
    ey=Vector((.268,s*.0318,.0385)); fixed+=[ball(ey,.0088,ring,4,(1,.45,1)),ball(ey+Vector((.0002,s*.0012,0)),.0078,iris,4,(1,.55,1)),ball(ey+Vector((.0004,s*.0040,.0002)),.0056,pup,4,(1,.55,1))]
    fixed.append(ball((-.215,s*.020,-.030),.007,leg,3,(5.5,.8,.8),(0,.06,0))); fixed.append(ball((-.275,s*.020,-.030),.010,leg,3,(2.6,1.1,.35)))
T=Bag()
for i in range(12): a=math.radians((i-5.5)*3.3); T.feather((-.255,.012*math.sin(a)*4,.010+.0012*(5.5-abs(i-5.5))),(-.255-.165*math.cos(a),.165*math.sin(a)*1.25,.006),.034,Vector((0,0,1)),.004,3.2,0,.02,16,6,i)
fixed.append(T.make(WH,'tail'))
for o in fixed: o.parent=E
sm=lambda a,b,t:a+(b-a)*(t*t*(3-2*t))
def wings(fr):
    out=[]; ph=2*math.pi*fr/LOOP
    for s in(-1,1):
        lift=.30+.17*math.sin(ph); lag=.04+.22*math.sin(ph-.85); tw=.05*math.cos(ph)
        sh=Vector((.085,s*.050,.034)); up=lift
        el=sh+Vector((-.035,s*.215*math.cos(up),.215*math.sin(up))); wr=el+Vector((.075,s*.225*math.cos(up*.62),.225*math.sin(up*.62))); h2=up*.30+lag-.16; tp=wr+Vector((-.105,s*.245*math.cos(h2),.245*math.sin(h2)))
        nA=Vector((0,-s*math.sin(up*.8),math.cos(up*.8))); nH=Vector((0,-s*math.sin(h2),math.cos(h2)))
        def lead(u):
            if u<.36: return sh.lerp(el,u/.36)
            if u<.70: return el.lerp(wr,(u-.36)/.34)
            return wr.lerp(tp,(u-.70)/.30)
        def le(u): return (lead(max(0,u-.05))+lead(u)*2+lead(min(1,u+.05)))/4
        def nm(u): return nA.lerp(nH,min(1,max(0,(u-.55)/.3))).normalized()
        fl=lambda k,amp:amp*math.sin(ph*2+k*.55)+amp*.6*math.sin(ph*3+k*1.3)
        sec,prm,prb,c1,c2,c3,top=[Bag() for _ in range(7)]
        for i in range(24):   # secondaries
            u=.02+.70*i/23; r=le(u)+Vector((-.045,0,0)); d=Vector((-.160-.010*math.sin(i*.4),s*(-.012+.045*u),0)); d+=nm(u)*(-.020+fl(i,.004)+tw*.12); sec.feather(r-nm(u)*.0010*i*.12,r+d,.036,nm(u),.008,3.4,.12*s,.02,18,6,i)
        for i in range(10):   # primaries, closed into a point
            u=.66+.325*i/9; r=le(u)+Vector((-.020,0,0)); a=math.radians([13,20,27,34,41,47,53,58,62,65][i]); L=[.185,.202,.222,.243,.262,.279,.291,.296,.290,.270][i]; ou=Vector((0,s*math.cos(h2),math.sin(h2))); d=Vector((-math.cos(a)*L,0,0))+ou*math.sin(a)*L+nm(u)*(.012+.05*(i/9)**2*.35+fl(i,.0055)); (prb if i>5 else prm).feather(r-nm(u)*.0007*i,r+d,.044-.0013*i,nm(u),.012,2.6,.35*s,.016,24,6,60+i)
        for (bag,n,ln,wd,back,off,z) in((c1,46,.085,.030,.030,0,-.003),(c2,58,.060,.024,.014,0,-.0055),(c3,72,.040,.019,.000,0,-.0075)):   # under-wing coverts
            for i in range(n):
                u=.005+.93*(i+random.uniform(-.2,.2))/n; u=max(0,u); k=max(0,(u-.62)/.38); a=math.radians(62*k); ou=Vector((0,s*math.cos(h2),math.sin(h2))); dr=(Vector((-math.cos(a),0,0))+ou*math.sin(a)); r=le(u)+dr*back*(1-.45*k)+nm(u)*z; l=ln*(1-.45*k)*random.uniform(.9,1.1); bag.feather(r,r+dr*l+nm(u)*(-.004+random.uniform(-.003,.002)+fl(i*.4,.0012)),wd*(1-.3*k),nm(u),-.003,2.4,0,.04,8,4,i+300)
        for q in range(4):
            for i in range(50-q*4):
                u=.93*(i+.5*(q%2))/(50-q*4); k=max(0,(u-.62)/.38); a=math.radians(62*k); ou=Vector((0,s*math.cos(h2),math.sin(h2))); dr=(Vector((-math.cos(a),0,0))+ou*math.sin(a)); r=le(u)+dr*(.052-.017*q)*(1-.45*k)+nm(u)*(.003+.0025*q); l=(.085-.012*q)*(1-.45*k); top.feather(r,r+dr*l+nm(u)*(.001),.028,nm(u),.004,2.4,0,.03,8,4,i+q*70)
        v=[];nn=14;m=60   # the arm under the feathers
        for i in range(m+1):
            u=i/m; c=le(u); R=.017*(1-.62*u); w=.030*(1-.45*u); n=nm(u)
            for j in range(nn): a=2*math.pi*j/nn; v.append(c+Vector((-w*.35+w*math.cos(a),0,0))+n*(R*math.sin(a)-.001))
        out+=[obj(v,[(i*nn+j,i*nn+(j+1)%nn,(i+1)*nn+(j+1)%nn,(i+1)*nn+j) for i in range(m) for j in range(nn)],skin,'arm')]
        # soft small feathers over the front edge
        e=Bag()
        for i in range(900):
            u=random.uniform(0,.97); a=random.uniform(-2.2,2.2); R=.017*(1-.62*u); w=.030*(1-.45*u); n=nm(u); c=le(u)+Vector((-w*.35+w*math.cos(a),0,0))+n*R*math.sin(a); nr=(Vector((math.cos(a),0,0))+n*math.sin(a)).normalized(); k=max(0,(u-.62)/.38); fd=Vector((-1,s*.75*k,0)); fd=(fd-nr*fd.dot(nr)); fd=fd.normalized() if fd.length>.05 else (n*math.copysign(1,a)); e.feather(c,c+fd*.016*(1-.3*u)-nr*.0002,.0085,nr,.001,2,0,.05,6,4,i)
        out+=[x for x in(sec.make(UN,'sec'),prm.make(PR,'prm'),prb.make(PB,'prb'),c1.make(UN,'c1'),c2.make(WH,'c2'),c3.make(WH,'c3'),top.make(GR,'top'),e.make(WH,'e')) if x]
    for o in out: o.parent=E
    return out
import os; rx,ry,rz=[math.radians(float(k)) for k in os.environ.get('POSE','16,-9,-128').split(',')]; E.rotation_mode='XYZ'; E.rotation_euler=(rx,ry,rz)
light('SUN',(-3.0,-.6,1.5),(0,0,0),5.2,(1,.70,.46),.04); light('SUN',(2.6,3.6,1.6),(0,0,0),5.5,(1,.50,.34),.05); light('AREA',(.6,-2.6,-1.8),(0,0,0),46,(1,.74,.62),2.5); light('AREA',(1.8,-3,.6),(0,0,0),18,(.72,.70,1),2.5)
C=cam((0,-4.2,.02),(0,0,.04),85); C.data.lens=float(sys.argv[5]) if len(sys.argv)>5 else 108; S.render.use_persistent_data=True
import os; os.makedirs('../bird',exist_ok=True)
for fr in range(A0,A1):
    o=wings(fr); render(os.environ.get('OUT','../bird/b')+f'{fr:02d}.png',True)
    for x in o: bpy.data.objects.remove(x,do_unlink=True)
