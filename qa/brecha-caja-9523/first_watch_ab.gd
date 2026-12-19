# Local-only operator script; first verify the A/B tree and native dimensions.
# Two breach stills per pass, plus one vault tick for B, and an exact receipt.
extends "res://tools/test_input.gd"

const BASE := "95231dad552a4c74461027918794de42a076472f"
const BASE_TREE := "292952767a2887f4190fa1d82962746bc1b52ade"
const CINEMA_SHA := {
	"A":"edf10367ec88ba1cdd228e96c09208d2b1871bd02da813fe5692cbece5da3a45",
	"B":"0c688ac32572a2cfde215287ab136f59cce3fe04a50989c3bf77e822143c6e87"
}
const MARKS := [460,466]
const VAULT_CENTI := 665
const SEED := 114203
const FPS := 24.
const EXPECTED_BACKEND := {"display":"X11","renderer":"gl_compatibility","driver":"opengl3","audio_driver":"Dummy"}
var wanted := Vector2i.ZERO
var arm := ""
var orientation := ""
var output := ""
var expected := Vector2.ZERO
var film
var bay: Node3D
var shot_rows: Array[Dictionary] = []
var backend: Dictionary

func observe_backend() -> Dictionary:
	return {
		"display":DisplayServer.get_name(),"renderer":str(RenderingServer.get_current_rendering_method()),
		"driver":str(RenderingServer.get_current_rendering_driver_name()),"audio_driver":AudioServer.get_driver_name(),
	}

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0] not in ["A","B"] or args[1] not in ["H","V"] or not args[2].is_absolute_path():
		printerr("Usage: -- A|B H|V /absolute/empty/directory")
		quit(2)
		return
	arm = args[0]
	orientation = args[1]
	output = args[2]
	wanted = Vector2i(1056,594) if orientation=="H" else Vector2i(390,844)
	var version := Engine.get_version_info()
	backend = observe_backend()
	if (OS.has_feature("web") or backend!=EXPECTED_BACKEND or version.major!=4 or version.minor!=8
		or version.patch!=0 or version.status!="stable" or version.build!="official" or not str(version.hash).begins_with("6b1d9928d")
		or FileAccess.get_sha256("res://scripts/cinema.gd")!=CINEMA_SHA[arm]):
		printerr("Exact Godot 4.8, cinema, and X11/GL Compatibility/opengl3/Dummy required")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(output)!=OK or not DirAccess.get_files_at(output).is_empty() or not DirAccess.get_directories_at(output).is_empty():
		printerr("Capture output must be empty")
		quit(2)
		return
	root.size = wanted
	TranslationServer.set_locale("es")
	seed(SEED)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://brecha-proof-%d.json"%Time.get_ticks_usec()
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
	await run_case()
	RenderingServer.render_loop_enabled = true
	var path: String = game.save_path
	game.queue_free()
	await frames(2)
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Brecha A/B ",arm,orientation," ","FAIL" if failed else "PASS")
	quit(int(failed))

