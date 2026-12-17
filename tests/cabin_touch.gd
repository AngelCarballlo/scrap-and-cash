extends "res://tools/test_input.gd"

func steer(direction: Vector2, steps: int) -> void:
	var thumb: Vector2 = Vector2(184,420)
	touch(thumb,4,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = thumb+direction*48
	root.push_input(drag,true)
	await frames(steps)
	touch(thumb,4,false)
	await frames(2)

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://room-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var y = game.state
	y.central_awake = true # The cabin fixture takes place after the first sale.
	y.position = Yard.REST_EXIT
	await steer(Vector2.UP,10)
	check(y.indoors and game.world.cabin.visible and y.phase=="day","Walk through the door without sleeping")
	check(game.world.cam.projection==Camera3D.PROJECTION_ORTHOGONAL,"Interior camera")
	await steer(Vector2.UP,15)
	var copy := Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and copy.indoors and copy.room_position.is_equal_approx(y.room_position),"Restore inside the cabin")
	await steer(Vector2.DOWN,42)
	check(not y.indoors and not game.world.cabin.visible and y.phase=="day","Exit to yard")
	y.energy = 0
	await steer(Vector2.UP,10)
	check(y.indoors and y.phase=="day","No immediate rest at zero energy")
	await steer(Vector2.UP,15)
	await steer(Vector2.LEFT,23)
	await frames(30)
	check(y.phase=="night" and not y.indoors and game._story_open() and game.world.worker.visible,"Close the safe before going to sleep")
	game._next_cut()
	await frames(2)
	check(game.tale_time>=game.FirstWatch.FENCE and game.tale_time<game.FirstWatch.WAKE and not game.world.cabin.visible and not game.world.worker.visible,"The second shot shows the fence intrusion")
	game._next_cut()
	await frames(2)
	check(game.tale_time>=game.FirstWatch.WAKE and game.tale_time<game.FirstWatch.PULLBACK and game.world.cabin.visible and game.world.worker.visible and game.world.eyes[0].scale.y<.2,"The third shot returns to the cot before the robot wakes")
	game._next_cut()
	await frames(2)
	check(not game.world.cabin.visible and not game.world.worker.visible,"The pullback returns to the yard")
	game._end_story()
	await frames(3)
	check(not game.world.cabin.visible and not game.world.worker.visible,"The camera follows the night watch")
	print("Cabin touch: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
