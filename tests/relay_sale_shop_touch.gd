extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var main_batch:=OS.get_cmdline_user_args().has("main")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://relay-winding-down.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Muelle at the end of day: Relay installed from prior exploration,
	# one hired worker; no carried motors, sales or test-only wallet changes after starting.
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.day=7
	y.tool=2
	y.pack=2
	y.boots=1
	y.cash=350
	y.integrity=39
	y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	y.workers=1
	y.worker_focus=Yard.WORKER_KIT
	y.day_mass=20
	y.mass_total=202
	y.position=Vector2(.2,-8.6)
	await go(Vector2(-3.9,-8.2))
	await frames(115)
	check(y.bag[6]==3,"A literal heavy lot is collected in the Muelle through touch")
	var gross:int=y.kg()
	await go(Vector2(.2,-8.6))
	if main_batch:
		await go(Vector2(.2,5.15))
		await go(Vector2(-.9,8.35))
		gross = y.kg() # The main route also sweeps the physical entry cable pile.
		await go(y.SCALE)
	else:
		await go(Vector2(-.15,-10.65))
		await go(Yard.COAST.RELAY)
	var price:int=y.money_pending
	check(y.mass_pending==gross and y.batch_port==(Yard.Port.MAIN if main_batch else Yard.Port.RELAY) and price>=30,"A real port has a committed sale that can finance the intended item")
	if not main_batch:
		await go(Vector2(-.15,-10.65))
		await go(Vector2(.2,5.15))
	else:
		await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	if not main_batch:
		await _touch_button(game.top.get_node("YardSettings"))
		check(game.overlay_name=="guide","The player can open the unrelated settings sheet while carrying a committed sale")
		var guides_clock:float=y.process_left
		await frames(65)
		check(y.process_left==guides_clock and y.cash==350,"Other existing modal screens still freeze the sale")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await open_action("shop")
	await _touch_button(_find_button("Pelea"))
	var awaiting:=_find_button("Faltan $30")
	check(awaiting!=null and awaiting.disabled and y.cash==350 and y.mass_pending==gross,"At arrival, purchase is correctly blocked before actual settlement")
	print("LATE SHOP arrival=",y.elapsed," remaining=",y.process_left," cash=",y.cash," gross=",gross," price=",price)
	if main_batch:
		var process:float=y.process_left
		await frames(610)
		check(y.process_left==process and y.cash==350,"The main press retains the old explicit modal pause")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		for i in range(1200):
			if y.mass_pending==0:
				break
			await process_frame
		check(y.cash==350+price and y.day_mass==20+gross,"Main settles exactly once after leaving the modal normally")
		print("MAIN CONTROL settled cash=",y.cash," gross=",gross)
		game.queue_free()
		await frames(3)
		quit(1 if failed else 0)
		return
	check(game.overlay.get_node("Card/ModalKicker").text=="Caja $350 · Cobro pendiente $204","The same store header identifies in-flight cash without calling it available")
	var elapsed: float=y.elapsed
	var helper:float=y.worker_clock
	var energy:int=y.energy
	var position:Vector2=y.position
	var stock:Array=y.stock.duplicate()
	var ware:Array=y.warehouse.duplicate()
	var overlay:Control=game.overlay
	var pending:float=y.process_left
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(55)
	check(y.process_left==pending and y.cash==350,"Actual application pause still freezes sale from inside the shop")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var held_at:Vector2=awaiting.get_global_rect().get_center() if awaiting else Vector2.ZERO
	var variant:=OS.get_cmdline_user_args()
	var held_touch:=not variant.has("mouse")
	var held_mouse:=not variant.has("touch")
	if awaiting:
		if held_touch:
			touch(held_at,7,true)
		if held_mouse:
			emulated_mouse(held_at,true)
	await frames(610)
	check(y.cash==554 and not y.baton and game.overlay==overlay and game.overlay.get_node("Card/ModalKicker").text=="Caja disponible: $554","Wallet posts during the hold without committing any purchase")
	check(is_instance_valid(awaiting) and awaiting.disabled,"A button held before funds posted remains disabled until its release")
	if held_touch:
		touch(held_at,7,false)
	if held_mouse:
		emulated_mouse(held_at,false)
	await frames(2)
	check(y.cash==350+price and y.mass_pending==0 and y.day_mass==20+gross,"One already committed sale can settle while visiting the shop")
	check(y.elapsed==elapsed and y.worker_clock==helper and y.energy==energy and y.stock==stock and y.warehouse==ware and y.position==position and y.phase=="day","Shopping only finishes the press; crew, yard time, position, stock and day do not run")
	check(game.overlay==overlay and game.overlay_name=="shop" and game.shop_tab=="combat","The real tab stays in place under the player, with no replaced overlay")
	check(game.overlay.get_node("Card/ModalKicker").text=="Caja disponible: $554" and not y.baton,"Updated balance appears and holding a formerly disabled control cannot buy it accidentally")
	print("LATE SHOP settled remaining=",y.process_left," cash=",y.cash," exact=",y.elapsed-elapsed)
	var buy:=_find_button("Comprar  $380")
	check(buy!=null and not buy.disabled and y.baton==false,"The same store makes the item available only after wallet posts, without committing it")
	if buy and not buy.disabled:
		if awaiting:
			check(buy==awaiting,"The same live button updates so an in-progress touch is not discarded by a modal rebuild")
		await _touch_button(buy)
		check(y.baton and y.cash==350+price-380,"An explicit physical purchase spends the original $380 once")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await go(Vector2(1.0,8.7))
		await go(y.REST)
		await frames(24)
		check(y.phase=="night" and y.baton,"Late proceeds really equip the player before the actual night starts")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
