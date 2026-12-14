extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var interrupted:=not OS.get_cmdline_user_args().has("clear")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://freight-wait-space-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Dársena save: project bought, one paid porter, 10kg free and a loose can carried.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.pack=2
	y.boots=1
	y.cash=2800
	y.workers=1
	y.projects["dispatch"]=true
	y.warehouse[0]=16
	y.warehouse[2]=2
	y.warehouse[8]=4
	y.warehouse[9]=1
	y.bag[0]=1
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	var baseline_stock:int=y.stock[18]
	await open_freight()
	var send:=game.overlay.find_child("FreightFirst",true,false) as Button
	check(send and not send.disabled and y.storage_capacity()-y.stored()==10,"Paid project can send exactly one compressor into the free space")
	if not send or send.disabled:
		quit(1)
		return
	await _touch_button(send)
	check(y.worker_freight==9 and y.worker_freight_site==18,"Real chart order pins the single west trip")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.7))
	await go(Vector2(-.9,8.35))
	await go(Vector2(.2,5.15))
	await go(Yard.STASH)
	while y.worker_clock<13.0 and y.worker_freight>=0:
		await process_frame
	await open_action("jobs")
	var before:float=y.worker_clock
	var pose:Vector3=game.world.staff[0].position
	if interrupted:
		var store:=game.overlay.find_child("WarehousePart00",true,false) as Button
		check(store and not store.disabled,"Existing warehouse can temporarily store one carried can")
		if store:
			await _touch_button(store)
		check(y.storage_capacity()-y.stored()==9 and y.freight_problem(9).contains("espacio"),"One physical can prevents 10kg compressor from fitting")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	if interrupted:
		await frames(48)
		print("PAUSE original=",before," held=",y.worker_clock," stock=",y.stock[18]," rack=",game.world.staff_loads[0].visible)
		check(is_equal_approx(y.worker_clock,before) and y.stock[18]==baseline_stock and y.warehouse[9]==1 and game.world.staff_loads[0].visible and game.world.staff[0].position.distance_to(pose)<.02,"A returning worker visibly waits without resetting or delivering over capacity")
		await go(Vector2(.2,5.15))
		await go(Vector2(-.9,8.35))
		await go(Vector2(1.0,8.7))
		await go(y.SHOP)
		await open_freight()
		var wait_label:=game.overlay.find_child("FreightSource",true,false) as Label
		check(wait_label and wait_label.text.contains("En espera") and wait_label.text.contains("falta espacio") and root.get_visible_rect().encloses(wait_label.get_global_rect()) and _find_button("Cancelar viaje")!=null,"Existing map explains the pause and still offers cancel")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await go(Vector2(1.0,8.7))
		await go(Vector2(-.9,8.35))
		await go(Vector2(.2,5.15))
		await go(Yard.STASH)
		var file:String=game.save_path
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game.queue_free()
		await frames(3)
		game=(load("res://main.tscn") as PackedScene).instantiate()
		game.save_path=file
		root.add_child(game)
		await frames(4)
		game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		y=game.state
		check(y.worker_freight_site==18 and y.warehouse[9]==1 and is_equal_approx(y.worker_clock,before),"Disk restore keeps the same blocked pose, source and clock")
		await open_action("jobs")
		await _touch_button(_find_button("Retirar una"))
		var withdraw:=game.overlay.find_child("WarehousePart00",true,false) as Button
		check(withdraw and not withdraw.disabled,"One deliberate withdrawal clears the real block")
		if withdraw:
			await _touch_button(withdraw)
		check(y.storage_capacity()-y.stored()==10,"Exactly the minimum destination space is again available")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
	var from:float=y.elapsed
	for i in range(1400):
		if y.worker_freight<0:
			break
		await process_frame
	var delivery:float=y.elapsed-from
	check(y.worker_freight<0 and y.warehouse[9]==2 and y.stock[18]==baseline_stock-1 and y.stored()==y.storage_capacity(),"One delivery consumes exactly one source part and fills but never expands the warehouse")
	check(delivery<7 and y.cash==2800 and y.day_mass==0,"Only the last segment remains, with no payout or production quota")
	print("RESUME congested=",interrupted," original=",before," seconds=",delivery," warehouse kg=",y.stored()," source stock=",y.stock[18])
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func open_freight() -> void:
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	await _touch_button(game.overlay.get_node("Card/ProjectMap_sorter_09"))
