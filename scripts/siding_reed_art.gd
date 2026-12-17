extends RefCounted

const S := preload("res://scripts/siding.gd")
const L := preload("res://scripts/siding_reed_layout.gd")
const BED := "#283633"
const IRON := "#303e3e"
const OLD_WOOD := "#543c2f"
const WOOD := ["#977253","#a58261","#ab845d","#946e51","#b18b67"]
const EDGE := "#8a7562"
const POST := "#624b39"
const TRIM := "#477368"
const PATINA := "#699c8b"
const STONE := ["#576862","#6e7870","#66756f","#81897c","#586a6a"]
const LIME := "#a7ad95"
const LICHEN := "#798e60"
const WATER:=preload("res://scripts/siding_reed_water.gdshader")
const COUNT := 12

var surface:MeshInstance3D
var sheen:ShaderMaterial
var foam:MultiMeshInstance3D
var phase:=0.
var moved:=false

static func _box(r,n:Node3D,p:Vector3,s:Vector3,c:String) -> MeshInstance3D:
	return r.w._box(n,p,s,c)

static func _slats(r,n:Node3D,x0:float,x1:float,z0:float,z1:float,count:int) -> void:
	var width:=x1-x0
	var depth:=(z1-z0)/float(count)
	_box(r,n,Vector3((x0+x1)*.5,-.17,(z0+z1)*.5),Vector3(width,.29,z1-z0),OLD_WOOD)
	for i in count:
		var z:=z0+(float(i)+.5)*depth
		var tint:String=WOOD[(i*3)%WOOD.size()]
		_box(r,n,Vector3((x0+x1)*.5,-.015,z),Vector3(width,.063,depth-.025),tint)
		if i%2==0:
			for x in [x0+.12,x1-.12]:
				_box(r,n,Vector3(x,.020,z),Vector3(.028,.014,.028),IRON)

static func _timber(r,n:Node3D,a:Vector3,b:Vector3,thickness:float,color:String) -> void:
	var axis:=b-a
	var beam:=_box(r,n,(a+b)*.5,Vector3(thickness,thickness,axis.length()),color)
	beam.basis=Basis.looking_at(axis,Vector3.UP) if absf(axis.normalized().y)<.999 else Basis.from_euler(Vector3(PI*.5,0,0))

static func deck(r,n:Node3D) -> void:
	# Two strips cut from the same timber shed; the outside's east service
	# balcony stays wide, the west walkway stops where the wheel projects.
	_slats(r,n,-3.36,-2.31,-2.80,1.61,18)
	_slats(r,n,-.53,3.32,-2.80,1.38,17)
	_slats(r,n,-.54,3.32,1.38,4.29,12)
	_box(r,n,Vector3(L.CHANNEL_X,-.73,.65),Vector3(2.16,.22,7.36),BED)
	for side in [-1,1]:
		var x:=L.CHANNEL_X+float(side)*.940
		for i in 12:
			var z:=-2.72+i*.55
			_box(r,n,Vector3(x,-.352,z),Vector3(.27,.44,.536),STONE[(i*2+side+1)%STONE.size()])
			if i%3==0:
				_box(r,n,Vector3(x-float(side)*.135,-.19,z),Vector3(.021,.085,.38),LICHEN)
		for z in [-2.15,1.51,3.15]:
			_box(r,n,Vector3(x+float(side)*.52,-.65,z),Vector3(.22,1.16,.27),POST)
			_box(r,n,Vector3(x+float(side)*.52,-.44,z),Vector3(.32,.23,.36),IRON)
	for i in 16:
		var x:=-3.19+i*.411
		_box(r,n,Vector3(x,1.16,-3.10),Vector3(.388,2.38,.118),WOOD[(i*3+2)%WOOD.size()])
	_box(r,n,Vector3(0.,2.34,-3.08),Vector3(6.83,.21,.23),POST)
	_box(r,n,Vector3(0.,.39,-3.01),Vector3(6.83,.095,.15),EDGE)
	for x in [-3.34,.04,3.35]:
		_box(r,n,Vector3(x,1.21,-3.00),Vector3(.23,2.48,.29),POST)
		_timber(r,n,Vector3(x,1.57,-3.),Vector3(x-signf(x+.1)*.55,2.36,-3.),.14,POST)
	# Side shutters and a cut-back strip of the verdigris roof preserve
	# reflected light without ever covering the controls in the game camera.
	for z in [-2.58,-1.89]:
		_box(r,n,Vector3(-3.34,.56,z),Vector3(.15,1.15,.66),POST)
	for i in 5:
		var z:=-2.60+i*.205
		_box(r,n,Vector3(-3.31,1.56,z),Vector3(.096,.74,.15),TRIM).rotation.y=-.23
	_box(r,n,Vector3(-3.31,1.17,-2.20),Vector3(.19,.13,1.15),PATINA)
	_box(r,n,Vector3(-3.31,1.96,-2.20),Vector3(.19,.13,1.15),POST)
	for i in 11:
		_box(r,n,Vector3(-3.08+i*.62,2.49,-3.15),Vector3(.584,.12,.43),TRIM if i%3 else PATINA).rotation.x=.34
	# Low rails copy the apron, with the real east access opening.
	for ox in [-.46,3.28]:
		for z in [1.50,2.66,3.99]:
			_box(r,n,Vector3(ox,.34,z),Vector3(.13,.74,.145),POST)
			_box(r,n,Vector3(ox,.72,z),Vector3(.16,.095,.17),EDGE)
		_box(r,n,Vector3(ox,.55,2.73),Vector3(.14,.11,2.56),POST)
	for i in 8:
		var z:=-.60+i*.50
		_box(r,n,Vector3(3.20,.021,z),Vector3(.082,.014,.42),EDGE)
	# Dark seams are baked into the wood beneath the solid eaves/benches.
	for j in 3:
		_box(r,n,Vector3(-.72,.020,-2.77+j*.20),Vector3(1.70,.015,.11),OLD_WOOD)
	_furnish(r,n)
	_bridge(r)
	_exit(r)

