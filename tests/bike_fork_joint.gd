extends "res://tools/test_input.gd"

const DT := 1./60.

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://bike-fork-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	await frames(2)
	var y: Yard = game.state
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y.intro_step = Yard.Intro.DONE
	y.day = 4
	y.zone = 1
	y.car_repaired = true
	y.car_position = Vector2(-53.,1.)
	y.position = y.car_position
	game._start_action("car")
	check(y.on_bike(),"Ride the actual bike")
	w.update_yard(y,0.,-1,Vector2.ZERO)
	var fork: Node3D = w.van_steering[0]
	var stays: Array[MeshInstance3D] = []
	for node in fork.get_children():
		if node is MeshInstance3D and node.mesh is BoxMesh and is_equal_approx(node.mesh.size.x,.05):
			stays.append(node)
	check(stays.size()==2,"The front fork has two visible metal supports")
	if stays.size()!=2:
		quit(1)
		return
	check(seam(stays,fork,w.handlebars)<.015,"The fork meets the handlebar at rest")
	var max_gap := 0.
	var largest_on_turn := 0.
	var idle_error := 0.
	var outset := y.position
	for frame in 64:
		var direction := Vector2.DOWN if frame<18 else (Vector2.RIGHT if frame<26 else (Vector2.LEFT if frame<34 else Vector2.ZERO))
		y.walk_and_collect(direction,DT)
		w.update_yard(y,DT,-1,direction)
		var gap := seam(stays,fork,w.handlebars)
		max_gap = maxf(max_gap,gap)
		if not direction.is_zero_approx():
			largest_on_turn = maxf(largest_on_turn,absf(w.van_chassis.rotation.z))
		else:
			idle_error = maxf(idle_error,gap)
	check(y.position.distance_to(outset)>.8 and largest_on_turn>.045,"Real start, turning lean and stop exercised")
	print("FORK active/banked and stopped max gaps ",max_gap," / ",idle_error," max lean ",largest_on_turn)
	check(max_gap<.012,"The fork stays connected through acceleration, steering and braking")
	y.reduced = true
	w.update_yard(y,DT,-1,Vector2.ZERO)
	check(seam(stays,fork,w.handlebars)<.012,"Reduced motion keeps the same supported handlebar")
	game._start_action("car")
	w.update_yard(y,DT,-1,Vector2.ZERO)
	check(not y.on_bike() and seam(stays,fork,w.handlebars)<.015,"Dismount leaves the fork connected")
	game.queue_free()
	await frames(2)
	print("Bike fork joint: ","FAIL" if failed else "PASS")
	quit(int(failed))

func seam(stays: Array[MeshInstance3D],fork: Node3D,bar: Node3D) -> float:
	var gap := 0.
	for i in 2:
		var side := -1. if i==0 else 1.
		var rod := stays[i]
		var half: Vector3 = Vector3.UP*rod.mesh.size.y*.5
		gap = maxf(gap,rod.to_global(half).distance_to(bar.to_global(Vector3(side*.14,.005,0.))))
		gap = maxf(gap,rod.to_global(-half).distance_to(fork.to_global(Vector3(side*.14,-.005,0.))))
	return gap
