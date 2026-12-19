# godot --headless --fixed-fps 24 --script tests/cinema_playback.gd -- /tmp/playback.csv
# Simulated time. The trace observes the active camera and player starts, not rendered pixels or audio samples.
extends "res://tools/test_input.gd"

const Cinema = preload("res://scripts/cinema.gd")
const REGIONS := [Vector2(0,-1),Vector2(-37,-1),Vector2(35,-5),Vector2(0,-28),Vector2(8,-51)]
const BOSSES := ["boss_hammer","boss_spider","boss_king"]
var trace: FileAccess
var label: String
var runs := 0

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		trace = FileAccess.open(args[0],FileAccess.WRITE)
		if not trace:
			printerr(FileAccess.get_open_error())
			quit(1)
			return
		trace.store_line("scene,size,mode,seconds,camera,x,y,z,fov,new_audio_streams")
	check(Cinema.LENGTH.size()==23,"Unexpected number of premieres")
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://cinema-run-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	for size in [Vector2(390,844),Vector2(844,390)]:
		game.size = size
		for id in Cinema.LENGTH:
			for skip in [false,true]:
				label = "%s,%dx%d,%s"%[id,size.x,size.y,"skip" if skip else "full"]
				await playback(id,skip)
				if failed:
					break
			if failed:
				break
		if failed:
			break
	if trace:
		trace.close()
	var path: String = game.save_path
	game.queue_free()
	await frames(2)
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Cinema playback runs ",runs," ", "FAIL" if failed else "PASS")
	quit(int(failed))

func start(id: String) -> void:
	var y: Yard = game.state
	y.phase = "day"
	y.day_clock = y.DAY_LIMIT*.3
	y.day = 3 if id=="merchant" else 2
	y.zone = 3
	y.visit_time = 3.
	y.arms_port_day = 2 if id in ["merchant","port"] else 0
	y.car_repaired = true
	y.shovel.repaired = true
	y.boat.repaired = true
	y.boat.occupied = id=="voyage"
	y.driving = y.boat.occupied
	y.position = y.HOME
	y.intro_step = y.Intro.DONE
	y.ridge_open = true
	y.circuits[0] = y.Siding.COMPLETE
	y.pump_stage = 2
	y.films_seen.erase(id)
	y.civic._built = 0
	game.world.night_view.update(y,0.)
	game.play_cutscenes = true
	if id.begins_with("build_"):
		y.civic.enabled = true
		y.civic._built |= 1<<y.Civic.IDS.find(id.trim_prefix("build_"))
		if id=="build_warehouse":
			y.position = y.STOCKROOM
	if id.begins_with("biome_"):
		y.position = REGIONS[id.right(1).to_int()]
	if id in BOSSES or id=="first_watch":
		y.day = 1 if id=="first_watch" else 5*(BOSSES.find(id)+1)
		y.central_awake = true
		y.watch.told = false
		y._open_night(false)
		for i in y.watch.enemies.size():
			var enemy = y.watch.enemies[i]
			if enemy.kind==id:
				y.watch._spawn(enemy,i,y.day)
	match id:
		"moto": y.position = y.car_position+Vector2.RIGHT
		"loader": y.position = y.shovel.at+Vector2.RIGHT*2.
		"coin": y.position = y.SCALE
		"port","merchant": y.position = y.ARMS_PORT
		"voyage":
			y.position = y.boat.at
			y.boat.velocity = Vector2.RIGHT
		"grid","drain": y.films_seen[id+"_pending"] = true
	game.world.snap_camera_next = true
	game.world.update_yard(y,1.,-1,Vector2.ZERO)
	if id=="first_watch":
		game._flush_event()
	elif id=="biome_0":
		# Home already has its intro. Keep exercising the archived panorama itself.
		game._check_films()
		check(game.cinema==null,label+" home must not auto-premiere")
		if not failed:
			game._screen(id)
	elif id in BOSSES or id.begins_with("biome_") or id in ["merchant","voyage","grid","drain"]:
		game._check_films()
	else:
		game._screen(id)

func playback(id: String, skip: bool) -> void:
	start(id)
	var y: Yard = game.state
	var film: Cinema = game.cinema
	check(film!=null and film.key==id and film.lens.current,label+" start")
	if failed:
		return
	check(game.world.size==game.size and game.opening_layer.size==game.size,label+" sizing")
	var origin := y.position
	var time := y.elapsed
	var sampled := -1
	var streams := {}
	var count := 0
	var last := -1.
	game.set_process(true)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(film.soundtrack.effects.stream_paused,label+" audio did not suspend")
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	check(film.soundtrack.effects.stream_paused,label+" resumed before foreground")
	await process_frame
	check(film.t==0.,label+" pause ignored")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not film.soundtrack.effects.stream_paused,label+" audio stayed paused")
	while game.cinema:
		var camera: Camera3D = game.world.viewport.get_camera_3d()
		check(camera in [film.lens,game.world.cam] and camera.transform.is_finite(),label+" camera")
		var mounted := id=="moto" and y.driving and y.position==y.car_position
		check(y.elapsed==time and (mounted or y.position==origin),label+" world advanced under film")
		var cues := PackedStringArray()
		for node in film.get_children():
			if node is AudioStreamPlayer and node.playing and not streams.has(node.get_instance_id()):
				streams[node.get_instance_id()] = true
				cues.append(node.stream.resource_path.get_file())
		if trace and (sampled!=int(film.t) or not cues.is_empty()):
			sampled = int(film.t)
			var p := camera.global_position
			trace.store_line("%s,%.3f,%s,%.2f,%.2f,%.2f,%.1f,%s"%[label,film.t,"lens" if camera==film.lens else "game",p.x,p.y,p.z,camera.fov,"|".join(cues)])
		check(film.t>last,label+" playback stalled")
		if failed:
			return
		last = film.t
		if skip and film.t>=.45*Cinema.LENGTH[id]:
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.pressed = true
			root.push_input(key,true)
			key.pressed = false
			root.push_input(key,true)
			check(game.cinema==null,label+" Escape ignored")
			break
		count += 1
		await process_frame
	game.set_process(false)
	check(skip or last+game.get_process_delta_time()+.001>=Cinema.LENGTH[id],label+" premature finish")
	check(not streams.is_empty(),label+" no AudioStreamPlayer started")
	check(game.world.cam.current and not game.opening_layer and not game._story_open(),label+" camera or story")
	check(game.move_finger==-2 and game.combat_finger==-2 and game.movement==Vector2.ZERO and game.pause_reasons==0,label+" controls")
	check(y.driving and y.position==y.car_position if id=="moto" else y.position==origin,label+" player")
	if id=="build_warehouse":
		check(game.overlay_name=="cargo",label+" missing stockroom")
		game._close()
	check(game.overlay_name=="",label+" blocking overlay")
	var before := y.night_clock if y.phase=="night" else y.day_clock
	game.play_cutscenes = false
	game._process(.04)
	check((y.night_clock if y.phase=="night" else y.day_clock)>before,label+" clock stalled")
	var at: Vector2 = game.size*.5
	touch(at,7,true)
	check((game.combat_finger if y.phase=="night" else game.move_finger)==7,label+" touch blocked after return")
	var release := InputEventScreenTouch.new()
	release.position = at
	release.index = 7
	release.canceled = true
	root.push_input(release,true)
	check(game.combat_finger==-2 and game.move_finger==-2,label+" touch stuck")
	await process_frame
	runs += 1
	print(label,",frames=",count,",streams=",streams.size())
