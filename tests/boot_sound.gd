extends SceneTree

var steps: Array[String] = []
var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		printerr("FAIL: ",why)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://tread-%d.json" % Time.get_ticks_usec()
	game.play_cutscenes = false
	root.add_child(game)
	game.set_process(false)
	var f = game.sfx
	var y = game.state
	var w = game.world
	f.enabled = true
	game.biome_audio.unlocked = true
	f.played.connect(func(k:String):
		if k.begins_with("foot_"): steps.append(k))
	y.indoors = true
	y.in_siding = true
	y.station = y.Siding.GRID
	expect(f._surface()=="plate","Central shouldn't sound like a timber shed")
	if not f.has_method("_boot_room"):
		printerr("FAIL: no acoustic distinction between indoors and outdoors")
		quit(1)
		return
	expect(f._boot_room()==2,"central is a hard hall")
	y.station = y.Siding.LOFT
	expect(f._surface()=="deck" and f._boot_room()==1,"Aparejos: timber and short room")
	y.station = y.Siding.WEATHER
	y.room_position = y.Siding.room_entry(y.station)
	expect(f._surface()=="plate" and f._boot_room()==1,"Anemómetro cabin is sheet metal")
	y.room_position = y.Siding.WeatherLayout.CONTROLS[2]
	expect(f._surface()=="plate" and f._boot_room()==0,"roof of Anemómetro is open air")
	y.in_pump = true
	y.in_siding = false
	expect(f._surface()=="plate" and f._boot_room()==2,"Bombeo grate and enclosed volume")
	y.in_pump = false
	y.indoors = false
	expect(f._boot_room()==0,"exterior dry")
	y.barge_state = 1
	y.position = y.COAST.BARGE_LOCKER
	expect(f._surface()=="plate","moored barge is a steel deck, not slush")
	for link in y.Road.LINKS.size():
		y.position=y.Road.LINKS[link].get_center()
		expect(f._surface()==["deck","plate","plate","stone","plate","deck"][link],"bridge deck %d"%link)
	y.position = y.Arch.PORTS[0][1].lerp(y.Arch.PORTS[0][2],.1)
	expect(f._surface()=="deck","planks at mooring")
	y.position = Vector2(-42.5,-6.)
	expect(f._surface()=="slush","wet silt")
	y.position = Vector2(30.,-68.)
	game.world.shift_atmosphere.coating[4]=1.
	expect(f._surface()=="snow","snow on unpaved mountain")
	y.position = y.Road.SPINE[-4]
	expect(f._surface()=="grit","mountain road stays clear")
	y.position = Vector2(-16.27,30.14)
	expect(f._surface()=="deck","Marisma walkway must sound like timber")
	y.position = Vector2(-17.7,30.14)
	expect(f._surface()=="slush","Marisma mud beside walkway")
	y.position = Vector2(-10.15,32.30)
	expect(f._surface()=="slush","after square-cut end of Marisma walkway is mud")
	y.position = Vector2(-10.68,32.54)
	expect(f._surface()=="deck","last board before the end is timber")
	var before = y.snapshot()
	var v: Array[int] = []
	var last: AudioStream
	for i in 12:
		for voice in f.voices: voice.stop()
		f.clock += .2
		f.cue("foot_deck",-8.)
		var voice = f.voices[0]
		expect(voice.stream!=last,"adjacent steps must use different recordings")
		last = voice.stream
		var ix: int = voice.stream.get_instance_id()
		if ix not in v: v.append(ix)
	expect(v.size()==4,"four cached takes, no new streams on repeat")
	expect(y.snapshot()==before,"no change to gameplay/save state")
	f.hush()
	steps.clear()
	w.mover.play("walk")
	w.mover.advance(.12)
	f._movement()
	w.mover.advance(.32)
	f._movement()
	expect(steps.is_empty(),"a clock running with a stationary robot must stay silent")
	for mode in ["air","vehicle","mute"]:
		var here:Vector2=y.position
		y.jump_left=.3 if mode=="air" else 0.
		y.driving=mode=="vehicle"
		y.muted=mode=="mute"
		f.hush()
		for i in 12:
			y.position=here+Vector2.RIGHT*.04*i
			w.mover.advance(.08)
			f.advance(.08)
		expect(steps.is_empty(),"no steps during "+mode)
		y.position=here
	y.jump_left=0.
	y.driving=false
	y.muted=false
	for i in 4:
		y.indoors=not y.indoors
		f._movement()
	expect(steps.is_empty(),"teleports across threshold must not create contacts")
	f.hush()
	last = null
	game.queue_free()
	# The mix thread releases finished streams after the scene is freed.
	var drained:=Time.get_ticks_msec()+200
	while Time.get_ticks_msec()<drained:
		await process_frame
	print("Boot foley: ", failures, " failures")
	quit(1 if failures else 0)
