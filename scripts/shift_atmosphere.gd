extends Node3D
## District weather and light for Scrappyard's GL Compatibility renderer.
## Presentation only: does not alter collisions, camera, shadows, time, or save data.

const SKY := [Color("#8da2b5"),Color("#7fa8b3"),Color("#77a3b3"),Color("#b19492"),Color("#9b7f96")]
const FILL := [Color("#b4c6e7"),Color("#b0ccea"),Color("#a4caff"),Color("#b7c1e2"),Color("#a8a9d2")]
const SUN := [Color("#ffcb9d"),Color("#ffe3b6"),Color("#ffe2b4"),Color("#ffc48b"),Color("#f5ad9b")]
const DIRECT := [.76,.95,.97,.82,.59]
const AMBIENT := [.49,.49,.50,.47,.44]
const NIGHT_SKY := Color("#405574")
const NIGHT_FILL := Color("#7799dc")
const NIGHT_SUN := Color("#91b9fa")
const Road := preload("res://scripts/road.gd")
const PATCH := Vector2(23.,17.)
const MIST_COLOR := Color("#a0bfca")
const MAP_RAIN := 1 # Vertedero and its coastal waterways.
const MAP_FOG := 3  # Shipwreck bay.
const MAP_SNOW := 4
const DRY := -1
const RAIN_COUNT := 66
const SNOW_COUNT := 54
const FAST_RAIN_COUNT := 28
const FAST_SNOW_COUNT := 24

var environment: Environment
var star: DirectionalLight3D
var weather_mesh: MultiMeshInstance3D
var particles: MultiMesh
var weather_material: ShaderMaterial
var seeds := PackedVector4Array()
var landings := PackedVector3Array()
var weather_kind := DRY
var weather_weight := 0.
var cloud_cover := 0.
var front := DRY
var mist_weight := 0.
var weather_time := 0.
var did_sync := false
var terrain: Dictionary[int, ShaderMaterial] = {}
var coating := {MAP_RAIN:0.,MAP_SNOW:0.}
var applied_fog := false
var previous_fog_enabled := false
var previous_fog := Vector4.ZERO
var previous_fog_tint := Color.WHITE
var previous_fog_mode := Environment.FOG_MODE_EXPONENTIAL
var previous_fog_sky := 0.

func bind(env: Environment,sun: DirectionalLight3D) -> void:
	environment = env
	star = sun
	previous_fog_enabled = env.fog_enabled
	previous_fog_mode = env.fog_mode
	previous_fog_tint = env.fog_light_color
	previous_fog_sky = env.fog_sky_affect
	previous_fog = Vector4(env.fog_density,env.fog_light_energy,env.fog_depth_begin,env.fog_depth_end)

func bind_ground(district:int,material:ShaderMaterial) -> void:
	if district in coating:
		terrain[district] = material
		material.set_shader_parameter("coating",0.)

func _ground_weather(district:int,step:float) -> void:
	for id in terrain:
		var amount := move_toward(coating[id],1. if district==id else 0.,step)
		if amount!=coating[id]:
			coating[id] = amount
			terrain[id].set_shader_parameter("coating",smoothstep(0.,1.,amount))

## Use on room/cinematic early returns. Existing scene lighting belongs to caller.
func suspend() -> void:
	# A room owns the lights until the cut back to the exterior. Do not
	# interpolate from interior amber or the room background on that frame.
	did_sync = false
	_clear_weather()

func _clear_weather() -> void:
	_ground_weather(DRY,1.)
	weather_kind = DRY
	weather_weight = 0.
	cloud_cover = 0.
	mist_weight = 0.
	if is_instance_valid(weather_mesh):
		weather_mesh.hide()
	_restore_fog()

func _restore_fog() -> void:
	if not applied_fog or not environment:
		return
	environment.fog_enabled = previous_fog_enabled
	environment.fog_mode = previous_fog_mode
	environment.fog_light_color = previous_fog_tint
	environment.fog_sky_affect = previous_fog_sky
	environment.fog_density = previous_fog.x
	environment.fog_light_energy = previous_fog.y
	environment.fog_depth_begin = previous_fog.z
	environment.fog_depth_end = previous_fog.w
	applied_fog = false

