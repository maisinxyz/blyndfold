from lib import *
q=sys.argv[1:2]==['q']; S=reset(390 if q else 1170,844 if q else 2532,24 if q else 40,.1); world((1,.72,.42),.55)
W=mat('wood',(.36,.19,.09),.5,bump=.35,bs=9,c2=(.20,.10,.045),vs=2.2,coat=.12); W.node_tree.nodes
for i in range(18): cube((0,-3.6+i*.36,-.03),(6,.35,.06),W,.012)
A=bpy.data.materials.new('apple'); A.use_nodes=True; t=A.node_tree; N=t.nodes; b=N['Principled BSDF']; Lk=t.links.new
at=lambda n:(lambda a:(setattr(a,'attribute_name',n),a.outputs['Fac'])[1])(N.new('ShaderNodeAttribute'))
ang,hgt,dep=at('ang'),at('hgt'),at('dep')
def mth(op,a,b_=None):
    m=N.new('ShaderNodeMath'); m.operation=op
    for k,x in enumerate((a,b_)):
        if x is None: continue
        if isinstance(x,(int,float)): m.inputs[k].default_value=x
        else: Lk(x,m.inputs[k])
    return m.outputs[0]
def nz(vec,sc,det=6):
    c=N.new('ShaderNodeCombineXYZ'); [Lk(v,c.inputs[k]) if not isinstance(v,(int,float)) else setattr(c.inputs[k],'default_value',v) for k,v in enumerate(vec)]; n=N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=sc; n.inputs['Detail'].default_value=det; Lk(c.outputs[0],n.inputs['Vector']); return n.outputs[0]
ca,sa=mth('COSINE',ang),mth('SINE',ang)
def ramp(f,pts):
    R=N.new('ShaderNodeValToRGB'); Lk(f,R.inputs[0]); e=R.color_ramp.elements
    while len(e)<len(pts): e.new(.5)
    for x,(p,c) in zip(e,pts): x.position=p; x.color=(*c,1)
    return R.outputs[0]
def mix(f,a,c,mode='MIX'):
    m=N.new('ShaderNodeMixRGB'); m.blend_type=mode
    for k,x in enumerate((f,a,c)):
        if isinstance(x,(int,float)): m.inputs[k].default_value=x
        elif isinstance(x,tuple): m.inputs[k].default_value=(*x,1)
        else: Lk(x,m.inputs[k])
    return m.outputs[0]
stk=nz((mth('MULTIPLY',ca,17),mth('MULTIPLY',sa,17),mth('MULTIPLY',hgt,1.3)),1.5,9)   # streaks from the stem down
blot=nz((ca,sa,hgt),1.1,3)
red=mth('ADD',mth('ADD',mth('MULTIPLY',stk,.95),mth('MULTIPLY',blot,.75)),mth('MULTIPLY',ca,-.10))
skin=ramp(red,[(.52,(.60,.42,.10)),(.66,(.58,.17,.045)),(.80,(.50,.045,.028)),(.98,(.30,.014,.016))])
co=N.new('ShaderNodeTexCoord'); vo=N.new('ShaderNodeTexVoronoi'); vo.inputs['Scale'].default_value=17; Lk(co.outputs['Object'],vo.inputs['Vector']); dots=ramp(vo.outputs['Distance'],[(.045,(1,1,1)),(.085,(0,0,0))])
skin=mix(mth('MULTIPLY',dots,.55),skin,(.70,.50,.26))
rus=ramp(mth('ADD',dep,mth('MULTIPLY',mth('SUBTRACT',nz((ca,sa,mth('MULTIPLY',hgt,3)),5),.5),.45)),[(.30,(0,0,0)),(.75,(1,1,1))]); skin=mix(rus,skin,(.40,.27,.09))
Lk(skin,b.inputs['Base Color']); b.inputs['Subsurface Weight'].default_value=.10; b.inputs['Subsurface Radius'].default_value=(.05,.02,.01); b.inputs['Coat Weight'].default_value=0; b.inputs['Specular IOR Level'].default_value=.38
Lk(mth('ADD',.33,mth('ADD',mth('MULTIPLY',nz((ca,sa,hgt),4),.16),mth('MULTIPLY',rus,.3))),b.inputs['Roughness'])
bn=N.new('ShaderNodeTexNoise'); bn.inputs['Scale'].default_value=26; bn.inputs['Detail'].default_value=9; Lk(co.outputs['Object'],bn.inputs['Vector']); bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.16; bp.inputs['Distance'].default_value=.02; Lk(mth('ADD',bn.outputs[0],mth('MULTIPLY',dots,-.5)),bp.inputs['Height']); Lk(bp.outputs[0],b.inputs['Normal'])
n=200; v=[];f=[];AT=[[],[],[]]
KZ=[(0,.30),(.06,.335),(.13,.425),(.24,.475),(.42,.455),(.60,.36),(.80,.17),(1.0,-.05),(1.2,-.26),(1.36,-.41),(1.47,-.475),(1.54,-.47),(1.60,-.43),(1.66,-.40)]
KR=[(0,0),(.06,.045),(.13,.115),(.24,.225),(.42,.355),(.60,.450),(.80,.502),(1.0,.490),(1.2,.412),(1.36,.300),(1.47,.200),(1.54,.115),(1.60,.055),(1.66,0)]
from scipy.interpolate import PchipInterpolator as PI
fz=PI(*zip(*KZ)); fr=PI(*zip(*KR))
for i in range(n+1):
    q=1.66*i/n; z=float(fz(q)); r=float(fr(q))
    for k in range(n):
        p=2*math.pi*k/n; low=max(0,min(1,(q-.7)/.7)); up=max(0,1-q/.6)
        rr=r*(1+.050*low*math.cos(5*p+.5)+.020*up*math.cos(5*p+.5)+.045*math.cos(p-.6)+.025*math.cos(2*p+1.1)+.018*math.sin(3*p)*(1-low)); zz=z+.050*math.cos(p-2.4)*(r/.5)*(1 if q<1 else .5)+.026*low*math.cos(5*p+.5)*(1 if q>1.25 else 0)*min(1,(q-1.25)*6)+.022*up*math.cos(5*p+.5)*(r/.4)
        P_=Vector((rr*math.cos(p),rr*math.sin(p),zz)); P_*=1+.012*noise.noise(P_*3.2); v.append(P_); AT[0].append(p); AT[1].append(z); AT[2].append(max(0,1-r/.17) if q<.5 else max(0,1-r/.12)*.9)
