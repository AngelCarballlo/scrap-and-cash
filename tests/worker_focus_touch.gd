extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	var shape := OS.get_cmdline_user_args()
	root.size = Vector2i(844,390) if shape.has("wide") else Vector2i(320,568) if shape.has("short") else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-worker-touch-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var yard = game.state
	# Established workshop fixture; purchases and new orders still use the real touch path.
	yard.intro_step = Yard.Intro.DONE
	yard.boots = 1
	yard.zone = 1
	yard.tool = 1
	yard.day = 2
	yard.cash = 420
	await go(Vector2(1.0,8.7))
	await go(yard.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Patio"))
	check(_find_button("Tubos")==null,"No directive UI before hiring the first helper")
	var hire := _find_button("Comprar  $420")
	if not hire:
		check(false,"The existing hire button still works at the stated price")
		quit(1)
		return
	await _touch_button(hire)
	check(yard.workers==1 and yard.cash==0,"A real touch hires the crew, with the original wage")
	var tubes := _find_button("Tubos")
	if not tubes:
		check(false,"Hiring did not offer control of which parts are brought back")
		quit(1)
		return
	check(root.get_visible_rect().encloses(tubes.get_global_rect()),"Assignment fits the actual screen")
	await _touch_button(tubes)
	check(yard.worker_focus==2,"A real button assigns tubes")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	for i in range(940):
		if yard.warehouse[2]>0:
			break
		await process_frame
	check(yard.warehouse[2]==1 and yard.warehouse[0]==0 and yard.warehouse[1]==0,"The new order produces the real stock after a normal shift interval")
	var save_path: String = game.save_path
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=save_path
	root.add_child(game)
	await frames(4)
	check(game.state.worker_focus==2 and game.state.warehouse[2]==1,"Assignment and delivered tube survive a fresh scene")
	game.queue_free()
	await frames(3)
	print("Crew assignment through actual shop touch: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
