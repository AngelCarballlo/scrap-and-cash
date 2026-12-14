extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://passive-magnet-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 48732
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var y = game.state
	var base_radius: float = y.pickup_radius()
	check(y.magnet_level==0 and is_equal_approx(base_radius,Yard.TOOL_REACH[0]),"No magnet on a new game")
	check(game._context()!="magnet","No magnet action at spawn")
	check(not game.world.equipped_magnet.visible,"Magnet model hidden before purchase")
	y.intro_step = Yard.Intro.DONE
	y.cash = 500
	y.position = Yard.SHOP
	var capacity: int = y.capacity()
	var work_time: float = y.work_duration(0)
	check(y.buy("magnet"),"Purchase first magnet")
	check(y.magnet_level==1 and y.pickup_radius()>base_radius,"Purchase increases passive radius")
	check(y.tool==0 and y.capacity()==capacity and is_equal_approx(y.work_duration(0),work_time),"Magnet changes reach only")
	await frames(2)
	check(game.world.equipped_magnet.visible,"Physical magnet equipped after purchase")
	var radius: float = y.pickup_radius()
	y.tick(.1)
	check(is_equal_approx(y.pickup_radius(),radius),"Radius is permanent and has no cooldown")
	check(not y.has_method("pulse_magnet"),"No magnet activation method")
	var restored = Yard.new()
	check(restored.restore(y.snapshot()) and restored.magnet_level==1 and is_equal_approx(restored.pickup_radius(),radius),"Purchased magnet survives reload")
	print("Passive magnet: ", "FAIL" if failed else "PASS")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
