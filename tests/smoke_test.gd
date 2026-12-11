extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, name: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", name)

func exercise() -> void:
	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		printerr("FAIL: real scene missing")
		quit(1)
		return
	var game = scene.instantiate()
	game.save_path = "user://scrap-smoke.json"
	game.reduced_motion = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	root.add_child(game)
	await process_frame
	check(game.screen == "home", "entry point opens the workshop")
	game.play_button.pressed.emit()
	check(game.screen == "game" and game.run.cells.count(0) == 16, "start button opens empty run")
	game.run.next_part = 1
	game.board.tile_pressed.emit(5)
	check(game.run.cells[5] == 1, "touching a free cell places the next part")
	game.run.next_part = 3
	game.board.tile_pressed.emit(6)
	game.board.tile_pressed.emit(5)
	check(game.break_button.disabled == false and game.run.chain(5) == [5, 6], "occupied cell previews a real chain")
	game.break_button.pressed.emit()
	await process_frame
	check(game.run.score > 0 and game.run.pulses == 1 and game.run.cells[6] == 0, "button clears the chain and saves awarded points")
	var saved: Dictionary = game.run.snapshot()
	game.queue_free()
	await process_frame
	game = scene.instantiate()
	game.save_path = "user://scrap-smoke.json"
	root.add_child(game)
	await process_frame
	game.play_button.pressed.emit()
	check(game.run.snapshot() == saved, "new instance resumes the same run and record")
	game.guide()
	check(game.screen == "guide", "part guide opens from a run")
	game.open_game()
	game.run.cells.fill(8)
	game.run.cells[0] = 0
	game.run.next_part = 8
	game.run.pulses = 0
	game.board.tile_pressed.emit(0)
	check(game.screen == "result" and game.run.ended(), "full exhausted board routes to result")
	game.play_button.pressed.emit()
	check(game.screen == "game" and game.run.cells.count(0) == 16 and game.run.best == saved["best"], "retry button starts fresh without erasing record")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("Scrap & Cash native scene smoke: ", "all checks passed." if failures == 0 else str(failures) + " failed")
	quit(0 if failures == 0 else 1)
