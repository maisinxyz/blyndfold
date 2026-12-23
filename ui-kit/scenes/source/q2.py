from lib import *
q=sys.argv[1:2]==['q']; S=reset(390 if q else 1170,844 if q else 2532,24 if q else 40,.15); world((.42,.66,.95),.75)
snow=mat('snow',(.86,.92,1),.55,sss=.25,bump=.25,bs=30); peak=mat('peak',(.8,.88,1),.8,bump=.5,bs=6,c2=(.30,.42,.62),vs=1.3)
terrain(16,10,160,lambda x,y:.10*fb(x,y,.7)+.02*fb(x,y,4),snow,(0,3,-.05))
def mt(x,y): 
    r=1-abs(noise.noise(Vector((x*.09,y*.09,2)))*2); return max(0,(r*7+fb(x,y,.35)*2.2+3-abs(y-34)*.42))
terrain(60,24,240,mt,peak,(0,34,-2))
ice=mat('ice',(.86,.95,1),.05,trans=1,ior=1.31,bump=.35,bs=2.2); inner=mat('in',(.75,.9,1),.3,trans=.9,ior=1.1)
def cu(loc,s,rot):
    o=cube(loc,(s,s,s),ice,.07*s/.5,rot,6)
    random.seed(int(loc[0]*100))
    for i in range(16): ball(tuple(loc[k]+random.uniform(-.3,.3)*s for k in range(3)),random.uniform(.004,.014),inner,2)
cu((-.24,0,.24),.5,(0,0,.45)); cu((.33,.1,.23),.48,(0,0,-.25)); cu((.05,.03,.74),.5,(.0,.03,.15))
light('SUN',(3,3.5,2.6),(0,0,0),4.2,(1,.93,.82),.03); light('AREA',(-2.5,-2,2),(0,0,.4),45,(.7,.85,1),3)
cam((0,-4.6,.95),(0,0,.62),58,2.2,4.6); render('../hi/q2.png')
