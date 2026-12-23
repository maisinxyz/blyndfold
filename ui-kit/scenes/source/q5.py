from lib import *
q=sys.argv[1:2]==['q']; k=1 if q else 1.5; which=sys.argv[-1] if sys.argv[-1] in('land','bird') else 'land'
S=reset(int(1170*k),int(844*k),24 if q else 40,.1); n=world((.50,.34,.55),.55)
def ground(x,y): return .10*fb(x,y,.45)+.05*math.sin(x*.8)-.012*(y-1)**2*(y>1)
if which=='land':
    G=mat('g',(.06,.075,.02),1,c2=(.13,.09,.03),vs=1.5); g=terrain(16,12,140,lambda x,y:ground(x,y),G,(0,2.5,0))
    gm=mat('gr',(.17,.16,.04),.6,c2=(.34,.20,.06),vs=.8,sss=0); hair(g,60000 if not q else 25000,.17,gm,.06,4 if not q else 3,.35,.7)
    w=mat('w',(.30,.16,.08),.5,bump=.3,bs=14,c2=(.17,.085,.04),vs=3)
    b4=set(bpy.data.objects)
    x0=-1.99
    for i in range(5): cube((x0,-.30+i*.15,.62),(1.02,.142,.05),w,.01)
    for a in(-.42,.42):
        for b in(-.27,.27): cube((x0+a,b,.27),(.06,.06,.68),w,.008)
    cube((x0,-.27,.55),(.84,.03,.09),w,.006); cube((x0,.27,.55),(.84,.03,.09),w,.006)
    for o_ in set(bpy.data.objects)-b4:
        o_.location=Vector((x0+(o_.location.x-x0)*.80,o_.location.y*.80,o_.location.z*.80)); o_.scale=(.80,)*3
    rk=mat('rk',(.20,.18,.18),.85,bump=.9,bs=5,c2=(.36,.32,.30),vs=2.5); o=ball((2.0,.05,.17),.48,rk,7)
    for v in o.data.vertices:
        p=v.co.normalized(); d=1+.55*noise.noise(p*1.1+Vector((3,1,5)))+.16*noise.noise(p*3+Vector((2,2,2)))+.05*noise.fractal(p*7,1,2,5); 
        c=noise.voronoi(p*2.2)[0]; d-=.18*(c[1]-c[0]<.12); v.co=Vector((p.x*1.15,p.y*.9,p.z*.80))*.39*d
else:
    B=mat('b',(.80,.78,.80),.6,sss=.1,sheen=.3); T=mat('t',(.10,.10,.13),.6); bk=mat('bk',(.75,.35,.06),.4); ey=mat('e',(.01,.01,.01),.1)
    E=bpy.data.objects.new('bird',None); bpy.context.collection.objects.link(E); P=[]
    prof=[(-.40,.012,.0),(-.33,.035,.0),(-.22,.062,-.002),(-.08,.090,-.008),(.06,.098,-.010),(.18,.080,0),(.27,.058,.016),(.33,.052,.026),(.385,.046,.028),(.42,.028,.024),(.44,.010,.018)]
    import numpy as np; xs=np.linspace(-.40,.44,60); rr=np.interp(xs,[p[0] for p in prof],[p[1] for p in prof]); zz=np.interp(xs,[p[0] for p in prof],[p[2] for p in prof]); kn=np.ones(5)/5; rr=np.convolve(np.pad(rr,2,'edge'),kn,'valid'); zz=np.convolve(np.pad(zz,2,'edge'),kn,'valid')
    v=[(x,r*math.cos(a)*.92,z+r*math.sin(a)) for x,r,z in zip(xs,rr,zz) for a in np.linspace(0,2*math.pi,33)[:-1]]; f=[(i*32+j,i*32+(j+1)%32,(i+1)*32+(j+1)%32,(i+1)*32+j) for i in range(59) for j in range(32)]; P.append(obj(v,f,B,'body'))
    P.append(ball((.47,0,.012),.02,bk,3,(2.4,.7,.62),(0,.12,0)))
    for s in(-1,1): P.append(ball((.378,s*.041,.043),.0085,ey,3))
    def feather(root,tip,w,m,cam=.02):
        r=Vector(root);t=Vector(tip);d=t-r; side=d.cross(Vector((0,0,1))).normalized(); v=[];f=[]
        for i in range(15):
            u=i/14; ww=w*(min(1,u*6+.35))*(1-max(0,(u-.72)/.28)**2.2)**.5+.0005; c=r+d*u+Vector((0,0,1))*cam*math.sin(u*math.pi)
            for j in range(5): q_=(j/4-.5)*2; v.append(c+side*q_*ww/2+Vector((0,0,-.004*q_*q_)))
        for i in range(14):
            for j in range(4): f.append((i*5+j,i*5+j+1,(i+1)*5+j+1,(i+1)*5+j))
        o=obj(v,f,m,'f'); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.0015; P.append(o)
    for s in(-1,1):
        el=Vector((.10,s*.34,.17)); wr=Vector((.16,s*.60,.21)); sh=Vector((.12,s*.06,.03))
        arm=lambda u: sh.lerp(el,u/.5) if u<.5 else el.lerp(wr,(u-.5)/.5)
        for i in range(15): # secondaries
            u=i/14; a=arm(u); feather(a,a+Vector((-.27+.02*u,s*(.02+.05*u),-.03+.02*u)),.062,B if i%1==0 else T)
        for i in range(10): # primaries
            u=i/9; a=wr+Vector((0,s*.012*i,0)); ang=math.radians(12+u*70); L=.33+.13*math.sin(u*2.2); feather(a,a+Vector((-math.cos(ang)*L,s*math.sin(ang)*L,.05+.06*u)),.052,T if i>5 else B,.03)
        for i in range(16): u=i/15; a=arm(u)+Vector((.015,0,.008)); feather(a,a+Vector((-.13,s*.01,.0)),.05,B,.012)
        for i in range(18): u=i/17; a=arm(u); P.append(ball(tuple(a+Vector((.004,0,.002))),.030*(1-.45*u),B,3,(1.5,1.6,.75)))
    for i in range(9): a=math.radians(-26+i*6.5); feather((-.34,0,.0),(-.34-.24*math.cos(a),.24*math.sin(a),.012),.05,B if 0<i<8 else T,.0)
    for o in P: o.parent=E
    E.rotation_euler=(math.radians(22),math.radians(-14),math.radians(-142)); E.location=(0,-.3,1.25); E.scale=(1.12,)*3
light('SUN',(-1.6,5,1.5),(0,0,0),6.5,(1,.46,.24),.03); light('AREA',(1.5,-4,3.5),(0,0,.5),90,(.62,.55,1),3)
C_=cam((0,-6.3,1.18),(0,0,.93),52); C_.data.shift_y=-.075; render(f'../out/{which}.png',True)
