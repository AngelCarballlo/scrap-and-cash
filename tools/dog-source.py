from pathlib import Path
import bpy, math, sys, os, json, struct
from mathutils import Vector
from math import radians as RD, sin, cos, pi
OUT=Path(os.environ.get("DOG_OUT",".")); OUT.mkdir(exist_ok=True,parents=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def srgb(h):
    x=[int(h[i:i+2],16)/255 for i in [0,2,4]]
    return tuple(y/12.92 if y<.04045 else ((y+.055)/1.055)**2.4 for y in x)+(1.0,)
def mat(name,h):
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=srgb(h)
    n=m.node_tree.nodes.get('Principled BSDF');n.inputs['Base Color'].default_value=m.diffuse_color;n.inputs['Roughness'].default_value=.67
    return m
PA={n:mat(n,c) for n,c in {'tan':'CB8950','brown':'87512E','caramel':'A86537','cream':'F0D8AD','muzzle':'F5E3C0','deep':'30252C','shade':'514048','white':'FBF2D8','coral':'BF7770','teal':'398F85','teal_dark':'1C5651','badge':'E8B34E','pink':'B46B62'}.items()}
def empty(name,pos=(0,0,0),parent=None):
    e=bpy.data.objects.new(name,None); bpy.context.collection.objects.link(e);e.parent=parent;e.location=pos;e.empty_display_size=.06
    return e
def bind(o,n,p,m,parent):
    o.name=n;o.parent=parent;o.location=p;o.data.materials.append(PA[m]);return o
def ball(parent,n,p,r,m,sc=(1,1,1),seg=12,ring=7):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=ring,radius=r)
    o=bind(bpy.context.object,n,p,m,parent);o.scale=sc
    for q in o.data.polygons:q.use_smooth=True
    return o
def box(parent,n,p,d,m,b=.018):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object;o.dimensions=d
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if b:
        x=o.modifiers.new('Soft corners','BEVEL');x.width=b;x.segments=2
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return bind(o,n,p,m,parent)
def tube(parent,n,p,r,h,m,t=(0,0,0),sc=(1,1,1),v=18):
    bpy.ops.mesh.primitive_cylinder_add(vertices=v,radius=r,depth=h)
    o=bind(bpy.context.object,n,p,m,parent);o.rotation_euler=t;o.scale=sc
    for q in o.data.polygons:q.use_smooth=True
    bevel=o.modifiers.new('Rounded rim','BEVEL');bevel.width=.009;bevel.segments=2
    o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o
def line(parent,n,one,two,r,m):
    a=Vector(one);b=Vector(two);o=tube(parent,n,(a+b)*.5,r,(b-a).length,m,v=8)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o
