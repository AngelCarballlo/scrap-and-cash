extends "res://tools/test_input.gd"

func tap_floor(target: Vector2) -> void:
	var pixel: Vector2 = game.world.cam.unproject_position(Vector3(target.x,0,target.y))
	var at: Vector2 = pixel*game.world.size/Vector2(game.world.viewport.size)
	touch(at,6,true)
	touch(at,6,false)
	# Let the tap route settle even if the destination sits inside a locked bay.
	for i in 260:
		await process_frame
		if game.route.path.is_empty():
			break

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://path-test-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y = game.state
	var at := Vector2(225,390)
	touch(at,3,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = at+Vector2(50,0)
	root.push_input(drag,true)
	await frames(6)
	touch(drag.position,3,false)
	check(y.position.x>.32 and game.route.path.is_empty(),"Drag anywhere without queuing a tap")
	await tap_floor(Vector2(0,6))
	check(y.position.distance_to(Vector2(0,6))<.2,"Tap in perspective reaches target")
	y.zone = 1
	var pallet: Vector2 = y.Wrecks.CENTERS[0]
	y.position = pallet+Vector2.DOWN*1.25
	game.world.snap_camera_next = true
	await frames(4)
	# Tap visible ground behind the pallet, not its projected top edge.
	var beyond := pallet+Vector2.UP*2.35
	check(game._object_at(game.world.cam.unproject_position(Vector3(beyond.x,0,beyond.y))*game.world.size/Vector2(game.world.viewport.size))=="","Floor behind the pallet")
	await tap_floor(beyond)
	check(y.position.distance_to(beyond)>1.55,"Tap cannot route around the closed bay")
	y.position = pallet+Vector2.DOWN*1.25
	y.jump_boots = 3
	var jump_at := Vector2(225,390)
	touch(jump_at,7,true)
	await frames(45)
	check(game.jump_armed,"Holding still charges the jump")
	var jump_drag := InputEventScreenDrag.new()
	jump_drag.index=7
	jump_drag.position=jump_at+Vector2.UP*74.
	root.push_input(jump_drag,true)
	touch(jump_drag.position,7,false)
	check(y.jump_left>0 and not y.can_jump(),"Hold, aim and release jump")
	await frames(39)
	check(y.position.y>=pallet.y+.72,"Jump cannot bypass a locked wreck")
	y.position = pallet+Vector2.DOWN*1.25
	y.maul = 1
	game._start_action()
	await frames(45)
	check(not y.blocked(0) and not game.world.wrecks[0].visible,"Smash releases collision and hides debris")
	await tap_floor(beyond)
	check(y.position.distance_to(beyond)<.2,"Tap reaches the bay after opening the breakable")
	game.queue_free()
	await frames(2)
	print("Free steering, floor tap, detour and jump: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
