extends SceneTree

var landings: Array[int] = []

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://scoop-cue-%s.json"%Time.get_ticks_usec()
	game.play_cutscenes = false
	root.add_child(game)
	game.set_process(false)
	var w = game.world
	var y = game.state
	var loader = y.shovel
	if not w.has_signal("scoop_landed"):
		printerr("The bucket needs its own landing cue, not a click at departure")
		quit(1)
		return
	w.scoop_landed.connect(func(kg: int): landings.append(kg))
	y.intro_step = y.Intro.DONE
	y.zone = 2
	y.position = loader.at
	loader.repaired = true
	assert(y.use_loader())
	loader.speed = 2.
	y.stock.fill(0)
	loader.cargo[1] = 2 # Loading a parked vehicle never replays old pickups.
	w.update_yard(y,.01,-1,Vector2.ZERO)
	await create_timer(.48).timeout
	assert(landings.is_empty())
	for reduced in [false,true]:
		y.reduced = reduced
		loader.pickup_wait = 0.
		y.ground_drops.append({"part":2,"count":3,"at":loader.at+Vector2(0,1.3)})
		assert(loader.scoop(y))
		game._flush_event()
		w.update_yard(y,.01,-1,Vector2.ZERO)
		await create_timer(.16).timeout
		assert(landings==[9] if reduced else landings.is_empty())
		await create_timer(.31).timeout
		assert(landings==[9],"One physical arrival per sweep, not per mesh or repeated draw")
		landings.clear()
	game.queue_free()
	await process_frame
	print("Loader foley: quiet restore, physical impact, one pop per batch, immediate reduced mode PASS")
	quit()
