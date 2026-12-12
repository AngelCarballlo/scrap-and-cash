extends "res://tools/coast_touch.gd"

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func drag(thumb: Vector2, finger: int) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = thumb+Vector2(45,0)
	root.push_input(event,true)

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-focus-touch-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var thumb: Vector2 = game.stick_track.get_global_rect().get_center()
	touch(thumb,4,true)
	drag(thumb,4)
	await frames(8)
	var before_pause: Vector2 = game.state.position
	var before_clock: float = game.state.elapsed
	check(game.movement.length()>0.5,"Joystick drag establishes live movement")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await frames(8)
	check(game.state.position==before_pause and game.state.elapsed==before_clock,"Backgrounding freezes movement and yard progress")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await frames(7)
	check(game.state.elapsed==before_clock,"Application resume alone cannot unpause an unfocused window")
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	drag(thumb,4)
	await frames(8)
	check(game.state.position==before_pause and game.state.elapsed>before_clock,"Focus returns without reviving the old gesture")
	touch(thumb,4,false)
	touch(thumb,4,true)
	drag(thumb,4)
	await frames(8)
	check(game.state.position.distance_to(before_pause)>.05,"A fresh gesture moves the worker after resume")
	game.queue_free()
	await frames(2)
	print("Scrap touch focus: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
