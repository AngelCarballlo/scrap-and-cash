extends SceneTree

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://scrap-yard-ambience-test.json"
	game.play_cutscenes = false
	root.add_child(game)
	game.set_process(false)
	if not "biome_audio" in game:
		printerr("No landscape audio in the game scene")
		quit(1)
		return

	var mix = game.biome_audio
	var y = game.state
	var sea: AudioStreamPlayer = mix.players[mix.SEA]
	# The landmark loops must finish on a visual-cycle boundary.
	assert(absf(mix.CLIPS[mix.WRECK].get_length()-6.*TAU/2.35)<.001)
	assert(absf(mix.CLIPS[mix.OUTLET].get_length()-9.*1.6)<.001)
	assert(absf(mix.CLIPS[mix.TESLA].get_length()-7.*29./12.)<.001)
	y.position = y.ARMS_PORT
	y.music_muted = true
	mix.unlocked = false
	mix.advance(y,0.,.1,true)
	assert(not sea.playing)
	mix._input(InputEventMouseMotion.new())
	assert(not mix.unlocked)
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	mix._input(tap)
	mix.advance(y,1.,.04,true)
	assert(sea.playing and sea.stream.loop)
	var first_gain := sea.volume_db
	mix.advance(y,1.1,.1,true)
	assert(sea.volume_db>first_gain)
	for pair in [[mix.WRECK,Vector2(-48,-53)], [mix.OUTLET,Vector2(-62,4)], [mix.TESLA,Vector2(62,-7)]]:
		y.position = pair[1]
		mix.advance(y,3.8,.05,true)
		var nearby: AudioStreamPlayer = mix.players[pair[0]]
		assert(nearby.playing and nearby.stream.loop and nearby.stream.get_length()>10.)
		assert(sea.playing)
		for j in 18:
			mix.advance(y,3.85+.1*j,.1,true)
		assert(nearby.playing and nearby.volume_db < -8.)
		y.position = y.SCALE
		var before := nearby.volume_db
		mix.advance(y,5.7,.1,true)
		assert(nearby.playing and nearby.volume_db<before)
		for j in 18:
			mix.advance(y,5.8+.1*j,.1,true)
		for voice in mix.players:
			assert(not voice.playing)
		y.position = Vector2(-14,-63)
		mix.advance(y,8.,.1,true)
		assert(sea.playing)
	for condition in ["muted","indoors","night","pause"]:
		y.muted = condition=="muted"
		y.indoors = condition=="indoors"
		y.phase = "night" if condition=="night" else "day"
		mix.advance(y,8.2,.1,condition!="pause")
		assert(not sea.playing)
		y.muted = false
		y.indoors = false
		y.phase = "day"
		mix.advance(y,8.3,.1,true)
		assert(sea.playing)
	y.position = y.HOME
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(not sea.playing)
	game.queue_free()
	# Under --fixed-fps the Ogg voices are still released in real time.
	var deadline := Time.get_ticks_msec()+140
	while Time.get_ticks_msec()<deadline:
		await process_frame
	print("Biome audio: web gesture, coastline, landmark blends, silent press, mutes and pause PASS")
	quit()
