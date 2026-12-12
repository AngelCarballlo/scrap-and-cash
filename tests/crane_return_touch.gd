extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://crane-return-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Late save at entry to Dársena; first three earned caches are in the save.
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
	await go(Vector2(-4.3,-37.4))
	await touch_action()
	check(y.crane and y.phase=="day","The same real crane activation still works")
	await go(Vector2(-4.3,-36.8))
	await go(Vector2(-8.7,-36.6))
	await go(Vector2(-8.9,-34.7))
	await frames(95)
	var kg: int=y.kg()
	var cash: int=y.cash
	check(kg>0,"A genuine load is collected after restoring the crane")
	await go(Vector2(-4.3,-36.8))
	await go(Vector2(-4.3,-37.4))
	await touch_action()
	check(game.overlay_name=="crane_return","An explicit optional action is available after restoration")
	if game.overlay_name!="crane_return":
		await finish()
		return
	var unavailable:=_find_button("Saco vacío para subir")
	check(unavailable!=null and unavailable.disabled and y.kg()==kg and y.cash==cash,"The return doesn't silently consume or transport a loaded sack")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Yard.COAST.CRANE)
	var amount: int=y.money_pending
	check(y.kg()==0 and y.mass_pending==kg and amount>0,"Deciding to sell physically hands over the same good cargo")
	await touch_action()
	var ride:=_find_button("Volver al Muelle")
	check(ride!=null and not ride.disabled and root.get_visible_rect().encloses(ride.get_global_rect()),"The empty return is a real compact-screen choice while the load still processes")
	if ride:
		await _touch_button(ride)
	check(y.position.distance_to(Yard.COAST.RELAY)<3 and y.cash==cash and y.mass_pending==kg and y.money_pending==amount,"Only position changes; the in-flight sale is neither skipped nor copied")
	await wait_for_press()
	check(y.cash==cash+amount and y.day_mass==kg and y.kg()==0,"The original premium sale still pays once after taking the return")
	await finish()

func touch_action() -> void:
	var p: Vector2=game.action_panel.get_global_rect().get_center()
	touch(p,5,true)
	await frames(1)
	touch(p,5,false)
	await frames(2)

func finish() -> void:
	game.queue_free()
	await frames(3)
	print("Fourth cache, real crane sale, and optional empty return: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