for i in range(n):
    for k in range(n): f.append((i*n+k,(i+1)*n+k,(i+1)*n+(k+1)%n,i*n+(k+1)%n))
o=obj(v,f,A,'apple')
for nm_,d_ in zip(('ang','hgt','dep'),AT): a_=o.data.attributes.new(nm_,'FLOAT','POINT'); a_.data.foreach_set('value',d_)
AX,AY=-.315,-.06; o.scale=(.355,)*3; o.location=(AX,AY,.170); o.rotation_euler=(.13,.09,2.2)
st=mat('st',(.12,.07,.03),.9,bump=.8,bs=60,c2=(.20,.13,.06),vs=30); pts=[(AX+.012,AY-.006,.270),(AX+.020,AY-.012,.335),(AX+.046,AY-.016,.385)]
cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=.0055; cu.bevel_resolution=6; s=cu.splines.new('BEZIER'); s.bezier_points.add(2)
for p,b in zip(pts,s.bezier_points): b.co=p; b.handle_left_type=b.handle_right_type='AUTO'; b.radius=1.0 if p[2]<.38 else 1.55
oc=bpy.data.objects.new('c',cu); bpy.context.collection.objects.link(oc); cu.materials.append(st)
L=mat('leaf',(.07,.17,.03),.6,sss=.1,bump=.5,bs=40,c2=(.16,.27,.06),vs=9); v=[];f=[]
for i in range(13):
    u=i/12; w=.055*math.sin(math.pi*u)**.8
    for k in (-1,0,1): v.append((u*.2,k*w,.05*math.sin(u*2.6)+abs(k)*.018))
for i in range(12):
    for k in range(2): f.append((3*i+k,3*i+3+k,3*i+4+k,3*i+1+k))
l=obj(v,f,L,'leaf'); l.location=(AX+.024,AY-.013,.345); l.rotation_euler=(.5,.10,.35); l.scale=(.82,)*3
E1,_=glb('shoe.glb',.215,(.300,.06,0),math.radians(33))
random.seed(5)
for i in range(110):
    c=random.choice([(1,.55,.12),(1,.75,.3),(.45,.6,.12),(.9,.35,.08),(.3,.45,.1)]); ball((random.uniform(-5,5),random.uniform(5,17),random.uniform(-1.5,6.5)),random.uniform(.05,.3),mat('b',c,.8,em=c,es=random.uniform(.15,1.1)),3)
plane((0,18,0),40,mat('bk',(.10,.10,.02),1,em=(.30,.20,.04),es=.5,c2=(.03,.06,.01),vs=.25),(math.pi/2,0,0))
light('SUN',(2.5,3.2,2.2),(0,0,0),5.5,(1,.72,.40),.05); light('AREA',(-2.4,-2.2,2.2),(0,0,.2),66,(1,.9,.8),3.0)
cam((0,-3.15,.62),(0,0,.27),50,1.1,3.1); render('../hi/q4.png')
