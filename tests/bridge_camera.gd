extends "res://tools/test_input.gd"

const Save := preload("res://scripts/local_save.gd")

func check_shot(node: Node3D, at: Vector3, name_: String) -> void:
	var w = game.world
	var pixel: Vector2 = w.cam.unproject_position(at)
	var screen := Rect2(Vector2.ZERO,Vector2(w.viewport.size))
	check(node.is_visible_in_tree() and not w.cam.is_position_behind(at) and screen.grow(-10.).has_point(pixel),name_+": active work in portrait frame")
	check(not game.gate_card.visible and not game.top.visible and not game.cargo_button.is_visible_in_tree(),name_+": no price or progress over the work")

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://bridge-camera-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y: Yard = game.state
	var w = game.world
	y.intro_step = y.Intro.DONE
	y.arms_port_day = 2
	y.day = 4
	y.tool = 3
	y.mass_total = 600
	for i in 4:
		var name_: String = Yard.WORKS[i]
		y.position = Yard.Road.GATES[i]-Yard.Road.OUT[i]*.8
		y.cash = y.price("zone")+10
		w.snap_camera_next = true
		await frames(6)
		var ordinary: Vector3 = w.cam.position
		var walking_yaw: Vector2 = w.ground_direction(Vector2.RIGHT)
		check(game.gate_card.visible,name_+": repair available")
		var action: Vector2 = game.gate_card.get_global_rect().get_center()
		touch(action,2,true)
		touch(action,2,false)
		check(y.construction>0. and y.zone==i and y.cash==10,name_+": one debit starts construction")
		await frames(52)
		var site: Node3D = w.island.cranes.get(i,w.island.rigs[i])
		var focus := Vector3.UP*1.15 if w.island.cranes.has(i) else Vector3.ZERO
		if i==1:
			site = w.gate_zones[i]
			focus = Vector3(0,.68,0)
			check(not w.island.rigs[i].visible,"Compuerta uses the mounted lift throughout the shot")
		check_shot(site,site.global_position+focus,name_)
		var start_lift := site.position.y
		var early: Vector3 = w.cam.position
		check(early.distance_to(ordinary)>1.5,name_+": camera moves to the works")
		await frames(53 if i>=2 else 108)
		check_shot(site,site.global_position+focus,name_)
		if i==1:
			check(site.position.y>start_lift,"Compuerta rises along its guides")
		var travel := Vector2(w.cam.position.x-early.x,w.cam.position.z-early.z)
		check(travel.dot(Yard.Road.OUT[i])>1.5,name_+": camera follows the build axis")
		check(w.ground_direction(Vector2.RIGHT).dot(walking_yaw)>.999,name_+": stable steering")
		if i>=2:
			if i==2:
				for j in 55:
					await frames(1)
					check(site.is_visible_in_tree()!=w.showing_outer,name_+": gantry visibility follows the shot handoff")
			else:
				await frames(55)
			var link: Node3D = w.island.links[i-2]
			check_shot(link,link.global_position,name_+" outer crossing")
			check(w.showing_outer and w.ground_direction(Vector2.RIGHT).dot(walking_yaw)>.999,name_+": no yaw change at the cut")
		var resumed := Yard.new()
		check(Save.read(game.save_path,resumed) and resumed.construction>0. and resumed.cash==10,name_+": paid checkpoint")
		resumed.tick(Yard.BUILD_SECONDS)
		check(resumed.land(Yard.Road.LINKS[i].get_center()) and resumed.cash==10,name_+": resume without paying again")
		var floor_at := Vector2(188,568)
		await frames(17)
		touch(floor_at,2,true)
		await frames(7)
		touch(floor_at,2,false)
		check(game.route.path.is_empty(),name_+": releasing a shot tap after completion must not send the player walking")
		await frames(51)
		check(y.land(Yard.Road.LINKS[i].get_center()) and y.cash==10,name_+": a single purchase opens the crossing")
		if i>=2:
			check(y.land(Yard.Road.LINKS[i+2].get_center()),name_+": outer link opens too")
		check(w.bridge_camera==-1 and w.cam.position.distance_to(ordinary)<.35,name_+": camera returns to the player")
		check(Save.read(game.save_path,resumed) and resumed.construction==0. and resumed.cash==10 and resumed.land(Yard.Road.LINKS[i].get_center()),name_+": completed checkpoint")

	# Skip the remote cut while it still owns the camera.
	y.ridge_open = false
	y.zone = 2
	y.position = y.Road.GATES[2]+Vector2.DOWN*.8
	y.cash = y.price("zone")+10
	w.snap_camera_next = true
	await frames(6)
	game._start_action("gate")
	await frames(145)
	check(w.showing_outer and game.gate_skip.is_visible_in_tree(),"Can skip the remote link")
	await _touch_button(game.gate_skip)
	check(y.zone==3 and y.cash==10 and not w.showing_outer and game.route.path.is_empty(),"Tap finishes both spans without a second charge or walk")
	await frames(50)

	y.zone = 2
	y.position = y.Road.GATES[2]+Vector2.DOWN*.8
	y.cash = 9000
	w.snap_camera_next = true
	await frames(6)
	game._start_action("gate")
	await frames(75)
	game.movement = Vector2.RIGHT
	var before_move: Vector2 = y.position
	await frames(3)
	game.movement = Vector2.ZERO
	check(y.position.distance_to(before_move)>.06,"Walking is never locked by the camera")
	await frames(49)
	check(w.bridge_camera==-1 and y.construction>0.,"Walking returns the view before the build ends")
	check(game.gate_skip.is_visible_in_tree(),"Compact skip remains available without the progress card")
	await _touch_button(game.gate_skip)
	check(y.zone==3,"Touch ends the work after leaving the shot")

	y.zone = 2
	y.position = y.Road.GATES[2]+Vector2.DOWN*.8
	y.cash = 9000
	y.reduced = true
	w.snap_camera_next = true
	await frames(6)
	var ordinary: Vector3 = w.cam.position
	game._start_action("gate")
	await frames(70)
	check(y.construction>0. and w.cam.position.distance_to(ordinary)<.06,"Reduced motion keeps the original camera")
	y.reduced = false
	await frames(70)
	check(w.cam.position.distance_to(ordinary)<.1,"A skipped/restored build never launches a late camera")
	game._start_action("gate")
	check(y.zone==3,"Reduced-motion construction can still finish")
	game.queue_free()
	await frames(2)
	print("Bridge camera: ", "FAIL" if failed else "PASS")
	quit(int(failed))
