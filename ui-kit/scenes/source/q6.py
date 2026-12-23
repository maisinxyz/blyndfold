from lib import *
from skimage.measure import marching_cubes
q=sys.argv[1:2]==['q']; k=1 if q else 1.5; S=reset(int(1170*k),int(844*k),24 if q else 40,.25); world((.04,.05,.18),.4)
def mc(fn,b,n,m,name):
    g=[np.linspace(b[2*i],b[2*i+1],n if i==0 else int(n*(b[2*i+1]-b[2*i])/(b[1]-b[0]))) for i in range(3)]; X,Y,Z=np.meshgrid(*g,indexing='ij'); F=fn(X,Y,Z); v,f,_,_=marching_cubes(F.astype(np.float32),0,spacing=tuple(a[1]-a[0] for a in g)); v+=np.array([a[0] for a in g]); return obj(v,f[:,::-1],m,name)
smin=lambda a,b,k:-np.log(np.exp(-k*a)+np.exp(-k*b))/k; smax=lambda a,b,k:-smin(-a,-b,k)
out=mat('outer',(.95,.32,.10),.35,sss=.35,coat=.4,bump=.12,bs=9); inn=mat('inner',(1,.52,.16),.35,sss=.35,coat=.3,em=(1,.25,.04),es=.18)
def cap(X,Y,Z): Zc=Z-.16*np.cos(X*1.6)+.1; t=np.clip(X,-.62,.62); return np.sqrt((X-t)**2+Y**2+Zc**2)
cut=lambda X,Y,Z:-(Y+.06)          # keep the back half
def shell(X,Y,Z): d=cap(X,Y,Z); return smax(np.abs(d-.50)-.035,cut(X,Y,Z),40)
def crist(X,Y,Z):
    d=cap(X,Y,Z); lin=np.abs(d-.41)-.022; Zc=Z-.16*np.cos(X*1.6)+.1
    a=1e3
    for i,x in enumerate(np.linspace(-.86,.86,12)):
        xx=X-x-.035*np.sin(Zc*9+i*2); s=1 if i%2 else -1; edge=(s*Zc)-(.17-.05*np.sin(i*3.1)); fold=np.maximum(np.abs(xx)-.024,edge if s>0 else edge); fold=np.where(s*Zc> .5,9,np.maximum(np.abs(xx)-.026,-(-s*Zc+ (.14+.05*np.sin(i*2.3))))); a=np.minimum(a,fold)
    a=smax(a,d-.42,40); return smax(smin(lin,a,34),cut(X,Y,Z)+.02,40)
b=(-1.25,1.25,-.12,.62,-.72,.72); N=150 if q else 230
mt=mat('dark',(.004,.003,.006),1)
def body(X,Y,Z): return np.maximum(cap(X,Y,Z)-.40,-(Y-.16))
P=[mc(shell,b,N,out,'s'),mc(crist,b,N,inn,'c'),mc(body,b,90,mt,'m')]
E=bpy.data.objects.new('mi',None); bpy.context.collection.objects.link(E)
for o in P: o.parent=E
E.rotation_euler=(0,math.radians(-22),0); E.scale=(.60,)*3; E.location=(0,0,1.0)
# nucleus
nu=mat('nuc',(.32,.16,.80),.4,sss=.4,coat=.3,bump=.35,bs=5,c2=(.52,.22,.90),vs=3); pore=mat('pore',(.05,.02,.16),.6); X0=-2.08
ball((X0,.25,1.0),.55,nu,6); random.seed(2)
for i in range(150):
    z=1-2*(i+.5)/150; a=i*2.39996; r=math.sqrt(1-z*z); p=Vector((r*math.cos(a),r*math.sin(a),z))
    if p.y<.35: bpy.ops.mesh.primitive_torus_add(major_radius=.0245,minor_radius=.0092,major_segments=20,minor_segments=8,location=Vector((X0,.25,1.0))+p*.5515); o=last(nu,True); o.rotation_euler=p.to_track_quat('Z','Y').to_euler(); ball(tuple(Vector((X0,.25,1.0))+p*.544),.0185,pore,2)
# ribosomes on folded membrane
er=mat('er',(.10,.42,.60),.4,sss=.3,coat=.3); ri=mat('ri',(.25,.85,.62),.4,sss=.3,coat=.3); ri2=mat('ri2',(.12,.62,.52),.4,sss=.3,coat=.3)
for j in range(4):
    zc=.66+j*.245; f=lambda x,y:zc+.07*math.sin(x*3.1+j*.7)+.05*math.sin(y*3)
    n=60; v=[(1.60+.98*i/n,-.10+.75*u/20,f(1.60+.98*i/n,-.10+.75*u/20)) for i in range(n+1) for u in range(21)]; o=obj(v,[(i*21+u,i*21+u+1,(i+1)*21+u+1,(i+1)*21+u) for i in range(n) for u in range(20)],er,'er'); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.036; bv=o.modifiers.new('b','BEVEL'); bv.width=.02; bv.segments=3
    for i in range(30):
        x=random.uniform(1.64,2.54); y=random.uniform(-.08,.2); z=f(x,y)+.046; a=random.uniform(0,6); ball((x,y,z),.041,ri,3,(1.2,1,.85),(0,0,a)); ball((x+.01,y-.01,z+.043),.028,ri2,3,(1.25,1,.7),(0,0,a))
# far blurred shapes
for i in range(26):
    c=random.choice([(.10,.20,.70),(.35,.10,.60),(.05,.45,.60),(.75,.22,.20)]); ball((random.uniform(-7,7),random.uniform(6,10),random.uniform(-3,5)),random.uniform(.15,.6),mat("b",tuple(z*.45 for z in c),.7,em=c,es=.03),4,(1,1,random.uniform(.6,1.3)))
wl=mat('wl',(.03,.05,.20),1,em=(.015,.03,.17),es=.5,c2=(.08,.04,.22),vs=.2); plane((0,11,0),50,wl,(math.pi/2,0,0))
light('AREA',(-2.5,-3.5,4),(0,0,1),190,(1,.92,.85),2.5); light('AREA',(3.5,2.5,2.5),(0,0,1),170,(.35,.55,1),2); light('AREA',(-4,2.2,.6),(-1,0,1),110,(.9,.35,1),2); light('AREA',(.6,-3,1.1),(0,0,1),18,(1,.8,.6),.6)
cam((0,-6.3,1.02),(0,0,.98),52,.9,6.2); render('../out/q6.png')
