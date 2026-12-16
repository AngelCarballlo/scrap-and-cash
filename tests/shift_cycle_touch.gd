extends SceneTree

var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func _initialize() -> void:
	exercise.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await process_frame

func exercise() -> void:
	root.size = Vector2i(390,844)
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://cycle-touch-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y = game.state
	y.intro_step = y.Intro.DONE
	y.central_awake = true # The spectator fixture follows the first sale.
	y.position = Vector2(-4.2,5.)
	y.day_clock = y.DAY_LIMIT-1.0
	await frames(5)
	var dial = game.get_node_or_null("ShiftDial")
	check(dial!=null and dial.visible and dial.position.x>root.size.x*.8 and dial.position.y<64.,"Dial is a small control at the top-right")
	if dial==null:
		quit(1)
		return
	game.guide()
	var clock: float = y.day_clock
	await frames(25)
	check(y.day_clock==clock and not dial.visible,"Menus pause the shift and hide the dial")
	game._close()
	y.day_clock = y.DAY_LIMIT-.03
	await frames(8)
	check(y.passive_watch and y.blackout_left>0. and not game.top.visible and not game.night_top.visible and game.world.worker.visible,
		"Blackout plays at the robot with no HUD or attack controls")
	await frames(115)
	check(dial.visible and game.night_top.visible and not game.night_bottom.visible and not game.world.worker.visible,
		"Spectator sees the raid, the lunar dial and no arsenal")
	var point := Vector2(192,400)
	var action = InputEventScreenTouch.new()
	action.position = point
	action.index = 0
	action.pressed = true
	game._combat_input(action)
	check(game.combat_finger==-2 and not game._fire_at(point-Vector2(30,0),point+Vector2(30,0)),"All paths into player fire are locked while watching")
	game.queue_free()
	await frames(2)
	print("Shift dial and spectator entry: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
