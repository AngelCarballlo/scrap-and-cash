extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://pulse-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 48732
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	check(game._context()=="magnet","Magnet available at spawn")
	var button: Vector2 = game.action_panel.get_global_rect().get_center()
	touch(button,5,true)
	await frames(1)
	touch(button,5,false)
	await frames(38)
	check(game.state.kg()>0 and game.state.magnet_cooldown>0,"A real tap attracts reachable scrap")
	await go(Vector2(-.9,8.35))
	await go(Yard.SCALE)
	await frames(150)
	check(game.state.kg()==0 and game.state.cash>0,"Touch walk from spawn to the press pays")
	print("Magnet touch and sale: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
