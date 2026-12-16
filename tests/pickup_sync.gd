extends SceneTree
var landed: Array[int] = []

func _initialize():
	probe.call_deferred()

func probe():
	var game := preload("res://main.tscn").instantiate()
	game.save_path = "user://pickup-sync-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.world.scrap_landed.connect(func(weight: int): landed.append(weight))
	game.state.reduced = false
	var weight: int = game.state.PARTS[0][1]
	game.state.pickup_origin = game.state.position+Vector2.RIGHT
	game.state._emit("picked",weight*3,0)
	game.world.event(game.state)
	if not landed.is_empty():
		printerr("Animated pickup sound arrived before the pieces")
		quit(1)
		return
	await create_timer(.48).timeout
	if landed!=[weight,weight,weight]:
		printerr("The three pickups did not get independent landing cues")
		quit(1)
		return
	landed.clear()
	game.state.reduced = true
	game.state._emit("picked",weight*3,0)
	game.world.event(game.state)
	if landed!=[weight*3]:
		printerr("Reduced motion has no immediate pickup cue")
		quit(1)
		return
	game.queue_free()
	await process_frame
	quit()
