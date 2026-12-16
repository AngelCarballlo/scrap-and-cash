extends "res://tools/test_input.gd"

func exercise() -> void:
	root.size = Vector2i(320,568)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://vault-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.zone = 3
	y.day = 7
	y.central_awake = true
	y.position = Yard.SHOP
	y.cash = 7797
	game.shop_tab = "projects"
	game.shop()
	await frames(2)
	var order: Button
	for button: Button in game.overlay.find_children("*","Button",true,false):
		if "2.797" in button.text:
			order = button
	check(order!=null and not order.disabled and order.icon!=null,"Available coin button")
	if order!=null:
		await _touch_button(order)
	check(y.cash==5000 and y.projects.reinforce,"Real tap buys the security project once")
	game._close()
	await frames(3)
	check(game.world.vault_body.has_node("Latch") and game.world.vault_body.get_node("Latch").is_visible_in_tree(),"Visible plate on the actual safe")
	y.position = Yard.REST
	y.energy = 0
	check(y.close_shift(),"Close shift")
	game._flush_event()
	y.tick(16.)
	await frames(2)
	check(game.cash_label.text==Yard.money(y.cash-y.watch.lost),"In-flight HUD shows only net loss")
	y.tick(42.)
	game._flush_event()
	await frames(2)
	var saved := int(y.last_shift.get("protected",0))
	check(saved>0 and str(saved) in game.receipt_text,"Dawn receipt names retained coins")
	y.position = Yard.VAULT+Vector2.DOWN*.7
	game.vault_menu()
	await frames(2)
	var report := game.overlay.get_node_or_null("Card/Protection") as Label
	check(report!=null and str(saved) in report.text and report.is_visible_in_tree(),"Vault reports the same number")
	game.queue_free()
	await frames(2)
	print("Shop → night → safe: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
