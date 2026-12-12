extends "res://tests/dawn_salvage_touch.gd"

const SIDING := Vector2(1.70,-23.65)

func exercise() -> void:
	var sell := OS.get_cmdline_user_args().has("sell")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://darsena-siding-%s.json" % str(sell)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Dársena fixture with the recipe from earlier trips. No transport,
	# purchased feature or new cargo is injected after the first actual touch.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=3
	y.tool=3
	y.pack=2
	y.day=7
	y.integrity=89
	y.cash=2750
	y.warehouse[7]=3
	y.warehouse[9]=2
	y.warehouse[10]=1
	y.salvage=7
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	var install:=_find_button("Instalar $2.650")
	check(install!=null and not install.disabled,"The existing project can be purchased with its original material cost")
	if install:
		await _touch_button(install)
	check(y.projects["dispatch"] and y.cash==100 and y.stored()==0,"Actual purchase pays original cash and exact materials")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.7))
	await go(Vector2(-.15,5.15))
	await go(Vector2(-.15,-15.25))
	await go(Vector2(-.15,-17.85))
	await go(Vector2(-3.4,-18.0))
	await frames(85)
	check(y.bag[9]>=1,"Fresh compressors are actually collected in Dársena")
	await go(Vector2(-.15,-17.85))
	print("MIXED BAG", y.bag, " kg=",y.kg()," cap=",y.capacity())
	check(y.bag[1]>=1 and y.bag[9]>=1,"One physical load has both volume and selectable spares")
	await go(Vector2(.10,-21.5))
	await go(SIDING)
	var load_kg: int=y.kg()
	var load_count: int=y.bag[9]
	check(y.cash==100 and load_kg>=10 and y.mass_pending==0 and y.stored()==0,"Walking onto the siding never pays, banks, or takes a carried item")
	check(game._context()=="jobs","The installed project gives the siding an actual optional receipt control")
	if game._context()!="jobs":
		await finish()
		return
	await open_action("jobs")
	var send:=_find_button("Enviar al almacén · %d kg" % load_kg)
	print("FREIGHT mode=",sell," kg=",load_kg," compressor=",load_count," cable=",y.bag[1])
	check(send!=null and not send.disabled and root.get_visible_rect().encloses(send.get_global_rect()),"The exact accepted mass is visible before a real tap")
	check(_find_button("Recoger del almacén")==null,"The siding can't withdraw or dismantle the yard's reserved parts")
	if sell:
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await go(Vector2(.10,-21.5))
		await go(Vector2(-.15,-15.25))
		await go(Vector2(-.15,-10.65))
		await go(Yard.COAST.RELAY)
		await wait_for_press()
		check(y.cash>100 and y.kg()==0 and y.warehouse[9]==0 and y.day_mass==load_kg,"Going to the relay instead earns cash and contributes to shift quota")
		print("FREIGHT paid=",y.cash-100," quota=",y.day_mass," retained_kg=",y.stored())
	else:
		var spare: Button = game.overlay.get_node_or_null("Card/WarehousePart09")
		check(spare!=null and not spare.disabled,"Mixed loads can send a single part before choosing what to do with the rest")
		if spare:
			await _touch_button(spare)
		check(y.warehouse[9]==1 and y.bag[9]==load_count-1 and y.bag[1]>=1 and y.cash==100,"The selected compressor is moved without sending the cables")
		send = _find_button("Enviar al almacén · %d kg" % (load_kg-10))
		if send:
			await _touch_button(send)
		check(y.cash==100 and y.kg()==0 and y.warehouse[9]==load_count and y.day_mass==0,"Dispatch stores this haul intact, without cash or credit toward closing")
		print("FREIGHT paid=",y.cash-100," quota=",y.day_mass," retained_kg=",y.stored())
		var restored:=Yard.new()
		check(restored.restore(y.snapshot()) and restored.projects["dispatch"] and restored.warehouse[9]==load_count,"Existing snapshot persists the transferred parts and project")
	await finish()

func finish() -> void:
	game.queue_free()
	await frames(3)
	print("Dársena project: voluntarily retain or sell a real haul: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
