extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://workshop-crew-reserve-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established workshop without a service guide, stocked from the fixture's prior shift.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=2
	y.tool=2
	y.day=6
	y.cash=1580
	y.integrity=54
	y.workshop_order_done=true
	y.warehouse[0]=1
	y.warehouse[2]=2
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Patio"))
	await _touch_button(_find_button("Comprar  $420"))
	await _touch_button(_find_button("Tubos"))
	await _touch_button(_find_button("Comprar  $1.100"))
	await _touch_button(game.overlay.find_child("SecondWorkerKit",true,false))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	for i in range(940):
		if y.warehouse[1]>0 and y.warehouse[2]>=3:
			break
		await process_frame
	check(not y.service_jig and y.warehouse[1]==1 and y.warehouse[2]>=3,"Actual split shift delivers stocked cable and additional tubes without a guide")
	await go(Vector2(1.0,8.7))
	await go(Vector2(.2,5.15))
	await go(y.STASH)
	await open_action("jobs")
	var bulk:=_find_button("Recoger del almacén")
	var keep: Button = game.overlay.get_node_or_null("Card/WithdrawSurplus")
	check(keep!=null,"The existing protected transfer is available when the crew keeps a kit, not just with the guide")
	if keep:
		check(bulk!=null and not bulk.get_global_rect().intersects(keep.get_global_rect()) and root.get_visible_rect().encloses(keep.get_global_rect()),"Both intentional choices fit on compact mobile with the guide offer visible")
		var deposit:=_find_button("Guardar lo que llevas")
		if deposit and not deposit.disabled:
			await _touch_button(deposit)
		keep = game.overlay.get_node_or_null("Card/WithdrawSurplus")
		var quote: int = y.surplus_load_kg()
		check(quote>0 and keep.text.contains(str(quote)+" kg") and keep.text.contains("sin tocar el kit"),"Transfers still show the exact mass before committing")
		await _touch_button(keep)
		check(y.kg()==quote and y.cash==60 and y.warehouse[1]>=1 and y.warehouse[2]>=1,"Moving only the surplus neither pays nor clears reserved repair parts")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await go(Vector2(.2,5.15))
		await go(Vector2(-.9,8.35))
		await go(y.SCALE)
		await wait_for_press()
		check(y.cash>60 and y.warehouse[1]>=1 and y.warehouse[2]>=1,"The real press pays for the supplied parts without burning the reserve")
		await go(Vector2(-.9,8.35))
		await go(y.SERVICE)
		await open_action("machine")
		var review:Button
		for b: Button in game.overlay.find_children("*","Button",true,false):
			if b.text=="Reparar" and not b.disabled:
				review=b
		if review:
			var before_cash: int = y.cash
			var before_press: int = y.integrity
			await _touch_button(review)
			check(y.integrity==mini(100,before_press+38) and y.cash==before_cash,"The same reserve still services the press on player command after selling")
		else:
			check(false,"Complete service is not available after the trip")
	game.queue_free()
	await frames(3)
	print("Keep a crew-supplied kit while selling the surplus: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
