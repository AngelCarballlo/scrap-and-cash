extends RefCounted

const S := preload("res://scripts/siding.gd")
const F := preload("res://scripts/siding_fittings.gd")
const SaltArt := preload("res://scripts/siding_salt_art.gd")
const ReedArt := preload("res://scripts/siding_reed_art.gd")
const SIGNAL := "#ffe1a0"
const PAD := "#cd613d"
const FLOW := "#448f98"

var brake:Node3D
var gear:Node3D
var drum:Node3D
var coupling:Node3D
var outlet:Node3D
var sluice:Node3D
var debris:Node3D
var flow:Node3D
var wet_bay:MeshInstance3D
var marks:Array[Node3D]=[]
var elapsed:=0.
var salt:SaltArt
var reed:ReedArt

static func applies(id:int) -> bool:
	return id in [S.SALT,S.REED]

func pivot(parent:Node3D,key:String,at:Vector3) -> Node3D:
	var node:=Node3D.new()
	node.name=key
	parent.add_child(node)
	node.position=at
	return node

static func control(r,p:Node3D,id:int,slot:int):
	F.box(r,p,Vector3.ZERO,Vector3(.74,.13,.61),F.IRON)
	if id==S.SALT and slot==1:
		F.cyl(r,p,Vector3(0,.14,0),.31,.16,F.BRASS,16)
		for i in 8:
			var a:=TAU*i/8.
			F.box(r,p,Vector3(cos(a)*.32,.16,sin(a)*.32),Vector3(.16,.095,.13),SIGNAL).rotation.y=-a
		F.cyl(r,p,Vector3(0,.22,0),.106,.14,F.IRON,10)
	elif id==S.REED and slot==0:
		for x in [-.24,0.,.24]:
			F.box(r,p,Vector3(x,.18,-.07),Vector3(.093,.14,.56),S.PORCELAIN)
		F.box(r,p,Vector3(0,.24,.21),Vector3(.75,.16,.13),PAD)
	elif id==S.REED and slot==1:
		r.w._torus(p,Vector3(0,.20,0),.25,.39,F.BRASS)
		for i in 3:
			F.box(r,p,Vector3(0,.2,0),Vector3(.65,.09,.08),S.COPPER).rotation.y=i*PI/3.
	else:
		var color:=PAD if id==S.SALT and slot==0 else (FLOW if id==S.REED else F.BRASS)
		F.box(r,p,Vector3(0,.20,-.13),Vector3(.12,.22,.52),F.IRON).rotation.x=.29
		F.box(r,p,Vector3(0,.32,-.34),Vector3(.42,.17,.15),color)

func _gate(r,parent:Node3D,key:String,z:float,paint:String) -> Node3D:
	for side in [-1,1]:
		F.box(r,parent,Vector3(S.ReedLayout.CHANNEL_X+side*.905,.53,z),Vector3(.12,1.44,.19),F.IRON)
	var gate:=pivot(parent,key,Vector3(S.ReedLayout.CHANNEL_X,.09,z))
	F.box(r,gate,Vector3.ZERO,Vector3(1.70,.73,.11),paint)
	for x in [-.56,0.,.56]:
		F.box(r,gate,Vector3(x,0.,.064),Vector3(.059,.63,.039),F.BRASS)
	F.box(r,gate,Vector3(0.,-.28,.064),Vector3(1.59,.084,.049),S.PORCELAIN)
	return gate

