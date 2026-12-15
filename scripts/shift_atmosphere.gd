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
const MIST_COLOR := Color("#aabec3")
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
var weather_material: StandardMaterial3D
var seeds: PackedVector3Array = []
var weather_kind := DRY
var weather_weight := 0.
var cloud_cover := 0.
var mist_weight := 0.
var weather_time := 0.
var did_sync := false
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

## Use on room/cinematic early returns. Existing scene lighting belongs to caller.
func suspend() -> void:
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
	cloud_cover = move_toward(cloud_cover,1. if storm else 0.,step*1.35)
	_light(step,cycle,is_night,night)
	if is_night:
		# Keep the raid, silhouettes and ground warnings clean under the overhead camera.
		suspend()
		return
	_bay_mist(step,biome_index==MAP_FOG,fast_render)
	_weather(step,biome_index,camera,reduced,fast_render)

func _light(dt: float,progress: float,is_night: bool,night: float) -> void:
	var index := mini(3,floori(progress*4.))
	var f := smoothstep(0.,1.,progress*4.-index)
	var sky: Color = SKY[index].lerp(SKY[index+1],f)
	var fill: Color = FILL[index].lerp(FILL[index+1],f)
	var sun: Color = SUN[index].lerp(SUN[index+1],f)
	var direct := lerpf(DIRECT[index],DIRECT[index+1],f)
	var ambient := lerpf(AMBIENT[index],AMBIENT[index+1],f)
	if is_night:
		# Start each raid already blue/legible; horizon cools a little more afterwards.
		var blue := .87+.13*smoothstep(0.,.18,night)
		sky = SKY[4].lerp(NIGHT_SKY,blue)
		fill = FILL[4].lerp(NIGHT_FILL,blue)
		sun = SUN[4].lerp(NIGHT_SUN,blue)
		direct = lerpf(.43,.34,blue)
		ambient = lerpf(.46,.43,blue)
	elif cloud_cover>.001:
		sun = sun.lerp(Color("#e1e4e6"),cloud_cover*.45)
		sky = sky.lerp(Color("#94a7ba"),cloud_cover*.46)
		fill = fill.lerp(Color("#c0d0e7"),cloud_cover*.35)
		direct *= 1.-cloud_cover*.21
		ambient += cloud_cover*.036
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
	# Compatibility's ordinary depth fog, not Forward+ volumetrics. At a 12–17m
	# yard camera, depth underfoot stays nearly clear; water/headlands soften first.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_light_color = MIST_COLOR
	environment.fog_light_energy = .83
	environment.fog_sky_affect = .18
	environment.fog_density = (.013 if fast_render else .017)*mist_weight
	applied_fog = true

func _create_particles() -> void:
	weather_material = StandardMaterial3D.new()
	weather_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	weather_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	weather_material.albedo_color = Color(.72,.86,1.,.28)
	var voxel := BoxMesh.new()
	voxel.size = Vector3.ONE
	voxel.material = weather_material
	particles = MultiMesh.new()
	particles.transform_format = MultiMesh.TRANSFORM_3D
	particles.mesh = voxel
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
		seeds.append(Vector3(rng.randf_range(-11.,11.),rng.randf_range(0.,4.7),rng.randf_range(-8.,8.)))

func _weather(dt: float,biome: int,cam: Camera3D,reduced: bool,fast_render: bool) -> void:
	var requested := biome if biome in [MAP_RAIN,MAP_SNOW] and not reduced and is_instance_valid(cam) else DRY
	if reduced or not is_instance_valid(cam):
		weather_kind = DRY
		weather_weight = 0.
		if is_instance_valid(weather_mesh):
			weather_mesh.hide()
		return
	if requested!=weather_kind:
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
	var alpha := (.59 if snowy else .33)*weather_weight
	weather_material.albedo_color = Color(.92,.97,1.,alpha) if snowy else Color(.72,.86,1.,alpha)
	# Center the small effect on the actual visible patch of ground, not the lens.
	# Clamp for low third-person cameras so nothing spawns out at the horizon.
	var view := -cam.global_basis.z
	var target := (cam.global_position.y-.15)/maxf(.22,-view.y)
	var focus := to_local(cam.global_position+view*clampf(target,1.,21.))
	focus.y = 0.
	weather_mesh.position = focus
	var span := 4.7
	var ground_speed := 1.06 if snowy else 6.7
	var dims := Vector3(.075,.070,.075) if snowy else Vector3(.021,.66,.024)
	var axis := Basis(Vector3.BACK,-.22 if snowy else -.16)*Basis.from_scale(dims)
	for i in particles.visible_instance_count:
		var seed := seeds[i]
		var speed := ground_speed*(.72+fposmod(seed.y,.42))
		var y := fposmod(seed.y-weather_time*speed,span)+.22
		var sway := sin(weather_time*.72+float(i))*1.28 if snowy else weather_time*1.39
		var downwind := weather_time*.29 if snowy else weather_time*.72
		var x := fposmod(seed.x+sway-focus.x+11.,22.)-11.
		var z := fposmod(seed.z+downwind-focus.z+8.,16.)-8.
		particles.set_instance_transform(i,Transform3D(axis,Vector3(x,y,z)))
