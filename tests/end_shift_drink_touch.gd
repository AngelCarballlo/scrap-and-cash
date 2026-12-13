extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var buy:=not OS.get_cmdline_user_args().has("rest")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://tired-choice-%s.json" % str(buy)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Late day 5 from declared existing fixture: vending and relay already installed.
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.tool=2
	y.boots=1
	y.pack=2
	y.day=5
	y.day_mass=34
	y.cash=200
	y.energy=5
	y.vending=true
	y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	y.position=Vector2(.2,-8.6)
	await go(Vector2(-3.9,-8.2))
	await frames(120)
	check(y.energy==0 and y.bag[6]==1 and y.kg()==7 and y.day_mass<y.close_quota(),"Last actual collection yields a motor at zero energy and just 1 kg short of quota")
	await go(Vector2(-.15,-10.65))
	await go(Yard.COAST.RELAY)
	check(y.mass_pending==0 and y.kg()==7,"Exhaustion blocks actual Relay feeding without destroying carried stock")
	await go(Vector2(-.15,-10.65))
	await go(Vector2(.2,5.15))
	await go(Vector2(1.0,8.7))
	if buy:
		await go(Vector2(3.2,9.25))
		await go(Vector2(3.7,11.05))
		await go(Vector2(4.23,11.02))
		check(game._context()=="drink","Walking to expendedora is the explicit exception to zero energy")
		await open_action("vending")
		var drink:=_find_button("Comprar · $45") if game.overlay else null
		check(drink!=null and not drink.disabled and root.get_visible_rect().encloses(drink.get_global_rect()),"Actual compact dispenser displays available +35 option at zero energy")
		if drink:
			await _touch_button(drink)
		check(y.energy==35 and y.cash==155 and y.kg()==7,"Pays 45 only, and restores 35 without consuming the motor")
		await go(Vector2(3.7,11.05))
		await go(Vector2(3.2,9.25))
		await go(Vector2(1.0,8.7))
		await go(Vector2(-.9,8.35))
		await go(Yard.SCALE)
		await wait_for_press()
		check(y.cash==223 and y.day_mass==41 and y.kg()==0,"Actual motor payout +68; day is closable above quota despite renewed energy")
	await go(Vector2(1.0,8.7))
	var before:int=y.cash
	await go(y.REST)
	await frames(25)
	check(y.phase=="night","Actual bed starts night in both branches")
	await wait_for_dawn()
	check(y.day==6 and y.energy==100 and y.bag[6]==(0 if buy else 1),"Free rest preserves unsold cargo; paid arm has already settled")
	print("DAWN buy=",buy," before_night=",before," cash=",y.cash," kg=",y.kg()," loss=",y.last_shift.stolen)
	if not buy:
		var bank:int=y.cash
		await go(Vector2(1.0,8.7))
		await go(Vector2(-.9,8.35))
		await go(Yard.SCALE)
		await wait_for_press()
		check(y.cash-bank==68 and y.day_mass==7,"Carried motor becomes a genuine next-day credit and quota head start")
		print("NEXT credit=",y.cash-bank," kg_quota=",y.day_mass)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
