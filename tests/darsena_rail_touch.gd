extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var enabled := OS.get_cmdline_user_args().has("relay")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://darsena-rail-touch-%s.json" % str(enabled)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Muelle milestone: no gate payment or steering beyond this fixture.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=2
	y.tool=3
	y.day=7
	y.cash=7600
	y.mass_total=445
	y.position=Vector2(-.15,-7.2)
	y.bag[1]=1
	if enabled:
		y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	await frames(2)
	await go(Vector2(-.15,-13.7))
	check(y.position.y<-13.2,"A continuous central touch follows the visible rails past the relay")
	check(y.bag[1]>=1 and y.mass_pending==0 and y.cash==7600,"Passing the relay on the rail never sells the bag")
	if y.position.y<-13.2:
		await go(Vector2(-.15,-15.45))
		check(game.gate_pay.visible and not game.gate_pay.disabled,"The central path reaches Dársena's existing pay control")
		if game.gate_pay.visible and not game.gate_pay.disabled:
			await _touch_button(game.gate_pay)
		check(y.zone==3 and y.cash==0,"A real tap still intentionally pays the $7,600 fee once")
		if enabled:
			await go(Vector2(-.15,-12))
			await go(Vector2(.82,-10.65))
			await go(Yard.COAST.RELAY)
			await wait_for_press()
			check(y.kg()==0 and y.mass_pending==0 and y.cash>0,"Leaving the rail and stepping onto the original relay still sells the bag")
	game.queue_free()
	await frames(3)
	print("Dársena rail and intentional relay from real touch: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
