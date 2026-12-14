extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size = Vector2i(890,440) if OS.get_cmdline_user_args().has("wide") else Vector2i(390,844)
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://night-test.json"
	root.add_child(game)
	await frames(4)
	var y = game.state
	y.position = y.REST
	y.enter_cabin()
	y.room_position = Vector2(-1,0)
	y.cash = 800
	y.energy = 0
	check(not y.dog and y.watch.towers.count(0)==5,"No automatic defense")
	check(y.close_shift(),"Sleep at the bed")
	game._flush_event()
	await frames(5)
	check(y.night_clock==0 and game.narrator.visible and game.world.cabin.visible,"Story pauses the raid")
	for lane in y.watch.lanes:
		check(lane.size()>1 and lane[-1].distance_to(y.VAULT)<1.2,"Every lane reaches the vault")
	await _touch_button(game.skip)
	check(y.watch.told and not game.narrator.visible,"Skip with a finger")
	await frames(34)
	check(not game.world.worker.visible,"Robot stays asleep")
	if y.watch.wave==1:
		var at: Vector2 = game.world.night_view.target(0)
		check(root.get_visible_rect().has_point(at),"Visible first intruder")
		touch(at,7,true)
		emulated_mouse(at,true)
		touch(at,7,false)
		emulated_mouse(at,false)
		check(y.watch.enemies[0].hp==2,"Tap with emulated click costs exactly one HP")
	else:
		check(false,"First wave starts")
	await _touch_button(game.speed_button)
	check(game.fast_night,"Speed button")
	await _touch_button(game.speed_button)
	for i in 50:
		if y.phase=="day": break
		for j in y.watch.enemies.size():
			if y.watch.enemies[j].state in ["waiting","done"]: continue
			var target: Vector2 = game.world.night_view.target(j)
			touch(target,4,true)
			touch(target,4,false)
			break
		await frames(15)
	check(y.watch.barks==0 and not is_instance_valid(game.world.dog),"No dog before purchase")
	check(y.day==2 and y.cash==800 and y.last_shift.repelled==5,"No purchase needed")
	check(game.world.worker.visible and not game.night_top.visible,"Day controls return")
	y.intro_step = y.Intro.DONE
	y.position = y.SHOP
	y.bag[1] = 2
	y.bag[2] = 1
	game.shop_tab = "security"
	game.shop()
	await frames(3)
	var fix := _find_button("Reparar")
	if fix: await _touch_button(fix)
	check(y.watch.towers[0]==1 and y.kg()==0,"Repair from the shop")
	var buy := _find_button("$280")
	if buy: await _touch_button(buy)
	game._close()
	await frames(3)
	check(y.dog and y.cash==520 and is_instance_valid(game.world.dog),"Purchase Tuerca")
	game.queue_free()
	await frames(3)
	print("Night touch ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func wait_for_press() -> void:
	for i in range(500):
		if game.state.mass_pending==0:
			break
		await process_frame

func wait_for_dawn() -> void:
	game._end_story()
	for i in range(1400):
		for j in game.state.watch.enemies.size():
			if game.state.watch.tap(j): break
		if game.state.phase=="day":
			break
		await process_frame
