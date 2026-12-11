extends SceneTree

var destination: String
var game: Control

func _initialize() -> void:
	run.call_deferred()

func settle(n: int) -> void:
	for i in range(n):
		await process_frame
		await RenderingServer.frame_post_draw

func capture(name: String) -> void:
	var frame := root.get_texture().get_image()
	if frame == null or frame.save_png(destination.path_join(name)) != OK:
		printerr("Capture failed: ", name)

func run() -> void:
	destination = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-captures"
	DirAccess.make_dir_recursive_absolute(destination.path_join("motion"))
	root.size = Vector2i(390, 844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-documented-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	root.add_child(game)
	game.sound = false
	game.run.best = 2840
	game.home()
	await settle(4)
	capture("01-taller.png")

	game.started = true
	game.run.start(1469)
	game.run.cells.assign(game.DEMO)
	game.run.next_part = 4
	game.run.turn = 23
	game.run.score = 1460
	game.run.salvage = 1100
	game.run.bonuses = 360
	game.selected = 5
	game.open_game()
	await settle(5)
	capture("02-partida.png")
	capture("motion/00.png")
	game.break_button.pressed.emit()
	for i in range(1, 23):
		await settle(1)
		capture("motion/%02d.png" % i)
	if game.run.score != 1640 or game.run.cells[5] != 0:
		printerr("Capture & actual chain points did not agree.")
		quit(1)
		return

	game.guide()
	await settle(5)
	capture("03-piezas.png")
	game.run.cells.assign([3,5,2,6,4,6,5,8,3,1,2,7,8,4,1,6])
	game.run.pulses = 0
	game.run.score = 3160
	game.run.best = 3160
	game.run.salvage = 2470
	game.run.bonuses = 690
	game.result()
	await settle(5)
	capture("04-resultado.png")

	game._surface("icon")
	var emblem = game._new_bench(Rect2(10,236,370,370),true)
	emblem.camera.size = 1.63
	emblem.prop_preview(1)
	await settle(6)
	capture("icon-runtime-source.png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("Captured four actual Godot screens and ", 23, " rendered gameplay animation frames at ", root.size)
	quit()
