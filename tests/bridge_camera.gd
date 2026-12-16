extends SceneTree

var game
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://bridge-camera-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y = game.state
	var w = game.world
	y.intro_step = y.Intro.DONE
	y.arms_port_day = 1
	y.tool = 3
	y.mass_total = 600
	y.position = y.Road.GATES[0]+Vector2.RIGHT*.8
	y.cash = 1000
	w.snap_camera_next = true
	await frames(8)
	var ordinary: Vector3 = w.cam.position
	var walking_yaw: Vector2 = w.ground_direction(Vector2.RIGHT)
	game._start_action("gate")
	check(y.construction>0. and y.zone==0 and y.cash==785,"Buying bridge starts construction once")
	await frames(58)
	var early: Vector3 = w.cam.position
	check(early.distance_to(ordinary)>1.5,"Camera moves into the bridge shot")
	await frames(75)
	var late: Vector3 = w.cam.position
	check(late.x<early.x-2.0,"Camera travels west as the gantry builds the span")
	check(w.ground_direction(Vector2.RIGHT).dot(walking_yaw)>.999,"Touch steering does not yaw during the shot")
	var crane: Node3D = w.island.cranes[0]
	check(crane.visible and not w.cam.is_position_behind(crane.global_position),"Camera faces the working gantry")
	var pixel: Vector2 = w.cam.unproject_position(crane.global_position+Vector3.UP*2.)
	check(Rect2(Vector2.ZERO,Vector2(w.viewport.size)).has_point(pixel),"Working gantry fits inside portrait view")
	await frames(100)
	check(y.zone==1 and y.cash==785,"A single purchase finishes the bridge")
	check(w.cam.position.distance_to(ordinary)<.35,"Camera returns naturally to the worker")

	y.zone = 2
	y.day = 4
	y.position = y.Road.GATES[2]+Vector2.DOWN*.8
	y.cash = 9000
	w.snap_camera_next = true
	await frames(6)
	ordinary = w.cam.position
	game._start_action("gate")
	await frames(75)
	check(y.construction>0. and w.cam.position.distance_to(ordinary)>1.5,"The steel footbridge gets its own camera shot")
	game.movement = Vector2.RIGHT
	var before_move: Vector2 = y.position
	await frames(3)
	game.movement = Vector2.ZERO
	check(y.position.distance_to(before_move)>.06,"Walking is never locked by the camera")
	await frames(49)
	check(w.bridge_camera==-1 and y.construction>0.,"Walking returns the view before the build ends")
	game._start_action("gate")
	check(y.zone==3,"The established tap-to-finish remains available")

	y.zone = 2
	y.position = y.Road.GATES[2]+Vector2.DOWN*.8
	y.cash = 9000
	y.reduced = true
	w.snap_camera_next = true
	await frames(6)
	ordinary = w.cam.position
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
	print("Bridge camera: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
