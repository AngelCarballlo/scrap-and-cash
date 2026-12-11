extends "res://tools/coast_touch.gd"

const SAVE := "user://repair-touch-proof.json"

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-repair"
	DirAccess.make_dir_recursive_absolute(out)
	var wide := OS.get_cmdline_user_args().has("wide")
	root.size = Vector2i(844,390) if wide else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+tail))
	game.save_path = SAVE
	root.add_child(game)
	await frames(4)
	var y = game.state
	var scene := game.world.viewport as SubViewport
	scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y.integrity = 50 # Established damaged press; both stock and repair input are earned.
	await go(Vector2(-.1,5.3))
	for i in range(32):
		await process_frame
	check(y.kg()>0,"Walk naturally collects the first repair stock")
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	var retained: int = y.kg()
	check(retained>0 and y.mass_pending==0 and game._context()=="repair","Actual approach to the service mat preserves carried scrap")
	scene.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(2)
	capture("01-lateral")
	var opener: Vector2 = game.action_panel.get_global_rect().get_center()
	touch(opener,5,true)
	await frames(1)
	check(game.overlay_name=="","A touch press alone can't open a panel under the same finger")
	emulated_mouse(opener,true)
	await frames(1)
	touch(opener,5,false)
	await frames(1)
	emulated_mouse(opener,false)
	await frames(1)
	check(game.overlay_name=="machine","Raw touch with its emulated click opens and stays open")
	if game.overlay_name!="machine":
		quit(1)
		return
	var closer := game.overlay.get_node("Card/CloseModal") as Button
	check(not closer.get_global_rect().intersects(game.action_panel.get_global_rect()),"Close is visually separate from the wrench hot zone")
	capture("02-abierto")
	await _touch_button(_find_button("Reparar"))
	check(y.integrity==65 and y.kg()==retained-2 and y.mass_pending==0,"Actual quick repair spends exactly one cable")
	capture("03-reparado")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	check(game.overlay_name=="","The separate Close responds to a fresh touch")
	emulated_mouse(opener,true)
	await frames(1)
	touch(opener,6,true)
	await frames(1)
	emulated_mouse(opener,false)
	await frames(1)
	touch(opener,6,false)
	await frames(1)
	check(game.overlay_name=="machine","Earlier emulated mouse does not double-activate or consume the real touch")
	if game.overlay_name!="machine":
		quit(1)
		return
	await mouse(game.overlay.get_node("Card/CloseModal").get_global_rect().get_center())
	scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await go(y.SCALE)
	check(y.mass_pending>0 and y.kg()==0,"Walking onto the other mat still feeds remaining scrap with no button")
	for i in range(330):
		if y.mass_pending==0:
			break
		await process_frame
	check(y.cash>0 and y.mass_pending==0,"The physical crusher still pays the sale")
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+tail))
	game.queue_free()
	await process_frame
	await process_frame
	print("Repair touch: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)


func emulated_mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.device = InputEvent.DEVICE_ID_EMULATION
	event.pressed = down
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	root.push_input(event,true)

func _find_button(copy: String) -> Button:
	for node in game.overlay.find_children("*","Button",true,false):
		if node.text==copy:
			return node
	return null

func _touch_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	touch(at,7,true)
	emulated_mouse(at,true)
	await frames(1)
	touch(at,7,false)
	emulated_mouse(at,false)
	await frames(2)