root=empty('YardDog')
body=empty('DogBody',(0,0,.237),root)
head=empty('DogHead',(0,-.254,.075),body)
tail=empty('DogTail',(0,.231,.050),body)
jaw=empty('Jaw',(0,-.095,-.040),head)
legs=[]
ball(body,'Long soft body',(0,.013,.012),.174,'tan',(.91,1.63,.67),18,10)
ball(body,'Brown saddle',(.012,.036,.080),.155,'caramel',(.87,1.53,.39),16,9)
ball(body,'White tummy',(0,-.002,-.045),.146,'cream',(.91,1.41,.47),14,8)
ball(body,'Ruff',(0,-.184,.028),.137,'cream',(1.0,.96,1.06),15,9)
tube(body,'Teal collar',(0,-.194,.077),.127,.059,'teal',(RD(68),0,0),(1.05,1,1),22)
tube(body,'Collar edging',(0,-.218,.069),.129,.018,'teal_dark',(RD(68),0,0),(1.05,1,1),22)
tube(body,'Brass dog tag',(0,-.280,.008),.031,.014,'badge',(RD(90),0,0))
ball(body,'Tag stud',(0,-.290,.032),.007,'teal_dark')
ball(head,'Round head',(0,0,.060),.142,'tan',(1.05,.90,.96),18,10)
ball(head,'Chestnut head patch',(-.075,.010,.093),.104,'caramel',(.70,.84,.83),14,9)
ball(head,'Right ear',(.107,.020,.153),.064,'brown',(.55,.65,1.25)).rotation_euler=Vector((0,RD(26),RD(10)))
ball(head,'Right ear lining',(.123,-.012,.179),.041,'pink',(.45,.55,1.27)).rotation_euler=Vector((0,RD(26),RD(10)))
ball(head,'Left floppy ear',(-.105,.026,.128),.065,'brown',(.65,1.23,.57)).rotation_euler=Vector((RD(-26),RD(-40),RD(11)))
ball(head,'Cream forehead stripe',(.018,-.095,.079),.071,'cream',(.69,.48,1.13),14,8)
ball(head,'Muzzle',(0,-.110,.002),.087,'muzzle',(1.0,1.10,.64),18,9)
ball(jaw,'Lower muzzle',(0,-.037,.001),.065,'cream',(1,.90,.31),14,7)
ball(jaw,'Tongue',(.026,-.074,.003),.028,'coral',(.75,1.19,.43))
ball(head,'Olive nose',(0,-.181,.028),.042,'deep',(1.15,.59,.65),14,8)
ball(head,'Nose glint',(-.011,-.201,.037),.013,'shade',(1,.45,.39))
for x in [-.073,.073]:
    ball(head,'Button eye',(x,-.100,.082),.028,'deep',(1,.69,1.07),12,8)
    ball(head,'Eye glint',(x-.008,-.118,.093),.008,'white',(1,.55,1))
    ball(head,'Soft brow',(x,-.103,.116),.019,'brown',(1.25,.35,.42))
    for k in range(2):
        ball(head,'Speckles',(x*.55+(.011 if x>0 else -.011)*k,-.177+.008*k,.008-.013*k),.005,'brown')
line(head,'Lower muzzle smile',(-.03,-.176,-.020),(.03,-.176,-.020),.004,'deep')
line(tail,'Bent tail base',(0,0,0),(.016,.140,.060),.047,'brown')
line(tail,'Tail curl',(.016,.143,.060),(.043,.165,.141),.037,'tan')
ball(tail,'White tail tip',(.043,.164,.132),.039,'cream',(1,1,1.11))
for front,y in [(True,-.144),(False,.172)]:
    for side in [-1,1]:
        a=empty(('Front' if front else 'Back')+('_L' if side<0 else '_R'),(side*.104,y,-.040),body)
        legs.append(a)
        ball(a,'Short dog leg',(0,0,-.070),.054,'tan' if front else 'caramel',(.82,.93,1.55),10,7)
        ball(a,'Cream sock',(0,-.010,-.130),.049,'cream',(.85,1.09,1.03),10,7)
        ball(a,'Toe',(0,-.022,-.164),.045,'cream',(.98,1.27,.68),10,7)
        for j in [-1,1]:
            ball(a,'Toe dimple',(j*.012,-.066,-.166),.004,'caramel',(1,.65,1))
def join(parent):
    target=[o for o in parent.children if o.type=='MESH']
    if not target:return
    bpy.ops.object.select_all(action='DESELECT')
    for o in target:
        bpy.context.view_layer.objects.active=o;o.select_set(True)
        for mod in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=mod.name)
        o.select_set(False)
    for o in target:o.select_set(True)
    bpy.context.view_layer.objects.active=target[0]
    bpy.ops.object.join()
    target[0].name=parent.name+'_art'
