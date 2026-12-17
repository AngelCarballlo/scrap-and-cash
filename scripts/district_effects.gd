extends RefCounted

const Rows := preload("res://scripts/industrial_rows.gd")
const MOUTH := Vector3(-63,.91,6.84)
var coil: Node3D
var outlet: Node3D
var surf: Node3D
var breakers: Array[CPUParticles3D] = []
var flash := OmniLight3D.new()
var stream_material := ShaderMaterial.new()
var tesla := preload("res://scripts/tesla_station.gd").new()
var bolt := tesla.bolt
var sparks: Array[CPUParticles3D] = []
var spray: Array[CPUParticles3D] = []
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
	preload("res://scripts/shipwreck.gd").add_breakers(surf,breakers)
	tesla.house = w.stage.get_node(Rows.NAMES[1])
	var station: Vector2 = Rows.CENTERS[1]
	coil = w.art.pivot(w.stage,"TeslaDischarge",Vector3(station.x,tesla.HEIGHT,station.y))
	var mesh := MeshInstance3D.new()
	mesh.mesh = bolt
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coil.add_child(mesh)
	coil.add_child(flash)
	flash.position = Vector3(0,-.75,.56)
	flash.light_color = Color("#58bcff")
	flash.omni_range = 5.8
	flash.shadow_enabled = false
	for side in [-1,1]:
		var p := particles(coil,Vector3(side*tesla.TIP,0,0),"#b9ffff",Vector3(.032,.16,.032),4.1,13)
		p.direction = Vector3(-side,.35,0)
		p.particle_flag_align_y = true
		sparks.append(p)
	outlet = w.art.pivot(w.stage,"Effluent",MOUTH)
	preload("res://scripts/pump_wharf.gd").discharge(self)

func sync(camera:Camera3D,time:float,reduced:bool,yard=null):
	if yard!=null:
		tesla.reveal(yard)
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
	coil.visible = near_coil and not reduced and tick%29<(4 if yard!=null and yard.station_open(yard.Siding.GRID) else 13)
	if coil.visible and last_tick!=tick:
		flash.light_energy = 1.25+.51*sin(time*13.)
		tesla.redraw(camera.global_position-coil.global_position)
		last_tick=tick
	for p in sparks:
		p.emitting = coil.visible
	for p in spray:
		p.visible = near_water and not reduced
		p.emitting = p.visible
