extends "res://tools/coast_touch.gd"

const SAVE := "user://repair-touch-proof.json"

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-repair"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390,844)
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
	await mouse(ACTION)
	check(game.overlay_name=="machine","The wrench opens maintenance")
	await mouse(Vector2(193,410))
	check(y.integrity==65 and y.kg()==retained-2 and y.mass_pending==0,"Actual quick repair spends exactly one cable")
	capture("02-reparado")
	await mouse(Vector2(193,768))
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
