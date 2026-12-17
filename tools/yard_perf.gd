extends SceneTree

const Stats := preload("res://tools/frame_stats.gd")
const Yard := preload("res://scripts/yard.gd")
const SCENARIOS := ["home","expanded","flooded","central","graveyard","ridge","cabin","bike","loader","raid","menu"]

func _initialize() -> void:
	exercise.call_deferred()

func option(args: PackedStringArray, name_: String, fallback: String) -> String:
	for arg in args:
		if arg.begins_with(name_+"="):
			return arg.substr(name_.length()+1)
	return fallback

func configure(game, scenario: String) -> bool:
	var y: Yard = game.state
	y.position = Yard.HOME
	if scenario=="home" or scenario=="menu":
		if scenario=="menu":
			game.machine_menu()
		return true
	y.intro_step = Yard.Intro.DONE
	y.zone = 4
	y.day = 5
	y.cash = 10000
	y.central_awake = true
	match scenario:
		"expanded":
			y.civic._built = 1279
			y.workers = 1
		"flooded": y.position = Vector2(-47,1)
		"central": y.position = Vector2(63,-8)
		"graveyard": y.position = Vector2(-28,-37)
		"ridge": y.position = Vector2(36,-58)
		"cabin": y.enter_cabin()
		"bike":
			y.car_repaired = true
			y.position = y.car_position
			return y.board_car()
		"loader":
			y.shovel.repaired = true
			y.position = y.shovel.at
			return y.use_loader()
		"raid":
			y.civic._built = 1279
			y.phase = "night"
			y.watch.arsenal.assign([1,1,1])
			y.watch.begin(y)
			game._end_story()
			y.watch.advance(y,17.0)
			y.night_clock = 17.0
	return true

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless":
		printerr("yard_perf requires a rendering display; headless is not a FPS measurement.")
		quit(2)
		return
	var scenario := option(args,"scenario","menu" if args.has("menu") else "home")
	if not scenario in SCENARIOS:
		printerr("Unknown scenario: "+scenario)
		quit(2)
		return
	var wide := args.has("wide")
	var quick := args.has("quick")
	var seconds := maxf(.1,option(args,"seconds","60").to_float())
	var warmup := maxf(0.,option(args,"warmup","10").to_float())
	var repeats := maxi(1,option(args,"repeats","1" if quick else "3").to_int())
	root.size = Vector2i(1056,488) if wide else (Vector2i(600,960) if args.has("hidpi") else Vector2i(390,844))
	await process_frame
	for rep in range(repeats):
		var t := Time.get_ticks_usec()
		var game = (load("res://main.tscn") as PackedScene).instantiate()
		var save := "user://scrap-performance-%d-%d.json"%[t,rep]
		game.save_path = save
		game.play_cutscenes = false
		game.state.field.seed_value = 48732
		root.add_child(game)
		# Static fixtures isolate rendering; live enables ordinary simulation and saves.
		if not args.has("live"):
			game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game.state.fast_render = args.has("fast")
		game.world.set_fluency(game.state.fast_render)
		var ready_ms := (Time.get_ticks_usec()-t)/1000.0
		if not configure(game,scenario):
			printerr("Fixture setup failed: "+scenario)
			quit(2)
			return
		var v: SubViewport = game.world.viewport
		if args.has("samescale"):
			v.scaling_3d_scale = 1.0
		await RenderingServer.frame_post_draw
		var first_ms := (Time.get_ticks_usec()-t)/1000.0
		var warm_start := Time.get_ticks_usec()
		var warm_frames := 0
		while (warm_frames<10 if quick else Time.get_ticks_usec()-warm_start<warmup*1000000.):
			await RenderingServer.frame_post_draw
			warm_frames += 1
		var times := PackedFloat64Array()
		var draws := PackedInt32Array()
		var prims := PackedInt32Array()
		var objects := PackedInt32Array()
		var start := Time.get_ticks_usec()
		var last := start
		var memory_start := OS.get_static_memory_usage()
		var memory_peak := memory_start
		var nodes_start := get_node_count()
		while (times.size()<16 if quick else Time.get_ticks_usec()-start<seconds*1000000.):
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append((now-last)/1000.0)
			last = now
			draws.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			prims.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			objects.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME))
			memory_peak = maxi(memory_peak,OS.get_static_memory_usage())
		draws.sort()
		prims.sort()
		objects.sort()
		var middle := int((times.size()-1)/2.0)
		var report := Stats.summarize(times)
		report.merge({"scenario":scenario,"repeat":rep+1,"live":args.has("live"),"quick":quick,
			"wide":wide,"menu":scenario=="menu","window":str(root.size),"target":str(v.size),
			"scale_3d":v.scaling_3d_scale,"fast":game.state.fast_render,"ready_ms":ready_ms,"first_ms":first_ms,
			"draw_calls":draws[middle],"primitives":prims[middle],"visible_objects":objects[middle],
			"stage_nodes":game.world.stage.get_child_count(),"nodes_start":nodes_start,"nodes_end":get_node_count(),
			"static_bytes_start":memory_start,"static_bytes_end":OS.get_static_memory_usage(),"static_bytes_peak":memory_peak,
			"os":OS.get_name(),"gpu":RenderingServer.get_video_adapter_name(),"cpu":OS.get_processor_name(),
			"godot":Engine.get_version_info().string,"refresh_hz":DisplayServer.screen_get_refresh_rate()})
		print("YARD_PERF ",JSON.stringify(report))
		var screenshot := option(args,"capture","")
		if screenshot.is_empty() and not args.is_empty() and args[0].ends_with(".png"):
			screenshot = args[0]
		if not screenshot.is_empty():
			var path := screenshot if repeats==1 else screenshot.get_basename()+"-%d.png"%(rep+1)
			if root.get_texture().get_image().save_png(path)!=OK:
				printerr("Screenshot failed: "+path)
				quit(2)
				return
		game.queue_free()
		await process_frame
		for suffix in ["",".bak",".tmp",".bak.tmp"]:
			if FileAccess.file_exists(save+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(save+suffix))
	quit(0)
