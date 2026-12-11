"""Original scrapyard machine. Blender 4.x, no imported assets.
Normal size ~2.4m wide. Blender front -Y maps to Godot front +Z.
"""
import bpy
from math import radians, pi
from mathutils import Vector
from pathlib import Path
D=Path(__file__).parent
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)


def mat(name,c,rough=.52,metal=.08,em=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
 b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal
 if em:b.inputs['Emission Color'].default_value=(*c,1);b.inputs['Emission Strength'].default_value=em
 return m
teal=mat('Enamel | petrol teal',(.025,.25,.23),.46,.14)
pale=mat('Enamel | light petrol',(.062,.44,.33),.48,.08)
deep=mat('Frame | petrol-black steel',(.021,.055,.058),.56,.31)
yellow=mat('Safety | ochre yellow',(.98,.55,.095),.51,.06)
black=mat('Rubber | carbon',(.030,.033,.027),.74,.01)
steel=mat('Exposed steel',(.37,.45,.43),.34,.63)
red=mat('Alarm | poppy',(.9,.13,.057),.43,.05,.22)
green=mat('Drive | lime',(.36,.86,.27),.46,.06,.36)
cream=mat('Marker | warm white',(.95,.83,.62),.50)
root=bpy.data.objects.new('Crusher',None);bpy.context.collection.objects.link(root)

def shape(name,obj,surf,parent=None):
 obj.name=name;obj.data.materials.append(surf);obj.parent=parent or root
 return obj

def box(name,pos,size,surf,bevel=.024,parent=None,rot=None):
 bpy.ops.mesh.primitive_cube_add(size=1,location=pos);o=bpy.context.object;o.dimensions=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if rot:o.rotation_euler=rot
 if bevel:
  m=o.modifiers.new('Soft paint edge','BEVEL');m.width=bevel;m.segments=2;m.affect='EDGES'
  o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
 return shape(name,o,surf,parent)

def cyl(name,pos,rad,depth,surf,rot=None,parent=None,verts=12):
 bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=rad,depth=depth,location=pos);o=bpy.context.object
 if rot:o.rotation_euler=rot
 return shape(name,o,surf,parent)

def anchor(name,pos):
 a=bpy.data.objects.new(name,None); bpy.context.collection.objects.link(a);a.parent=root;a.location=pos;return a

box('Steel foundation',(0,.10,.10),(2.36,1.66,.19),deep)
for i in [-1,1]:
 for j in [-1,1]:
  box(f'Anchor foot {i} {j}',(i*1.075,.07+j*.68,.105),(.30,.30,.21),deep)
  for off in [-.062,.062]:cyl(f'Anchor bolt {i} {j} {off}',(i*1.075+off,.07+j*.68,.24),.036,.025,steel,verts=6)
 box(f'Pressed side {i}',(i*.94,.22,.71),(.40,1.36,1.17),teal)
 box(f'Reinforcing channel {i}',(i*.96,-.12,.70),(.43,.11,1.02),pale)
 for z in [.45,.85,1.06]:cyl(f'Side rivet {i} {z}',(i*.94,-.49,z),.036,.037,steel,(radians(90),0,0),verts=6)
box('Back bulkhead',(0,.75,.73),(1.72,.24,1.15),teal)
box('Pressure head',(0,.29,1.39),(2.22,1.26,.32),pale)
box('Upper inset lip',(0,.26,1.19),(1.95,1.18,.10),deep)
box('Black mixing bay floor',(0,.26,.29),(1.50,1.12,.18),black)
for i in [-1,1]:
 box(f'Lift rail {i}',(i*.61,.18,.75),(.07,.08,.92),steel,.01)
 box(f'Yard feed rail {i}',(i*.57,-.76,.39),(.09,.90,.13),yellow,.014,rot=(radians(12),0,0))
box('Feed belt',(0,-.77,.32),(1.11,1.04,.075),black,.015,rot=(radians(12),0,0))
for j in range(6):
 y=-1.205+j*.145; z=.36+(y+.77)*.208
 box(f'Belt paddle {j}',(0,y,z),(.99,.026,.032),deep,.008,rot=(radians(12),0,0))
