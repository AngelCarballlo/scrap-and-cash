# One horizontal loader gate. No V renders and no audio assets from other films.
extends "res://tests/cinema_playback.gd"

const SIZE := Vector2i(768,432)
const RATE := 24.
const MARK := 181
const FIELD_SEED := 1130903
const PRODUCT := {
	"A":"53e2cd5f8de05e962e199d3c7a1d7545ce2715202d027b82993389fc3eca91c0",
	"B2":"edf10367ec88ba1cdd228e96c09208d2b1871bd02da813fe5692cbece5da3a45"
}
const POSE := "70fd07454ef47dadb805a35b68cccdc5f8b9ae2d3329a9889691edd6983940e8"
const FIXTURE := "707095c135a998a30c1a39b143b2b157b0a192484ed249405685bf17bf691e5d"
const PNG := "fc6ba9e733e68ebad435c511bf700658855e6b3fd89fbbf35638e13e1acd5f79"
var snapshot: Image

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args.size()>2 or not PRODUCT.has(args[0]):
		printerr("Usage: -- A|B2 [/existing/empty/folder]")
		quit(2)
		return
	var output := "" if args.size()==1 else args[1]
	var native := DisplayServer.get_name()!="headless"
	var version := Engine.get_version_info()
	if version["major"]!=4 or version["minor"]!=8 or version["patch"]!=0 or version["status"]!="stable" or version["build"]!="official":
		printerr("Godot official 4.8 required")
		quit(2)
		return
	if not str(version["hash"]).begins_with("6b1d9928d") or FileAccess.get_sha256("res://scripts/cinema.gd")!=PRODUCT[args[0]]:
		printerr("Wrong cinema bytes or Godot build")
		quit(2)
		return
	if not output.is_empty() and (not output.is_absolute_path() or not native or not DirAccess.dir_exists_absolute(output) or not DirAccess.get_files_at(output).is_empty() or not DirAccess.get_directories_at(output).is_empty()):
		printerr("PNG needs a native display and an existing empty absolute output folder")
		quit(2)
		return
	root.size = SIZE
	seed(FIELD_SEED)
	TranslationServer.set_locale("es")
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://hitos-loader-h181-%d.json"%Time.get_ticks_usec()
	game.state.field.seed_value = FIELD_SEED
	game.state.muted = true
	game.state.music_muted = true
	root.add_child(game)
	game.state.muted = true
	game.state.music_muted = true
	game.set_process(false)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames(2)
	await check_loader(false,native,not output.is_empty())
	if not failed:
		await check_loader(true,native,false)
	var path: String = game.save_path
	game.queue_free()
	await frames(2)
	for suffix in ["",".bak",".tmp",".bak.tmp"]:
		var save := ProjectSettings.globalize_path(path+suffix)
		if FileAccess.file_exists(save):
			check(DirAccess.remove_absolute(save)==OK,"fixture save cleanup failed")
	if not failed and snapshot:
		var file := output.path_join("loader-181.png")
		check(snapshot.save_png(file)==OK,"cannot save optional PNG")
		if not failed:
			var png_sha := FileAccess.get_sha256(file)
			print("H181 PNG_SHA256 ",png_sha,"; exact archive match=",png_sha==PNG)
	print("H181 ",args[0],": ","FAIL" if failed else "PASS")
	quit(int(failed))

func check_loader(should_skip: bool,native: bool,want_png: bool) -> void:
	game.state.reduced = false
	game.world.ticker = 0.
	start("loader")
	var film: Cinema = game.cinema
	check(film!=null and film.key=="loader" and film.lens.current,"right live film required")
	if failed:
		return
	var layout := root.get_visible_rect()
	var main: Rect2 = game.get_global_rect()
	var overlay: Rect2 = game.opening_layer.get_global_rect()
	var shade := film.fade.get_global_rect()
	var aspect := Vector2(SIZE).aspect()
	check(absf(layout.size.aspect()-aspect)<.01 and absf(Vector2(game.world.viewport.size).aspect()-aspect)<.015 and absf(game.world.size.aspect()-aspect)<.01,"not the original H canvas / world aspect")
	for rect: Rect2 in [main,overlay,shade]:
		check(rect.position.distance_to(layout.position)<1. and rect.size.distance_to(layout.size)<1.,"logical canvas coverage")
	check(game.state.field.seed_value==FIELD_SEED and not film.soundtrack.effects and not film.soundtrack.score,"muted deterministically on the pinned fixture")
	if failed:
		return
	var origin: Vector2 = game.state.position
	var time: float = game.state.day_clock
	for tick in range(1,MARK+1):
		game._process(1./RATE)
		check(game.cinema==film and game.state.position==origin and game.state.day_clock==time,"playback changed the frozen world")
		if failed:
			return
		if tick==101:
			await process_frame
			if native:
				await RenderingServer.frame_post_draw
	var cam := game.world.viewport.get_camera_3d() as Camera3D
	check(cam==film.lens and absf(film.t-MARK/RATE)<.00001,"not the original lens or tick")
	if failed:
		return
	var pose := (str(cam.global_transform)+":"+("%.6f"%cam.fov)).sha256_text()
	var fixture := (str(game.state.position)+":"+("%.6f"%game.state.day_clock)+":"+("%.6f"%game.world.ticker)+":"+str(game.state.field.seed_value)).sha256_text()
	check(is_equal_approx(cam.fov,43.) and pose==POSE and fixture==FIXTURE,"H181 differs from sealed A camera/FOV/fixture")
	if failed:
		return
	if want_png:
		await process_frame
		await RenderingServer.frame_post_draw
		check(game.cinema==film and game.world.viewport.get_camera_3d()==cam and absf(film.t-MARK/RATE)<.00001,"draw used a different camera or tick")
		snapshot = root.get_texture().get_image()
		check(snapshot!=null and not snapshot.is_empty() and snapshot.get_size()==SIZE and root.size==SIZE,"wrong H framebuffer")
		if failed:
			return
		snapshot.convert(Image.FORMAT_RGB8)
	if should_skip:
		var button := game.opening_layer.get_node("Skip") as Button
		check(button.visible and not button.disabled and button.text=="Saltar" and button.size.y*game.notice_pixels>=44. and game.notice_safe.encloses(button.get_global_rect()),"unsafe or missing Saltar")
		if failed:
			return
		await _touch_button(button)
	else:
		var end := roundi(float(Cinema.LENGTH["loader"])*RATE)
		for tick in range(MARK+1,end+2):
			game._process(1./RATE)
			if not game.cinema:
				check(tick>=end,"finished prematurely")
				break
			check(game.state.position==origin and game.state.day_clock==time,"game moved before natural finish")
	check(not game.cinema and game.world.cam.current and not game.opening_layer and not game._story_open(),"camera or overlay stuck")
	check(game.overlay_name=="" and game.move_finger==-2 and game.combat_finger==-2 and game.purchase_pointers.is_empty(),"controls stuck")
	check(game.state.position==origin and game.state.shovel.repaired and not game.state.shovel.occupied and is_zero_approx(game.world.bucket.rotation.x),"loader state was not restored")
	if failed:
		return
	game.play_cutscenes = false
	game._process(.04)
	check(game.state.day_clock>time,"clock did not resume")
	var at: Vector2 = game.size*.5
	touch(at,7,true)
	check(game.move_finger==7,"game did not accept a new touch")
	var release := InputEventScreenTouch.new()
	release.position = at
	release.index = 7
	release.canceled = true
	root.push_input(release,true)
	check(game.move_finger==-2 and game.purchase_pointers.is_empty(),"touch release stuck")
