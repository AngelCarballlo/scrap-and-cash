extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Save := preload("res://scripts/local_save.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://central-wake-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.play_cutscenes = true
	var y: Yard = game.state
	var quiet := Yard.new()
	quiet.begin_intro()
	quiet.position = quiet.REST
	quiet.enter_cabin()
	check(quiet.indoors,"Enter the cabin before earning anything")
	quiet.room_position = Vector2(-1.85,.88)
	check(quiet.close_shift(true),"Rest is still available before the Central wakes")
	quiet.tick(1.1)
	check(quiet.day==2 and quiet.watch.enemies.is_empty() and not quiet.watch.lost and quiet.watch.gaps()==0,"No raid before the Central wakes")
	check(not y.get("central_awake"),"Only the player is active when a fresh game starts")
	for portrait: bool in [true,false]:
		game.size = Vector2(390,844) if portrait else Vector2(1024,576)
		game._show_opening()
		var orientation := "portrait" if portrait else "landscape"
		check(is_instance_valid(game.opening_video) and game.opening_video.stream.resource_path.ends_with("/"+orientation+".ogv"),"The new-game intro uses the "+orientation+" stream")
		await create_timer(.18).timeout
		check(is_instance_valid(game.opening_video) and game.opening_video.is_playing() and game.opening_video.stream_position>0.,"The real "+orientation+" intro starts decoding")
		game._finish_opening()
	y.position = Yard.SCALE
	y.bag[1] = 2
	game._start_action("press")
	check(not y.get("central_awake") and y.cash==0 and y.mass_pending>0,"Feeding the press does not wake the Central")
	y.tick(5.)
	game.size = Vector2(1024,576)
	game._flush_event()
	check(y.get("central_awake") and y.cash>0,"The first paid sale wakes the Central")
	check(is_instance_valid(game.opening_video) and game.opening_video.stream.resource_path.ends_with("/coin-landscape.ogv"),"The first credit launches the separate Central cutscene")
	var saved_mid_clip := Yard.new()
	check(Save.read(game.save_path,saved_mid_clip) and saved_mid_clip.central_awake and saved_mid_clip.cash==y.cash,"The first payout is saved before the video can be skipped or interrupted")
	await create_timer(.18).timeout
	check(is_instance_valid(game.opening_video) and game.opening_video.stream_position>0.,"The real first-coin video starts decoding")
	game._finish_opening()
	game.size = Vector2(390,844)
	game._play_story_clip(game.CENTRAL_PORTRAIT,game.CENTRAL_LANDSCAPE)
	check(is_instance_valid(game.opening_video) and game.opening_video.stream.resource_path.ends_with("/coin-portrait.ogv"),"The first-coin sequence also has its own vertical stream")
	await create_timer(.18).timeout
	check(is_instance_valid(game.opening_video) and game.opening_video.stream_position>0.,"The real vertical first-coin video starts decoding")
	game._finish_opening()
	check(not is_instance_valid(game.opening_video) and y.cash>0,"Skipping the movie preserves the payout")
	y.bag[1] = 1
	game._start_action("press")
	y.tick(5.)
	game._flush_event()
	check(not is_instance_valid(game.opening_video),"The second credit does not repeat the cutscene")
	var clone := Yard.new()
	check(clone.restore(y.snapshot()) and clone.get("central_awake"),"Continuing preserves the Central's state")
	var old := y.snapshot()
	old.erase("central_awake")
	check(clone.restore(old) and clone.get("central_awake"),"A legacy save that has sold scrap does not replay the awakening")
	game.queue_free()
	await process_frame
	quit(int(failures>0))