for side in [-1,1]:box(f'Feed floor support {side}',(side*.52,-1.17,.23),(.10,.10,.42),deep,.01)
roller=anchor('feed_drum',(0,-1.24,.249));cyl('Front drive roller',(0,0,0),.09,1.10,steel,(0,radians(90),0),roller)
press=anchor('compression_piston',(0,.23,1.09))
box('Moving press head',(0,0,0),(1.34,.77,.17),yellow,.035,press)
for i in [-.43,-.21,0,.21,.43]:box(f'Press jaw tooth {i}',(i,-.21,-.117),(.115,.36,.15),steel,.012,press)
for i in [-.40,.40]:cyl(f'Chrome ram {i}',(i,.08,.21),.056,.51,steel,parent=press)
for i in range(-5,6):box(f'Warning stripes {i}',(i*.167,-.357,1.397),(.089,.035,.15),black,.006,rot=(0,radians(24),0))
box('Guard control housing',(.91,-.52,.99),(.33,.145,.42),deep)
box('Panel face',(.91,-.61,1.01),(.26,.061,.32),teal)
cyl('status_good',(.852,-.64,1.095),.034,.058,green,(radians(90),0,0))
cyl('status_alarm',(.968,-.64,1.095),.034,.058,red,(radians(90),0,0))
cyl('E-stop collar',(.91,-.66,.942),.061,.026,yellow,(radians(90),0,0))
cyl('E-stop cap',(.91,-.682,.942),.039,.044,red,(radians(90),0,0))
box('Exhaust stack',(-.78,.65,1.59),(.20,.20,.27),deep,.016)
box('Stack weather cover',(-.78,.65,1.72),(.27,.29,.05),steel,.013)
for i in range(4):box(f'Motor grille {i}',(1.158,.23+i*.085,.92),(.026,.039,.30),deep,.007)
for i in [-1,1]:box(f'Paint marker {i}',(i*1.03,-.25,1.38),(.126,.036,.10),cream,.01)

# Runtime may tween compression_piston position and feed_drum rotation independently.
# GLB includes only the selected machine objects; lights/camera below are proof-only.
bpy.ops.object.select_all(action='SELECT')
for o in bpy.context.selected_objects:o.select_set(o==root or o.parent in (root,press,roller))
bpy.ops.export_scene.gltf(filepath=str(D/'yard-crusher.glb'), export_format='GLB', use_selection=True, export_animations=False)

bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.035)); bpy.context.object.data.materials.append(mat('Proof ground',(.47,.37,.25),.8))

def light(name,pos,power,temp,size,look=(0,0,.9)):
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.color=temp;d.shape='DISK';d.size=size
 obj=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(obj);obj.location=pos;obj.rotation_euler=(Vector(look)-obj.location).to_track_quat('-Z','Y').to_euler()
light('Sunlight',(-3,-4,7),950,(1,.86,.64),5)
light('Fill',(5,-1,4),620,(.73,.92,1),4.5)
light('Bounce',(1,4,4),340,(1,.91,.75),4)
c=bpy.data.cameras.new('Exhibit camera');o=bpy.data.objects.new('Exhibit camera',c);bpy.context.collection.objects.link(o)
o.location=(4.4,-5.7,4.0);o.rotation_euler=(Vector((0,-.13,.73))-o.location).to_track_quat('-Z','Y').to_euler()
c.type='ORTHO';c.ortho_scale=4.05;bpy.context.scene.camera=o
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=22;s.cycles.use_denoising=False;s.render.resolution_x=720;s.render.resolution_y=650;s.render.resolution_percentage=100;s.render.filepath=str(D/'crusher-review.png');s.world.color=(.20,.20,.20)
bpy.ops.wm.save_as_mainfile(filepath=str(D/'yard-crusher.blend'));bpy.ops.render.render(write_still=True)
