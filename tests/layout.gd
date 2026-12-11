extends SceneTree

var game
const PATH := "user://scrap-yard-layout-test.json"

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = PATH
	game.control_pause = true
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
		game._close()
	print("Layout: edge-to-edge 3D at three aspect ratios, anchored HUD, visible warehouse parts PASS")
	quit()
