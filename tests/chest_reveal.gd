extends "res://tools/test_input.gd"
const Siding := Yard.Siding

func exercise() -> void:
	var flags := OS.get_cmdline_user_args()
	root.size = Vector2i(320,568) if "small" in flags else (Vector2i(390,844) if "portrait" in flags else Vector2i(1056,594))
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://cache-reveal-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 68131
	root.add_child(game)
	await frames(4)
	game.set_process(false)
	var y: Yard = game.state
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y.zone = 3
	y.ridge_open = true
	y.tool = 3
	y.day = 6
	y.arms_port_day = 2
	y.central_awake = true
	y.intro_step = Yard.Intro.DONE
	y.energy = Yard.Energy.MAX_ENERGY
	var id := Siding.ORE
	var cache: int = Siding.CACHES[id]
	y.position = Siding.DOORS[id]+Vector2.DOWN*.3
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(not w.crates[cache].visible,"workshop reward is still hidden behind the mechanism")
	check(y.enter_siding(id),"actual workshop approach remains usable")
	w.update_yard(y,.05,-1,Vector2.ZERO)
	y.circuits[id] = Siding.COMPLETE
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(w.siding.reveal==id and not w.crates[cache].visible,"stays hidden while indoors; no premature pop")
	y.leave_siding()
	w.snap_camera_next = true
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(not w.crates[cache].visible,"shutter first, then the prize")
	for step in 11:
		w.update_yard(y,.05,-1,Vector2.ZERO)
	var tray: Node3D = w.crate_platforms[cache] if "crate_platforms" in w else null
	var early_height: float = w.crates[cache].position.y
	check(tray!=null and tray.visible and w.crates[cache].visible and w.siding.reveal==id,"the cleared bay exposes the lift carrying the chest")
	for step in 6:
		w.update_yard(y,.05,-1,Vector2.ZERO)
	check(w.crates[cache].position.y>early_height+.2,"the prize rises on the lift rather than popping at ground level")
	check(w.siding.reveal==id and w.crates[cache].visible,"staggered reveal reads before the shot ends")
	var at: Vector2 = w.cam.unproject_position(w.crates[cache].global_position+Vector3.UP*.5)
	check(Rect2(Vector2.ZERO,Vector2(w.viewport.size)).grow(-12.).has_point(at),"chest and shutter fit in the actual camera at "+str(root.size))
	w.update_yard(y,.05,-1,Vector2.RIGHT)
	check(w.siding.reveal==-1 and w.crates[cache].visible,"a movement gesture cancels the cutaway, not the unlock")
	y.position = y.COAST.CACHES[cache][0]+Vector2.DOWN*.85
	w.snap_camera_next = true
	w.update_yard(y,.05,-1,Vector2.ZERO)
	var cash_before := y.cash
	var old_sale := y._credit(27)
	y._emit("sold",old_sale,Yard.Port.MAIN)
	game._event()
	game._hud()
	check(y.cash==cash_before+27 and game.gain_pill.visible,"a real recent sale has a visible receipt")
	var screen_at: Vector2 = w.global_position+w.cam.unproject_position(w.crates[cache].global_position+Vector3.UP*.43)*w.size/Vector2(w.viewport.size)
	check(game._object_at(screen_at)=="cache","tap hits the visible chest")
	touch(screen_at,7,true)
	emulated_mouse(screen_at,true)
	touch(screen_at,7,false)
	emulated_mouse(screen_at,false)
	await frames(2)
	check(y.has_cache(cache),"real screen touch opens the chest; emulated mouse is not a second claim")
	game._hud()
	check(game.reward_title.text==y.COAST.CACHE_NAMES[cache] and game.reward_icon.is_visible_in_tree() and game.status_label.text==y.COAST.CACHE_REWARDS[cache] and not game.gain_pill.visible,"one upgrade confirmation with no irrelevant payment")
	# A live chest arrives via the real screen tap above. Charging a jump owns
	# the shared HUD until released; this must not discard or re-grant the part.
	var original_boots := y.jump_boots
	y.jump_boots=2
	game.jump_armed=true
	var cap: float=y.jump_charge_cap()
	for stage in [[.3,"Cargando salto N2"],[(Yard.JUMP_CHARGE_BASE+cap)*.5,"Sobrecarga N2"],[cap,"Salto N2 · Arrastra y suelta"]]:
		game.jump_hold=stage[0]
		game._hud()
		check(game.status_label.text.begins_with(stage[1]) and not game.reward_icon.is_visible_in_tree() and not game.reward_title.is_visible_in_tree(),"jump priority: "+stage[1])
	game.jump_armed=false
	game.jump_hold=0.
	y.jump_boots=original_boots
	game._hud()
	check(game.reward_icon.is_visible_in_tree() and game.status_label.text==y.COAST.CACHE_REWARDS[cache] and y.has_cache(cache),"unexpired chest receipt resumes without collecting twice")
	var text_min: Vector2 = game.status_label.get_minimum_size()
	check(game.status_panel.size.y>=text_min.y and game.status_panel.size.x>=text_min.x+16.,"both reward lines fit inside the actual status card")
	w.update_yard(y,.10,-1,Vector2.ZERO)
	check(w.crates[cache].visible and not w.crate_contents[cache].visible,"latch starts before the prize rises")
	for step in 16:
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(w.crates[cache].visible and w.crate_contents[cache].visible and w.crate_contents[cache].position.y>.5,"reward silhouette stays in view above the lip")
	var prize_box := _screen_mesh_bounds(w.cam,w.crate_contents[cache])
	var visor_box := _screen_mesh_bounds(w.cam,w.worker.find_child("Head",true,false))
	print("Prize bottom / visor top: ",prize_box.end.y," / ",visor_box.position.y," in ",w.viewport.size)
	check(not prize_box.grow(1.).intersects(visor_box),"the showcase core clears the robot's visor; the reward isn't a hidden loot cube")
	w.update_yard(y,.6,-1,Vector2.ZERO)
	check(not w.crates[cache].visible and not w.crate_contents[cache].visible and y.recover()==-1,"scene retires cleanly and cannot pay again")
	check(y.cash==cash_before+27,"the chest did not change the earlier sale proceeds")
	y._emit("sold",y._credit(13),Yard.Port.MAIN)
	game._event()
	game._hud()
	check(y.cash==cash_before+40 and game.gain_pill.visible,"a real sale that follows the chest still shows its receipt")
	# A reduced-motion user still sees/verifies the reward without a camera cut,
	# flashing particles or making an already opened crate visible on reload.
	y.reduced = true
	y.position = y.COAST.CACHES[4][0]+Vector2.DOWN*.75
	w.update_yard(y,.05,-1,Vector2.ZERO)
	var cam_before: Vector3 = w.cam.position
	check(y.recover()==4,"reduced motion changes no progression")
	game._event()
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(not w.crates[4].visible and w.cam.position.is_equal_approx(cam_before),"reduced motion uses static HUD, no forced camera or spinning crate")
	game._hud()
	check(game.reward_icon.is_visible_in_tree() and game.reward_title.text==y.COAST.CACHE_NAMES[4],"reduced motion still shows the identified part")
	var path: String=game.save_path
	game._save()
	check(game.good_save,"receipt state saved by real save controller")
	game.queue_free()
	await frames(2)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path=path
	root.add_child(game)
	await frames(3)
	game._hud()
	check(game.state.has_cache(4) and game.state.has_cache(cache),"both rewards preserved on real app reload")
	check(not game.reward_icon.is_visible_in_tree() and not game.reward_title.is_visible_in_tree() and game.state.recover()==-1,"no new receipt, claim or animation on reopening a saved game")
	print("Chest staging and receipt at %s: %s" % [root.size,"FAIL" if failed else "PASS"])
	quit(int(failed))


func _screen_mesh_bounds(camera: Camera3D,body: Node3D) -> Rect2:
	var valid := false
	var bounds := Rect2()
	for child in body.find_children("*","MeshInstance3D",true,false):
		var mesh := child as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		var box := mesh.get_aabb()
		for corner in 8:
			var screen := camera.unproject_position(mesh.to_global(box.get_endpoint(corner)))
			if valid:
				bounds = bounds.expand(screen)
			else:
				bounds = Rect2(screen,Vector2.ZERO)
				valid = true
	return bounds