## Progress accepts normalized values from simulation. Camera only anchors the bounded draw pass.
func sync(dt: float,day_progress: float,is_night: bool,night_progress: float,biome_index: int,camera: Camera3D,reduced: bool,fast_render: bool,preserve_scene := false) -> void:
	if not environment or not is_instance_valid(star):
		return
	if preserve_scene:
		suspend()
		return
	var step := clampf(dt,0.,.10) if is_finite(dt) else 0.
	var cycle := clampf(day_progress,0.,1.) if is_finite(day_progress) else 0.
	var night := clampf(night_progress,0.,1.) if is_finite(night_progress) else 0.
	var storm := biome_index in [MAP_RAIN,MAP_FOG,MAP_SNOW] and not is_night
	if storm:
		front = biome_index
	var target := 1. if storm else 0.
	cloud_cover = move_toward(cloud_cover,target,step*1.35) if did_sync else target
	if not is_night:
		_ground_weather(biome_index,.61*step if did_sync else 1.)
	_light(step,cycle,is_night,night)
	if is_night:
		# Keep the raid, silhouettes and ground warnings clean under the overhead camera.
		_clear_weather()
		return
	_bay_mist(step,biome_index==MAP_FOG,fast_render)
	_weather(step,biome_index,camera,reduced,fast_render)

# Start from the last warm light, reach moonlight before the play clock closes.
static func nightfall(progress: float) -> float:
	return smoothstep(.88,.992,progress)

func _light(dt: float,progress: float,is_night: bool,night: float) -> void:
	var index := mini(3,floori(progress*4.))
	var f := smoothstep(0.,1.,progress*4.-index)
	var sky: Color = SKY[index].lerp(SKY[index+1],f)
	var fill: Color = FILL[index].lerp(FILL[index+1],f)
	var sun: Color = SUN[index].lerp(SUN[index+1],f)
	var direct := lerpf(DIRECT[index],DIRECT[index+1],f)
	var ambient := lerpf(AMBIENT[index],AMBIENT[index+1],f)
	if not is_night and cloud_cover>.001:
		# Desaturate direct light in the west, keep the low sun in the bay,
		# and give iron and frost a colder, sharper edge on the high pass.
		var shade := smoothstep(0.,1.,cloud_cover)
		match front:
			MAP_RAIN:
				sky = sky.lerp(Color("#5e849b"),shade*.81)
				fill = fill.lerp(Color("#a2d4ef"),shade*.71)
				sun = sun.lerp(Color("#b4d7ee"),shade*.73)
				direct *= 1.-shade*.33
				ambient += shade*.049
			MAP_FOG:
				sky = sky.lerp(MIST_COLOR,shade*.69)
				fill = fill.lerp(Color("#bdd3d8"),shade*.62)
				sun = sun.lerp(Color("#ffdfbd"),shade*.45)
				direct *= 1.-shade*.29
				ambient += shade*.058
			MAP_SNOW:
				sky = sky.lerp(Color("#a4bfe4"),shade*.77)
				fill = fill.lerp(Color("#b4c9fa"),shade*.84)
				sun = sun.lerp(Color("#deedff"),shade*.78)
				direct *= 1.-shade*.14
				ambient += shade*.063
	var dusk := 1. if is_night else nightfall(progress)
	var blue := .87+.13*smoothstep(0.,.18,night) if is_night else .87
	sky = sky.lerp(SKY[4].lerp(NIGHT_SKY,blue),dusk)
	fill = fill.lerp(FILL[4].lerp(NIGHT_FILL,blue),dusk)
	sun = sun.lerp(SUN[4].lerp(NIGHT_SUN,blue),dusk)
	# Enter clear moonlight, then let the existing raid lighting settle in.
	var settled := smoothstep(0.,.12,night) if is_night else 0.
	direct = lerpf(direct,lerpf(.25,.34,settled),dusk)
	ambient = lerpf(ambient,lerpf(.34,.43,settled),dusk)
	var blend := 1.-exp(-dt*3.4) if did_sync else 1.
	did_sync = true
	environment.background_color = environment.background_color.lerp(sky,blend)
	environment.ambient_light_color = environment.ambient_light_color.lerp(fill,blend)
	environment.ambient_light_energy = lerpf(environment.ambient_light_energy,ambient,blend)
	star.light_color = star.light_color.lerp(sun,blend)
	star.light_energy = lerpf(star.light_energy,direct,blend)

