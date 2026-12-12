extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://hire-card-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	y.intro_step=Yard.Intro.DONE
	y.day=2
	y.position=Vector2(1.0,8.7)
	await go(Yard.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Patio"))
	var locked:=_find_button("Abre Taller")
	check(locked!=null and locked.disabled,"After night one, hiring only names the actual blocked workshop")
	var tag:=game.overlay.find_child("WorkerPrice",true,false) as Label
	check(tag!=null and tag.text=="$420" and root.get_visible_rect().encloses(tag.get_global_rect()),"The price remains visible even before unlocking the yard")
	if tag:
		check(not tag.get_global_rect().intersects(locked.get_global_rect()) if locked else false,"Price doesn't cover the reason you can't hire")
	y.zone=1
	y.day=1
	game.shop()
	check(_find_button("Completa la primera noche")!=null,"With the workshop open, the first night has its own requirement")
	y.day=2
	y.cash=420
	game.shop()
	check(_find_button("Comprar  $420")!=null,"The existing real purchase remains available at the same price")
	game.queue_free()
	await frames(3)
	print("Pinned hire price and exact current prerequisite: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
