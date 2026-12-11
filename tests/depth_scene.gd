extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func exercise() -> void:
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	if not game.has_method("open_orders") or not game.has_method("start_daily"):
		printerr("FAIL: the game's contract and daily controls do not yet exist")
		quit(1)
		return
	game.save_path = "user://scrap-depth-scene.json"
	game.reduced_motion = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	root.add_child(game)
	await process_frame
	game.play_button.pressed.emit()
	game.order_button.pressed.emit()
	check(game.screen == "orders" and game.order_choices.size() == 3, "new lot exposes all three choices")
	var accepted: Button = game.order_choices[0]
	accepted.pressed.emit()
	accepted.pressed.emit()
	check(game.screen == "game" and game.run.order_id == 1 and game.run.pulses == 1,"repeated contract button cannot spend a second deposit")
	game.board.tile_pressed.emit(5)
	game.board.tile_pressed.emit(5)
	check(game.run.turn == 1 and game.run.cells[5] == 1, "rapid repeat doesn't place or spend twice")
	game.board.tile_pressed.emit(6)
	game.board.tile_pressed.emit(5)
	check(game.break_button.text.contains("+225"),"visible break label includes the confirmed order")
	var press: Button = game.break_button
	press.pressed.emit()
	press.pressed.emit()
	await process_frame
	check(game.run.score == 225 and game.run.orders_done == 1 and game.run.pulses == 1,"button spam can't duplicate a settled reward")
	game.home()
	game.start_daily()
	if game.screen == "daily_switch":
		game.play_button.pressed.emit()
	check(game.screen == "game" and game.run.mode == "daily" and game.run.record() == 0 and game.run.best == 225, "daily starts with independent score while standard record survives")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("Workshop progression scene: ", "all checks passed." if failures == 0 else str(failures)+" failed")
	quit(0 if failures == 0 else 1)