func run_case() -> void:
	var y: Yard = game.state
	var w = game.world
	var expanded := arm=="B"
	check(y.day==1 and y.civic.has("expansion")==expanded and not y.civic.has("foundry"),"the variant starts its own new world; no perim bit injection")
	check(root.size==wanted and y.field.seed_value==SEED,"native dimensions and seed")
	if failed:
		return
	y.reduced = false
	y.central_awake = true
	y.watch.told = false
	y._open_night(false)
	expected = Vector2(-18.3,10.75) if expanded else Vector2(-14.45,9.)
	check(Vector2(y.civic_ports()[1]).is_equal_approx(expected),"the actual west bay matches the selected geometry")
	var hp: Array = y.watch.panels.duplicate()
	var clock: float = y.night_clock
	var ruin = w.civic_view.ruins.get("foundry")
	check(ruin!=null and ruin.site.is_visible_in_tree() and not y.civic.has("foundry"),"first-night foundry is a visible ruin in world state")
	if failed:
		return
	var ruin_visible: bool = ruin.site.is_visible_in_tree()
	game.play_cutscenes = true
	game._process(0.) # Production entry from night story, not _screen.
	film = game.cinema
	check(film!=null and film.key=="first_watch" and film.t==0.,"normal first-night opening on its own lens")
	if failed:
		return
	if expanded:
		for section: Dictionary in w.civic_view.walls:
			if section.id==1:
				bay = section.plinth
				break
	else:
		bay = w.night_view.panels[1][0]
	check(bay!=null and Vector2(bay.global_position.x,bay.global_position.z).distance_to(expected)<.02,"selected the actual bay mesh")
	if failed:
		return
	RenderingServer.render_loop_enabled = false
	for centi: int in MARKS:
		await to_time(centi/100.)
		await capture(centi,expanded)
		if failed:
			return

	# One additional clock only: the candidate has its actual raider on the safe.
	await to_time(VAULT_CENTI/100.)
	if failed:
		return
	var target: Vector3 = w.vault_body.global_position+Vector3.UP*.65
	check(film.lens.is_position_in_frustum(target),"the actual vault is in the subsequent cue")
	if expanded:
		var actor := w.night_view.actor[0] as Node3D
		check(film.caption.text=="Van a por la caja." and actor.is_visible_in_tree() and film.lens.is_position_in_frustum(actor.global_position+Vector3.UP*1.35),"B reads vault and threat without in-story construction")
	check(ruin.site.is_visible_in_tree()==ruin_visible and not y.civic.has("foundry"),"story did not alter the ruin")
	check(y.watch.panels==hp and y.night_clock==clock,"no real combat or timer change under the film")
	if expanded:
		await capture(VAULT_CENTI,true)
	if failed:
		return
	RenderingServer.render_loop_enabled = true
	var skip := game.opening_layer.get_node("Skip") as Button
	check(skip.visible and not skip.disabled and skip.text=="Saltar","real visible Skip control")
	if failed:
		return
	await _touch_button(skip)
	check(not game.cinema and y.watch.told and w.cam.current and not w.night_view.story_debris.visible and bay.visible==(hp[1]>0),"Skip restores camera, real bay and no story debris")
	game._process(1./FPS)
	check(y.night_clock>clock,"the real night resumes")
	check(observe_backend()==backend and game.pause_reasons==0,"backend or Main focus changed before sealing")
	if failed:
		return
	var receipt := {"schema":"scrapyard-breach-ab/3","base":BASE,"tree":BASE_TREE,
		"arm":arm,"orientation":orientation,"physical":[wanted.x,wanted.y],
		"cinema_sha256":CINEMA_SHA[arm],"backend":backend,
		"engine":"4.8.stable.official.6b1d9928d","seed":SEED,"bay_id":1,
		"anchor":[expected.x,expected.y],"frames":shot_rows,
		"checks":{"vault_framed":true,"ruin_state_unchanged":true,"skip_returned":true,"combat_resumed":true}}
	var out := FileAccess.open(output.path_join("recibo-%s-%s.json"%[arm,orientation]),FileAccess.WRITE)
	check(out!=null,"write the allowlisted receipt")
	if out:
		out.store_string(JSON.stringify(receipt)+"\n")
		out.close()

func to_time(mark: float) -> void:
	if not is_instance_valid(film) or game.cinema!=film or game.pause_reasons!=0:
		check(false,"film inactive or Main paused before mark")
		return
	var initial: float = film.t
	var max_steps := ceili(maxf(0.,mark-initial)*FPS)+1
	for _step in range(max_steps):
		if film.t>=mark-.00001:
			return
		await process_frame
		if not is_instance_valid(film) or game.cinema!=film or game.pause_reasons!=0:
			check(false,"film inactive or Main lost focus awaiting mark")
			return
		var previous: float = film.t
		var delta := minf(1./FPS,mark-previous)
		game._process(delta)
		if not is_instance_valid(film) or game.cinema!=film or game.pause_reasons!=0:
			check(false,"film ended or Main paused before mark")
			return
		var reached: float = film.t
		if not is_finite(reached) or reached<=previous or absf(reached-previous-delta)>.00001:
			check(false,"film clock stalled or drifted before mark")
			return
	check(false,"film exceeded the bounded steps to mark")

func layout_ok() -> bool:
	var w = game.world
	var movie := game.opening_layer as TextureRect
	if movie==null or not movie.is_visible_in_tree() or not film.fade.is_visible_in_tree() or root.size!=wanted:
		return false
	var logical: Rect2 = game.get_viewport_rect()
	return (movie.texture==w.viewport.get_texture() and w.viewport.get_camera_3d()==film.lens
		and movie.get_global_rect().is_equal_approx(logical) and film.fade.get_global_rect().is_equal_approx(logical)
		and absf(Vector2(w.viewport.size).aspect()-Vector2(wanted).aspect())<=.008)

