extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func exercise() -> void:
	var game = preload("res://main.tscn").instantiate()
	game.save_path = "user://forced-dusk-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var y = game.state
	var w = game.world
	y.intro_step = y.Intro.DONE
	y.position = Vector2(-4.2,5.)
	y.energy = 0
	y.day_clock = y.DAY_LIMIT*.55
	y.tick(.2)
	w.update_yard(y,1.,-1,Vector2.ZERO)
	check(y.phase=="day" and y.blackout_left==0. and w.sun.light_energy>.58,"An empty battery during visible day does not begin a night")
	y.energy = y.max_energy()
	y.bag[0] = 3
	y.day = 3
	y.day_clock = y.DAY_LIMIT-34.
	for i in 168:
		y.tick(.2)
		w.update_yard(y,.2,-1,Vector2.ZERO)
	var before: Color = w.env.background_color
	var sky := w.env.sky.sky_material as ProceduralSkyMaterial
	var face := (w.eyes[0].material_override as StandardMaterial3D).albedo_color
	check(y.phase=="day" and w.sun.light_energy<.32 and before.b>before.r+.11 and sky.sky_horizon_color.r<.44,"Moonlight and dark horizon precede shutdown instead of arriving after it")
	check(face.r>face.b+.18,"Diegetic amber face warns the player while there is still time to act")
	var at: Vector2 = y.position
	y.tick(.5)
	w.update_yard(y,.2,-1,Vector2.ZERO)
	var h0: float = w.gait.hips.position.y
	var h0_eye: float = w.eyes[0].scale.y
	check(y.phase=="night" and y.passive_watch and y.night_clock==0. and y.blackout_left>0. and y.position==at,"Shutdown keeps the original passive phase and location")
	check(w.sun.light_energy<.32 and absf(w.env.background_color.r-before.r)<.025,"The pose begins after darkness with no abrupt lighting cut")
	check(h0_eye>.5 and w.eyes[0].visible,"A short hesitation precedes dimming")
	check(y.energy==0 and (w.load_lights[0].material_override as StandardMaterial3D).shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,
		"Real power is zero; the packed cargo lamps take part in the visual shutdown")
	for i in 7:
		y.tick(.2)
		w.update_yard(y,.2,-1,Vector2.ZERO)
	check(not w.eyes[0].visible and w.gait.hips.position.y<h0-.17 and absf(w.worker.rotation.x)<.15,"Rigid feet stay planted as the torso settles and lights shut off")
	check((w.load_lights[0].material_override as StandardMaterial3D).shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL and y.bag[0]==3,
		"The settled robot stops glowing without losing cargo")
	y.tick(.3)
	w.update_yard(y,.3,-1,Vector2.ZERO)
	check(y.blackout_left==0. and not w.worker.visible and y.night_clock==0.,"Shutdown still yields to the passive night")
	y.tick(.2)
	check(y.night_clock>.0 or y.phase=="day","The night clock resumes afterwards")
	for i in 260:
		if y.phase=="day":
			break
		y.tick(.25)
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(y.phase=="day" and y.position==at and y.energy==y.max_energy() and y.bag[0]==3
		and (w.load_lights[0].material_override as StandardMaterial3D).shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"At dawn, the packed robot keeps its position and lights return")
	print("Nightfall appearance: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
