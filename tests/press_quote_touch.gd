extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568) if OS.get_cmdline_user_args().has("small") else Vector2i(390,844)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://quote-touch-run.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established workshop; movement, collection and payment are regular scene input.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	await go(Vector2(.2,5.15))
	await go(Vector2(2.1,3.8))
	for i in range(72):
		if y.kg()>=3:
			break
		await process_frame
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await frames(3)
	var q: Dictionary=y.nearby_sale_quote()
	check(not q.is_empty() and y.mass_pending==0 and y.cash==0,"Walking up the side leaves stock in the sack with no cash awarded")
	if not q.is_empty():
		check(game.status_panel.visible and game.status_label.text.contains("Saco: $"+str(int(q.total))),"The movement shows the expected price before the intake")
		check(root.get_visible_rect().encloses(game.status_label.get_global_rect()),"The quote fits the actual screen")
		await go(Yard.SCALE)
		for i in range(500):
			if y.cash>0:
				break
			await process_frame
		check(y.cash==q.total and y.kg()==0 and y.nearby_sale_quote().is_empty(),"Choosing to walk onto the intake pays the quoted amount once")
	game.queue_free()
	await frames(3)
	print("Press quote through actual haul: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
