extends "res://tests/workshop_order_touch.gd"

func tap_floor(target: Vector2) -> void:
	var pixel: Vector2 = game.world.cam.unproject_position(Vector3(target.x,0,target.y))
	var at: Vector2 = pixel*game.world.size/Vector2(game.world.viewport.size)
	touch(at,6,true)
	touch(at,6,false)
	await frames(110)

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
	await tap_floor(pallet+Vector2.UP*1.55)
	check(y.position.distance_to(pallet+Vector2.UP*1.55)<.2,"Route goes around closed shortcut")
	y.position = pallet+Vector2.DOWN*1.25
	y.boost = 3
	y.heading = Vector2.UP
	await frames(2)
	var boost_at: Vector2 = game.boost_button.get_global_rect().get_center()
	touch(boost_at,7,true)
	touch(boost_at,7,false)
	check(y.boost_left>0 and not y.propel(),"Touch propulsion and cooldown")
	await frames(15)
	check(y.position.y>=pallet.y+.72,"Boost cannot bypass barriers")
	y.maul = 1
	game._start_action()
	await frames(45)
	check(not y.blocked(0) and not game.world.wrecks[0].visible,"Smash releases collision and hides debris")
	game.queue_free()
	await frames(2)
	print("Free steering, floor tap, detour and boost: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
