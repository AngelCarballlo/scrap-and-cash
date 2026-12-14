extends "res://tests/crane_return_touch.gd"

func exercise() -> void:
	var pad:=not OS.get_cmdline_user_args().has("passage")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://crane-activation-hold-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Prior Dársena save: the fourth cache, onward load, restoration and sale are real inputs.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=3
	y.tool=3
	y.day=7
	y.integrity=65
	y.cash=55
	y.salvage=7
	y.position=Vector2(-.15,-15.45)
	await frames(3)
	await go(Vector2(-.15,-24.3))
	await go(Vector2(10.5,-24.3))
	await go(Vector2(11.0,-33.5))
	check(y.crew_parts()==4 and y.cash==670 and not y.crane,"Collect the actual fourth cache without skipping crane activation")
	await go(Vector2(10.5,-24.3))
	await go(Vector2(-.15,-24.3))
	await go(Vector2(-.15,-36.5))
	await go(Vector2(-4.3,-36.8))
	await go(Vector2(-8.7,-36.6))
	await go(Vector2(-8.9,-34.7))
	await frames(95)
	var kg:int=y.kg()
	var cash:int=y.cash
	check(kg>0,"A genuine load is physically collected before crane repair")
	await go(Vector2(-4.3,-36.8))
	await go(Yard.COAST.CRANE if pad else Vector2(-4.3,-37.4))
	check(y.cash==cash and y.kg()==kg and y.mass_pending==0 and game._context()=="crane","Only stepping over an inactive plate is allowed with any load")
	await touch_action()
	await frames(4)
	print("CRANE-ACT pad=",pad," bag=",y.kg()," batch=",y.mass_pending," cash=",y.cash," position=",y.position," stock=",y.bag)
	check(y.crane and y.kg()==kg and y.mass_pending==0,"Repair preserves held parts both on the plate and on the approach")
	if y.mass_pending!=0 or y.kg()!=kg:
		await finish()
		return
	if pad:
		check(game.status_panel.visible and game.status_label.text=="Venta: sal y vuelve","The existing status strip explains how to sell without touching the cargo")
		var legacy:Dictionary=y.snapshot()
		legacy.erase("crane_repair_hold")
		var restored:=Yard.new()
		check(restored.restore(legacy) and restored.unload_if_ready()==kg,"Older restored cranes keep their original automatic intake semantics")
	if pad:
		var filepath:String=game.save_path
		await frames(85)
		game.queue_free()
		await frames(3)
		game=(load("res://main.tscn") as PackedScene).instantiate()
		game.save_path=filepath
		root.add_child(game)
		await frames(4)
		game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		y=game.state
		check(y.crane and y.kg()==kg and y.mass_pending==0,"Restarting on the same spot doesn't silently feed the new port")
		await go(Vector2(-4.3,-36.8))
		check(y.position.distance_to(Yard.COAST.CRANE)>.92,"Actually cross outside the physical sale radius")
	check(y.kg()==kg and y.cash==cash,"Walking off toward the service approach leaves the cargo intact")
	await go(Yard.COAST.CRANE)
	var due:int=y.money_pending
	check(y.kg()==0 and y.mass_pending==kg and due>0,"Next deliberate step onto the physical pad sells at original premium")
	await wait_for_press()
	check(y.cash==cash+due and y.day_mass==kg and y.crew_parts()==4,"Payout and collected caches are isolated")
	print("CRANE-SALE pad=",pad," original kg=",kg," due=",due," cash=",y.cash)
	await finish()
