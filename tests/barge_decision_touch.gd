extends "res://tests/crane_return_touch.gd"

const MOOR := Vector2(-3.1,-40.65)
const LOCKER := Vector2(-3.1,-44.18)

func exercise() -> void:
	var ordinary:=OS.get_cmdline_user_args().has("ordinary")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://barge-decision-%s.json" % str(ordinary)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Late save without either missing part, with a mostly financed actual Separador recipe, no ongoing mutation.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=9
	y.tool=3
	y.pack=1
	y.boots=1
	y.efficiency=1
	y.cash=2500
	y.day_mass=30
	y.mass_total=540
	y.integrity=61
	y.energy=22
	y.salvage=15
	y.crane=true
	y.warehouse[8]=3
	y.warehouse[9]=1
	y.warehouse[2]=2
	y.position=Vector2(-4.3,-36.8)
	await go(Vector2(-8.7,-36.6))
	await go(Vector2(-8.9,-34.7))
	await frames(120)
	check(y.bag[21]==1 and y.kg()==12 and y.energy==10,"The original Ancla is collected physically, leaving the true same budget")
	await go(Vector2(-8.7,-36.6))
	await go(Vector2(-4.3,-36.8))
	await go(Vector2(-4.3,-37.4))
	if ordinary:
		await go(Yard.COAST.CRANE)
		check(y.money_pending==202 and y.mass_pending==12,"The ordinary crane quotes the forgone anchor sale")
		await touch_action()
		var ride:=_find_button("Volver al Muelle")
		check(ride!=null and not ride.disabled,"Free original empty wagon permits the fastest backtracking alternative")
		if ride:
			await _touch_button(ride)
		for n in range(1100):
			if y.mass_pending==0:
				break
			await process_frame
		check(y.cash==2702 and y.day_mass==42 and y.energy==10,"Ordinary benefit is real, including quota")
		await go(Vector2(-.15,-11.2))
		await go(Vector2(-1.17,-11.20))
		await frames(75)
		print("PLATE ",y.bag," E=",y.energy," t=",y.elapsed)
		check(y.bag[8]>=1,"A real route can still collect plate on the same day")
		await go(Vector2(-.15,-11.2))
		await go(Vector2(-.15,-17.85))
		await go(Vector2(-3.4,-18.0))
		await frames(105)
		check(y.position.distance_to(Vector2(-3.4,-18.0))<.42 and y.cash==2702,"The other site is physically reachable without false free payout")
		print("ORDINARY bag=",y.bag," E=",y.energy," cash=",y.cash," kg=",y.day_mass," t=",y.elapsed)
		check(y.energy==0 and game._context()=="" and y.bag[9]==0,"Current low-energy player cannot take the missing compressor this day")
		await go(Vector2(-.15,-17.85))
		await go(Vector2(-.15,-10.65))
		await go(Vector2(.2,5.15))
		await go(Vector2(1.0,8.7))
		await go(y.REST)
		await frames(24)
		check(y.phase=="night","Actual bed offers the usual recover-next-shift route")
		await wait_for_dawn()
		check(y.day==10 and y.energy==100 and y.bag[8]>=1,"Standard overnight recovery retains pieces and restores work budget")
		await finish()
		return
	await go(Vector2(-3.0,-37.8))
	await go(MOOR)
	check(game._context()=="moor","At a real mooring point and holding a recovered anchor, must offer the physical choice")
	if game._context()!="moor":
		print("BARGE expected red at=",y.position," context=",game._context()," bag=",y.bag," energy=",y.energy)
		await finish()
		return
	await touch_action()
	var button:=_find_button("Amarrar · 1 ancla")
	check(button!=null and not button.disabled and root.get_visible_rect().encloses(button.get_global_rect()),"Local modal identifies the exact forgone anchor")
	if not button:
		await finish()
		return
	await _touch_button(button)
	check(y.barge_state==1 and y.bag[21]==0 and y.cash==2500 and y.day_mass==30,"Moor exactly once without giving any cash, quota or instant part")
	await go(LOCKER)
	check(y.barge_state==2 and y.bag[8]==1 and y.bag[9]==1 and y.kg()==15 and y.energy==10,"Real walking onto the new deck recovers only the one-use recipe package")
	print("RECOVER branch cash=",y.cash," kg=",y.kg()," E=",y.energy," time=",y.elapsed)
	await go(MOOR)
	await go(Vector2(-3.0,-37.8))
	await go(Vector2(-.15,-36.5))
	await go(Vector2(-.15,-17.85))
	await go(Vector2(-.15,-10.65))
	await go(Vector2(.2,5.15))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	var install:=_find_button("Instalar $2.450")
	check(install!=null and not install.disabled and y.day==9,"Recovered parts open a genuine project on this day, not just another sale")
	if install:
		await _touch_button(install)
	check(y.projects["sorter"] and y.cash==50 and y.barge_state==2,"The original receipt spends normal project cash and both recovered items")
	await finish()
