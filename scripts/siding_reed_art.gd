extends RefCounted

const S := preload("res://scripts/siding.gd")
const BED := "#273638"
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

static func deck(r,n:Node3D) -> void:
	# Stone flags rather than boards; the wide apron stays at the same
	# walkable height and the channel begins behind the control consoles.
	_box(r,n,Vector3(0,-.18,2.35),Vector3(5.83,.34,3.78),BED)
	for row in 6:
		for col in 7:
			var x:float=(col-3)*.814
			var z:float=.77+row*.585
			_box(r,n,Vector3(x,.014,z),Vector3(.791,.048,.563),STONE[(row*3+col)%STONE.size()])
			if (col in [0,6] or row==0) and (row+col)%3!=0:
				_box(r,n,Vector3(x+.17,.041,z-.17),Vector3(.34,.012,.115),LICHEN).rotation.y=.11*float(row-col)
	_box(r,n,Vector3(0,-.20,-1.69),Vector3(8.67,.37,4.71),BED)
	for side in [-1,1]:
		for row in 6:
			var z:float=-3.63+row*.65
			for i in 3:
				var x:float=side*(1.60+i*.76)
				_box(r,n,Vector3(x,.018,z),Vector3(.73,.064,.62),STONE[(row+i*2+side+1)%STONE.size()])
			# A wet toe and two running bonds along the flowing channel.
			for course in 2:
				var offset:float=course*.28-.13
				_box(r,n,Vector3(side*1.11,.15+course*.21,z+offset),Vector3(.34,.204,.637),STONE[(row+course+side+1)%STONE.size()])
			_box(r,n,Vector3(side*1.11,.41,z+.04),Vector3(.37,.09,.63),LIME)
			if row%2==0:
				_box(r,n,Vector3(side*1.03,.069,z+.17),Vector3(.15,.019,.42),LICHEN)
		for i in 6:
			_box(r,n,Vector3(side*3.80,.24,-3.6+i*.72),Vector3(.35,.47,.70),STONE[(i+side+1)%STONE.size()])
		_box(r,n,Vector3(side*3.80,.52,-1.82),Vector3(.43,.11,4.35),LIME)
		for course in 3:
			for i in 4:
				_box(r,n,Vector3(side*(1.52+i*.62),.19+.35*course,-3.85+.037*(i%2)),
					Vector3(.60,.34,.40),STONE[(course*2+i+side+1)%STONE.size()])
	# An open Roman arch at the surveyed intake, not a workshop wall.
	_box(r,n,Vector3(0,.70,-4.10),Vector3(2.30,1.34,.18),BED)
	for i in 9:
		var a:=PI*float(i)/8.
		var block:=_box(r,n,Vector3(cos(a)*1.14,.97+sin(a)*1.14,-3.82),
			Vector3(.387,.33 if i!=4 else .41,.65),LIME if i%2==0 else STONE[i%STONE.size()])
		block.rotation.z=a-PI*.5
	# A downstream stone sill and runoff lip now frame the existing gates.
	_box(r,n,Vector3(0,.068,-.25),Vector3(2.45,.16,.29),STONE[3])
	for i in 7:
		_box(r,n,Vector3((i-3)*.29,.163,-.222),Vector3(.18,.031,.13),LIME if i%2==0 else STONE[1])

func mount(r) -> void:
	surface=MeshInstance3D.new()
	surface.name="ReedSurface"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.88,3.44)
	surface.mesh=plane
	surface.position=Vector3(0,.072,-2.06)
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
	foam.custom_aabb=AABB(Vector3(-1.,.04,-.99),Vector3(2.,.32,1.02))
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
		var pos:=Vector3(x,.093+sin(p*PI)*.084,-.81+p*.63)
		var scale:=Vector3(1.8,.25,1.1)*(.35+sin(p*PI)*.72)
		foam.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(scale),pos))
