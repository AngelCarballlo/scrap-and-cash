"""Export the original in-game assets using Blender; needs no input downloads."""
from pathlib import Path
src=Path(__file__).resolve().with_name('original-workbench.py')
exec(src.read_text().split('\nboard()\n',1)[0])
out=src.parent.parent/'assets'/'3d'
out.mkdir(parents=True,exist_ok=True)
def export(name,create):
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob,do_unlink=True)
    create()
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_apply=True,export_yup=True)
export('bench',board)
export('tile',lambda:tile(0,0,False))
export('tile_marked',lambda:tile(0,0,True))
export('plus',lambda:plus(0,0,.64,.17,deck))
for fn in [battery,fan,radio,fuse,relay,motor,coil,shell]:
    export(fn.__name__,lambda:fn(0,0))