static func _furnish(r,n:Node3D) -> void:
	# Inspection cage, intake filter basket and spare channels on the east wall.
	for i in 4:
		var z:=-2.44+float(i)*.27
		_box(r,n,Vector3(2.89,.43,z),Vector3(.62,.071,.204),WOOD[i])
	_box(r,n,Vector3(2.89,.49,-2.03),Vector3(.62,.12,1.11),IRON)
	for z in [-2.55,-1.53]:
		_box(r,n,Vector3(2.73,.23,z),Vector3(.16,.48,.13),POST)
	for i in 4:
		_box(r,n,Vector3(2.91,.54,-2.42+float(i)*.23),Vector3(.49,.054,.072),EDGE)
	var lantern:=Node3D.new()
	_timber(r,lantern,Vector3(0,.35,0),Vector3(0,.78,0),.052,IRON)
	_box(r,lantern,Vector3.ZERO,Vector3(.25,.36,.25),"#e6a558").material_override=r.w._mat("#e6a558",true)
	for y in [-.21,.21]:
		_box(r,lantern,Vector3(0,y,0),Vector3(.32,.083,.32),IRON)
	for x in [-.145,.145]:
		for z in [-.145,.145]:
			_box(r,lantern,Vector3(x,0,z),Vector3(.036,.40,.036),IRON)
	S.Art.batch(r.w,r.assembly,lantern,"ReedLantern",Vector3(2.80,1.98,1.48))
	_box(r,n,Vector3(2.82,.94,1.48),Vector3(.15,1.87,.15),POST)
	_timber(r,n,Vector3(2.82,1.82,1.48),Vector3(2.94,2.69,1.48),.116,POST)

static func _bridge(r) -> void:
	var node:=Node3D.new()
	var bridge:=L.BRIDGE
	_slats(r,node,bridge.position.x,bridge.end.x,bridge.position.y,bridge.end.y,5)
	for side in [-1,1]:
		var z:float=bridge.get_center().y+side*.554
		for x in [-2.45,-.39]:
			_box(r,node,Vector3(x,.32,z),Vector3(.112,.65,.112),POST)
		_box(r,node,Vector3(-1.42,.51,z),Vector3(2.12,.105,.093),EDGE)
	S.Art.batch(r.w,r.assembly,node,"ReedServiceBridge",Vector3.ZERO)

static func _exit(r) -> void:
	var apron:=Node3D.new()
	_box(r,apron,Vector3.ZERO,Vector3(1.53,.10,.65),POST)
	for i in 6:
		_box(r,apron,Vector3((i-2.5)*.242,.062,0),Vector3(.215,.054,.59),WOOD[i%WOOD.size()])
	for side in [-1,1]:
		_box(r,apron,Vector3(side*.176,.100,0),Vector3(.43,.025,.088),S.PORCELAIN).rotation.y=side*.57
	r.w.register_interaction_mesh("siding_exit",S.Art.batch(r.w,r.assembly,apron,
		"Exit",Vector3(L.EXIT.x,.023,L.EXIT.y+.025)))

