extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://workshop-kit-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established workshop. Purchasing, orders and service are all driven by touch.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=1
	y.tool=1
	y.day=4
	y.cash=476
	y.integrity=54
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Patio"))
	await _touch_button(_find_button("Comprar  $420"))
	var kit:=_find_button("Kit")
	check(kit!=null,"The helper can be assigned a whole repair kit")
	if kit:
		check(root.get_visible_rect().encloses(kit.get_global_rect()),"The fourth choice still fits the handset")
		await _touch_button(kit)
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		for i in range(1840):
			if y.warehouse[1]==1 and y.warehouse[2]==1:
				break
			await process_frame
		check(y.warehouse[1]==1 and y.warehouse[2]==1 and y.warehouse[0]==0 and y.worker_site()==-1,"The helper fills one set, then preserves storage space")
		await go(Vector2(1.0,8.7))
		await go(Vector2(-.9,8.35))
		await go(y.SERVICE)
		await open_action("machine")
		var review:Button
		for b: Button in game.overlay.find_children("*","Button",true,false):
			if b.text=="Reparar" and not b.disabled:
				review=b
		if review:
			await _touch_button(review)
		check(y.integrity==92 and y.warehouse[1]==0 and y.warehouse[2]==0 and y.cash==56,"Complete service consumes one stored kit, not another wage")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		check(y.worker_site()>=0,"The standing kit order restarts once the stock is used")
		var restored:=Yard.new()
		check(restored.restore(y.snapshot()) and restored.worker_focus==y.worker_focus and restored.worker_site()>=0,"The resumable save preserves the kit order")
	game.queue_free()
	await frames(3)
	print("Whole service kit through actual shop touch: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
