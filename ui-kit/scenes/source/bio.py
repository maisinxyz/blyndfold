from lib import *
from skimage.measure import marching_cubes
q=0; k=1 if q else 1.5; S=reset(780,1100,24 if q else 40,.25); world((.02,.03,.10),.16)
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
E.rotation_euler=(0,math.radians(-24),math.radians(8)); E.scale=(.74,)*3; E.location=(.16,0,1.02)
# nucleus
nu=mat('nuc',(.32,.16,.80),.4,sss=.4,coat=.3,bump=.35,bs=5,c2=(.52,.22,.90),vs=3); pore=mat('pore',(.05,.02,.16),.6); X0=-.52
ball((X0,1.0,1.62),.55,nu,6); random.seed(2)
for i in range(150):
    z=1-2*(i+.5)/150; a=i*2.39996; r=math.sqrt(1-z*z); p=Vector((r*math.cos(a),r*math.sin(a),z))
    if p.y<.6: bpy.ops.mesh.primitive_torus_add(major_radius=.0245,minor_radius=.0092,major_segments=20,minor_segments=8,location=Vector((X0,1.0,1.62))+p*.5515); o=last(nu,True); o.rotation_euler=p.to_track_quat('Z','Y').to_euler(); ball(tuple(Vector((X0,1.0,1.62))+p*.544),.0185,pore,2)

random.seed(9)
for i in range(60): c=random.choice([(.10,.20,.60),(.40,.12,.50),(.75,.25,.10)]); ball((random.uniform(-1.6,1.6),random.uniform(-1.2,3.5),random.uniform(-.8,2.6)),random.uniform(.008,.045),mat('p',c,.4,sss=.4),3)
light('AREA',(-2.6,1.6,2.8),(0,.3,1.2),150,(.35,.50,1),1.6); light('AREA',(2.6,1.2,1.7),(0,0,1),70,(1,.42,.18),1.2); light('AREA',(-1.0,-3,2.6),(0,0,1.1),26,(1,.80,.66),1.8)
cam((0,-6.0,.95),(0,0,.95),58,1.2,5.9); render('../out/bio.png')
