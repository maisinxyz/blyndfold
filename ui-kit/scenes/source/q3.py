from lib import *
q=sys.argv[1:2]==['q']; S=reset(390 if q else 1170,844 if q else 2532,24 if q else 40,.2); world((.75,.82,1),.32)
wall=mat('wall',(.80,.60,.42),.95,bump=.12,bs=60); 
F=mat('floor',(.42,.23,.11),.42,coat=.2); t=F.node_tree; co=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value[2]=math.pi/2; br=t.nodes.new('ShaderNodeTexBrick'); br.inputs['Scale'].default_value=1; br.inputs['Brick Width'].default_value=1.7; br.inputs['Row Height'].default_value=.16; br.inputs['Mortar Size'].default_value=.003; br.inputs['Color1'].default_value=(.46,.25,.12,1); br.inputs['Color2'].default_value=(.30,.155,.07,1); br.inputs['Mortar'].default_value=(.08,.04,.02,1); t.links.new(co.outputs['Object'],mp.inputs[0]); t.links.new(mp.outputs[0],br.inputs['Vector'])
wv=t.nodes.new('ShaderNodeTexNoise'); wv.inputs['Scale'].default_value=3; wm=t.nodes.new('ShaderNodeMapping'); wm.inputs['Scale'].default_value=(14,1,1); t.links.new(co.outputs['Object'],wm.inputs[0]); t.links.new(wm.outputs[0],wv.inputs['Vector']); mx=t.nodes.new('ShaderNodeMixRGB'); mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=.55; t.links.new(br.outputs[0],mx.inputs[1]); t.links.new(wv.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],t.nodes['Principled BSDF'].inputs['Base Color'])
plane((0,0,0),12,F); plane((0,1.15,3),12,wall,(math.pi/2,0,0)); cube((0,1.12,.07),(12,.04,.15),mat('sk',(.86,.80,.72),.5),.01)
E1,_=glb('chair.glb',.80,(-.52,.45,0),.42); E1.scale=(.92*E1.scale[0],)*3
d=dog(.80,(.47,-.05,0),math.radians(-118)); M=d.data.materials[0]; t=M.node_tree; b=t.nodes['Principled BSDF']; tx=[n for n in t.nodes if n.type=='TEX_IMAGE'][0]
bw=t.nodes.new('ShaderNodeRGBToBW'); R=t.nodes.new('ShaderNodeValToRGB'); R.color_ramp.elements[0].position=.02; R.color_ramp.elements[0].color=(.01,.008,.007,1); R.color_ramp.elements[1].position=.22; R.color_ramp.elements[1].color=(.62,.32,.13,1); t.links.new(tx.outputs[0],bw.inputs[0]); t.links.new(bw.outputs[0],R.inputs[0]); t.links.new(R.outputs[0],b.inputs['Base Color'])
hm=mat('fur',(.62,.32,.12),.5,c2=(.80,.50,.24),vs=5); hair(d,14000,.009,hm,.002,40 if not q else 15,.05)
# window light: a bright sun through a window frame held outside the room
fr=mat('fr',(.05,.05,.05)); sd=Vector((-.62,-.55,.62)).normalized(); 
def blk(cx,cz,w,h):
    o=cube((0,0,0),(w,h,.02),fr,0); u=sd.cross(Vector((0,0,1))).normalized(); v=u.cross(sd).normalized(); from mathutils import Matrix; o.matrix_world=Matrix.Translation(Vector((.12,1.1,1.15))+sd*4.2+u*cx+v*cz)@Matrix((u,v,sd)).transposed().to_4x4()
for a in ((-3.05,0,4.8,9),(3.05,0,4.8,9),(0,4.0,1.4,6),(0,-3.45,1.4,5),(0,0,.05,3),(0,.34,1.4,.05),(0,-.35,1.4,.05)): blk(*a)
light('SUN',tuple(sd*10),(0,0,0),7.5,(1,.80,.55),.012); light('AREA',(-2.6,-3,2.6),(0,.3,.5),55,(1,.88,.75),2.5); light('SPOT',(-1.6,-3.4,1.7),(.45,0,.5),260,(1,.80,.58),.25,17,.8)
cam((0,-6.4,1.35),(0,0,1.02),60); render('../hi/q3.png')
