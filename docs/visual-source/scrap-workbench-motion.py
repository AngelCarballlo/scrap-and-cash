"""Noninteractive 3D chain proof: apply true model keyframes to the prepared Blender scene."""
from pathlib import Path
import bpy
root=Path(__file__).resolve().parent
sc=bpy.context.scene
sc.render.resolution_x=456;sc.render.resolution_y=480
sc.render.resolution_percentage=100
sc.cycles.samples=10
sc.render.fps=18
sc.frame_start=1;sc.frame_end=24

def anim(ob, prop, frame, value):
    setattr(ob,prop,value);ob.keyframe_insert(data_path=prop,frame=frame)

for k,frame,dir in ((5,4,-.14),(6,7,.22),(9,9,-.22)):
    ob=bpy.data.objects[f'Part {k:02d}']
    x,y,z=ob.location
    anim(ob,'location',1,(x,y,z))
    anim(ob,'location',frame,(x,y,z))
    anim(ob,'location',frame+5,(x+dir*.42,y+dir*.16,z+.69))
    anim(ob,'location',frame+10,(x+dir,y+dir*.3,z+.86))
    anim(ob,'rotation_euler',1,(0,0,0))
    anim(ob,'rotation_euler',frame,(0,0,0))
    anim(ob,'rotation_euler',frame+10,(.41,dir*2.7,.3+dir*2))
    anim(ob,'scale',1,(1,1,1))
    anim(ob,'scale',frame+2,(1.02,1.02,1.03))
    anim(ob,'scale',frame+10,(0,0,0))
for i,ob in enumerate([o for o in bpy.data.objects if o.name.startswith('Metal spark')]):
    x,y,z=ob.location; v=((x+.805)*.85,(y-.805)*.85)
    anim(ob,'location',1,(x,y,z));anim(ob,'location',6,(x,y,z));anim(ob,'location',14,(x+v[0],y+v[1],z+.25+i*.06))
    anim(ob,'scale',1,(1,1,1));anim(ob,'scale',6,(1.5,1.5,1.5));anim(ob,'scale',16,(0,0,0))
for ob in bpy.data.objects:
    if ob.name.startswith('Chain bridge'):
        anim(ob,'scale',1,(1,1,1));anim(ob,'scale',11,(1,1,1));anim(ob,'scale',14,(0,0,0))
    if ob.name.startswith('Snap highlight') or (ob.name.startswith('Recessed well') and ob.active_material.name=='Metal caramel'):
        mat=ob.active_material.copy(); is_well=ob.name.startswith('Recessed well')
        p=mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color']
        end=bpy.data.materials['Radial blue wells' if is_well else 'Enameled marine blue'].node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value[:]
        ob.active_material=mat
        p.keyframe_insert('default_value',frame=1);p.keyframe_insert('default_value',frame=11)
        p.default_value=end;p.keyframe_insert('default_value',frame=17)
sc.frame_set(1)
sc.render.filepath=str(root/'scrap-motion-frames'/'frame')
bpy.ops.render.render(animation=True)
