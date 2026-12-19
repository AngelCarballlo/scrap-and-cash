# Local overlay on Test #114. Reuse its real game, fixtures and input helpers.
extends "res://tests/cinema_playback.gd"

const BASE := "78368d6a4d4f804b3e33fa2aeb51399337830a6d"
const RATE := 24.
const SEED := 1130903
const MARKS := {"loader":[101,181], "biome_3":[15,115], "port":[65,101]}
const REDUCED_PAIR := {"loader":[181,206], "biome_3":[15,115], "port":[36,101]}
var output := ""
var tag := ""
const CINEMA := {
	"A":"53e2cd5f8de05e962e199d3c7a1d7545ce2715202d027b82993389fc3eca91c0",
	"B":"f6140b6db477e20106295c754f71a27677c26adb1987cd5c4458f29a150dd207"
}
var observed: Array[Dictionary] = []
var counts := {"natural":0, "skip":0, "reduced":0}
var portrait := false
var physical_size := Vector2i.ZERO

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or not args[0].is_absolute_path() or args[1] not in ["A","B"] or args[2] not in ["V","H"]:
		printerr("Usage: -- /absolute/out A|B H|V")
		quit(2)
		return
	output = args[0]
	tag = args[1]
	portrait = args[2]=="V"
	physical_size = Vector2i(390,844) if portrait else Vector2i(768,432)
	root.size = physical_size
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		quit(2)
		return
	if not DirAccess.get_files_at(output).is_empty() or not DirAccess.get_directories_at(output).is_empty():
		printerr("Capture output must be empty")
		quit(2)
		return
	var cinema_sha := FileAccess.get_sha256("res://scripts/cinema.gd")
	var version := Engine.get_version_info()
	if cinema_sha!=CINEMA[tag] or version["major"]!=4 or version["minor"]!=8 or version["patch"]!=0 or version["status"]!="stable" or version["build"]!="official" or not str(version["hash"]).begins_with("6b1d9928d"):
		printerr("Wrong cinema snapshot or Godot version")
		quit(2)
		return
	if OS.has_feature("web") or DisplayServer.get_name()=="headless":
		printerr("Native display required for proof frames")
		quit(2)
		return
	seed(SEED)
	TranslationServer.set_locale("es")
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://hitos-ab-%d.json"%Time.get_ticks_usec()
	game.state.field.seed_value = SEED
	game.state.muted = true
	game.state.music_muted = true
	root.add_child(game)
	game.state.muted = true
	game.state.music_muted = true
	game.set_process(false)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames(2)
	check(game.state.field.seed_value==SEED,"wrong initial synthetic field seed")
	verify_layout(false)
	for id: String in MARKS:
		await full(id,false)
		if failed:
			break
		counts["natural"] += 1
		await skip(id)
		if failed:
			break
		counts["skip"] += 1
		if portrait:
			await full(id,true)
			if failed:
				break
			counts["reduced"] += 1
	var path: String = game.save_path
	game.queue_free()
	await frames(2)
	for suffix in ["",".bak",".tmp",".bak.tmp"]:
		var save := ProjectSettings.globalize_path(path+suffix)
		if FileAccess.file_exists(save):
			DirAccess.remove_absolute(save)
	if not failed:
		var file := FileAccess.open(output.path_join("receipt.json"),FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify({
				"schema":"hitos-ab/1","base":BASE,"variant":tag,"orientation":args[2],
				"size":[root.size.x,root.size.y],"cinema_sha256":cinema_sha,
				"checks":counts,"frames":observed
			}, "  "))
			file.flush()
			check(file.get_error()==OK,"Could not write receipt")
			file.close()
		else:
			check(false,"Could not open receipt")
	print("Hitos A/B ",tag," ",args[2],": ","FAIL" if failed else "PASS")
	quit(int(failed))

func begin(id: String,reduced: bool) -> void:
	game.state.reduced = reduced
	game.world.ticker = 0.
	start(id)
	if reduced and id=="biome_3":
		check(not game.cinema,"reduced must suppress automatic biome premiere")
		if not game.cinema:
			# Test-only forced composition; the normal reduced flow is gameplay.
			game._screen(id)
	check(game.cinema!=null and game.cinema.key==id and game.cinema.lens.current,"wrong opening "+id)

func verify_layout(with_overlay: bool) -> void:
	var visible_rect := root.get_visible_rect()
	var main_rect: Rect2 = game.get_global_rect()
	check(visible_rect.size.x>0. and visible_rect.size.y>0.,"empty logical canvas")
	check(absf(visible_rect.size.aspect()-Vector2(physical_size).aspect())<.01,"logical aspect mismatches native target")
	check(main_rect.position.distance_to(visible_rect.position)<1. and main_rect.size.distance_to(visible_rect.size)<1.,"Main does not cover logical canvas")
	check(absf(Vector2(game.world.viewport.size).aspect()-visible_rect.size.aspect())<.015,"3D viewport aspect mismatches logical canvas")
	if with_overlay:
		var opening_rect: Rect2 = game.opening_layer.get_global_rect()
		check(opening_rect.position.distance_to(visible_rect.position)<1. and opening_rect.size.distance_to(visible_rect.size)<1.,"cinema overlay does not cover logical canvas")
		var shade_rect: Rect2 = game.cinema.fade.get_global_rect()
		check(shade_rect.position.distance_to(visible_rect.position)<1. and shade_rect.size.distance_to(visible_rect.size)<1.,"cinema fade does not cover logical canvas")

