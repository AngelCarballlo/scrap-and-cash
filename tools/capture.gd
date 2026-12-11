extends SceneTree

var destination: String
var game: Control
var failed := false

func _initialize() -> void:
	run.call_deferred()

func settle(n: int) -> void:
	for i in range(n):
		await process_frame
		await RenderingServer.frame_post_draw

func capture(name: String) -> void:
	var frame := root.get_texture().get_image()
	if frame == null or frame.save_png(destination.path_join(name)) != OK:
		printerr("Capture failed: ",name)
		failed = true

func run() -> void:
	destination = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-captures"
	DirAccess.make_dir_recursive_absolute(destination.path_join("motion"))
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-polish-preview.json"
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
	game.run.turn = 17
	game.run.charge_progress = 3
	game.run.score = 1460
	game.run.salvage = 1100
	game.run.bonuses = 360
	game.open_game()
	game.order_button.pressed.emit()
	await settle(4)
	capture("03-encargos.png")
	game.order_choices[1].pressed.emit()
	game.board.tile_pressed.emit(5)
	await settle(4)
	capture("02-partida.png")
	capture("motion/00.png")
	game.break_button.pressed.emit()
	for i in range(1,23):
		await settle(1)
		capture("motion/%02d.png" % i)
	if game.run.score != 1800 or game.run.cells[5] != 0 or game.run.orders_done != 1:
		printerr("Capture and exact chain/contract payout failed.")
		quit(1)
		return

	game.run.cells.assign([3,5,2,6,4,6,5,8,3,1,2,7,8,4,1,6])
	game.run.pulses = 0
	game.run.score = 3160
	game.run.best = 3160
	game.run.salvage = 2310
	game.run.bonuses = 690
	game.run.order_points = 160
	game.result()
	await settle(5)
	capture("04-resultado.png")

	game._surface("icon")
	var emblem = game._new_bench(Rect2(10,236,370,370),true)
	emblem.camera.size = 1.63
	emblem.prop_preview(1)
	await settle(4)
	capture("icon-runtime-source.png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("Captured four actual Godot screens and 23 contract resolution frames at ",root.size)
	quit(1 if failed else 0)