func _bay_mist(dt: float,inside: bool,fast_render: bool) -> void:
	mist_weight = move_toward(mist_weight,1. if inside else 0.,dt*1.15)
	if mist_weight<=.001:
		_restore_fog()
		return
	# Distance instead of a uniform veil. The follow camera sees the
	# worker at 15.6 m, the first headlands at about 25 m.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 15.8
	environment.fog_depth_end = 29.
	environment.fog_light_color = MIST_COLOR.lerp(environment.background_color,.24)
	environment.fog_light_energy = .91
	environment.fog_sky_affect = .18
	environment.fog_density = (.47 if fast_render else .57)*smoothstep(0.,1.,mist_weight)
	applied_fog = true

func _create_particles() -> void:
	weather_material = ShaderMaterial.new()
	weather_material.shader = preload("res://assets/parts/sleet.gdshader")
	var quad := QuadMesh.new()
	quad.material = weather_material
	particles = MultiMesh.new()
	particles.transform_format = MultiMesh.TRANSFORM_3D
	particles.mesh = quad
	particles.use_custom_data = true
	particles.custom_aabb = AABB(Vector3(-16.,-1.,-12.), Vector3(32.,8.,24.))
	particles.instance_count = RAIN_COUNT
	particles.visible_instance_count = 0
	weather_mesh = MultiMeshInstance3D.new()
	weather_mesh.name = "CourtWeather"
	weather_mesh.multimesh = particles
	weather_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(weather_mesh)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70583
	for i in RAIN_COUNT:
		seeds.append(Vector4(rng.randf()*PATCH.x,rng.randf()*PATCH.y,rng.randf(),rng.randf()))
		landings.append(Vector3.INF)

func _weather(dt: float,biome: int,cam: Camera3D,reduced: bool,fast_render: bool) -> void:
	var requested := biome if biome in [MAP_RAIN,MAP_SNOW] and not reduced and is_instance_valid(cam) else DRY
	if reduced or not is_instance_valid(cam):
		weather_kind = DRY
		weather_weight = 0.
		if is_instance_valid(weather_mesh):
			weather_mesh.hide()
		return
	if requested!=weather_kind or requested==DRY:
		weather_weight = move_toward(weather_weight,0.,dt*2.7)
		if weather_weight<=.001:
			weather_kind = requested
	else:
		weather_weight = move_toward(weather_weight,1.,dt*1.9)
	if weather_kind==DRY or weather_weight<=.002:
		if is_instance_valid(weather_mesh):
			weather_mesh.hide()
		return
	if not is_instance_valid(weather_mesh):
		_create_particles()
	weather_mesh.show()
	weather_time += dt
	weather_time = fposmod(weather_time,16384.)
	var snowy := weather_kind==MAP_SNOW
	particles.visible_instance_count = FAST_SNOW_COUNT if fast_render and snowy else (FAST_RAIN_COUNT if fast_render else (SNOW_COUNT if snowy else RAIN_COUNT))
	weather_material.set_shader_parameter("snow",snowy)
	weather_material.set_shader_parameter("gust_time",weather_time)
	weather_material.set_shader_parameter("intensity",smoothstep(0.,1.,weather_weight))
	# Center the small effect on the actual visible patch of ground, not the lens.
	# Clamp for low third-person cameras so nothing spawns out at the horizon.
	var view := -cam.global_basis.z
	var target := (cam.global_position.y-.15)/maxf(.22,-view.y)
	var focus := to_local(cam.global_position+view*clampf(target,1.,21.))
	focus.y = 0.
	weather_mesh.position = focus
	var center := Vector2(focus.x,focus.z)
	for i in particles.visible_instance_count:
		var sample := seeds[i]
		var age := sample.z+weather_time*(.19 if snowy else 1.04)*(.82+sample.w*.42)
		# Index the next landing on the world lattice, never on the lens.
		# Fold only invisible edge slots. Re-sample land/sea on birth or wrap.
		var spot := Vector2(sample.x,sample.y)+floorf(age)*Vector2(9.17,7.61)
		spot += (center-spot).snapped(PATCH)
		var anchor := landings[i]
		if anchor.x!=spot.x or anchor.z!=spot.y:
			anchor = Vector3(spot.x,-.55 if Road.region(spot)<0 else .034,spot.y)
			landings[i] = anchor
		var margin := PATCH*.5-(spot-center).abs()
		var fade := smoothstep(0.,2.05,minf(margin.x,margin.y))
		particles.set_instance_transform(i,Transform3D(Basis.IDENTITY,anchor-focus))
		particles.set_instance_custom_data(i,Color(age-floorf(age),sample.w,sample.z,fade))
