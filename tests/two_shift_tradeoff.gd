extends "res://tests/dawn_salvage_touch.gd"

# Keep supply identical across investment strategies. Random layout, persistence
# and individual pickups are covered by scatter.gd and magnet_touch.gd.
class TradeRoute extends "res://scripts/scatter.gd":
	func build(yard) -> void:
		super.build(yard)
		for i in points.size():
			var slots := points[i]
			for j in slots.size():
				slots[j] = yard.sites[i].at
			points[i] = slots

func invest_in_jig() -> bool:
	return OS.get_cmdline_user_args().has("invest")

func exercise() -> void:
	var invest:=invest_in_jig()
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://two-shift-tradeoff.json"
	game.state.field = TradeRoute.new()
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	if await earn_boots() and await finish_order():
		await stock_for_choice()
		var value: int=y.cash
		if invest:
			await go(Yard.STASH)
			await open_action("jobs")
			var buy:=_find_button("Instalar · $75")
			var assessment := false
			for info: Label in game.overlay.find_children("*","Label",true,false):
				if info.text=="Sin ventaja aún":
					assessment = root.get_visible_rect().encloses(info.get_global_rect())
			check(assessment,"Before buying, the nearly new press warns that no extra repair can be used yet")

			check(buy and not buy.disabled,"You can reinvest the actual reward rather than selling the parts")
			if buy and not buy.disabled:
				await _touch_button(buy)
			check(y.service_jig and y.cash==value-75,"Guide uses real funds")
		else:
			await sell_bag()
			check(y.cash>value and not y.service_jig,"Alternative keeps cash and sells the actual parts")
		await night_and_report("night1")
		var day_racks := [Vector2(4.3,6.0),Vector2(-1.7,3.8),Vector2(4.3,6.0),Vector2(2.1,3.8),Vector2(-1.7,3.8),Vector2(4.3,6.0)]
		for pile: Vector2 in day_racks:
			if y.can_close():
				break
			await go(Vector2(.2,5.15))
			await go(pile)
			await frames(75)
			await sell_bag()
		check(y.day==2 and y.can_close(),"The second quota is reached with real new hauls")
		await night_and_report("night2")
		check(y.day==3 and y.last_shift.shift==2,"The second night's result is really saved")
		await after_two_shifts()
	game.queue_free()
	await frames(3)
	print("Two shifts with independent decision: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func stock_for_choice() -> void:
	await go(Vector2(.2,5.15))
	await go(Vector2(2.1,3.8))
	for i in range(72):
		if game.state.bag[0]>=3:
			break
		await process_frame
	await go(Vector2(.2,5.15))
	await go(Vector2(-1.7,3.8))
	for i in range(135):
		if game.state.bag[1]>=2:
			break
		await process_frame
	check(game.state.bag[0]>=3 and game.state.bag[1]>=2,"Both choices start from the same real stock")

func sell_bag() -> void:
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(Yard.SCALE)
	await wait_for_press()
	await go(Vector2(-.9,8.35))

func night_and_report(label: String) -> void:
	var y=game.state
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(Yard.REST)
	check(y.indoors,"Crossing the threshold enters the cabin")
	await walk_room(Vector2.UP,15)
	await walk_room(Vector2.LEFT,12)
	await frames(24)
	check(y.phase=="night","Actual bed closes "+label)
	await wait_for_dawn()
	print("TRADE ",label," cash=",y.cash," machine=",y.integrity," jig=",y.service_jig," receipt=",y.last_shift)

func after_two_shifts() -> void:
	pass

func walk_room(direction: Vector2, steps: int) -> void:
	var thumb: Vector2 = game.stick_track.get_global_rect().get_center()
	touch(thumb,4,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = thumb+direction*48
	root.push_input(drag,true)
	await frames(steps)
	touch(thumb,4,false)
	await frames(2)