static func pedestal(r,n:Node3D,point:Vector3,slot:int) -> void:
	# Cleanout hatch, worm-driven sluice and downstream lever have distinct
	# mounts. They use the existing wordless control silhouettes and hitboxes.
	var p:=Vector3(point.x,.02,point.z)
	if slot==0:
		_box(r,n,p+Vector3(0,.38,0),Vector3(.78,.76,.61),STONE[0])
		_box(r,n,p+Vector3(0,.75,0),Vector3(.95,.14,.72),OLD_WOOD)
		for cy in [.16,.65]:
			_box(r,n,p+Vector3(0,cy,.327),Vector3(.79,.055,.11),IRON)
	elif slot==1:
		_box(r,n,p+Vector3(0,.12,0),Vector3(.82,.24,.70),STONE[4])
		r.w._cyl(n,p+Vector3(0,.456,0),.238,.69,IRON,9)
		_box(r,n,p+Vector3(0,.81,0),Vector3(.73,.15,.65),TRIM)
		_timber(r,n,p+Vector3(-.37,.64,0),Vector3(-1.36,.63,0),.131,IRON)
	else:
		for x in [-.29,.29]:
			_box(r,n,p+Vector3(x,.40,0),Vector3(.14,.80,.54),POST)
		_box(r,n,p+Vector3(0,.80,0),Vector3(.81,.17,.63),TRIM)
		_timber(r,n,p+Vector3(-.38,.43,0),Vector3(-2.10,.42,0),.076,IRON)

static func wheel(r,n:Node3D,device:Node3D) -> void:
	device.name="ReedPaddlewheel"
	device.position=Vector3(L.CHANNEL_X,.22,2.65)
	var wheel_parts:=Node3D.new()
	for dz in [-.30,.30]:
		r.w._torus(wheel_parts,Vector3(0,0,dz),.89,.99,OLD_WOOD)
		(wheel_parts.get_child(-1) as Node3D).rotation.x=PI*.5
		for i in 4:
			_box(r,wheel_parts,Vector3(0,0,dz),Vector3(1.87,.091,.102),POST).rotation.z=i*PI/4.
	for i in 14:
		var a:=TAU*float(i)/14.
		_box(r,wheel_parts,Vector3(cos(a)*.976,sin(a)*.976,0),Vector3(.216,.084,.815),WOOD[i%WOOD.size()]).rotation.z=a+.214
	S.Art.batch(r.w,device,wheel_parts,"PaddlewheelTimbers",Vector3.ZERO)
	r.w._cyl(n,Vector3(L.CHANNEL_X,.22,2.60),.145,1.29,IRON,10).rotation.x=PI*.5

func mount(r) -> void:
	surface=MeshInstance3D.new()
	surface.name="ReedSurface"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.58,7.05)
	surface.mesh=plane
	surface.position=Vector3(L.CHANNEL_X,-.285,.56)
	sheen=ShaderMaterial.new()
	sheen.shader=WATER
	sheen.set_shader_parameter("running",false)
	sheen.set_shader_parameter("shift",0.)
	surface.material_override=sheen
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.assembly.add_child(surface)
	foam=MultiMeshInstance3D.new()
	foam.name="ReedFoam"
	var splashes:=MultiMesh.new()
	splashes.transform_format=MultiMesh.TRANSFORM_3D
	var shape:=SphereMesh.new()
	shape.height=.076
	shape.radius=.046
	shape.radial_segments=6
	shape.rings=2
	splashes.mesh=shape
	splashes.instance_count=COUNT
	foam.multimesh=splashes
	foam.material_override=r.w._mat("#c3decf",true)
	foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.custom_aabb=AABB(Vector3(L.CHANNEL_X-.83,-.31,2.75),Vector3(1.66,.35,1.2))
	r.assembly.add_child(foam)
	foam.hide()

func advance(active:bool,reduced:bool,dt:float) -> void:
	if active!=moved:
		sheen.set_shader_parameter("running",active)
		moved=active
	foam.visible=active
	if not active:
		return
	if not reduced:
		phase=fposmod(phase+dt*.52,1.)
	sheen.set_shader_parameter("shift",phase)
	for j in COUNT:
		var p:=fposmod(phase+float(j)/float(COUNT),1.)
		var x:float=(float(j%6)-2.5)*.249+sin(p*TAU+float(j))*.04
		var pos:=Vector3(L.CHANNEL_X+x,-.252+sin(p*PI)*.084,2.87+p*.71)
		var scale:=Vector3(1.8,.25,1.1)*(.35+sin(p*PI)*.72)
		foam.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(scale),pos))
