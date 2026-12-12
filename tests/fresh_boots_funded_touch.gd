extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://first-short-boot-route.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	check(y.cash==0 and y.energy==100 and y.kg()==0 and y.intro_step==Yard.Intro.PICK,"No seed or preset state")
	await go(Vector2(-.1,5.3))
	await frames(32)
	await go(y.SCALE)
	await wait_for_press()
	print("FIRST cash=",y.cash)
	await collect(Vector2(4.3,6.0),2,2)
	await sell()
	await collect(Vector2(-1.7,3.8),1,4)
	await sell()
	await collect(Vector2(4.3,6.0),2,1)
	check(y.cash==484 and y.kg()==3 and y.intro_step==Yard.Intro.BOOTS,"Real starter sales and one tube reproduce a funded but far-from-full load")
	check(game.intro_line.text.contains("Vende") and points_at(y.SCALE),"The intro guides a small but sufficient load to the real press, not another pile")
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(y.SCALE)
	check(y.cash==484 and y.mass_pending==3 and y.money_pending==16,"The unchanged queue genuinely owes only the remaining $16")
	check(game.intro_line.text=="Este cobro paga las botas." and not game.intro_pointer.visible,"While funded cash is in flight, don't point the player to more stock or a locked shop")
	await wait_for_press()
	check(y.cash==500 and game.intro_line.text.contains("Puesto de mejoras") and points_at(y.SHOP),"After settlement the usual physical shop becomes the next target")
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	var boots:=_find_button("Comprar · $500")
	check(boots!=null and not boots.disabled,"A real touch on the quoted purchase buys the usual $500 boots")
	if boots and not boots.disabled:
		await _touch_button(boots)
		check(y.boots==1 and y.cash==0 and not game.intro_card.visible,"No startup economy or tutorial phase changed")
		await collect(Vector2(2.1,3.8),0,3)
		await sell()
		var earned:int=y.cash
		await go(Vector2(-.9,8.35))
		await go(Vector2(1.0,8.7))
		await go(y.REST)
		await frames(24)
		check(y.phase=="night" and earned>0,"A real follow-up sale and the physical bed start the first night with a stake")
		await go(Vector2(1.0,8.55))
		for i in range(260):
			if game._context()=="hit":
				break
			await process_frame
		check(game._context()=="hit","Actual reachable first intruder offers the original action")
		if game._context()=="hit":
			await strike()
			await frames(18)
			await strike()
		await wait_for_dawn()
		check(y.day==2 and y.last_shift.repelled==1 and y.cash==earned,"Two real taps end the original first raid; the opening proceeds to dawn")
		print("DAWN cash=",y.cash," receipt=",y.last_shift)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func points_at(at:Vector2) -> bool:
	var canvas:Vector2=game.size
	var px:Vector2=game.world.cam.unproject_position(Vector3(at.x,.3,at.y))
	px = Vector2(clampf(px.x,22.0,canvas.x-24.0),clampf(px.y,game.top.position.y+157.0*game.top.scale.y,canvas.y-135.0))
	return game.intro_pointer.visible and (game.intro_pointer.position+Vector2(13,25)).distance_to(px)<.1

func collect(pile:Vector2,part:int,pieces:int) -> void:
	await go(Vector2(-.9,8.35))
	await go(Vector2(.2,5.15))
	await go(pile)
	for i in range(160):
		if game.state.bag[part]>=pieces:
			break
		await process_frame
	print("PICK ",part," actual=",game.state.bag," kg=",game.state.kg())

func sell() -> void:
	var y=game.state
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(y.SCALE)
	print("FEED ",y.mass_pending," cash=",y.cash," pending=",y.money_pending)
	await wait_for_press()
	print("SALE cash=",y.cash," energy=",y.energy)