func full(id: String,reduced: bool) -> void:
	begin(id,reduced)
	if failed:
		return
	var y: Yard = game.state
	var origin := y.position
	var frozen := y.day_clock
	var opening: Cinema = game.cinema
	var end := roundi(float(Cinema.LENGTH[id])*RATE)
	var pair: Array = REDUCED_PAIR[id]
	var locked := Transform3D.IDENTITY
	for tick in range(1,end+2):
		game._process(1./RATE)
		if not game.cinema:
			check(tick>=end,"early natural end "+id)
			break
		check(y.day_clock==frozen and y.position==origin,"game moved during "+id)
		if tick in (pair if reduced else MARKS[id]):
			var cam := game.world.viewport.get_camera_3d() as Camera3D
			check(cam==opening.lens and cam.transform.is_finite(),"not film lens "+id)
			check(absf(opening.t-tick/RATE)<.00001,"unexpected sample time "+id)
			if reduced and tick==pair[0]:
				locked = cam.global_transform
			elif reduced and tag=="B":
				check(locked.is_equal_approx(cam.global_transform),"reduced camera moved "+id)
			if not reduced and not failed:
				await sample(id,tick,cam)
		if failed:
			return
	check(not game.cinema,"natural exit didn't finish "+id)
	resume_check(id,origin)

func sample(id: String,tick: int,cam: Camera3D) -> void:
	var pose := (str(cam.global_transform)+":"+("%.6f"%cam.fov)).sha256_text()
	var fixture := (str(game.state.position)+":"+("%.6f"%game.state.day_clock)+":"+("%.6f"%game.world.ticker)+":"+str(game.state.field.seed_value)).sha256_text()
	await process_frame
	await RenderingServer.frame_post_draw
	verify_layout(true)
	check(game.world.viewport.get_camera_3d()==cam and absf(game.cinema.t-tick/RATE)<.00001,"draw used a different camera or tick")
	var view := root.get_texture().get_image()
	check(view!=null and not view.is_empty() and view.get_size()==physical_size and root.size==physical_size,"native framebuffer does not match script request")
	if failed:
		return
	view.convert(Image.FORMAT_RGB8)
	var name := "%s-%03d.png"%[id,tick]
	var destination := output.path_join(name)
	check(view.save_png(destination)==OK,"could not save "+name)
	if not failed:
		observed.append({"file":name,"scene":id,"tick":tick,"camera":"lens","pose":pose,"fixture":fixture,"sha256":FileAccess.get_sha256(destination)})

func skip(id: String) -> void:
	begin(id,false)
	if failed:
		return
	var origin: Vector2 = game.state.position
	for tick in roundi(float(Cinema.LENGTH[id])*RATE*.45):
		game._process(1./RATE)
	var button := game.opening_layer.get_node("Skip") as Button
	check(button.size.y*game.notice_pixels>=44. and game.notice_safe.encloses(button.get_global_rect()),"unsafe Saltar button "+id)
	if portrait:
		await _touch_button(button)
	else:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.pressed = true
		root.push_input(e,true)
		e.pressed = false
		root.push_input(e,true)
	check(not game.cinema,"Saltar didn't end "+id)
	resume_check(id,origin)

func resume_check(id: String,origin: Vector2) -> void:
	check(game.world.cam.current and not game.opening_layer and not game._story_open(),"camera or overlay left over "+id)
	check(game.overlay_name=="" and game.move_finger==-2 and game.combat_finger==-2 and game.purchase_pointers.is_empty(),"input frozen "+id)
	check(game.state.position==origin,"teleported at exit "+id)
	if id=="port":
		check(game.state.arms_port_day==2,"port repair state changed at exit")
		for i in 7:
			var plank := game.world.arms_dock.get_child(i) as Node3D
			check(is_equal_approx(plank.position.y,.01) and is_zero_approx(plank.rotation.x),"plank not reset after exit")
	if id=="loader":
		check(is_zero_approx(game.world.bucket.rotation.x) and game.state.shovel.repaired and not game.state.shovel.occupied,"loader state changed at exit")
	if failed:
		return
	game.play_cutscenes = false
	var clock: float = game.state.day_clock
	game._process(.04)
	check(game.state.day_clock>clock,"clock didn't resume "+id)
	var at: Vector2 = game.size*.5
	touch(at,7,true)
	check(game.move_finger==7,"new touch rejected "+id)
	var release := InputEventScreenTouch.new()
	release.position = at
	release.index = 7
	release.canceled = true
	root.push_input(release,true)
	check(game.move_finger==-2 and game.purchase_pointers.is_empty(),"release stuck after "+id)
