import bpy, math, random, struct, sys, numpy as np
from mathutils import Vector, noise
D='/home/claude/scenes/dl/'
def reset(w,h,s=64,exp=0,look='AgX - Base Contrast'):
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=s; S.cycles.use_adaptive_sampling=True; S.cycles.adaptive_threshold=.03
    try: S.cycles.use_denoising=True; S.cycles.denoiser='OPENIMAGEDENOISE'
    except Exception as e: print('noden',e)
    S.render.resolution_x=w; S.render.resolution_y=h; S.render.resolution_percentage=100; S.cycles.max_bounces=8; S.cycles.transmission_bounces=10; S.cycles.caustics_refractive=False; S.cycles.caustics_reflective=False
    try: S.view_settings.look=look
    except Exception as e: print(e)
    S.view_settings.exposure=exp; W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True; return S
def world(c,s=1): n=[x for x in bpy.context.scene.world.node_tree.nodes if x.type=='BACKGROUND'][0]; n.inputs[0].default_value=(*c,1); n.inputs[1].default_value=s; return n
def mat(name,c,r=.6,m=0,bump=0,bs=8,sss=0,trans=0,ior=1.45,var=0,vs=3,c2=None,coat=0,em=None,es=1,sheen=0):
    M=bpy.data.materials.new(name); M.use_nodes=True; t=M.node_tree; b=t.nodes['Principled BSDF']; I=b.inputs
    I['Base Color'].default_value=(*c,1); I['Roughness'].default_value=r; I['Metallic'].default_value=m; I['Subsurface Weight'].default_value=sss; I['Subsurface Radius'].default_value=(.3,.15,.1); I['Transmission Weight'].default_value=trans; I['IOR'].default_value=ior; I['Coat Weight'].default_value=coat; I['Sheen Weight'].default_value=sheen
    if em: I['Emission Color'].default_value=(*em,1); I['Emission Strength'].default_value=es
    co=t.nodes.new('ShaderNodeTexCoord')
    if c2:
        n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=vs; n.inputs['Detail'].default_value=8; t.links.new(co.outputs['Object'],n.inputs['Vector']); R=t.nodes.new('ShaderNodeValToRGB'); R.color_ramp.elements[0].position=.35; R.color_ramp.elements[1].position=.68; R.color_ramp.elements[0].color=(*c,1); R.color_ramp.elements[1].color=(*c2,1); t.links.new(n.outputs[0],R.inputs[0]); t.links.new(R.outputs[0],I['Base Color'])
    if bump:
        n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=bs; n.inputs['Detail'].default_value=10; t.links.new(co.outputs['Object'],n.inputs['Vector']); B=t.nodes.new('ShaderNodeBump'); B.inputs['Strength'].default_value=bump; B.inputs['Distance'].default_value=.05; t.links.new(n.outputs[0],B.inputs['Height']); t.links.new(B.outputs[0],I['Normal'])
    return M
def obj(v,f,m,name='o',smooth=True,uv=None):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(x) for x in v],[],[tuple(int(k) for k in x) for x in f]); 
    if uv is not None:
        l=me.uv_layers.new(); 
        for p in me.polygons:
            for a,li in enumerate(p.loop_indices): l.data[li].uv=uv[p.index][a]
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    if m: me.materials.append(m)
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    return o
def last(m=None,smooth=False):
    o=bpy.context.object
    if m: o.data.materials.clear(); o.data.materials.append(m)
    if smooth: bpy.ops.object.shade_smooth()
    return o
def cube(loc,s,m,bev=.02,rot=(0,0,0),seg=4):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc,rotation=rot); o=last(m); o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg; bpy.ops.object.shade_smooth()
    return o
def ball(loc,r,m,sub=5,scale=(1,1,1),rot=(0,0,0)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=r,location=loc,rotation=rot); o=last(m,True); o.scale=scale; return o
def plane(loc,s,m,rot=(0,0,0)): bpy.ops.mesh.primitive_plane_add(size=s,location=loc,rotation=rot); return last(m)
def look(o,t): o.rotation_euler=(Vector(t)-Vector(o.location)).to_track_quat('-Z','Y').to_euler()
def light(kind,loc,to,e,c=(1,1,1),size=1,spot=60,blend=.5):
    L=bpy.data.lights.new('l',kind); L.energy=e; L.color=c; o=bpy.data.objects.new('l',L); bpy.context.collection.objects.link(o); o.location=loc; look(o,to)
    if kind=='AREA': L.size=size
    elif kind=='SUN': L.angle=size
    else: L.shadow_soft_size=size
    if kind=='SPOT': L.spot_size=math.radians(spot); L.spot_blend=blend
    return o
