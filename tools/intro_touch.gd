extends "res://tools/coast_touch.gd"

const START := "user://scrap-yard-intro-touch-proof.json"

func fixture_stock(at: Vector2) -> void:
	for i in range(game.state.sites.size()):
		if game.state.sites[i]["at"] == at:
			check(game.state.stock[i]>0,"Natural stock must support the starter route")
			return

func sell_walk() -> int:
	var paid: int = game.state.cash
	await go(game.state.SCALE)
	check(game.state.mass_pending>0 and game.state.kg()==0,"No-button handoff at the plate")
	if game.state.intro_step == game.state.Intro.SELL:
		check(game.intro_title.text.begins_with("2/3  Procesando") and game.intro_line.text.contains("recogi"),"First handoff acknowledges the pending batch rather than asking to unload again")
		check(game.intro_pointer.visible and not game.intro_pointer.position.is_equal_approx(pointer_at(game.state.SCALE)),"With an empty sack the guide points away from the press during the first batch")
		capture("02b-procesando")
	for i in range(225):
		if game.state.mass_pending==0:
			break
		await process_frame
	await frames(2)
	return game.state.cash-paid

func pointer_at(target: Vector2) -> Vector2:
	var projected: Vector2 = game.world.cam.unproject_position(Vector3(target.x,.3,target.y))
	return Vector2(clampf(projected.x,22.0,game.size.x-24.0),clampf(projected.y,game.top.position.y+157.0,game.size.y-135.0))-Vector2(13,25)

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-first-shift"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(START+tail))
	game.save_path = START
	root.add_child(game)
	await frames(5)
	check(game.intro_title.text.begins_with("1/3"),"Real clean start shows a compact pickup instruction")
	capture("01-recoger")
	var first_spot := Vector2(-.1,5.3)
	await go(first_spot)
	check(game.state.kg()>0 and game.intro_title.text.begins_with("2/3"),"Touch walkover advances the visible guide")
	capture("02-vender")
	check(await sell_walk()>185 and game.receipt.text.begins_with("+$"),"Actual processed sale visibly pays the quoted commission")
	capture("03-cobro")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for target: Vector2 in [Vector2(4.4,6),Vector2(-7.8,5.2),Vector2(13.2,7.3),Vector2(-1.7,3.8),Vector2(-4.2,6.4),Vector2(-7.2,9.5),Vector2(11.1,5.3),Vector2(2.1,3.8),Vector2(6.6,9.0)]:
		if game.state.cash>=500:
			break
		fixture_stock(target)
		await go(target)
		check(await sell_walk()>0,"Collection and automatic sale progress towards boots")
	check(game.state.cash>=500 and game.state.boots==0,"No fixture cash or button mashing needed to reach $500")
	var prior_bag: Array[int] = game.state.bag.duplicate()
	game.state.bag[0] = game.state.capacity()
	await frames(2)
	check(game.intro_title.text.contains("Compra las botas") and game.intro_pointer.position.is_equal_approx(pointer_at(game.state.SHOP)),"Affordable boots direct you to the kiosk even when the sack is full")
	game.state.bag.assign(prior_bag)
	var speed: float = game.state.speed()
	await go(game.state.SHOP)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(3)
	check(not game.world.stations["shop"].visible and game.action_panel.visible,"The kiosk hides its duplicate marker when its action is available")
	await mouse(ACTION)
	check(game.overlay_name=="shop" and game.state.intro_step==2,"Kiosk opens the single-product starter store")
	var card: Control = game.overlay.get_node("Card")
	check(card.find_children("*","Button",true,false).size()==2,"Only the boots and back buttons are present")
	capture("04-botas")
	await mouse(Vector2(185,412))
	check(game.state.intro_step==3 and game.state.boots==1 and game.state.speed()>speed*1.25,"Real purchase immediately equips the boots")
	check(game.overlay_name=="","Shop closes so the speed difference is immediate")
	game.state.energy = 0 # Explicit fatigue fixture; normal input is used for shift close.
	game.state.day_mass = 0
	await frames(3)
	check(game.intro_card.visible and game.intro_title.text.contains("energía") and game.intro_line.text.contains("cobertizo") and game.intro_pointer.visible,"Exhaustion shows a clear message and points to the shelter")
	capture("05-cobertizo")
	var press_before_night: int = game.state.integrity
	await go(game.state.REST+Vector2(0,-.96))
	capture("07-cama")
	check(game.state.phase=="day","Walking up to the open shelter does not end the shift")
	await go(game.state.REST)
	await frames(19)
	check(game.state.phase=="night","Walking to the bed is the sole action that starts the night")
	while game.state.night_clock<1.6 and game.state.phase=="night":
		await process_frame
	await frames(2)
	check(game.state.is_warning() and game.status_label.text.begins_with("Intruso"),"Night one puts the alert visibly on screen")
	capture("06-intruso")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in range(340):
		if game.state.phase=="day":
			break
		await process_frame
	check(game.state.integrity==press_before_night and game.state.day==2 and game.status_label.text.begins_with("Día 2"),"First night reaches the vault and dawn never damages the press")
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(START+tail))
	game.queue_free()
	await process_frame
	await process_frame
	print("Fresh portrait input: pickup, sale receipt, bounded organic routes, $500 boot purchase, exhaustion close, night one and dawn: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
