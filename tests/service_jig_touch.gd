extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568) if OS.get_cmdline_user_args().has("small") else Vector2i(390,844)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://service-jig-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	if await earn_boots() and await finish_order():
		await go(Vector2(.2,5.15))
		await go(Vector2(2.1,3.8))
		for i in range(72):
			if y.bag[0]>=3:
				break
			await process_frame
		await go(Vector2(.2,5.15))
		await go(Vector2(-1.7,3.8))
		for i in range(135):
			if y.bag[1]>=2:
				break
			await process_frame
		await go(Yard.STASH)
		await open_action("jobs")
		var install:=_find_button("Instalar · $75")
		check(install!=null and not install.disabled and root.get_visible_rect().encloses(install.get_global_rect()),"The second project uses actual extra hauls and fits the warehouse UI")
		if install and not install.disabled:
			await _touch_button(install)
			check(y.service_jig and game.overlay_name=="" and game.world.service_jig.visible,"The project visibly installs on the running press")
			var save_path: String=game.save_path
			game.queue_free()
			await frames(3)
			game=(load("res://main.tscn") as PackedScene).instantiate()
			game.save_path=save_path
			root.add_child(game)
			await frames(4)
			check(game.state.service_jig and game.world.service_jig.visible,"The installed part returns on reload")
			y=game.state
			game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
			# Isolate the repair comparison: use the same intact bench at a known worn value.
			y.integrity=65
			y.warehouse[0]=1
			await go(Vector2(-.9,8.35))
			await go(Yard.SERVICE)
			await open_action("machine")
			var repair:=_find_button("Reparar")
			check(repair!=null and not repair.disabled,"A real tap triggers the improved explicit repair, not passive auto-repair")
			if repair and not repair.disabled:
				await _touch_button(repair)
				check(y.integrity==88,"The installed guide repairs 23, not the original 15")
	game.queue_free()
	await frames(3)
	print("Second workshop project through touch: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
