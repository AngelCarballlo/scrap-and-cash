extends SceneTree

var game
const PATH := "user://scrap-yard-layout-test.json"

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = PATH
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	root.add_child(game)
	await process_frame
	for profile: Vector2 in [Vector2(390,844),Vector2(390,940),Vector2(475,844)]:
		game.size = profile
		await process_frame
		if game.world.size != profile or game.world.position != Vector2.ZERO or game.world.viewport.size != Vector2i(profile):
			printerr("3D view failed to fill ",profile)
			quit(1)
			return
		if game.top.position.x+195 != profile.x/2.0 or game.bottom.position.y != profile.y-844:
			printerr("HUD moved off its edge or center at ",profile)
			quit(1)
			return
		game.chart()
		var tile_group: Control = game.overlay.get_node("Card")
		if tile_group.position != (profile-Vector2(390,844))*.5 or not tile_group.has_node("CoastChart"):
			printerr("Chart pictures did not lay out or load")
			quit(1)
			return
		var closer := tile_group.get_node_or_null("CloseModal") as Button
		if not closer or closer.text != "×" or closer.position.y >= 164 or minf(closer.size.x,closer.size.y)<44:
			printerr("Chart requires the shared 44-point top-right X")
			quit(1)
			return
		game._close()
	game.size = Vector2(1580,844)
	await process_frame
	if game.world.viewport.size != Vector2i(1580,844) or not game.get_global_rect().encloses(game.find_child("YardSettings",true,false).get_global_rect()):
		printerr("Landscape must fill the display and keep settings accessible")
		quit(1)
		return
	print("Layout and map PASS")
	game.queue_free()
	await process_frame
	quit()