rig=[body,head,tail,jaw,*legs]
for o in rig:join(o)
rest={o:(o.location.copy(),o.rotation_euler.copy()) for o in rig}
def rot(o,x=0,y=0,z=0):o.rotation_euler=(RD(x),RD(y),RD(z))
def pose(t,clip):
    for o,(pos,ang) in rest.items():o.location=pos;o.rotation_euler=ang
    p=2*pi*t
    if clip=='trot':
        body.location.z+=.012+.009*(1-cos(p*2))
        rot(body,1.1*sin(p),2.5*sin(p),2*sin(p))
        rot(head,-3*sin(p*2),0,-5*sin(p))
        rot(tail,-13+13*sin(p*2),7*sin(p),28*sin(p*2))
        for i,o in enumerate(legs):
            k=(1 if i in (0,3) else -1)*sin(p)
            rot(o,30*k,0,2*k)
            o.location.z+=max(0,k)*.022
    elif clip=='alert':
        s=max(0,sin(pi*t))**1.7
        bark=abs(sin(t*pi*3))*s
        body.location.z+=.024*s
        body.location.y-=.027*s
        rot(body,-6*s,0,0)
        rot(head,-18*s+5*bark,0,5*s)
        rot(jaw,30*bark,0,0)
        rot(tail,-32*s,4*s,10*sin(p*3)*s)
        for i,o in enumerate(legs):
            rot(o,(-16 if i<2 else 8)*s)
    else:
        body.location.z+=.006*sin(p)
        rot(body,0,1.2*sin(p),0)
        rot(head,2*sin(p),0,4*sin(p))
        rot(tail,-4*sin(p*2),5*sin(p),18*sin(p*2))
for clip,end in {'idle':57,'trot':15,'alert':21}.items():
    starts=sorted(set([1,1+round((end-1)*.125),1+round((end-1)*.25),1+round((end-1)*.375),1+round((end-1)*.5),1+round((end-1)*.625),1+round((end-1)*.75),1+round((end-1)*.875),end]))
    for o in rig:
        o.animation_data_create();o.animation_data.action=None
    for f in starts:
        pose((f-1)/(end-1),clip)
        for o in rig:
            o.keyframe_insert(data_path='location',frame=f,group='Local position')
            o.keyframe_insert(data_path='rotation_euler',frame=f,group='Local rotation')
    for o in rig:
        a=o.animation_data.action
        a.name=clip+'__'+o.name;a.use_fake_user=True
        o.animation_data.action=None
        n=o.animation_data.nla_tracks.new();n.name=clip
        s=n.strips.new(clip,1,a);s.blend_type='REPLACE';s.extrapolation='NOTHING'
scene=bpy.context.scene
scene.render.fps=24
scene.frame_start=1;scene.frame_end=57
bpy.ops.object.select_all(action='DESELECT')
for ob in [root,*list(root.children_recursive)]:ob.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=str(OUT/'yard-dog.glb'),export_format='GLB',use_selection=True,
    export_animations=True,export_animation_mode='NLA_TRACKS',export_apply=True,export_optimize_animation_size=True,
    export_optimize_animation_keep_anim_object=True,export_cameras=False,export_lights=False)
p=OUT/'yard-dog.glb';payload=p.read_bytes()
nj,tag=struct.unpack_from('<I4s',payload,12)
d=json.loads(payload[20:20+nj])
pose(0,'idle')
r={o.name:(rest[o][0],o.rotation_euler.to_quaternion()) for o in rig}
for n in d['nodes']:
    if n.get('name') not in r: continue
    xyz,q=r[n['name']]
    n['translation']=[float(xyz.x),float(xyz.z),float(-xyz.y)]
    n['rotation']=[float(q.x),float(q.z),float(-q.y),float(q.w)]
    n.pop('matrix',None)
chunk=json.dumps(d,separators=(',',':'),ensure_ascii=False).encode();chunk+=b' '*((-len(chunk))%4);tail_data=payload[20+nj:]
p.write_bytes(struct.pack('<III',0x46546c67,2,20+len(chunk)+len(tail_data))+struct.pack('<I4s',len(chunk),b'JSON')+chunk+tail_data)
for o in rig:
    for tr in o.animation_data.nla_tracks:tr.mute=(tr.name!='idle')
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'yard-dog.blend'),compress=True)

