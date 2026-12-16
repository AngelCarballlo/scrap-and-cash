extends SceneTree

var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.size = Vector2i(320,568)
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://night-status-icons-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	game.state.central_awake = true # These checks exercise the watch after the first sale.
	game.state.phase = "night"
	game.state.day = 4
	for i in 4:
		await process_frame
	var card: Control = game.night_top
	var moon := card.get_node_or_null("NightStart") as TextureRect
	var dawn := card.get_node_or_null("NightFinish") as TextureRect
	check(card.visible and moon!=null and dawn!=null,"The night status has dedicated start and finish glyphs")
	if moon!=null and dawn!=null:
		var first: Rect2 = game.wave_bars[0].get_rect()
		var last: Rect2 = game.wave_bars[2].get_rect()
		check(moon.texture.resource_path.ends_with("/night.svg") and dawn.texture.resource_path.ends_with("/dawn.svg"),"A moon marks the start and a rising sun marks the end")
		check(moon.size==dawn.size and moon.position.x==card.size.x-dawn.position.x-dawn.size.x,"The icons use matching visual footprints with mirrored margins")
		check(is_equal_approx(moon.get_rect().get_center().y,first.get_center().y)
			and is_equal_approx(dawn.get_rect().get_center().y,last.get_center().y),"Both icons align with the three wave bars")
		check(moon.get_rect().end.x<first.position.x and dawn.position.x>last.end.x
			and moon.mouse_filter==Control.MOUSE_FILTER_IGNORE and dawn.mouse_filter==Control.MOUSE_FILTER_IGNORE,
			"The icons bracket the progress strip and don't intercept input")
	game.queue_free()
	await process_frame
	print("Night status glyphs: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
