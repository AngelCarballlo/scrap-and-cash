import bpy, math, sys, os
from pathlib import Path
from mathutils import Vector
from math import radians as RD, sin, cos, pi
OUT=Path(os.environ.get("WORKER_OUT",".")); OUT.mkdir(exist_ok=True,parents=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def srgb(h):
    x=[int(h[i:i+2],16)/255 for i in [0,2,4]]
    return tuple(y/12.92 if y<.04045 else ((y+.055)/1.055)**2.4 for y in x)+(1.0,)
def mat(name, hx):
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=srgb(hx)
    n=m.node_tree.nodes.get('Principled BSDF')
    n.inputs['Base Color'].default_value=m.diffuse_color
    n.inputs['Roughness'].default_value=.72 if name not in ("patch","button") else .51
    return m
PA={n:mat(n,c) for n,c in {
 'uniform':'347C76','seams':'205552','bib':'378481','light_teal':'66A697','dark_cloth':'313A46',
 'hat':'C34D36','hat_dark':'8D3A32','hat_stitch':'DA6B4E','hat_brim':'A5402E','skin':'DAA07B',
 'warm_skin':'AF6D55','cheek':'CD786C','hair':'4A3231','brows':'422B32','eyes':'28272F',
 'white':'F1EACB','iris':'554A39','boots':'4B3836','boot_sole':'302C31','leather':'B46E3D',
 'gloves':'E7A449','palms':'CC8339','seam_light':'D29E74','patch':'EDBB56','button':'C89556',
 'steel':'939090','copper':'C47042','paper':'EBDFC0','label_dark':'342C35'
}.items()}
def empty(name,loc=(0,0,0),parent=None):
    e=bpy.data.objects.new(name,None); bpy.context.collection.objects.link(e);e.parent=parent;e.location=loc
    e.empty_display_size=.08
    return e
def bind(o,name,loc,mt,parent):
    o.name=name;o.parent=parent;o.location=loc;o.data.materials.append(PA[mt]);return o
def cube(parent,name,loc,dim,mt,b=.02):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object;o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if b:
        m=o.modifiers.new('Round corners','BEVEL');m.width=b;m.segments=2
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return bind(o,name,loc,mt,parent)
def ball(parent,name,loc,r,mt,sc=(1,1,1),seg=12,ring=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=ring,radius=r)
    o=bind(bpy.context.object,name,loc,mt,parent);o.scale=sc
    for p in o.data.polygons:p.use_smooth=True
    return o
def tube(parent,name,loc,ra,rb,h,mt,rot=(0,0,0),v=16,b=.012):
    bpy.ops.mesh.primitive_cone_add(vertices=v,radius1=ra,radius2=rb,depth=h)
    o=bpy.context.object
    if b:
        m=o.modifiers.new('Round edges','BEVEL');m.width=b;m.segments=2
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
    o.rotation_euler=rot
    return bind(o,name,loc,mt,parent)
def line(parent,name,one,two,rad,mt):
    a=Vector(one);b=Vector(two);m=(a+b)*.5
    o=tube(parent,name,m,rad,rad,(b-a).length,mt,v=8,b=.002)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o
root=empty('Worker')
hips=empty('Hips',(0,0,.70),root)
spine=empty('Body',(0,0,.10),hips)
head=empty('Head',(0,0,.35),spine)
carry=empty('carry_socket',(0,-.55,.105),spine)
head.rotation_mode='XYZ'
cube(hips,'Work trousers',(0,0,.012),(.435,.29,.21),'uniform',.070)
cube(hips,'Utility belt',(0,-.006,.066),(.43,.285,.062),'dark_cloth',.021)
cube(hips,'Buckle',(0,-.152,.066),(.081,.037,.058),'button',.011)
cube(hips,'Boot-sized belt kit',(-.195,.017,.024),(.107,.123,.123),'leather',.027)
cube(hips,'Belt kit snap',(-.248,-.027,.058),(.013,.052,.050),'button',.010)
cube(spine,'Jacket body',(0,.003,.121),(.463,.304,.307),'uniform',.060)
cube(spine,'Jacket side pocket',(-.142,-.160,.053),(.104,.023,.099),'seams',.012)
cube(spine,'Jacket side pocket',(.142,-.160,.053),(.104,.023,.099),'seams',.012)
cube(spine,'Front bib',(0,-.149,.139),(.25,.055,.18),'bib',.020)
line(spine,'Center zip',(0,-.184,.114),(0,-.183,.232),.007,'seams')
cube(spine,'Zip pull',(0,-.188,.207),(.024,.022,.042),'button',.008)
tube(spine,'Neck collar',(0,0,.275),.103,.118,.055,'seams',v=18)
tube(spine,'Neck',(0,0,.320),.074,.074,.095,'skin',v=14)
for side in [-1,1]:
    cube(spine,'Shoulder strap',(side*.13,-.151,.226),(.035,.032,.136),'leather',.011)
    cube(spine,'Strap clasp',(side*.13,-.173,.200),(.049,.019,.034),'button',.008)
cube(spine,'Yard patch',(.150,-.170,.143),(.104,.029,.073),'patch',.014)
line(spine,'Patch mark',(.124,-.187,.158),(.172,-.187,.158),.005,'label_dark')
line(spine,'Patch mark',(.131,-.187,.136),(.167,-.187,.136),.005,'label_dark')
cube(spine,'Back yoke',(0,.152,.206),(.26,.021,.082),'seams',.012)
line(spine,'Back hi-vis seam',(-.102,.165,.204),(.102,.165,.204),.009,'light_teal')
ball(head,'Round head',(0,-.012,.133),.199,'skin',(1,.90,.96),24,14)
ball(head,'Jaw',(0,-.047,.063),.147,'skin',(1,.87,.61),18,10)
for x in [-.174,.174]:
    ball(head,'Ear',(x,-.011,.127),.041,'skin',(1,.76,1.08))
    ball(head,'Ear fold',(x*1.013,-.039,.127),.023,'warm_skin',(1,.45,1.02))
ball(head,'Hairline',(0,.044,.207),.184,'hair',(1,.93,.87),18,10)
tube(head,'Beanie band',(0,.004,.225),.205,.203,.07,'hat_brim',v=28,b=.019)
ball(head,'Beanie crown',(0,.009,.265),.192,'hat',(1,.96,.58),22,12)
ball(head,'Crown stitch button',(0,.005,.376),.027,'hat_stitch',(1,1,.46))
for i in range(22):
    a=2*pi*i/22
    c,s=cos(a),sin(a)
    line(head,'Knit ridge',(c*.188,s*.181+.006,.263),(c*.103,s*.099+.009,.352),.0085,'hat_stitch' if i%2 else 'hat_dark')
for x in [-.075,.075]:
    ball(head,'Eye whites',(x,-.172,.138),.033,'white',(1,.39,1.08))
    ball(head,'Pupil',(x*1.015,-.184,.137),.018,'eyes',(1,.46,1.19))
    ball(head,'Catchlight',(x-.004,-.192,.143),.0053,'white',(1,.65,1))
    line(head,'Eyebrow',(x-.024,-.174,.176),(x+.023,-.174,.184 if x>0 else .171),.008,'brows')
    ball(head,'Cheek',(x*1.50,-.157,.092),.024,'cheek',(1.18,.27,.54))
ball(head,'Nose',(0,-.179,.112),.031,'warm_skin',(1.06,1.12,.72))
line(head,'Smile A',(-.047,-.173,.076),(-.029,-.184,.065),.0064,'hair')
line(head,'Smile B',(-.029,-.184,.065),(.029,-.184,.065),.0064,'hair')
line(head,'Smile C',(.029,-.184,.065),(.047,-.173,.076),.0064,'hair')
L=1; arms=[]; elbows=[]; hands=[]; legs=[]; knees=[]; ankles=[]
for side in [-1,1]:
    suff='L' if side<0 else 'R'
    arm=empty('Shoulder_'+suff,(side*.227,.008,.236),spine)
    elbow=empty('Elbow_'+suff,(side*.035,0,-.206),arm)
    wrist=empty('Hand_'+suff,(side*.018,0,-.172),elbow)
    arms.append(arm);elbows.append(elbow);hands.append(wrist)
    ball(arm,'Rounded shoulder',(side*.025,0,-.058),.100,'uniform',(1.03,.86,1.10))
    tube(arm,'Work sleeve',(side*.029,0,-.115),.067,.088,.149,'uniform',v=14)
    tube(elbow,'Lower sleeve',(side*.007,0,-.072),.061,.070,.170,'uniform',v=14)
    tube(elbow,'Sleeve cuff',(side*.016,0,-.143),.065,.070,.042,'seams',v=14)
    ball(wrist,'Leather glove',(side*.016,-.012,-.037),.069,'gloves',(1.06,.72,1.15))
    ball(wrist,'Glove palm',(side*.009,-.050,-.040),.046,'palms',(1.20,.61,.90))
    ball(wrist,'Thumb',(-side*.039,-.026,-.028),.036,'gloves',(1,.94,1.18))
    line(wrist,'Glove seam',(side*.007,-.064,-.021),(side*.037,-.056,-.011),.005,'seam_light')
    leg=empty('Hip_'+suff,(side*.132,0,-.032),hips)
    knee=empty('Knee_'+suff,(0,0,-.272),leg)
    ankle=empty('Foot_'+suff,(0,0,-.253),knee)
    legs.append(leg);knees.append(knee);ankles.append(ankle)
    tube(leg,'Trouser upper',(0,0,-.115),.104,.112,.279,'uniform',v=16,b=.030)
    tube(knee,'Trouser lower',(0,0,-.102),.087,.100,.270,'uniform',v=16,b=.028)
    cube(knee,'Canvas knee patch',(0,-.082,-.071),(.146,.058,.116),'seams',.024)
    tube(knee,'Turn-up',(0,0,-.201),.092,.085,.060,'light_teal',v=14,b=.012)
    cube(ankle,'Steel toe boot',(0,-.046,-.036),(.205,.31,.146),'boots',.042)
    cube(ankle,'Toe bumper',(0,-.147,-.046),(.196,.133,.105),'leather',.029)
    cube(ankle,'Boot sole',(0,-.05,-.101),(.213,.327,.055),'boot_sole',.018)
    for yy in [-.178,-.101,-.024,.053]:
        cube(ankle,'Sole tread',(0,yy,-.128),(.183,.037,.018),'dark_cloth',.006)
    line(ankle,'Boot laces',(-.065,-.145,.019),(.067,-.084,.022),.008,'seam_light')
    line(ankle,'Boot laces',(-.068,-.084,.022),(.068,-.145,.019),.008,'seam_light')
# Apply bevels then join each rigid joint's local render meshes.
def batch(parent):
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
    target[0].name=parent.name+'_mesh'
rig=[hips,spine,head,carry,*arms,*elbows,*hands,*legs,*knees,*ankles]
for o in rig:batch(o)
rests={o:(o.location.copy(),o.rotation_euler.copy()) for o in rig}
def rot(obj,x=0,y=0,z=0): obj.rotation_euler=(RD(x),RD(y),RD(z))
def reset():
    for o,(pos,ang) in rests.items():o.location=pos;o.rotation_euler=ang
def stance(p=0,mode='idle'):
    reset()
    if mode=='idle':
        bob=sin(p*2*pi)
        hips.location.z+=bob*.013
        rot(spine,-2+bob*2.7,bob*1.4,bob*1.4)
        rot(head,2+bob*3,0,bob*4)
        for idx,d in enumerate([-1,1]):
            rot(arms[idx],-4+bob*d*3,d*4,d*10)
            rot(elbows[idx],-9-bob*2)
            rot(legs[idx],d*.8,0,d*.8)
        return
    if mode in ('walk','carry','carry_idle'):
        wave=sin(p*2*pi) if mode!='carry_idle' else 0
        bob=sin(p*4*pi)
        hips.location.z+=(-.025+.016*abs(wave)) if mode!='carry_idle' else (.010*sin(p*2*pi))
        rot(spine,-5+(bob if mode=='walk' else 0),0,wave*4 if mode=='walk' else wave*2)
        rot(head,4-bob*2,0,-wave*3)
        for idx,d in enumerate([-1,1]):
            if mode!='carry_idle':
                f=(p+idx*.5)%1
                travel=.173 if mode=='walk' else .133
                if f<.58:
                    foot_y=-travel+2*travel*f/.58
                    foot_z=.143
                else:
                    t=(f-.58)/.42
                    foot_y=travel-2*travel*(t*t*(3-2*t))
                    foot_z=.143+.107*sin(pi*t)
                down=max(.1,hips.location.z-.032-foot_z)
                l1,l2=.272,.253
                dist=min(l1+l2-.001,math.hypot(foot_y,down))
                clamp=lambda x:max(-1,min(1,x))
                a=math.atan2(foot_y,down)-math.acos(clamp((l1*l1+dist*dist-l2*l2)/(2*l1*dist)))
                b=pi-math.acos(clamp((l1*l1+l2*l2-dist*dist)/(2*l1*l2)))
                legs[idx].rotation_euler=(a,0,0)
                knees[idx].rotation_euler=(b,0,0)
                ankles[idx].rotation_euler=(-a-b,0,0)
            if mode=='walk':
                rot(arms[idx],-d*wave*31-3,d*4,d*10)
                rot(elbows[idx],-10-max(0,d*wave*9))
            else:
                rot(arms[idx],-49 + (d*wave*2),0,d*10)
                rot(elbows[idx],-49 + wave*2,0,0)
                rot(hands[idx],14,0,-d*10)
        if mode.startswith('carry'):
            carry.location.y-=.027
            carry.location.z+=.003*cos(p*2*pi)
        return
    # Deliberate anticipation, hand contact, then recover with/without an object.
    if mode=='pickup':
        crouch=sin(pi*p)**1.28
        engage=max(0,(p-.46)/.54)
    else:
        crouch=.61*(sin(pi*p)**1.30)
        engage=max(0,1-p*2.75)
    hips.location.z-=.225*crouch
    rot(spine,-8-30*crouch,0,-2*crouch)
    rot(head,6+17*crouch,0,0)
    for idx,d in enumerate([-1,1]):
        rot(legs[idx],-46*crouch,0,d*5*crouch)
        rot(knees[idx],74*crouch)
        rot(ankles[idx],-27*crouch)
        rot(arms[idx],-10-37*crouch-39*engage,0,d*(10-1*crouch))
        rot(elbows[idx],-9-3*crouch-41*engage)
        rot(hands[idx],16*engage)
    carry.location.y-=.03*engage
clips={'idle':73,'walk':21,'carry':23,'carry_idle':61,'pickup':15,'drop':13}
for name,end in clips.items():
    frames=sorted(set([1,1+round((end-1)*.125),1+round((end-1)*.25),1+round((end-1)*.375),1+round((end-1)*.50),1+round((end-1)*.625),1+round((end-1)*.75),1+round((end-1)*.875),end]))
    for o in rig:
        o.animation_data_create()
        o.animation_data.action=None
    for f in frames:
        stance((f-1)/(end-1),name)
        for o in rig:
            o.keyframe_insert(data_path='location',frame=f,group='Local position')
            o.keyframe_insert(data_path='rotation_euler',frame=f,group='Local rotation')
    for o in rig:
        a=o.animation_data.action
        if a is None:continue
        a.name=name+'__'+o.name
        a.use_fake_user=True
        o.animation_data.action=None
        track=o.animation_data.nla_tracks.new()
        track.name=name
        strip=track.strips.new(name,1,a)
        strip.extrapolation='NOTHING'
        strip.blend_type='REPLACE'
reset()
scene=bpy.context.scene
scene.render.fps=24
scene.frame_start=1;scene.frame_end=73
paint=bpy.data.collections.new('Worker asset');scene.collection.children.link(paint)
for ob in [root,*list(root.children_recursive)]:
    paint.objects.link(ob)
    for c in list(ob.users_collection):
        if c!=paint:c.objects.unlink(ob)
bpy.ops.object.select_all(action='DESELECT')
for ob in [root,*list(root.children_recursive)]:ob.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=str(OUT/'worker.glb'),export_format='GLB',use_selection=True,
    export_animations=True,export_animation_mode='NLA_TRACKS',export_apply=True,export_optimize_animation_size=True,
    export_optimize_animation_keep_anim_object=True,export_cameras=False,export_lights=False)