func capture(centi: int,expanded: bool) -> void:
	if failed:
		return
	var world = game.world
	var view = world.night_view
	var is_vault := centi==VAULT_CENTI
	var intact := centi==460
	var broken := centi==466
	var anchor := Vector3(expected.x,.72,expected.y)
	var attacker := view.actor[0] as Node3D
	var head := view.actor[1].head as Node3D
	check(absf(film.t-centi/100.)<.0002 and layout_ok(),"time and fully composed real camera")
	check(absf(view.story-centi/75.)<.0003 and (view.story<6.2)==intact and bay.is_visible_in_tree()==intact and view.story_debris.is_visible_in_tree()==broken,
		"real bay and debris follow the same 6.20 story beat")
	check(view.legacy_fence.visible!=expanded and attacker.is_visible_in_tree() and film.lens.is_position_in_frustum(head.global_position),
		"no ghost fence and the actual raider's head is inside the lens")
	if is_vault:
		var safe: Node3D = world.vault_body
		anchor = world.vault_dial.global_position
		for x: float in [-.54,.54]:
			for y: float in [.11,.9]:
				check(film.lens.is_position_in_frustum(safe.to_global(Vector3(x,y,.37))),"candidate keeps the front of the safe in frame")
	else:
		check(Vector2(attacker.global_position.x,attacker.global_position.z).distance_to(expected)<1.,"attacker pries and crosses at the actual bay")
		if broken:
			var shard := view.story_debris.get_child(0) as Node3D
			check(shard.is_visible_in_tree() and shard.global_position.distance_to(anchor)<.15,"visible debris starts on the actual bay")
	check(film.lens.is_position_in_frustum(anchor),"film shows the real bay or the safe dial")
	if failed:
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	check(game.pause_reasons==0 and observe_backend()==backend and layout_ok() and absf(film.t-centi/100.)<.0002,
		"stable backend, focus, camera and exact time through draw")
	if failed:
		return
	var image := root.get_texture().get_image()
	var scene: Image = world.viewport.get_texture().get_image()
	check(image!=null and not image.is_empty() and image.get_size()==wanted and scene!=null and not scene.is_empty(),"read actual physical root and cinematic viewport")
	if failed:
		return
	var matches := movie_matches(image,scene)
	check(matches.x>=18 and matches.y>=2,"cinema fills the visible output")
	if failed:
		return
	image.convert(Image.FORMAT_RGBA8)
	var name_ := "caja-%s-%s-665.png"%[arm,orientation] if is_vault else "brecha-%s-%s-%s.png"%[arm,orientation,"intacta" if intact else "abierta"]
	var path := output.path_join(name_)
	check(image.save_png(path)==OK,"save only the allowlisted image")
	if failed:
		return
	var png := FileAccess.open(path,FileAccess.READ)
	check(png!=null,"hash and stat saved PNG")
	if not png:
		return
	var viewport_px := Vector2(world.viewport.size)
	var uv: Vector2 = film.lens.unproject_position(anchor)/viewport_px
	var attacker_uv: Vector2 = film.lens.unproject_position(head.global_position)/viewport_px
	shot_rows.append({"file":name_,"centi":centi,"story":view.story,"intact":intact,"debris":broken,
		"lens":"first_watch","subject":"vault_dial" if is_vault else "west_bay","uv":[uv.x,uv.y],"attacker_uv":[attacker_uv.x,attacker_uv.y],
		"composite":[matches.x,matches.y],"bytes":png.get_length(),"sha256":FileAccess.get_sha256(path)})
	png.close()

func rgb_mean(img: Image,uv: Vector2) -> Vector3:
	var h := Vector2(img.get_size())
	var sum := Vector3.ZERO
	for y in range(-1,2):
		for x in range(-1,2):
			var p := Vector2i((uv+Vector2(x,y)*.002)*h)
			var c := img.get_pixel(p.x,p.y)
			sum += Vector3(c.r,c.g,c.b)
	return sum/9.

func movie_matches(frame: Image,scene: Image) -> Vector2i:
	var matched := 0
	var min_col := 4
	for u: float in [.08,.28,.50,.72,.92]:
		var col := 0
		for v: float in [.12,.26,.42,.60]:
			var uv := Vector2(u,v)
			var d := (rgb_mean(frame,uv)-rgb_mean(scene,uv)).abs()
			if maxf(d.x,maxf(d.y,d.z))<=.105:
				col += 1
		matched += col
		min_col = mini(min_col,col)
	return Vector2i(matched,min_col)
