extends SceneTree
const Atmosphere := preload("res://scripts/shift_atmosphere.gd")
func _initialize():
	exercise.call_deferred()
func exercise() -> void:
	var model := Atmosphere.new()
	root.add_child(model)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0,12,10)
	cam.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-48,-35,-8)
	sun.shadow_enabled = true
	var initial := sun.rotation
	var env := Environment.new()
	model.bind(env,sun)
	model.sync(1./60.,0.,false,0.,0,cam,false,false)
	var dawn := env.background_color
	for j in 160:
		model.sync(1./60.,.5,false,0.,0,cam,false,false)
	assert(absf(dawn.r-env.background_color.r)>.06)
	assert(sun.light_energy>.94)
	for j in 170:
		model.sync(1./60.,.88,false,0.,0,cam,false,false)
	assert(sun.light_energy<.72 and env.background_color.r>dawn.r)
	for j in 160:
		model.sync(1./60.,1.,false,0.,0,cam,false,false)
	var last_day := env.background_color
	assert(last_day.b>last_day.r+.11 and sun.light_energy<.32)
	model.sync(1./60.,1.,true,0.,0,cam,false,false)
	assert(absf(last_day.r-env.background_color.r)<.004 and absf(last_day.b-env.background_color.b)<.004)
	for j in 180:
		model.sync(1./60.,0.,true,.5,4,cam,false,false)
	assert(sun.light_energy>.30 and sun.light_energy<.37)
	assert(env.ambient_light_energy>.36 and not env.fog_enabled and not is_instance_valid(model.weather_mesh))
	assert(initial.is_equal_approx(sun.rotation) and sun.shadow_enabled)
	for j in 80:
		model.sync(1./60.,.5,false,0.,1,cam,false,false)
	assert(model.particles and model.particles.visible_instance_count==66 and model.weather_mesh.visible)
	assert(model.weather_mesh.position.distance_to(Vector3.ZERO)<2.)
	model.sync(1./60.,.5,false,0.,1,cam,false,true)
	assert(model.particles.visible_instance_count==28)
	model.sync(1./60.,.5,false,0.,1,cam,true,false)
	assert(not model.weather_mesh.visible)
	for j in 75:
		model.sync(1./60.,.5,false,0.,3,cam,false,false)
	assert(env.fog_enabled and env.fog_density>.015 and not model.weather_mesh.visible)
	var preserve := Color("#afaa97")
	env.background_color = preserve
	model.sync(1./60.,.5,false,0.,3,cam,false,false,true)
	assert(not env.fog_enabled and env.background_color==preserve)
	for j in 75:
		model.sync(1./60.,.5,false,0.,4,cam,false,false)
	assert(model.weather_mesh.visible and model.particles.visible_instance_count==54)
	model.sync(1./60.,.5,false,0.,4,cam,false,true)
	assert(model.particles.visible_instance_count==24)
	model.suspend()
	assert(not model.weather_mesh.visible and not env.fog_enabled)
	print("ShiftAtmosphere: dawn/day/dusk/night; rain, capped fast mode, snow, clear reduced mode, fog, and shot preservation PASS.")
	quit()
