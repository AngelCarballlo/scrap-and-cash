"""Original scrapyard safety modules. Blender 4.x; front is Godot +Z."""
import bpy
from math import radians
from pathlib import Path
D = Path(__file__).parent

def mat(name,c,rough=.52,em=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
 b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=rough
 if em:b.inputs['Emission Color'].default_value=(*c,1);b.inputs['Emission Strength'].default_value=em
 return m
teal=mat('Enamel teal',(.026,.34,.29)); ink=mat('Steel',(.034,.061,.064)); brass=mat('Ochre',(.95,.50,.078)); steel=mat('Galvanized',(.48,.53,.47),.39); cream=mat('Lens',(.97,.83,.47),.47,.65); red=mat('Warning',(.95,.20,.10),.41,.4)
def fresh():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def use(o,n,m):
 o.name=n;o.data.materials.append(m);return o
def box(n,p,s,m,b=.02,rot=None):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.dimensions=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if rot:o.rotation_euler=rot
 if b:k=o.modifiers.new('Edges','BEVEL');k.width=b;k.segments=2
 return use(o,n,m)
def cyl(n,p,r,h,m,rot=None):
 bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=r,depth=h,location=p);o=bpy.context.object
 if rot:o.rotation_euler=rot
 return use(o,n,m)
def export(n):bpy.ops.export_scene.gltf(filepath=str(D/n),export_format='GLB',export_animations=False)

fresh()
for x in [-.82,.82]:
 box('Fence post',(x,0,.68),(.15,.16,1.30),teal)
 box('Fence post cap',(x,0,1.34),(.195,.20,.09),brass)
 box('Fence anchor',(x,0,.065),(.29,.34,.13),ink)
for z in [.26,1.06]:box('Fence frame',(0,.016,z),(1.6,.105,.10),ink)
for i in range(-5,6):
 x=i*.135
 box('Corrugated steel',(x,.02,.66),(.139,.063,.76),steel if i%2 else teal,.009)
 box('Painted reflective rail',(x,-.035,.96),(.11,.022,.042),brass,.005)
export('yard-fence.glb')

fresh()
box('Tower base',(0,0,.08),(.52,.46,.16),ink)
cyl('Tower pole',(0,0,.90),.092,1.59,steel)
box('Tower maintenance tag',(0,-.091,.52),(.18,.06,.33),teal)
for z in [.52,.60]:box('Tag marking',(0,-.126,z),(.11,.015,.025),brass,.004)
for hand in [-1,1]:
 x=.24*hand
 box('Lamp arm',(x,0,1.70),(.41,.084,.085),teal)
 box('Lamp weather hood',(x,-.125,1.70),(.40,.27,.15),ink,rot=(radians(-17),0,0))
 box('Lamp lens',(x,-.244,1.67),(.31,.052,.095),cream,.012,rot=(radians(-17),0,0))
export('yard-floodlight.glb')

fresh()
box('Alarm foot',(0,0,.07),(.48,.47,.14),ink)
box('Painted cabinet',(0,0,.48),(.47,.38,.76),teal,.027)
box('Cabinet front lip',(0,-.19,.47),(.39,.076,.63),ink)
box('Safety yellow plate',(0,-.236,.52),(.24,.021,.25),brass,.012)
for x in [-.06,.06]:cyl('Plate fastener',(x,-.25,.515),.020,.02,steel,(radians(90),0,0))
cyl('Siren base',(0,0,.89),.142,.09,steel)
cyl('Alarm_beacon',(0,0,.98),.114,.14,red)
cyl('Alarm cap',(0,0,1.06),.122,.034,ink)
export('yard-alarm.glb')
