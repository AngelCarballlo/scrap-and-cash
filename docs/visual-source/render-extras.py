"""Render three screens' physical props and the cover. Requires Blender.
From docs/visual-source: blender -b -t 10 -P render-extras.py
"""
from pathlib import Path
import math
here=Path(__file__).resolve().parent
exec((here/'scrap-workbench.py').read_text().split('\nboard()\n',1)[0])
_code=(here/'scrap-workbench.py').read_text()
exec('def aim'+_code.split('\ndef aim',1)[1].split('\nlamp(',1)[0])
out=here/'rendered'
out.mkdir(exist_ok=True)
def erase():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o,do_unlink=True)
def scene(name,dim,scale,xyz=(2.0,-7.7,14.4),look=(0,0,.1)):
    lamp('Softbox',(-5,-5,9),1100,5.4,(1,.90,.76))
    lamp('Neutral key',(3,-1,8),580,4)
    lamp('Rim',(1,6,8),1400,4,(.74,.90,1))
    cd=bpy.data.cameras.new('Game camera');cd.type='ORTHO';cd.ortho_scale=scale
    cam=bpy.data.objects.new('Game camera',cd);bpy.context.collection.objects.link(cam);cam.location=xyz;aim(cam,look)
    sc=bpy.context.scene;sc.camera=cam;sc.world.color=(.25,.25,.25)
    sc.render.engine='CYCLES';sc.cycles.samples=30;sc.cycles.use_denoising=False
    sc.view_settings.view_transform='Standard';sc.view_settings.look='None';sc.view_settings.exposure=-.14;sc.view_settings.gamma=1
    sc.render.resolution_x,sc.render.resolution_y=dim;sc.render.resolution_percentage=100
    sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.film_transparent=True
    sc.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)

def isolate(name,fn):
    erase();fn(0,0);scene(name,(432,416),1.67,xyz=(2,-4,7),look=(0,0,.84))
def station():
    erase()
    cube('Base enclosure',(0,0,.04),(5.18,4.22,.47),deeps,.31)
    cube('Upper shell',(0,0,.28),(5.08,4.13,.37),rim,.25)
    cube('Deck',(0,0,.47),(4.86,3.94,.13),deck,.19)
    for x,y in [(a*2.15,b*1.72) for a in (-1,1) for b in (-1,1)]:bolt(x,y,.55,.084)
    for i,(x,y,on,fn) in enumerate([(-.90,.69,True,battery),(.87,.69,False,fan),(-.90,-.95,True,radio),(.87,-.95,False,motor)]):
        tile(x,y,on);fn(x,y)
    cube('Chain bridge',(-.90,-.132,.67),(.29,.265,.071),gold,.042)
    for i,factor in enumerate([-.18,0,.18]):
        cube('Rail vents',(factor,-2.116,.17),(.093,.052,.059),lilac,.012)
    for n in range(10):
        theta=n*2.39;r=.54+(n%2)*.25
        o=cube('Spark',(-.9+r*math.cos(theta),.69+r*math.sin(theta),.89+(n%3)*.125),(.084,.084,.085),gold,.012,theta)
        o.rotation_euler.x=.62;o.rotation_euler.y=.66
    scene('home-prop',(850,820),7.4,xyz=(3.05,-6.7,11.9),look=(0,0,.27))
def icon():
    erase()
    for z,sz,dm,mat in [(0,.46,3.72,deeps),(.40,.38,3.59,rim),(.59,.16,3.45,deck),(.69,.09,2.95,gold),(.75,.11,2.60,selected)]:
        cube('Pocket stamp',(0,0,z),(dm,dm,sz),mat,.27)
    for a in (-1,1):
      for b in(-1,1):bolt(a*1.4,b*1.4,.74,.088)
    for x in (-1.79,1.79):
        for y in (-.41, -.16, .08):cube('Grip vent',(x,y,.26),(.055,.105,.061),lilac,.015)
    # Extruded bolt silhouette, built as real geometry with an original bevel.
    outline=[(.04,1.03),(-.81,-.10),(-.22,-.10),(-.45,-1.02),(.78,.26),(.19,.26),(.50,1.03)]
    verts=[(x,y,z) for z in (.85,1.19) for x,y in outline]
    faces=[tuple(range(6,-1,-1)),tuple(range(7,14))]+[(i,(i+1)%7,(i+1)%7+7,i+7) for i in range(7)]
    msh=bpy.data.meshes.new('Lightning');msh.from_pydata(verts,[],faces);msh.update()
    ob=bpy.data.objects.new('Tangerine lightning',msh);bpy.context.collection.objects.link(ob)
    finish(ob,'Tangerine lightning',peach,.055)
    for x,y,z in [(1.02,.58,1.02),(-1.10,-.62,1.16),(1.24,.98,1.31)]:
        o=cube('Solder spark',(x,y,z),(.15,.15,.15),gold,.025);o.rotation_euler=(.3,.5,.5)
    scene('icon-prop',(1024,1024),5.87,xyz=(2.9,-6.8,13.7),look=(0,0,.47))
def finalboard():
    erase();b=globals()['board'];b()
    def p(i):return (i%4-1.5)*1.61,(1.5-i//4)*1.61
    parts=(radio,relay,fan,motor,fuse,motor,relay,shell,radio,battery,fan,coil,shell,fuse,battery,motor)
    for i,fn in enumerate(parts):
        x,y=p(i);tile(x,y,False);fn(x,y)
    scene('full-bench',(780,800),10.05)

if __name__=='__main__':
    station();isolate('battery',battery);isolate('fan',fan);isolate('radio',radio);finalboard();icon()