def cam(loc,to,lens=50,f=0,focus=None):
    C=bpy.data.cameras.new('c'); C.lens=lens; C.sensor_fit='VERTICAL'; C.sensor_height=36; o=bpy.data.objects.new('c',C); bpy.context.collection.objects.link(o); o.location=loc; look(o,to); bpy.context.scene.camera=o
    if f: C.dof.use_dof=True; C.dof.aperture_fstop=f; C.dof.focus_distance=focus or (Vector(loc)-Vector(to)).length
    return o
def glb(p,h,loc,rz=0):
    b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=D+p); new=[o for o in bpy.data.objects if o not in b]; bpy.context.view_layer.update()
    pts=[o.matrix_world@Vector(c) for o in new if o.type=='MESH' for c in o.bound_box]; lo=[min(q[i] for q in pts) for i in range(3)]; hi=[max(q[i] for q in pts) for i in range(3)]; k=h/(hi[2]-lo[2])
    E=bpy.data.objects.new('g',None); bpy.context.collection.objects.link(E)
    for o in new:
        if not o.parent: o.parent=E; o.location=Vector(o.location)-Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]))
    E.scale=(k,)*3; E.rotation_euler[2]=rz; E.location=loc; return E,new
def dog(h,loc,rz=0):
    A=D+'dmc/dm_control/suite/dog_assets/'; b=open(A+'dog_skin.skn','rb').read(); nv,nt,nf,nb=struct.unpack('4i',b[:16]); p=16; v=np.frombuffer(b,'<f4',3*nv,p).reshape(-1,3); p+=12*nv; t=np.frombuffer(b,'<f4',2*nt,p).reshape(-1,2); p+=8*nt; f=np.frombuffer(b,'<i4',3*nf,p).reshape(-1,3); print('dog',nv,nt,nf,nb,v.min(0),v.max(0))
    v=v.copy(); v[:,2]-=v[:,2].min(); v[:,:2]-=(v[:,:2].max(0)+v[:,:2].min(0))/2; v*=h/v[:,2].max()
    M=mat('dog',(.5,.4,.3),.75,sheen=.3); tt=M.node_tree; n=tt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(A+'skin_texture.png'); tt.links.new(n.outputs[0],tt.nodes['Principled BSDF'].inputs['Base Color'])
    o=obj(v,f,M,'dog',uv=[[t[i] for i in q] for q in f] if nt==nv else None); o.location=loc; o.rotation_euler[2]=rz; return o
def render(p,transp=False):
    S=bpy.context.scene; S.render.film_transparent=transp; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA' if transp else 'RGB'; S.render.filepath=p; bpy.ops.render.render(write_still=True)
def terrain(w,d,n,fn,m,loc=(0,0,0)):
    X=np.linspace(-w/2,w/2,n); Y=np.linspace(-d/2,d/2,n); v=[(x,y,fn(x+loc[0],y+loc[1])) for y in Y for x in X]; f=[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(n-1) for i in range(n-1)]; o=obj(v,f,m,'t'); o.location=loc; return o
fb=lambda x,y,s=1,o=6,z=0: noise.fractal(Vector((x*s,y*s,z)),1.0,2.0,o)
def hair(o,count,length,m,rough=.02,kids=0,root=.4,rnd=.4):
    o.modifiers.new('h','PARTICLE_SYSTEM'); p=o.particle_systems[-1].settings; p.type='HAIR'; p.count=count; p.hair_length=length; p.hair_step=3; o.data.materials.append(m); p.material=len(o.data.materials); p.brownian_factor=rough; p.length_random=rnd; p.root_radius=root; p.tip_radius=.05; p.radius_scale=.01
    if kids: p.child_type='INTERPOLATED'; p.rendered_child_count=kids; p.child_percent=1
    return p
