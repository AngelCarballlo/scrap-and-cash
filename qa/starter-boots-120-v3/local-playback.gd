extends "res://tests/cinema_playback.gd"

# LOCAL ONLY: run the existing gameplay-camera, skip, stream and input assertions
# just for the changed registry case and one unaffected real discovery.
func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://qa-local-catalog-%s-%s.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	root.add_child(game)
	game.set_process(false)
	await process_frame
	for shape: Vector2 in [Vector2(390,844),Vector2(844,390)]:
		game.size = shape
		for id: String in ["biome_0","biome_1"]:
			for skip_film: bool in [false,true]:
				label = "%s,%s,%s" % [id,shape,"skip" if skip_film else "full"]
				await playback(id,skip_film)
				if failed:
					quit(1)
					return
	game.queue_free()
	await frames(2)
	print("FOCAL PLAYBACK PASS: ",runs)
	quit(0 if runs==8 else 1)
