extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://reel-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.play_cutscenes = true
	var y = game.state
	y.arms_port_day = 2
	y.day = 3
	y.visit_time = 3.
	y.zone = 3
	y.car_repaired = true
	y.shovel.repaired = true
	for id in game.Cinema.LENGTH:
		for portrait in [true,false]:
			y.phase = "day"
			y.circuits[0] = y.Siding.COMPLETE
			y.pump_stage = 2
			if id.begins_with("build_"):
				y.civic.enabled = true
				y.civic._built |= 1<<y.Civic.IDS.find(id.trim_prefix("build_"))
			if id.begins_with("boss_"):
				y.day = 5*(["boss_hammer","boss_spider","boss_king"].find(id)+1)
				y.central_awake = true
				y._open_night(false)
				for i in y.watch.enemies.size():
					var e = y.watch.enemies[i]
					if e.kind==id:
						y.watch._spawn(e,i,y.day)
			if id=="first_watch":
				y.day = 1
				y.central_awake = true
				y._open_night(false)
			game.size = Vector2(390,844) if portrait else Vector2(844,390)
			y.driving = false
			y.position = y.car_position
			game._screen(id)
			var film = game.cinema
			assert(film.lens.current)
			for i in int(game.Cinema.LENGTH[id]*5):
				if film.advance(.2):
					break
				assert(film.lens.transform.is_finite())
			game._finish_opening()
			if game.overlay_name!="":
				game._close()
			assert(game.world.cam.current and not game.cinema)
			game._screen(id)
			game._finish_opening()
			if game.overlay_name!="":
				game._close()
			await process_frame
		print(id," PASS")
	game.queue_free()
	await create_timer(.15).timeout
	await process_frame
	quit()
