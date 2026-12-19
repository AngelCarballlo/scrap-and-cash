# One scene, three marks per native run; no audio or save data in the proof.
extends "res://tests/cinema_playback.gd"

const BASE := "95231dad552a4c74461027918794de42a076472f"
const TREE := "292952767a2887f4190fa1d82962746bc1b52ade"
const VERSION := "4.8.stable.official.6b1d9928d"
const RATE := 24.
const SEED := 1130903
const MARKS := [104,193,265]
const EDITIONS := {
	"A":"edf10367ec88ba1cdd228e96c09208d2b1871bd02da813fe5692cbece5da3a45",
	"B":"0864944e013a42b52f3a0a9bc3b2e37cb64058d34e0200db1a3153292294c5eb"
}
var case_size := Vector2i.ZERO
var output := ""
var marks: Array[Dictionary] = []

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or not EDITIONS.has(args[0]) or args[1] not in ["H","V"] or not args[2].is_absolute_path():
		printerr("Usage: -- A|B H|V /absolute/empty/folder")
		quit(2)
		return
	var version := Engine.get_version_info()
	if version["major"]!=4 or version["minor"]!=8 or version["patch"]!=0 or version["status"]!="stable" or version["build"]!="official" or not str(version["hash"]).begins_with("6b1d9928d") or DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="gl_compatibility":
		printerr("Official Godot 4.8 Compatibility with a native display required")
		quit(2)
		return
	var cinema_sha := FileAccess.get_sha256("res://scripts/cinema.gd")
	if cinema_sha!=EDITIONS[args[0]]:
		printerr("Wrong cinema bytes for grid A/B")
		quit(2)
		return
	output = args[2]
	if not DirAccess.dir_exists_absolute(output) or not DirAccess.get_files_at(output).is_empty() or not DirAccess.get_directories_at(output).is_empty():
		printerr("Missing or nonempty proof directory")
		quit(2)
		return
	case_size = Vector2i(768,432) if args[1]=="H" else Vector2i(390,844)
	root.size = case_size
	seed(SEED)
	TranslationServer.set_locale("es")
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://grid-native-%d.json"%Time.get_ticks_usec()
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
	await normal_pass()
	if not failed and args[0]=="B" and args[1]=="V":
		await reduced_skip()
	var path: String = game.save_path
	game.queue_free()
	await frames(2)
	for suffix in ["",".bak",".tmp",".bak.tmp"]:
		var save := ProjectSettings.globalize_path(path+suffix)
		if FileAccess.file_exists(save):
			check(DirAccess.remove_absolute(save)==OK,"fixture save cleanup failed")
	if not failed:
		var file := FileAccess.open(output.path_join("receipt.json"),FileAccess.WRITE)
		check(file!=null,"missing receipt output")
		if file:
			var reduced_checked := args[0]=="B" and args[1]=="V"
			file.store_string(JSON.stringify({
				"schema":"grid-native/1","base":BASE,"tree":TREE,
				"godot":VERSION,"renderer":"gl_compatibility","variant":args[0],"orientation":args[1],
				"size":[case_size.x,case_size.y],"cinema_sha256":cinema_sha,"hz":24,
				"checks":{"natural":true,"reduced_route":reduced_checked,"reduced_no_flash":reduced_checked,"skip":reduced_checked},
				"frames":marks
			},"  "))
			file.flush()
			check(file.get_error()==OK,"incomplete receipt")
			file.close()
	print("Grid native ",args[0],"-",args[1],": ","FAIL" if failed else "PASS")
	quit(int(failed))

func begin_grid(reduced: bool) -> void:
	var y: Yard = game.state
	game.world.ticker = 0.
	y.reduced = reduced
	y.position = y.Siding.DOORS[y.Siding.GRID]
	start("grid")

func verify_layout(film: Cinema) -> void:
	var layout := root.get_visible_rect()
	var main: Rect2 = game.get_global_rect()
	var overlay: Rect2 = game.opening_layer.get_global_rect()
	var shade := film.fade.get_global_rect()
	check(absf(layout.size.aspect()-Vector2(case_size).aspect())<.01 and absf(Vector2(game.world.viewport.size).aspect()-layout.size.aspect())<.015 and absf(game.world.size.aspect()-layout.size.aspect())<.01,"native H/V 3D aspect")
	for rect: Rect2 in [main,overlay,shade]:
		check(rect.position.distance_to(layout.position)<1. and rect.size.distance_to(layout.size)<1.,"native canvas coverage")

