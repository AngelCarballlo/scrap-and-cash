extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const MAIN: PackedScene = preload("res://main.tscn")
const WAV := {
	"land":[.245,"acf3560bcde5d787e67bc34e12048ccbac7b681af454d96c338631c72bd965a8"],
	"enemy_off":[.337,"97ad00c1903477e74a2fc882d61cd60e5acbdec8ab128f1cb963dd668641ad57"],
	"break":[.354,"fe59f90241ba0296d9d32e6b5cb2ba0d761908f767c0b66d3562d898c322083b"],
	"gate":[.566,"dff9cc035a69b44da931e0aa10d29748e874350177c9eca02063b8ec0a1478d5"],
	"smash":[.439,"710637f15263dde6256786b386b7e64c585b90e3e60da7aa62b838e6de82ed49"],
}
var game
var heard := PackedStringArray()
var errors := 0
var fixture_failed := false

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		printerr("FOLEY_CHECK: ",label)

func expect_cue(f, key: String, route: String) -> void:
	check(heard.count(key)==1,route+" must produce exactly one "+key)
	var stream := f.clips.get(key) as AudioStreamWAV
	check(stream!=null,route+" must load the exported WAV resource")
	if stream:
		# This is a source-checkout test, not a PCK test. Several original
		# WAVs are imported compressed; stream.data is not the source PCM.
		var path := stream.resource_path
		var folder := "res://assets/foley/" if key=="gate" else "res://assets/foley/yard/"
		check(path==folder+key+".wav",route+" must resolve the intended resource path")
		check(not stream.stereo and stream.mix_rate==(44100 if key=="gate" else 22050)
			and stream.data.size()>64,route+" must import nonempty mono audio at the source rate")
		if not FileAccess.file_exists(path):
			fixture_failed = true
			printerr("FIXTURE: expected the raw source WAV in an imported working tree: ",path)
			return
		var seal: Array = WAV[key]
		check(FileAccess.get_sha256(path)==seal[1],route+" must use the approved source file")
		check(absf(stream.get_length()-float(seal[0]))<.035,route+" must import the intended source length")

func start_case(f) -> void:
	f.hush()
	heard.clear()

func exercise() -> void:
	game = MAIN.instantiate()
	game.play_cutscenes = false
	game.save_path = "user://key-foley-synthetic.json"
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var f = game.sfx
	var y: Yard = game.state
	f.enabled = true
	game.biome_audio.unlocked = true
	y.muted = false
	y.music_muted = true
	f.played.connect(func(key: String) -> void: heard.append(key))

	start_case(f)
	y.jump_boots = 1
	game._jump(Vector2.RIGHT,.9)
	for i in 45:
		y._advance_jump(.02)
	expect_cue(f,"land","actual jump")
	check(heard==PackedStringArray(["spring","land"]),"jump keeps the launch and plays nothing extra")

	start_case(f)
	y.phase = "night"
	y.watch.impact.emit({"state":"move"},"swipe",2,false)
	check(heard==PackedStringArray(["socket"]),"nonlethal hit remains the original contact")
	start_case(f)
	y.watch.impact.emit({"state":"move"},"swipe",8,true)
	expect_cue(f,"enemy_off","regular enemy")
	check(not heard.has("break"),"regular enemy no longer rattles the fence cue")
	start_case(f)
	y.watch.impact.emit({"state":"breach","boss":0},"defense",8,true)
	expect_cue(f,"enemy_off","boss")
	check(not heard.has("break"),"boss uses the same intentional shutdown family, not the fence")

	start_case(f)
	y.watch.panels.fill(y.watch.fence_hp())
	f.gaps = y.watch.gaps()
	y.watch.panels[0] = 0
	f._night()
	f._night()
	expect_cue(f,"break","new fence gap")
	check(not heard.has("enemy_off"),"a fence alone cannot emit a defeat cue")

	start_case(f)
	y.central_awake = true
	y.day = 1
	y.watch.told = false
	y.reduced = true
	game.tale_time = 6.10
	game._story_frame(.15)
	game._story_frame(.10)
	expect_cue(f,"break","first-watch fallback")
	check(not heard.has("enemy_off"),"fallback retells the broken fence without a robot shutdown")

	start_case(f)
	y.phase = "day"
	y.reduced = false
	y.zone = 0
	y.construction = .03
	check(y.advance_work(.05) and y.zone==1 and y.state_event=="gate","actual starting bridge advances to Vertedero")
	game._flush_event()
	expect_cue(f,"gate","zone-2 progression")
	check(not heard.has("girder") and not heard.has("weld"),"a skipped final stage cannot layer the old clang over unlocking")

	for reduced: bool in [false,true]:
		start_case(f)
		y.reduced = reduced
		y.maul = 1
		y.cleared = 0
		y.position = Yard.Wrecks.CENTERS[0]+Vector2.DOWN*.85
		var reached := y.dismantle_wreck()
		check(reached and y.state_event=="cleared","actual maul clears the Vertedero obstacle")
		game._flush_event()
		expect_cue(f,"smash","maul reduced="+str(reduced))
		check(not heard.has("girder"),"no construction clang in either maul setting")

	start_case(f)
	y.muted = true
	y.watch.impact.emit({"state":"move"},"swipe",8,true)
	check(heard.is_empty(),"muted play does not trigger a replacement cue")
	f.hush()
	for player in f.voices:
		player.stream = null
	game.queue_free()
	await process_frame
	await process_frame
	if errors==0 and not fixture_failed:
		print("KEY_FOLEY PASS")
	quit(2 if fixture_failed else (0 if errors==0 else 1))
