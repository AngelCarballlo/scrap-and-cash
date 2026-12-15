extends "res://tools/test_input.gd"

func exercise() -> void:
	root.size=Vector2i(390,844)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://haul-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var yard=game.state
	var world=game.world
	yard.zone=1
	yard.day=2
	yard.cash=420
	yard.intro_step=Yard.Intro.DONE
	yard.position=Yard.SHOP
	check(yard.buy("worker") and yard.set_worker_focus(2),"Hire then send the helper for tubes")
	if not yard.has_method("worker_site") or not ("staff_loads" in world):
		check(false,"The helper's animation isn't hooked to its job")
	else:
		var index: int=yard.worker_site()
		check(index>=0 and yard.sites[index].part==2,"The helper routes to real tube stock")
		var pile: Vector2=yard.sites[index].at
		var stock_before:int=yard.stock[index]
		var balance: int=yard.cash
		for i in 27: yard.tick(.25)
		for i in range(18):
			world.update_yard(yard,.05,-1,Vector2.ZERO)
		var holder: Node3D=world.staff[0]
		var at:=Vector2(holder.position.x,holder.position.z)
		check(at.distance_to(pile)<1.3 and not world.staff_loads[0].visible,"Outbound helper reaches the named pile with an empty rack")
		for i in 9: yard.tick(.25)
		for i in range(18):
			world.update_yard(yard,.05,-1,Vector2.ZERO)
		check(world.staff_loads[0].visible and world.staff_loads[0].get_meta("part_kind")==2,"Return shows the actual pipe, not an empty carry")
		check(yard.stock[index]==stock_before-1 and yard.cash==balance,"Visual load does not pay early")
		for i in 19: yard.tick(.25)
		yard.tick(.25)
		game._flush_event()
		world.update_yard(yard,.05,-1,Vector2.ZERO)
		check(not world.staff_loads[0].visible and yard.stock[index]==stock_before-1 and yard.cash==balance+Yard.PARTS[2][2],"Exactly one part is registered on unloading")
		yard.stock.fill(0)
		world.update_yard(yard,.05,-1,Vector2.ZERO)
		check(yard.worker_site()==-1 and not world.staff_loads[0].visible,"No phantom cargo when stock runs out")
		yard.phase="night"
		world.update_yard(yard,.05,-1,Vector2.ZERO)
		check(not holder.visible,"Crew clock out before the night's defense")
	game.queue_free()
	await frames(3)
	print("Working crew and visible hauling: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
