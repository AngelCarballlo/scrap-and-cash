extends "res://tools/test_input.gd"

func exercise():
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://boss-header-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.zone = 2
	y.day = 10
	y.position = Yard.REST
	y.energy = 0
	check(y.close_shift(),"Open the tenth watch")
	var w := y.watch
	var boss: Dictionary = w.enemies[-1]
	boss.state = "cross"
	boss.panel = 5
	boss.at = w.raid_ports[5]
	for viewport in [Vector2i(390,844),Vector2i(360,740),Vector2i(1280,720)]:
		root.size = viewport
		await frames(2)
		game.world.update_yard(y,.016,-1,Vector2.ZERO)
		game._hud()
		var view = game.world.night_view
		var point: Vector2 = view.target(view.agents.size()-1)
		check(game.boss_panel.visible and game.boss_name.text.contains("Araña"),"Boss name remains visible")
		check(game.aurora_gauge.is_visible_in_tree() and not game.boss_panel.get_global_rect().intersects(game.night_bottom.get_global_rect()),"The new header stays clear of the arsenal")
		check(not game._combat_ui(point),"No HUD covering the eastern jump at "+str(viewport))
		if viewport.y>viewport.x:
			check(game.night_top.get_global_rect().encloses(game.boss_panel.get_global_rect()),"Life rail fits into the portrait watch header")
		else:
			check(game.night_title.visible and not game.night_top.get_global_rect().intersects(game.boss_panel.get_global_rect()),"Landscape restores the regular stack")
	root.size = Vector2i(390,844)
	await frames(2)
	game.world.update_yard(y,.016,-1,Vector2.ZERO)
	game._hud()
	var target: Vector2 = game.world.night_view.target(w.enemies.size()-1)
	touch(target,1,true)
	touch(target,1,false)
	check(boss.hp<boss.max,"Tap the spider during its crossing")
	boss.state = "done"
	game._hud()
	check(game.night_title.visible and game.night_top.size.y==76. and not game.boss_panel.visible,"Restore the regular header when the boss is gone")
	game.queue_free()
	await frames(1)
	print("Boss header: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
