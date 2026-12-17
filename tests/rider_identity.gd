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
	game.save_path = "user://rider-test-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var y = game.state
	var w = game.world
	y.intro_step = y.Intro.DONE
	y.zone = 1 # The bike is unlocked in the Vertedero.
	y.position = y.car_position
	y.car_repaired = true
	y.reduced = true
	y.pack = 2
	y.boots = 2
	y.magnet_level = 1
	y.energy = 52
	y.bag[0] = 3
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	game._hud()
	check(game.status_panel.visible and game.status_label.text=="Toca para subir","Keep the prompt to board on foot")
	var actor: Node3D = w.worker
	var charge: MeshInstance3D = w.helmet_bars[0]
	var magnet: Node3D = w.equipped_magnet
	var head := actor.find_child("Head",true,false) as Node3D
	var expected_orange := Color("#ff7823")
	var helmet_found := false
	for mesh in head.get_children():
		if mesh is MeshInstance3D and mesh.visible and mesh.material_override is StandardMaterial3D:
			helmet_found = helmet_found or mesh.material_override.albedo_color.is_equal_approx(expected_orange)
	check(helmet_found,"Restore the orange shell from the 15:04 build")
	game._start_action("car")
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	game._hud()
	check(y.driving and not game.status_panel.visible,"Mounting must not show the dismount text or an empty status box")
	check(w.worker==actor and actor.visible and charge.is_visible_in_tree() and magnet.is_visible_in_tree(),"Mount the original rig with its real helmet gauge and equipped magnet")
	check(w.load_lights[0].is_visible_in_tree() and w.load_side_lights[0].is_visible_in_tree(),"The same backpack gauges remain visible")
	check(w.load_lights[0].material_override.albedo_color.is_equal_approx(Color("#ffd17b")),"The backpack still displays the real load")
	var hip := actor.find_child("Hip_L",true,false) as Node3D
	check(hip.rotation.x<-.75 and actor.global_position.y>.12,"Robot sits rather than standing on the bike")
	check(w.pack_ribs[0].is_visible_in_tree() and w.pack_ribs[1].is_visible_in_tree() and not w.pack_ribs[2].is_visible_in_tree(),"Upgraded backpack plates are on the same actor")
	check(w.boot_ribs[0].is_visible_in_tree() and w.boot_ribs[1].is_visible_in_tree() and not w.boot_ribs[2].is_visible_in_tree(),"Upgraded boots stay on the seated actor")
	var helmet_pixel: Vector2 = w.cam.unproject_position(head.to_global(Vector3(0,.27,0)))
	var targets: Array[String] = ["car"]
	check(w.interaction_at(helmet_pixel,targets)=="car","Tapping the rider still targets the bike")
	y.battery_tier = 1
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(is_equal_approx(charge.scale.x,52./70.) and w.helmet_wells[1].is_visible_in_tree() and not w.helmet_bars[1].visible,
		"The upgraded helmet on the bike shows one partly filled and one empty cell, still at 52 energy")
	y.reduced = false
	y.steering = -1.
	for i in 20:
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(absf(w.handlebars.rotation.y)>.1,"The bars turn with the front fork")
	for i in 2:
		var wrist: Vector3 = w.riding_hands[i].global_position
		var grip: Vector3 = w.bike_grips[i].global_position+w.van_chassis.global_basis.y*.038
		check(wrist.distance_to(grip)<.06,"Hands stay on the grips while turning")
	game._start_action("car")
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(not y.driving and actor.visible and is_equal_approx(actor.position.y,.03) and w.mover.is_playing() and is_zero_approx(actor.rotation.z),"Same actor returns to the ground and resumes biped animation")
	y.phase = "night"
	y.watch.begin(y)
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(not actor.visible,"Combat stays unpersonified at night")
	print("Rider identity: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
