extends "res://tests/fresh_boots_funded_touch.gd"

func exercise() -> void:
	var delay:=not OS.get_cmdline_user_args().has("boots-first")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://fresh-boots-then-prybar-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	check(y.cash==0 and y.energy==100 and y.kg()==0 and y.intro_step==Yard.Intro.PICK,"Start from a real fresh $0")
	await go(Vector2(-.1,5.3))
	await frames(32)
	await go(y.SCALE)
	await wait_for_press()
	await collect(Vector2(4.3,6.0),2,2)
	await sell()
	await collect(Vector2(-1.7,3.8),1,4)
	await sell()
	await collect(Vector2(4.3,6.0),2,1)
	await sell()
	check(y.cash==500 and y.kg()==0 and y.boots==0 and y.tool==0,"First boots are genuinely funded, not bought or pre-seeded")
	if not delay:
		await approach_shop()
		await buy_boots(false)
		await go(Vector2(1.0,8.7))
		await go(Vector2(-.9,8.35))
	var original:float=y.elapsed
	await go(Vector2(0,8.7))
	await go(Vector2(0,9.52))
	await go(Vector2(-7.6,9.52))
	await go(Vector2(-10.7,9.52))
	await go(Vector2(-10.7,6.48))
	check((y.salvage&1)==1 and y.cash==(548 if delay else 48),"Actual optional west cache contributes $48, not edited wealth")
	await go(Vector2(-11.65,6.45))
	await go(Vector2(-11.65,5.15))
	await go(Vector2(-7.8,5.2))
	await frames(150)
	var haul:int=y.kg()
	print("EXTRA BAG ",y.bag)
	await go(Vector2(-7.25,5.2))
	await go(Vector2(-7.25,9.52))
	await go(Vector2(0,9.52))
	await go(Vector2(0,8.7))
	await go(Vector2(-.9,8.35))
	await go(Yard.SCALE)
	var extra:int=y.money_pending
	check(haul>0 and extra>=38,"The single extra carried lot plus the cache pays for the actual first tool")
	await wait_for_press()
	check(y.cash==(548 if delay else 48)+extra and y.kg()==0,"One extra invoice, sale, and no free tool")
	print("OPTIONAL delay=",delay," actual_extra=",extra," initial kg=",haul," cash=",y.cash," duration=",y.elapsed-original)
	await approach_shop()
	if delay:
		await buy_boots(true)
		# Baseline intentionally recovers with a second shop open so both orders can be played.
		if game.overlay==null:
			await open_action("shop")
	var price:=_find_button("Comprar  $86")
	var before:int=y.cash
	check(price!=null and not price.disabled and y.boots==1 and y.tool==0,"Same visible Equipment card allows the next deliberate purchase")
	if price:
		await _touch_button(price)
	check(y.cash==before-86 and y.tool==1 and y.boots==1,"Actual Palanca charges once at the original price")
	print("FIRST TOOL delay=",delay," cash=",y.cash," day=",y.day," parts=",y.crew_parts())
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func approach_shop() -> void:
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(Yard.SHOP)
	await open_action("shop")

func buy_boots(stay:bool) -> void:
	var y=game.state
	var buy:=_find_button("Comprar · $500")
	var before:int=y.cash
	check(buy and not buy.disabled,"Physical shop displays the original funded boots button")
	if not buy:
		return
	var position:=buy.get_global_rect().get_center()
	await _touch_button(buy)
	check(y.cash==before-500 and y.boots==1 and y.tool==0,"Boots touch only deducts boots and never auto-buys the tool")
	print("BOOT PURCHASE cash afterwards=",y.cash," overlay=",game.overlay_name)
	if stay:
		check(game.overlay_name=="shop" and _find_button("Comprar  $86")!=null,"Two funded upgrades don't close and reopen the same shop")
		var label:=game.overlay.get_node_or_null("Card/ModalKicker") as Label if game.overlay else null
		check(label!=null and label.text.contains("Botas equipadas"),"A visible confirmation precedes another purchase")
		if label:
			var width:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
			check(width<=label.size.x and root.get_visible_rect().encloses(label.get_global_rect()),"Boots confirmation and balance fit on the actual compact header")
		if game.overlay:
			var price:=_find_button("Comprar  $86")
			if price:
				check(not price.get_global_rect().has_point(position),"Old boots position is distinct from the visible tool purchase target")
			touch(position,8,true)
			emulated_mouse(position,true)
			await frames(1)
			touch(position,8,false)
			emulated_mouse(position,false)
			await frames(2)
			check(game.overlay_name=="shop" and y.cash==before-500 and y.tool==0 and y.pack==0,"A repeated touch at the old price location buys nothing")

	else:
		check(game.overlay_name=="" and game.receipt_text=="Pedido en almacén","At $500 exact, close to the usual next task without trapping the empty player in shop")
