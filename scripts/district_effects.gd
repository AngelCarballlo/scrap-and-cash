extends RefCounted

const Rows := preload("res://scripts/industrial_rows.gd")
const MOUTH := Vector3(-63,.91,6.84)
var coil: Node3D
var outlet: Node3D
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
	var station: Vector2 = Rows.CENTERS[1]
	coil = w.art.pivot(w.stage,"TeslaDischarge",Vector3(station.x,7.1,station.y))
	var mesh := MeshInstance3D.new()
	mesh.mesh = bolt
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coil.add_child(mesh)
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
	stream.free()
	outlet.add_child(flow)
	var drops := particles(outlet,Vector3.ZERO,"#b5bd49",Vector3(.07,.14,.07),3.,36)
	drops.direction = Vector3.BACK
	drops.spread = 14
	drops.initial_velocity_min = 2.
	drops.lifetime = .61
	spray.append(drops)
	spray.append(particles(outlet,fall(1.),"#cad574",Vector3(.1,.09,.1),2.6,28))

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
	bolt.surface_end()

func sync(camera:Camera3D,time:float,reduced:bool):
	var near_coil := camera.global_position.distance_squared_to(coil.global_position)<42.*42.
	var near_water := camera.global_position.distance_squared_to(outlet.global_position)<42.*42.
	var tick := int(time*12)
	coil.visible = near_coil and not reduced and tick%29<13
	if coil.visible and last_tick!=tick:
		discharge()
		last_tick=tick
	for p in sparks:
		p.emitting = coil.visible
	for p in spray:
		p.emitting = near_water and not reduced
