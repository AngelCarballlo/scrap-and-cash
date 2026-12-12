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
		game.state.warehouse[1] = 2
		game.jobs()
		var tile_group: Control = game.overlay.get_node("Card")
		if tile_group.position != (profile-Vector2(390,844))*.5 or game.thumbs.values().has(null) or not game.thumbs.has(1):
			printerr("Warehouse pictures did not lay out or load")
			quit(1)
			return
		var closer := tile_group.get_node_or_null("CloseModal") as Button
		if not closer or closer.text != "×" or closer.position.y >= 164 or minf(closer.size.x,closer.size.y)<44:
			printerr("Warehouse requires the shared 44-point top-right X")
			quit(1)
			return
		game._close()
	game.size = Vector2(1580,844)
	await process_frame
	if game.world.viewport.size != Vector2i(1580,844) or game.get("stick_track")==null:
		printerr("Landscape must fill the display and provide actual separated controls")
		quit(1)
		return
	var origin: float = game.global_position.x
	if game.stick_track.get_global_rect().get_center().x-origin>250 or game.action_panel.get_global_rect().get_center().x-origin<1330:
		printerr("Landscape left/right controls must remain reachable by their respective thumbs")
		quit(1)
		return
	print("Layout: edge-to-edge 3D at three aspect ratios, anchored HUD, visible warehouse parts PASS")
	quit()
