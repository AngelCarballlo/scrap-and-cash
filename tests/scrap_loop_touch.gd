extends "res://tools/repair_touch.gd"

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-loop-touch-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var yard = game.state
	var initial_kg: int = yard.kg()
	await go(Vector2(-.1,5.3))
	for n in range(50):
		if yard.kg()>initial_kg:
			break
		await process_frame
	check(yard.kg()>initial_kg and yard.intro_step==yard.Intro.SELL,"Actual thumb movement collects the first material")
	await go(Vector2(-.9,8.35))
	await go(yard.SERVICE)
	# Reproduce an early repair with exactly one part left in hand.
	yard.bag.fill(0)
	yard.bag[1] = 1
	yard.integrity = 50
	await frames(2)
	await mouse(game.action_panel.get_global_rect().get_center())
	check(game.overlay_name=="machine","Actual repair action opens the maintenance panel")
	if game.overlay_name!="machine":
		quit(1)
		return
	await _touch_button(_find_button("Reparar"))
	check(yard.integrity==65 and yard.kg()==0 and yard.cash==0,"A real repair button can consume the last carried part")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	check(game.overlay_name=="" and game.intro_card.visible,"Closing the panel restores the starter objective")
	check(game.intro_title.text.contains("Recoge"),"An empty inventory should restore the gather instruction, not ask for a sale")
	var collect_pointer: Vector2 = game.intro_pointer.position
	await go(Vector2(-.9,8.35))
	await go(Vector2(-.1,5.3))
	for n in range(50):
		if yard.kg()>0:
			break
		await process_frame
	check(yard.kg()>0 and game.intro_title.text.contains("Vende"),"With new material the same objective returns to unloading")
	check(game.intro_pointer.position!=collect_pointer,"The world cue updates with the objective")
	await go(yard.SCALE)
	check(yard.kg()==0 and yard.mass_pending>0 and game.intro_title.text.contains("Procesando"),"Physical scale starts the batch and HUD shows it")
	for n in range(500):
		if yard.mass_pending==0:
			break
		await process_frame
	check(yard.cash>0 and game.receipt_text.contains("Venta"),"A complete touch loop ends with visible paid-sale feedback")
	check(game.intro_line.text.contains("Recoge"),"After the first sale the empty bag is guided to a new load")
	game.queue_free()
	await frames(2)
	print("Scrap loop touchscreen and HUD: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
