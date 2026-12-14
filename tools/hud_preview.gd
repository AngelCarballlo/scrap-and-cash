extends SceneTree

var game
var out: String

func _initialize() -> void:
	exercise.call_deferred()

func settle(n: int) -> void:
	for i in range(n):
		await process_frame
		await RenderingServer.frame_post_draw

func capture(name_: String) -> void:
	await settle(12)
	var image := root.get_texture().get_image()
	if image == null or image.save_png(out.path_join(name_ + ".png")) != OK:
		push_error("Cannot capture " + name_)
		quit(1)

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/hud-preview"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://hud-preview-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 48732
	root.add_child(game)
	await capture("01-inicio")
	game.state.intro_step = game.state.Intro.DONE
	game.state.cash = 320
	game.state.energy = 73
	game.state.bag[0] = 2
	game.state.position = game.state.SHOP
	await capture("02-dia")
	game.shop()
	await capture("03-tienda")
	game._close()
	game.state.position = Vector2(0,8.7)
	game.state.energy = 22
	await capture("05-energia-baja")
	game.guide()
	await capture("06-ajustes")
	game._close()
	game.state.phase = "night"
	game.state.watch.begin(game.state)
	game._end_story()
	await capture("04-noche")
	game.queue_free()
	await settle(2)
	quit()
