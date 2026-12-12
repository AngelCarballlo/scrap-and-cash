extends "res://tools/repair_touch.gd"

const Yard = preload("res://scripts/yard.gd")

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func exercise() -> void:
	var shape := OS.get_cmdline_user_args()
	root.size = Vector2i(844,390) if shape.has("wide") else Vector2i(320,568) if shape.has("short") else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://workshop-order-touch-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var yard = game.state
	if not await earn_boots():
		quit(1)
		return
	if not await finish_order():
		quit(1)
		return
	var before_load: int = yard.cash
	var save_path: String = game.save_path
	game.queue_free()
	await frames(3)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = save_path
	root.add_child(game)
	await frames(4)
	check(game.state.workshop_order_done and game.state.cash==before_load,"Fresh scene restores delivery and the cash from disk")
	game.queue_free()
	await frames(3)
	print("Workshop order scene: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func finish_order() -> bool:
	var yard = game.state
	check(game.receipt_text.contains("almacén"),"First boots point to the optional storehouse order")
	await go(Vector2(1,8.6))
	await go(Vector2(.2,5.2))
	await go(Vector2(-3.0,4.2))
	await open_action("jobs")
	var blocked := _find_button("Entregar · $75") if game.overlay_name=="jobs" else null
	if blocked==null:
		check(false,"Storehouse has no workshop delivery button after first boots")
		return false
	check(blocked.disabled,"Cannot deliver before choosing to retain the pieces")
	check(root.get_visible_rect().encloses(blocked.get_global_rect()),"Delivery target fits the actual screen")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(-1.7,3.8))
	for i in range(95):
		if yard.bag[1]>=2:
			break
		await process_frame
	check(yard.bag[1]>=2,"Retain two actual cables instead of bringing them to the press")
	await go(Vector2(-3.0,4.2))
	await open_action("jobs")
	await _touch_button(_find_button("Guardar lo que llevas"))
	check(yard.warehouse[1]>=2 and yard.bag[1]==0,"Bank the cables through the same screen")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(.2,5.15))
	await go(Vector2(4.3,6.0))
	for i in range(95):
		if yard.bag[2]>=1:
			break
		await process_frame
	check(yard.bag[2]>=1,"Walkover collects actual pipe stock")
	await go(Vector2(.2,5.15))
	await go(Vector2(-3.0,4.2))
	await open_action("jobs")
	var delivery := _find_button("Entregar · $75")
	var before_cash: int = yard.cash
	var before_cable: int = yard.warehouse[1]
	var before_pipe: int = yard.bag[2]
	check(delivery!=null and not delivery.disabled,"Stored and carried items enable the real button")
	if delivery!=null:
		await _touch_button(delivery)
	check(yard.workshop_order_done and yard.cash==before_cash+75,"Touch delivery pays once")
	check(yard.warehouse[1]==before_cable-2 and yard.bag[2]==before_pipe-1 and game.overlay_name=="","Consumes requested stock and closes for visible feedback")
	await open_action("jobs")
	check(_find_button("Entregar · $75")==null,"One-time order is gone on returning")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	return yard.workshop_order_done

func earn_boots() -> bool:
	var yard = game.state
	check(yard.cash==0 and yard.intro_step==Yard.Intro.PICK,"Take the entire route from a new game")
	var trips := [Vector2(-.1,5.3),Vector2(-1.7,3.8),Vector2(4.3,6.0),Vector2(4.3,6.0),Vector2(-4.2,6.4)]
	for pile: Vector2 in trips:
		if yard.cash>=500:
			break
		await go(Vector2(-.9,8.35))
		await go(Vector2(.2,5.15))
		await go(pile)
		await frames(120)
		var before_sale: int = yard.cash
		await go(Vector2(.2,5.15))
		await go(Vector2(-.9,8.35))
		await go(yard.SCALE)
		for i in range(500):
			if yard.mass_pending==0:
				break
			await process_frame
		check(yard.cash>before_sale and yard.kg()==0,"Every driven haul ends in a paid sale")
	check(yard.cash>=500,"Actual hauls, starting with no cash, earn the first boots")
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(yard.SHOP)
	await open_action("shop")
	var purchase := _find_button("Comprar · $500") if game.overlay_name=="shop" else null
	if purchase==null:
		check(false,"Missing starter boots button")
		return false
	await _touch_button(purchase)
	check(yard.boots==1 and game.overlay_name=="","Boots equip through a real touch purchase")
	return yard.boots==1 and game.overlay_name==""

func open_action(expected: String) -> void:
	var at: Vector2 = game.action_panel.get_global_rect().get_center()
	touch(at,5,true)
	await frames(1)
	touch(at,5,false)
	await frames(2)
	check(game.overlay_name==expected,"Touch should open "+expected)
