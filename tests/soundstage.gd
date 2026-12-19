extends SceneTree

var played: Array[String] = []

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://foley-%s.json" % Time.get_ticks_usec()
	game.play_cutscenes = false
	root.add_child(game)
	game.set_process(false)
	if not "sfx" in game:
		printerr("No SFX mix at the gameplay entry point")
		quit(1)
		return
	var f = game.sfx
	var y = game.state
	var w = game.world
	f.enabled = true # Opt in to the Dummy audio driver under --headless.
	f.played.connect(func(key: String): played.append(key))
	game.biome_audio.unlocked = false
	y.music_muted = true
	var snapshot = y.snapshot()
	f.cue("spring")
	f.advance(.04)
	assert(played.is_empty())
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	game.biome_audio._input(tap)
	f.advance(.04)
	f.cue("spring")
	f.cue("spring")
	f.cue("land")
	assert(played==["spring","land"])
	assert(f.voices[0].playing and f.voices[1].playing)
	assert(y.snapshot()==snapshot)
	game._mute()
	for voice in f.voices:
		assert(not voice.playing)
	game._mute()
	game._close()
	f.hush()
	played.clear()

	# Gameplay, not raw pointer events, determines what gets played.
	y.jump_boots = 1
	game._jump(Vector2.RIGHT,.9)
	assert("spring" in played)
	for i in 45:
		y._advance_jump(.02)
	assert(played.count("land")==1)
	played.clear()
	f.advance(.05)
	y.position = y.Raids.HOUSE_GATE_CENTER
	for i in 20:
		f.advance(.05)
	assert(played.count("slide")==1)
	game._show_backpack()
	f.advance(.05)
	game._show_backpack()
	f.advance(.05)
	assert(played.count("bag")==1)
	game._close()
	y.position = y.CAR_HOME
	y.car_repaired = true
	assert(y.board_car())
	game._flush_event()
	f.advance(.04)
	assert("board" in played and f.motor.playing and f.motor.stream.loop)
	var idle: float = f.motor.pitch_scale
	y.bike_speed = 7.
	f.advance(.04)
	assert(f.motor.pitch_scale>idle)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(not f.motor.playing)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	y.driving = false
	y.position = Vector2(-41.,1.)
	w.shift_atmosphere.weather_kind = 1
	w.shift_atmosphere.weather_weight = .9
	f.advance(.04)
	assert(f.beds["rain"].playing)
	w.shift_atmosphere.suspend()
	y.indoors = true
	f.advance(.04)
	assert(not f.beds["rain"].playing)
	y.indoors = false
	f.hush()
	played.clear()
	for pair in [[Vector2(0,9),"grit"], [Vector2(-39,2),"grit"], [Vector2(41,-6),"stone"], [Vector2(-9,-36),"sand"], [Vector2(26,-56),"grit"]]:
		y.position = pair[0]
		assert(f._surface()==pair[1])
	# Use the animation clock: a paused or repeated frame is not another burst.
	for site in [[Vector2(30,-50.1),2.6,"weld"],[Vector2(-45,29.3),4.3,"steam"],[Vector2(62.3,30.6),18.,"beacon"]]:
		y.position = site[0]
		w.ticker = site[1]-.02
		f.advance(.04)
		w.ticker = site[1]+.02
		f.advance(.04)
		for j in 28:
			f.advance(.04)
		assert(played.count(site[2])==1)
	# Salt sails and reed-wheel paddles follow the offshore clock.
	y.position = Vector2(-39.75,-76.42)
	f.advance(.1)
	assert(f.beds.has("wind") and f.beds["wind"].playing)
	y.position = Vector2(-21.7,30.9)
	# A partially repaired sluice still has stationary paddles.
	var reed: int = y.Siding.REED
	y.circuits[reed] = 101
	f.advance(.1)
	if f.beds.has("wheel") and f.beds["wheel"].playing:
		printerr("Reed paddles sound before the sluice opens")
		quit(1)
		return
	y.circuits[reed] = y.Siding.COMPLETE
	f.advance(.1)
	assert(f.beds.has("wheel") and f.beds["wheel"].playing)
	assert(absf(f.beds["wheel"].stream.get_length()-20.*TAU/(16.*.932))<.001)
	f.hush()
	played.clear()
	y.position = y.HOME
	y.central_awake = true
	y.watch.told = true
	y._open_night(false)
	game._flush_event()
	f.advance(.04)
	y.watch.arsenal = [1,1,1] as Array[int]
	var a := Vector2(5.,4.)
	assert(y.watch.fire(2,a,a))
	f.advance(.04)
	assert(played.count("falling")==1 and not "blast" in played)
	y.watch.advance(y,.6)
	for i in 8:
		f.advance(.05)
	assert(played.count("blast")==1)
	y.watch.fired.emit(3,1,a,a)
	assert("aurora" in played)
	game._mute()
	var count := played.size()
	y.watch.fired.emit(0,1,a,a)
	f.advance(.05)
	assert(played.size()==count)
	# A hard burst of simultaneous effects stays bounded; all committed files
	# (including the less frequently visited sites) must be valid audio.
	game._mute()
	f.hush()
	for filename in DirAccess.get_files_at(f.ROOT):
		var extension := filename.get_extension()
		if extension in ["wav","ogg"]:
			var stream: AudioStream = f._clip(filename.get_basename(),extension=="ogg")
			assert(stream.get_length()>.08)
			if extension=="wav":
				f.cue(filename.get_basename())
	assert(f.voices.size()==8)
	f.hush()
	game.queue_free()
	var end := Time.get_ticks_msec()+150
	while Time.get_ticks_msec()<end:
		await process_frame
	print("Foley: gesture, independent voices, jump, gates, backpack, motor, rain, pause, night timing PASS")
	quit()
