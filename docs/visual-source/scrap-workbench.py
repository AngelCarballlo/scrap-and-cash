"""Original 3D geometry. blender -b -t 8 -P scrap-workbench.py."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi
OUT=Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def srgb(a):
    return a/12.92 if a < .04045 else ((a+.055)/1.055)**2.4
def m(name,hex,metal=0,rough=.32):
    v=[srgb(int(hex[i:i+2],16)/255) for i in (0,2,4)]
    mat=bpy.data.materials.new(name); mat.diffuse_color=(*v,1);mat.use_nodes=True
    p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*v,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
    return mat
deeps=m('Enameled marine blue','235b80'); rim=m('Electric blue injection mould','3689b6')
deck=m('Blue tray','509ebe'); cavity=m('Radial blue wells','305b79')
slate=m('Warm navy','222942')
ink=m('Matte black','263245'); selected=m('Metal caramel','b57024')
peach=m('Electric tangerine','fe6b32'); gold=m('Hot lemon','ffce51'); ivory=m('Pale Bakelite','fff3bb')
steel=m('Silver alloy','bdcbd0',.18); chrome=m('Steel hardware','a5b4bd',.38)
red=m('Cherry','f15e69'); plum=m('Rosy case','ae548c')
gum=m('Pink insulating tube','fbb5dc'); mint=m('Fan green','72d2a3')
leaf=m('Printed circuit','1d917a');pool=m('Bright turquoise','70ddda')
amber=m('Copper contacts','e28349',.16); lilac=m('Rubber lavender','aaa4e1'); violet=m('Motor violet','6d5bbc')

def finish(ob,name,mat,b=0):
    ob.name=name;ob.data.materials.append(mat)
    if b:
        bev=ob.modifiers.new('Molded edges','BEVEL');bev.width=b;bev.segments=3
        mod=ob.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return ob
def cube(name,vec,size,mat,b=.04,rot=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=vec);ob=bpy.context.object
    ob.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);ob.rotation_euler.z=rot
    return finish(ob,name,mat,b)
def cyl(name,vec,r,dep,mat,num=48,axis='z',b=.017):
    rt=(0,pi/2,0) if axis=='x' else (pi/2,0,0) if axis=='y' else (0,0,0)
    bpy.ops.mesh.primitive_cylinder_add(vertices=num,radius=r,depth=dep,location=vec,rotation=rt)
    return finish(bpy.context.object,name,mat,b)
def cord(name,points,r,mat):
    data=bpy.data.curves.new(name,'CURVE');data.dimensions='3D';data.resolution_u=1;data.bevel_depth=r;data.bevel_resolution=3
    spl=data.splines.new('POLY');spl.points.add(len(points)-1)
    for p,v in zip(spl.points,points): p.co=(*v,1)
    ob=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat);return ob
def plus(x,y,z,sz,mat):
    cube('Emblem vertical',(x,y,z),(.095,sz,.022),mat,.008)
    cube('Emblem horizontal',(x,y,z),(sz,.095,.023),mat,.008)
def bolt(x,y,z,r=.10):
    cyl('Slotted screw',(x,y,z),r,.067,chrome,16)
    cube('Screw slot',(x,y,z+.035),(r*1.35,.025,.009),ink,.004,-.45)

def board():
    cube('Painted metal lower chassis',(0,0,.0),(7.22,7.10,.44),deeps,.23)
    cube('Injection mould rim',(0,0,.27),(7.16,7.02,.36),rim,.19)
    cube('Upper tooling plate',(0,0,.47),(6.93,6.83,.12),deck,.135)
    for k in (-1,1):
        for j in (-1,1): bolt(k*3.23,j*3.18,.54)
    for i in range(-2,3):
        cube('Originating tooling ribs',(i*.31,-3.563,.11),(.18,.044,.058),lilac,.012)
    cube('Safety bumper left',(-2.87,-3.56,.13),(.36,.04,.14),peach,.032)
    cube('Safety bumper right',(2.87,-3.56,.13),(.36,.04,.14),peach,.032)

def tile(x,y,on):
    c=gold if on else deeps
    cube('Snap highlight' if on else 'Well trim',(x,y,.54),(1.54,1.54,.114),c,.115)
    cube('Recessed well',(x,y,.60),(1.35,1.35,.064),selected if on else cavity,.09)
def battery(x,y):
    cube('Battery body',(x,y,.87),(1.05,.69,.49),peach,.083)
    cube('Lithium faceplate',(x,y,1.105),(.76,.55,.09),slate,.045)
    cube('Metal positive terminal',(x+.55,y,.86),(.16,.29,.27),chrome,.026)
    plus(x-.11,y,1.166,.27,gold)
    for i in range(2): cube('Level meter',(x+.17+i*.10,y,1.164),(.047,.23-i*.05,.024),peach,.011)
def fan(x,y):
    cube('Fan green housing',(x,y,.79),(.91,.91,.36),mint,.09)
    cyl('Fan well',(x,y,.969),.39,.058,leaf)
    for n in range(4):
        t=n*pi/2
        cube('Turbine blade',(x+.203*cos(t),y+.203*sin(t),1.017),(.33,.145,.06),ivory,.027,t+.55)
    cyl('Fan hub',(x,y,1.075),.128,.104,pool)
    for a in (-1,1):
      for b in (-1,1):cyl('Fan screw',(x+a*.354,y+b*.354,.98),.035,.023,steel,12,.0 if False else 'z',.003)
def radio(x,y):
    cube('Transistor radio shell',(x,y,.84),(1.04,.80,.41),red,.08)
    cube('Faceplate',(x,y,1.055),(.90,.64,.054),ivory,.034)
    cyl('Speaker recess',(x-.20,y,1.09),.235,.035,ink)
    for a in (-.10,-.04,.02,.08):
        cube('Speaker grill',(x-.20,y+a,1.115),(.29,.021,.022),chrome,.01)
    cyl('Station knob',(x+.275,y+.10,1.13),.082,.079,peach,22)
    cube('Frequency window',(x+.228,y-.11,1.087),(.23,.075,.035),amber,.02)
def fuse(x,y):
    cyl('Fuse sleeve',(x,y,.83),.159,.70,gum,32,'x')
    for s in (-1,1):
        cyl('Fuse brass ferrule',(x+s*.345,y,.83),.188,.192,amber,32,'x')
        cube('Fuse contact',(x+s*.46,y,.83),(.13,.129,.072),chrome,.019)
    cube('Fuse tracer',(x,y,1.005),(.43,.029,.020),ivory,.01)
def motor(x,y):
    cube('Violet motor bracket',(x,y,.70),(.95,.65,.16),violet,.046)
    cyl('Violet motor',(x,y,.88),.275,.61,lilac,32,'x')
    cyl('Rotor',(x+.36,y,.88),.23,.12,violet,30,'x')
    cyl('Drive shaft',(x+.46,y,.88),.084,.18,chrome,18,'x')
    for i in range(-2,3):cyl('Cooling fin',(x+i*.105,y,.88),.298,.043,violet,32,'x',.008)
def relay(x,y):
    cube('Green circuit board',(x,y,.72),(.91,.85,.155),leaf,.062)
    cube('Ceramic IC',(x,y,.91),(.52,.46,.24),ink,.037)
    for a in (-1,1):
      for i in range(-1,2):cube('Processor contact',(x+a*.324,y+i*.157,.83),(.20,.045,.026),gold,.007)
    cyl('Pin marker',(x-.13,y-.07,1.041),.045,.02,pool,16)
def coil(x,y):
    cyl('Inductor footing',(x,y,.691),.345,.138,plum)
    cord('Copper spring',[(x+.262*cos(t*pi/16),y+.262*sin(t*pi/16),.75+t*.0042) for t in range(112)],.036,amber)
    cyl('Inductor cap',(x,y,1.251),.337,.105,gold)
def shell(x,y):
    cube('Housing lower',(x,y,.786),(.956,.83,.323),pool,.076)
    cube('Housing socket',(x,y,.968),(.674,.553,.046),ink,.039)
    for i in (-1,1):
      for j in(-1,1): bolt(x+i*.35,y+j*.295,.99,.055)
PARTS={4:fuse,1:relay,3:motor,5:battery,6:fan,9:radio,11:coil,12:shell,15:motor}
SELECT=(5,6,9)
pos=lambda i:((i%4-1.5)*1.61,(1.5-i//4)*1.61)
board()
groups={}
for i in range(16):
    x,y=pos(i);tile(x,y,i in SELECT)
    if i in PARTS:
        pre=set(bpy.data.objects); PARTS[i](x,y)
        objs=[ob for ob in bpy.data.objects if ob not in pre]
        g=bpy.data.objects.new('Part %02d'%i,None);bpy.context.collection.objects.link(g);g.location=(x,y,.64)
        bpy.context.view_layer.update()
        for o in objs:
            matrix=o.matrix_world.copy();o.parent=g;o.matrix_world=matrix
        groups[i]=g
    else:
        plus(x,y,.639,.17,deck)
for i in (6,9):
    x1,y1=pos(5);x2,y2=pos(i)
    for k in (-.06,.06):
        a,b=((x1+x2)/2,(y1+y2)/2)
        cube('Chain bridge',(a+k*(y1!=y2),b+k*(x1!=x2),.673),(.11,.23,.06) if y1!=y2 else (.23,.11,.06),gold,.023)
for n in range(7):
    angle=n*2.39;r=.61+(n%2)*.10;x,y=pos(5)
    o=cube('Metal spark',(x+r*cos(angle),y+r*sin(angle),.95+(n%3)*.125),(.085,.085,.085),gold,.012,angle)
    o.rotation_euler.x=.7; o.rotation_euler.y=.65

def aim(ob,pt): ob.rotation_euler=(Vector(pt)-ob.location).to_track_quat('-Z','Y').to_euler()
def lamp(name,xyz,power,size,col=(1,1,1)):
    dat=bpy.data.lights.new(name,'AREA');dat.energy=power;dat.shape='DISK';dat.size=size;dat.color=col
    ob=bpy.data.objects.new(name,dat);bpy.context.collection.objects.link(ob);ob.location=xyz;aim(ob,(0,0,0))
lamp('Large warm softbox',(-5,-5,9),1100,5.4,(1,.90,.76))
lamp('Neutral key',(3,-1,8),580,4)
lamp('Cyan rim',(1,6,8),1400,4,(.74,.90,1))

camdat=bpy.data.cameras.new('Portrait game camera'); camdat.type='ORTHO'; camdat.ortho_scale=10.05
cam=bpy.data.objects.new('Portrait game camera',camdat);bpy.context.collection.objects.link(cam);cam.location=(2.0,-7.7,14.4);aim(cam,(0,0,.10))
sc=bpy.context.scene;sc.camera=cam;sc.world.color=(.25,.25,.25);sc.unit_settings.system='METRIC'
sc.render.engine='CYCLES';sc.cycles.samples=36;sc.cycles.use_denoising=False
sc.view_settings.view_transform='Standard';sc.view_settings.look='None';sc.view_settings.exposure=-.14;sc.view_settings.gamma=1
sc.render.resolution_x=1040;sc.render.resolution_y=1110;sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.film_transparent=True
sc.render.filepath=str(OUT/'scrap-geometry.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'scrap-workbench.blend'))
bpy.ops.render.render(write_still=True)
