extends "res://tools/test_input.gd"

const Atmosphere = preload("res://scripts/shift_atmosphere.gd")
var sky := Atmosphere.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var camera := Camera3D.new()

func settle(district:int,frames_to_run:=90) -> void:
	for i in frames_to_run:
		sky.sync(1./30.,.36,false,0.,district,camera,false,false)

func exercise() -> void:
	for node in [sky,sun,camera]:
		root.add_child(node)
	camera.position = Vector3(2.1,12.4,11.85)
	camera.look_at(Vector3.ZERO)
	env.fog_depth_begin = 8.
	env.fog_depth_end = 49.
	sky.bind(env,sun)
	var west := ShaderMaterial.new()
	west.shader = preload("res://assets/parts/island.gdshader")
	var ridge := west.duplicate() as ShaderMaterial
	sky.bind_ground(1,west)
	sky.bind_ground(4,ridge)

	seed(1837)
	var expected := randi()
	seed(1837)
	settle(1)
	check(randi()==expected,"Weather consumed the game's RNG")
	check(west.get_shader_parameter("coating")==1. and ridge.get_shader_parameter("coating")==0.,
		"Local downpour floods another district or leaves the bank dry")
	var rain_light := sun.light_energy
	var rain_sky := env.background_color
	check(sky.particles.mesh.get_faces().size()<=6,"More than two triangles per falling particle")
	settle(3,1)
	check(sky.weather_weight>.8 and sky.mist_weight>0. and sky.mist_weight<.1,"Hard cut from shower to mist")
	settle(3)
	check(env.fog_mode==Environment.FOG_MODE_DEPTH and env.fog_depth_begin>=14. and env.fog_depth_end>env.fog_depth_begin,
		"Bay mist washes over the robot instead of receding behind it")
	settle(4,1)
	check(sky.weather_kind==4 and sky.weather_weight<.1 and sky.mist_weight>.9,"Snow inherits full intensity from a dry interval")
	settle(4)
	check(not env.fog_enabled and env.fog_depth_begin==8. and env.fog_depth_end==49.,"Leaked bay depth into the mountain")
	check(sun.light_energy>rain_light+.05,"Iron ridge loses its cold directional light")
	check(west.get_shader_parameter("coating")==0. and ridge.get_shader_parameter("coating")==1.,
		"Frost on the wrong terrain")
	sky.suspend()
	env.background_color = Color("#39211b")
	sky.sync(1./30.,.36,false,0.,1,camera,false,false)
	check(env.background_color.is_equal_approx(rain_sky) and sky.weather_weight<.1,
		"Interior tint spills outside or rain switches on at full strength")
	settle(1)
	sky.sync(1./30.,.36,true,.5,1,camera,false,false)
	check(not sky.weather_mesh.visible and not env.fog_enabled and sky.cloud_cover==0.,"Weather over night warnings")
	check(ridge.get_shader_parameter("coating")==0. and west.get_shader_parameter("coating")==0.,
		"Surface coating remains on the night set")
	print("Weather continuity, light and particle budget: ","FAIL" if failed else "PASS")
	quit(int(failed))
