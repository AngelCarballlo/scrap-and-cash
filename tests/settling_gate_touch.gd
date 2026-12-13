extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var relay:=OS.get_cmdline_user_args().has("relay")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://dock-ascent-proof-%s.json" % str(relay)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Late Muelle fixture, Pinza already paid. Both gates need the sale and the processed mass.
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.day=6
	y.tool=3
	y.pack=2
	y.boots=1
	y.cash=7350
	y.mass_total=420
	y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	y.position=Vector2(.2,-8.60)
	await go(Vector2(-3.9,-8.2))
	await frames(175)
	check(y.bag[6]==4 and y.kg()==28 and y.energy>35,"Four actual heavy motors fill both arms before choosing a port")
	var start:float=y.elapsed
	await go(Vector2(.2,-8.60))
	if relay:
		await go(Vector2(-.15,-10.65))
		await go(Yard.COAST.RELAY)
	else:
		await go(Vector2(.2,5.15))
		await go(Vector2(-.9,8.35))
		await go(Yard.SCALE)
	var credited:int=y.money_pending
	check(credited==272 and y.mass_pending==28,"Exact same committed lot, with the original $272 quote")
	if relay:
		await go(Vector2(-.15,-10.65))
	else:
		await go(Vector2(-.9,8.35))
		await go(Vector2(.2,5.15))
	await go(Vector2(-.15,-15.45))
	check(game.gate_pay.visible,"Walking to the original threshold finds the pay control")
	var finger_pos:Vector2=game.gate_pay.get_global_rect().get_center()
	var prehold:bool=y.mass_pending>0
	check(prehold,"Actual pending batch is still in flight upon reaching the gate")
	if prehold:
		check(game.gate_pay.disabled and y.cash==7350 and y.mass_total==420,"Gate does not spend pending money or credit tonnage before sale settles")
		touch(finger_pos,7,true)
		await frames(2)
	for i in range(1200):
		if y.mass_pending==0:
			break
		await process_frame
	check(game.gate_pay.disabled,"The price is funded but the purchase remains disabled during the original press")
	if prehold:
		touch(finger_pos,7,false)
		await frames(2)
		check(y.zone==2,"A held disabled control never spends when released after settlement")
	print("GATE prehold=",prehold," zone=",y.zone)
	check(y.cash==7622 and y.mass_total==448 and not game.gate_pay.disabled,"The same gate enables when physical sale has settled")
	if not game.gate_pay.disabled:
		await _touch_button(game.gate_pay)
	check(y.cash==22 and y.zone==3,"One tap pays exactly once, with the old gate now open")
	print("ASCENT relay=",relay," elapsed=",y.elapsed-start," cash=",y.cash," kg_total=",y.mass_total," energy=",y.energy)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
