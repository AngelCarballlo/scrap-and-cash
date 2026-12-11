extends SceneTree

var game
func _initialize() -> void:
	exercise.call_deferred()

func click(pt: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pt
	event.global_position = pt
	event.pressed = true
	root.push_input(event,true)
	var up: InputEventMouseButton = event.duplicate()
	up.pressed = false
	root.push_input(up,true)

func tile(i: int) -> void:
	var b = game.board
	var logical: Vector2 = b.camera.unproject_position(b.place_point(i)+Vector3(0,.82,0))
	click(b.global_position+logical)

func fail(why: String) -> void:
	printerr(why)
	quit(1)

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-polish-real-click.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	root.add_child(game)
	await process_frame
	await RenderingServer.frame_post_draw
	click(Vector2(195,634))
	await process_frame
	if game.screen != "game":
		fail("Start did not route through the real Button")
		return
	click(Vector2(195,273))
	await process_frame
	if game.screen != "orders":
		fail("Order button did not open")
		return
	click(Vector2(195,292))
	await process_frame
	await RenderingServer.frame_post_draw
	if game.run.order_id != 1 or game.run.pulses != 1:
		fail("Contract did not take exactly one charge")
		return
	tile(5)
	tile(5)
	await process_frame
	if game.run.cells[5] != 1 or game.run.turn != 1:
		fail("3D position did not select/settle the true cell or rapid repeat placed twice")
		return
	tile(6)
	tile(5)
	await process_frame
	if game.selected != 5 or not game.break_button.text.contains("+225") or game.next_name.text != "Ventilador":
		fail("Correct selection, next draw or quote not shown")
		return
	click(Vector2(194,730))
	click(Vector2(194,730))
	await create_timer(.61).timeout
	if game.run.cells[5] != 0 or game.run.score != 225 or game.run.orders_done != 1 or game.run.pulses != 1:
		fail("A real click or rapid repeat did not yield the exact one-shot quote and refund")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("Real viewport input: title → pick contract → project/tap parts → quote → animate one payout. Passed.")
	quit()