func normal_pass() -> void:
	begin_grid(false)
	var film: Cinema = game.cinema
	var y: Yard = game.state
	check(film!=null and film.key=="grid" and film.lens.current and y.station_open(y.Siding.GRID) and y.field.seed_value==SEED,"wrong fixture")
	if failed:
		return
	verify_layout(film)
	var at := y.position
	var clock := y.day_clock
	var circuits := y.circuits.duplicate()
	for tick in range(1,362):
		game._process(1./RATE)
		if not game.cinema:
			check(tick>=360,"early normal end")
			break
		check(game.cinema==film and y.day_clock==clock and y.position==at and y.circuits==circuits,"cinema changed world")
		if tick in MARKS and not failed:
			await sample(film,tick)
		if failed:
			return
	check(marks.size()==MARKS.size(),"missing optical marks")
	resume_check(at,circuits,clock)

func sample(film: Cinema,tick: int) -> void:
	var camera := game.world.viewport.get_camera_3d() as Camera3D
	check(camera==film.lens and camera.global_transform.is_finite() and absf(film.t-tick/RATE)<.00001,"wrong lens or time")
	if failed:
		return
	var y: Yard = game.state
	var env := film.environment
	var pose := (str(camera.global_transform)+":"+("%.6f"%camera.fov)).sha256_text()
	var state := str([y.position,y.circuits,"%.6f"%y.day_clock,"%.6f"%game.world.ticker,y.field.seed_value]).sha256_text()
	var exposure := str([env.ambient_light_color,env.ambient_light_energy,env.background_energy_multiplier,env.adjustment_brightness,env.adjustment_contrast,env.adjustment_saturation,env.tonemap_mode,env.tonemap_exposure,game.world.sun.light_energy]).sha256_text()
	var effects = game.world.district_effects
	var visible: bool = effects.coil.is_visible_in_tree()
	var flash := float(effects.flash.light_energy) if visible else 0.
	var rim := film.rim.light_color.to_html(false)
	var rim_energy := film.rim.light_energy
	await process_frame
	await RenderingServer.frame_post_draw
	check(game.cinema==film and game.world.viewport.get_camera_3d()==camera and absf(film.t-tick/RATE)<.00001,"draw used a different lens or tick")
	if failed:
		return
	verify_layout(film)
	var view := root.get_texture().get_image()
	check(view!=null and not view.is_empty() and view.get_size()==case_size and root.size==case_size,"wrong native framebuffer size")
	if failed:
		return
	view.convert(Image.FORMAT_RGB8)
	var name := "grid-%03d.png"%tick
	var path := output.path_join(name)
	check(view.save_png(path)==OK,"could not save "+name)
	if not failed:
		marks.append({"tick":tick,"file":name,"camera":"lens","pose":pose,"state":state,"exposure":exposure,"arc_visible":visible,"flash_energy":flash,"rim":rim,"rim_energy":rim_energy,"sha256":FileAccess.get_sha256(path)})

func reduced_skip() -> void:
	begin_grid(true)
	var y: Yard = game.state
	check(not game.cinema and y.films_seen.has("grid_pending") and y.station_open(y.Siding.GRID),"real reduced route did not defer the premiere")
	if failed:
		return
	game._screen("grid") # Test-only; no second image or actual reduced premiere.
	var film: Cinema = game.cinema
	check(film!=null and film.key=="grid","forced reduced test missing")
	if failed:
		return
	var at := y.position
	var clock := y.day_clock
	var circuits := y.circuits.duplicate()
	var effects = game.world.district_effects
	for tick in range(1,105):
		game._process(1./RATE)
		check(game.cinema==film and not effects.coil.is_visible_in_tree() and not effects.flash.is_visible_in_tree(),"reduced preview emitted arc/flash")
		if failed:
			return
	check(film.lens.current and absf(film.t-104./RATE)<.00001 and film.rim.light_color==Color("#ffce89") and is_equal_approx(film.rim.light_energy,.84),"wrong reduced mark or base fill")
	var skip := game.opening_layer.get_node("Skip") as Button
	check(skip.visible and not skip.disabled and skip.text=="Saltar" and skip.size.y*game.notice_pixels>=44. and game.notice_safe.encloses(skip.get_global_rect()),"unsafe or missing Saltar")
	if failed:
		return
	await _touch_button(skip)
	resume_check(at,circuits,clock)

func resume_check(at: Vector2,circuits: Array,clock: float) -> void:
	check(not game.cinema and game.world.cam.current and not game.opening_layer and not game._story_open(),"failed to return from grid")
	check(game.state.circuits==circuits and game.state.position==at and game.world.siding.remaining==0. and game.world.siding.reveal==-1,"finish altered progress or left a staged reveal")
	check(game.overlay_name=="" and game.move_finger==-2 and game.combat_finger==-2 and game.purchase_pointers.is_empty(),"controls stuck")
	if failed:
		return
	game.play_cutscenes = false
	game._process(.04)
	check(game.state.day_clock>clock,"game clock did not resume")
	var point: Vector2 = game.size*.5
	touch(point,7,true)
	check(game.move_finger==7,"game did not accept a new touch")
	var release := InputEventScreenTouch.new()
	release.position = point
	release.index = 7
	release.canceled = true
	root.push_input(release,true)
	check(game.move_finger==-2,"touch release stuck")
