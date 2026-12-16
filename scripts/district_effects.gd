extends RefCounted

const Rows := preload("res://scripts/industrial_rows.gd")
const MOUTH := Vector3(-63,.91,6.84)
var coil: Node3D
var outlet: Node3D
var surf: Node3D
var breakers: Array[CPUParticles3D] = []
var flash := OmniLight3D.new()
var stream_material := ShaderMaterial.new()
var bolt := ImmediateMesh.new()
var arc_material := StandardMaterial3D.new()
var sparks: Array[CPUParticles3D] = []
var spray: Array[CPUParticles3D] = []
var rng := RandomNumberGenerator.new()
var last_tick := -1

func particles(parent: Node3D, at: Vector3, color: String, size: Vector3, speed: float, count: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shape.material = mat
	p.mesh = shape
	p.amount = count
	p.lifetime = .45
	p.direction = Vector3.UP
	p.spread = 68
	p.initial_velocity_min = speed*.48
	p.initial_velocity_max = speed
	p.gravity = Vector3.DOWN*10
	p.scale_amount_min = .42
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.position = at
	return p

func build(w):
	var wreck := preload("res://scripts/archipelago.gd").WRECK.get_center()
	surf = w.art.pivot(w.stage,"HullBreakers",Vector3(wreck.x,-.64,wreck.y))
	# Positions follow the exposed port rail and the narrower starboard bow.
	for point in [Vector3(-2.6,0,-1.62),Vector3(.4,0,-1.77),Vector3(3.4,0,-1.41),Vector3(4.5,0,1.02)]:
		var jet := particles(surf,point,"#dcfff6",Vector3(.075,.17,.075),5.4,30)
		jet.direction = Vector3(.14,1.,signf(point.z)*.46)
		jet.spread = 32
		jet.gravity = Vector3.DOWN*13
		jet.lifetime = .79
		jet.explosiveness = .62
		jet.particle_flag_align_y = true
		jet.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		jet.emission_box_extents = Vector3(.52,.01,.09)
		breakers.append(jet)
	var station: Vector2 = Rows.CENTERS[1]
	coil = w.art.pivot(w.stage,"TeslaDischarge",Vector3(station.x,7.1,station.y))
	var mesh := MeshInstance3D.new()
	mesh.mesh = bolt
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coil.add_child(mesh)
	coil.add_child(flash)
	flash.position = Vector3.DOWN*1.1
	flash.light_color = Color("#58bcff")
	flash.omni_range = 5.8
	flash.shadow_enabled = false
	arc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc_material.vertex_color_use_as_albedo = true
	arc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	rng.seed = 6301
	for side in [-1,1]:
		var p := particles(coil,Vector3(side*1.72,.05,0),"#abf7ff",Vector3(.04,.18,.04),4.3,18)
		p.direction = Vector3(-side,.35,0)
		p.particle_flag_align_y = true
		sparks.append(p)
	outlet = w.art.pivot(w.stage,"Effluent",MOUTH)
	# A curved continuous stream remains visible even with particles disabled.
	var stream := Node3D.new()
	for i in 12:
		var a := fall(i/12.)
		var b := fall((i+1)/12.)
		var segment = w._cyl(stream,(a+b)*.5,.29-.009*i,a.distance_to(b)+.065,"#75812e" if i%3 else "#889538",10)
		segment.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	var flow := MeshInstance3D.new()
	flow.mesh = w.batches.bake(stream)
	stream_material.shader = preload("res://assets/parts/effluent.gdshader")
	flow.material_override = stream_material
	stream.free()
	outlet.add_child(flow)
	var drops := particles(outlet,Vector3.ZERO,"#b5bd49",Vector3(.07,.14,.07),3.,36)
	drops.direction = Vector3.BACK
	drops.spread = 14
	drops.initial_velocity_min = 2.
	drops.lifetime = .61
	spray.append(drops)
	var impact := particles(outlet,fall(1.),"#d6df82",Vector3(.084,.16,.084),3.7,44)
	impact.particle_flag_align_y = true
	impact.direction = Vector3(0,1,.43)
	impact.lifetime = .67
	spray.append(impact)
	var froth := particles(outlet,fall(1.)+Vector3.UP*.045,"#aeb846",Vector3(.15,.06,.15),1.6,24)
	froth.spread = 86
	froth.gravity = Vector3.DOWN*2.7
	spray.append(froth)

func fall(t:float) -> Vector3:
	return Vector3(0,-1.56*t*t,1.34*t)

func stroke(a:Vector3,b:Vector3,width:float,tint:Color):
	var offset := (b-a).cross(Vector3.BACK).normalized()*width
	bolt.surface_set_color(tint)
	for v in [a-offset,a+offset,b+offset,a-offset,b+offset,b-offset]:
		bolt.surface_add_vertex(v)

func discharge():
	bolt.clear_surfaces()
	bolt.surface_begin(Mesh.PRIMITIVE_TRIANGLES,arc_material)
	var a := Vector3(-1.72,0,0)
	for j in range(1,15):
		var t := j/14.
		var b := Vector3(3.44*t-1.72,sin(PI*t)*(.66+rng.randf_range(-.41,.41)),rng.randf_range(-.21,.21))
		stroke(a,b,.055,Color("#4397ff"))
		stroke(a+Vector3.BACK*.015,b+Vector3.BACK*.015,.021,Color("#e2ffff"))
		if j in [4,9]:
			var fork := b+Vector3(.24,-.43,.22)
			stroke(b,fork,.024,Color("#83dcff"))
			stroke(fork,fork+Vector3(-.14,-.27,.1),.012,Color("#ceffff"))
		a=b
	# A second path jumps from one crown down to the transformer bank.
	var side := -1. if rng.randf()<.5 else 1.
	a = Vector3(side*2.19,-.21,.66)
	for j in range(1,11):
		var t := j*.1
		var b := Vector3(side*lerpf(2.19,.8,t),-.21-2.95*t,.74)
		if j<10:
			b.x += rng.randf_range(-.32,.32)
			b.z += rng.randf_range(-.22,.22)
		stroke(a,b,.033,Color("#88e8ff"))
		a=b
	bolt.surface_end()

func sync(camera:Camera3D,time:float,reduced:bool):
	var near_coil := camera.global_position.distance_squared_to(coil.global_position)<42.*42.
	var near_water := camera.global_position.distance_squared_to(outlet.global_position)<42.*42.
	var near_hull := camera.global_position.distance_squared_to(surf.global_position)<42.*42.
	var active := near_hull and not reduced
	# Match the travelling crest in tide.gdshader.
	for jet in breakers:
		jet.emitting = active and sin(time*2.35-jet.position.x*.83)>.76
		jet.visible = active
	if near_water:
		stream_material.set_shader_parameter("flow_time",0. if reduced else time)
	var tick := int(time*12)
	coil.visible = near_coil and not reduced and tick%29<13
	if coil.visible and last_tick!=tick:
		flash.light_energy = .84+.44*sin(time*13.)
		discharge()
		last_tick=tick
	for p in sparks:
		p.emitting = coil.visible
	for p in spray:
		p.visible = near_water and not reduced
		p.emitting = p.visible