# Blender NLA may omit constant channels; preserve true relative joint offsets in the
# GLB base transform so the actor and sockets also stand correctly before playback.
import json, struct
p=OUT/'worker.glb'
content=p.read_bytes()
nj,tag=struct.unpack_from('<I4s',content,12)
d=json.loads(content[20:20+nj])
rest_by_name={o.name: rests[o][0] for o in rig}
stance(0,'idle')
pose_by_name={o.name:o.rotation_euler.to_quaternion() for o in rig}
for node in d['nodes']:
    name=node.get('name')
    if name not in rest_by_name: continue
    xyz=rest_by_name[name]
    q=pose_by_name[name]
    node['translation']=[float(xyz.x),float(xyz.z),float(-xyz.y)]
    node['rotation']=[float(q.x),float(q.z),float(-q.y),float(q.w)]
    node.pop('matrix',None)
chunk=json.dumps(d,separators=(',',':'),ensure_ascii=False).encode()
chunk+=b' '*((-len(chunk))%4)
tail=content[20+nj:]
p.write_bytes(struct.pack('<III',0x46546c67,2,20+len(chunk)+len(tail))+struct.pack('<I4s',len(chunk),b'JSON')+chunk+tail)
for o in rig:
    for tr in o.animation_data.nla_tracks:tr.mute=(tr.name!='idle')
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'worker.blend'),compress=True)
if os.environ.get('WORKER_PREVIEW')=='1':
    ground=empty('Preview floor parent')
    cube(ground,'Preview floor',(0,0,-.065),(16,16,.12),'paper',.015)
    scene.world.color=(.38,.38,.38)
    scene.render.engine='CYCLES';scene.cycles.samples=14;scene.cycles.use_denoising=False
    scene.view_settings.view_transform='AgX'
    scene.render.resolution_x=480;scene.render.resolution_y=480;scene.render.resolution_percentage=100
    def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
    def light(loc,power,sz,tint):
        bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=power;l.data.size=sz;l.data.color=tint;aim(l,(0,0,.80))
    light((2,-4,6),430,4,(1,.89,.76));light((-3,2,5),310,3,(.77,.92,1))
    bpy.ops.object.camera_add(location=(3.15,-6.8,5.25));c=bpy.context.object;aim(c,(0,0,.79));c.data.type='ORTHO';c.data.ortho_scale=2.24;scene.camera=c
    for clip,fs in [('idle',[1]),('walk',[6,16]),('carry',[6,17]),('pickup',[8]),('drop',[7])]:
        for o in rig:
            for tr in o.animation_data.nla_tracks:tr.mute=tr.name!=clip
        for f in fs:
            scene.frame_set(f)
            scene.render.filepath=str(OUT/('qa-'+clip+'-'+str(f)+'.png'))
            bpy.ops.render.render(write_still=True)

