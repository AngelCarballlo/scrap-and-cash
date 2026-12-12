extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://workshop-worker-order-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Both paths start with the same cash, press condition and hire opportunity.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=1
	y.tool=1
	y.day=4
	y.cash=476
	y.integrity=54
	y.day_mass=y.close_quota() # Completed hauling for this established shift.
	y.mass_total=y.day_mass
	y.bag[1]=1
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Patio"))
	await _touch_button(_find_button("Comprar  $420"))
	var order:=_find_button("Pedido")
	check(order!=null,"The helper can be assigned to gather the existing workshop order")
	if order==null:
		await _end()
		return
	check(root.get_visible_rect().encloses(order.get_global_rect()),"The order assignment fits the handset")
	await _touch_button(order)
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	for i in range(1840):
		if y.warehouse[1]>0 and y.warehouse[2]>0:
			break
		await process_frame
	check(y.warehouse[1]==1 and y.warehouse[2]==1 and y.warehouse[0]==0 and y.worker_site()==-1,"The carried cable counts, the helper stops at the exact order")
	check(y.integrity==54 and y.cash==56 and not y.workshop_order_done,"The helper doesn't repair or hand in the order automatically")
	var restored:=Yard.new()
	check(restored.restore(y.snapshot()) and restored.worker_focus==y.worker_focus and restored.worker_site()==-1,"The ready order survives saving")
	await go(Vector2(1.0,8.7))
	await go(Vector2(.2,5.2))
	await go(y.STASH)
	await open_action("jobs")
	var deliver:=_find_button("Entregar · $75")
	check(deliver!=null and not deliver.disabled,"Ready helper order is eligible at the warehouse only")
	var cables_before: int = y.bag[1]+y.warehouse[1]
	var pipes_before: int = y.bag[2]+y.warehouse[2]
	if deliver:
		await _touch_button(deliver)
	check(y.cash==131 and y.integrity==54 and y.workshop_order_done,"Optional handover yields $75 but doesn't restore the press")
	check(y.warehouse[1]+y.bag[1]==cables_before-2 and y.warehouse[2]+y.bag[2]==pipes_before-1 and y.worker_site()==-1,"Both stocks are consumed exactly; finished order doesn't fill the storehouse")
	check(restored.restore(y.snapshot()) and restored.worker_site()==-1,"A completed order stays stopped on reload")
	await go(Vector2(.2,5.2))
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed carries this work order through the next night")
	for i in range(1500):
		if y.day==5:
			break
		await process_frame
	check(y.day==5 and y.last_shift.shift==4 and y.worker_site()==-1,"Completed assignment is idle at dawn, after the actual raid")
	var dawn_cash: int = y.cash
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	var kit:=_find_button("Kit")
	check(kit!=null,"The player can switch back to press supplies")
	if kit:
		await _touch_button(kit)
		check(_find_button("Pedido")==null,"Completed orders can't be requested again")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		for i in range(1840):
			if y.warehouse[1]>0 and y.warehouse[2]>0:
				break
			await process_frame
		check(y.warehouse[1]==1 and y.warehouse[2]==1 and y.cash==dawn_cash,"Switching to Kit at dawn resumes collection without a new wage")
		await go(Vector2(1.0,8.7))
		await go(Vector2(-.9,8.35))
		await go(y.SERVICE)
		await open_action("machine")
		var review:Button
		for b: Button in game.overlay.find_children("*","Button",true,false):
			if b.text=="Reparar" and not b.disabled:
				review=b
		var wear_before: int = y.integrity
		check(review!=null,"The delivered kit is available to service the press the next day")
		if review:
			await _touch_button(review)
		check(y.integrity==mini(100,wear_before+38) and y.cash==dawn_cash,"Full service from the new assignment repairs without spending the order payout")
	await _end()

func _end() -> void:
	game.queue_free()
	await frames(3)
	print("Workshop helper order through actual shop touch: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
