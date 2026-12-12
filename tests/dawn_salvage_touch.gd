extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	var shape := OS.get_cmdline_user_args()
	root.size = Vector2i(844,390) if shape.has("wide") else Vector2i(320,568) if shape.has("short") else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-dawn-touch-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not await earn_boots():
		quit(1)
		return
	var yard = game.state
	if shape.has("order"):
		check(await finish_order() and yard.cash>=75,"Reserving parts through the first order funds a richer defense")
		await go(Vector2(.2,5.15))
		await go(Vector2(-.9,8.35))
		await go(yard.SCALE)
		await wait_for_press()
		await go(Vector2(-.9,8.35))
		await go(Vector2(1.0,8.7))
	elif yard.cash==0:
		# Keep a stake in the vault after buying boots.
		await go(Vector2(1,8.6))
		await go(Vector2(.2,5.15))
		await go(Vector2(2.1,3.8))
		await go(Vector2(.2,5.15))
		await frames(50)
		await go(Vector2(-.9,8.35))
		await go(yard.SCALE)
		await wait_for_press()
		await go(Vector2(-.9,8.35))
		await go(Vector2(1.0,8.7))
	var cash_before: int = yard.cash
	check(yard.can_close() and cash_before>0,"Boots, an earned stake and the quota are reached by normal play")
	await go(yard.REST)
	await frames(25)
	check(yard.phase=="night","Actual walking to the bed starts the first raid")
	await go(Vector2(1.0,8.55))
	if OS.get_cmdline_user_args().has("ignore"):
		await wait_for_dawn()
		check(yard.day==2 and yard.cash<cash_before and not yard.raid_salvage,"Doing nothing loses cash and never produces morning loot")
		check(yard.last_shift.stolen==cash_before-yard.cash and yard.last_shift.repelled==0,"Lost money appears in a report with no defeated intruders")
	else:
		for i in range(260):
			if game._context()=="hit":
				break
			await process_frame
		check(game._context()=="hit","Normal movement reaches the intruder before the safe")
		await strike()
		check(yard.raid_hp==1,"Actual action takes one life")
		await frames(18)
		await strike()
		check(yard.deterred,"Two timed touches repel the intruder")
		await wait_for_dawn()
		check(yard.day==2 and yard.cash==cash_before and yard.raid_salvage,"Successful defense creates an actual second-day opportunity")
		check(yard.last_shift.stolen==0 and yard.last_shift.repelled==1,"Actual defense appears in a report without losses")
		check(game.shift_notice.contains("Piezas"),"Morning HUD points toward the recovered stock")
		var parcel := game.world.stage.get_node_or_null("DawnSalvage") as Node3D
		check(is_instance_valid(parcel) and parcel.visible,"A pickup is physically visible by the safe")
		await go(Vector2(-.9,9.35))
		await go(Yard.DAWN_SALVAGE)
		check(yard.bag[1]==1 and yard.bag[2]==1 and not yard.raid_salvage,"Player retrieves the two parts by walking over them")
		check(not is_instance_valid(parcel) or not parcel.visible,"The parcel disappears the same time it enters the bag")
		await go(Vector2(-.9,9.35))
		await go(Vector2(-.9,8.35))
		if shape.has("order"):
			var worn: int = yard.integrity
			await go(yard.SERVICE)
			await open_action("machine")
			var full: Button
			for b: Button in game.overlay.find_children("*","Button",true,false):
				if b.text=="Reparar" and not b.disabled:
					full = b
			check(full!=null and worn<100,"Collected stock gives a real maintenance option")
			if full:
				await _touch_button(full)
			check(yard.integrity==100 and yard.kg()==0 and yard.cash==cash_before,"A real full service consumes both recovered parts without spending money")
		else:
			await go(yard.SCALE)
			await wait_for_press()
			check(yard.cash==cash_before+27 and yard.kg()==0,"Selling the exact recovered stock pays $27 with the base press")
	await after_shift()
	game.queue_free()
	await frames(3)
	print("Full opening and first-night consequence through touch: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func strike() -> void:
	var at: Vector2 = game.action_panel.get_global_rect().get_center()
	touch(at,6,true)
	await frames(1)
	touch(at,6,false)
	await frames(1)

func wait_for_press() -> void:
	for i in range(500):
		if game.state.mass_pending==0:
			break
		await process_frame

func wait_for_dawn() -> void:
	for i in range(580):
		if game.state.phase=="day":
			break
		await process_frame

func after_shift() -> void:
	pass