func build(r,id:int):
	var scene:Node3D=r.assembly
	for slot in r.knobs.size():
		var at:Vector3=r.knobs[slot].position
		var mark:=pivot(scene,"NextControl%d"%slot,Vector3(at.x,.041,at.z+.88))
		if id==S.REED and slot==1:
			# The robot stands centrally at the entrance. Put this chevron
			# on the raised panel rather than beneath the operator's feet.
			mark.position=Vector3(at.x,1.22,at.z+.63)
			mark.rotation.x=PI*.5
		for side in [-1,1]:
			var tip:=F.box(r,mark,Vector3(side*.10,0.,0),Vector3(.29,.042,.076),SIGNAL)
			tip.rotation.y=-side*.64
			tip.material_override=r.w._mat(SIGNAL,true)
		marks.append(mark)
	if id==S.SALT:
		salt=SaltArt.new()
		salt.mount(r)
		brake=pivot(scene,"BrakeShoe",Vector3(-1.04,1.93,-1.81))
		F.box(r,brake,Vector3.ZERO,Vector3(.22,.44,.37),PAD).rotation.z=-.31
		F.box(r,brake,Vector3(-.14,0.,0),Vector3(.20,.42,.31),F.IRON).rotation.z=-.31
		F.box(r,brake,Vector3(-.37,.02,-.01),Vector3(.57,.11,.14),F.BRASS)
		F.box(r,scene,Vector3(-1.72,1.95,-1.85),Vector3(.43,.21,.23),F.IRON)
		gear=F.wheel(r,scene,Vector3(2.40,1.02,-1.99),.58,F.BRASS,9)
		gear.name="DriveGear"
		drum=F.wheel(r,scene,Vector3(2.64,.58,-2.62),.38,S.TINT[id],6)
		drum.name="DriveWheel"
		coupling=pivot(scene,"DriveCoupling",Vector3(2.84,.63,-2.36))
		F.box(r,coupling,Vector3.ZERO,Vector3(.34,.32,.4),F.IRON)
		F.box(r,coupling,Vector3(.03,0.,.20),Vector3(.31,.28,.09),SIGNAL)
		for y in [-.12,.12]:
			F.box(r,coupling,Vector3(-.25,y,0.),Vector3(.45,.07,.29),F.BRASS)
		F.box(r,scene,Vector3(2.01,.36,-1.99),Vector3(1.63,.19,.66),F.IRON)
		F.box(r,scene,Vector3(2.01,.48,-1.99),Vector3(1.52,.055,.23),F.STONE)
	else:
		reed=ReedArt.new()
		reed.mount(r)
		outlet=_gate(r,scene,"WaterOutlet",1.56,S.ENAMEL)
		sluice=_gate(r,scene,"WaterSluice",-2.65,S.TINT[id])
		wet_bay=F.box(r,scene,Vector3(S.ReedLayout.CHANNEL_X,-.241,1.88),Vector3(1.67,.04,.57),"#629092")
		debris=pivot(scene,"GrateDebris",Vector3(S.ReedLayout.CHANNEL_X,-.11,-.84))
		for i in 5:
			var bar:=F.box(r,debris,Vector3((i-2)*.31,0,0),Vector3(.27,.18,.52),F.OAK if i%2 else F.IRON)
			bar.rotation.y=-.35+.43*(i%3)
		F.box(r,debris,Vector3(-.30,.16,-.10),Vector3(.67,.12,.16),S.COPPER).rotation.y=.38
		flow=pivot(scene,"CanalFlow",Vector3(S.ReedLayout.CHANNEL_X,-.268,0))
		for j in 9:
			F.box(r,flow,Vector3((j%3-1)*.52,0.,-.9-j*.34),
				Vector3(.076,.015,.19+(j%3)*.087),"#8fbec0" if j%2==0 else FLOW)

func sync(r,id:int,code:int,open:bool,reduced:bool,dt:float):
	var a:=S.digit(code,0)
	var b:=S.digit(code,1)
	var c:=S.digit(code,2)
	var mark:= (0 if a==0 else (1 if b==0 else 2)) if id==S.SALT else (2 if c==0 else (0 if a==0 else 1))
	for i in marks.size():
		marks[i].visible=not open and i==mark
	var speed:=99. if reduced else dt*4.8
	if id==S.SALT:
		salt.advance(open,reduced,dt)
		brake.position.x=move_toward(brake.position.x,-1.61 if a>0 else -1.04,speed)
		gear.position.x=move_toward(gear.position.x,1.68 if b>0 else 2.40,speed)
		coupling.position.x=move_toward(coupling.position.x,2.38 if open else 2.84,speed)
		if open and not reduced:
			r.device.rotation.z=fposmod(r.device.rotation.z+dt*.88,TAU)
			gear.rotation.z=fposmod(gear.rotation.z-dt*1.76,TAU)
			drum.rotation.z=fposmod(drum.rotation.z-dt*1.76,TAU)
	else:
		reed.advance(open,reduced,dt)
		outlet.position.y=move_toward(outlet.position.y,1.14 if c>0 else .09,speed)
		sluice.position.y=move_toward(sluice.position.y,1.14 if open else .09,speed)
		debris.visible=a==0
		wet_bay.visible=c==0
		flow.visible=open
		if open and not reduced:
			elapsed=fposmod(elapsed+dt*.77,3.04)
			r.device.rotation.z=fposmod(r.device.rotation.z+dt*.77,TAU)
		if open:
			for j in flow.get_child_count():
				var stroke:=flow.get_child(j) as Node3D
				stroke.position.z=-2.69+fposmod(j*.65+elapsed*2.15,6.51)
