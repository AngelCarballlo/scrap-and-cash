extends "res://tests/cinema_playback.gd"

const FPS := 24
const FIELD := 1130903
const DESIGN := Vector2(390.,844.)
const SCENES := ["loader","build_foundry"]
const SOURCE := {
	"A":"0864944e013a42b52f3a0a9bc3b2e37cb64058d34e0200db1a3153292294c5eb",
	"B":"87fce48f4a35e6904ba864bd132e4aa1d6253d33a878bec01315bdfc9067a9ba",
}
const MARKS := {
	"loader":[101,140,181,212,217,222],
	"build_foundry":[85,86,101,109,112],
}
const REDUCED_MARKS := {
	"loader":[101,181],
	"build_foundry":[85,101,109],
}

func stop(code: String) -> void:
	print("WORK_LIGHT_DRAW:"+code)
	RenderingServer.render_loop_enabled = true
	quit(1)

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0] not in ["A","B"] or args[1] not in ["H","V","R"] or not DirAccess.dir_exists_absolute(args[2]):
		stop("ARGS")
		return
	var arm := args[0]
	var profile := args[1]
	var out := args[2]
	var backend := observe_backend()
	if not usable_backend(backend) or FileAccess.get_sha256("res://scripts/cinema.gd")!=SOURCE[arm] or not str(backend.engine_hash).begins_with("6b1d9928d"):
		stop("BACKEND")
		return
	if not DirAccess.get_files_at(out).is_empty() or not DirAccess.get_directories_at(out).is_empty():
		stop("OUTPUT")
		return
	var wanted := Vector2i(768,432) if profile=="H" else Vector2i(390,844)
	root.size = wanted
	TranslationServer.set_locale("es")
	var master := AudioServer.get_bus_index("Master")
	if master!=0:
		stop("MASTER")
		return
	AudioServer.set_bus_mute(master,true)
	var scenes := {}
	for scene: String in SCENES:
		var record: Dictionary = await sample_scene(scene,arm,profile,out,wanted,backend,master)
		if record.is_empty():
			return
		scenes[scene] = record
	var meta_file := FileAccess.open(out.path_join("draw.json"),FileAccess.WRITE)
	if not meta_file or not meta_file.store_string(JSON.stringify({"arm":arm,"profile":profile,"backend":backend,"scenes":scenes})):
		stop("META")
		return
	meta_file.close()
	print("WORK_LIGHT_DRAW:OK")
	quit(0)

func sample_scene(scene: String,arm: String,profile: String,out: String,wanted: Vector2i,backend: Dictionary,master: int) -> Dictionary:
	seed(FIELD)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://work-light-"+scene+".json"
	game.state.field.seed_value = FIELD
	game.state.muted = true
	game.state.music_muted = true
	root.add_child(game)
	game.set_process(false)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames(2)
	game.state.muted = true
	game.state.music_muted = true
	game.state.reduced = profile=="R"
	game.world.ticker = 0.
	start(scene) # Inherited exact #116 preparation; Fundición R is a deliberate replay.
	var film = game.cinema
	if not film or film.key!=scene or not film.lens.current or game.state.field.seed_value!=FIELD or root.size!=wanted:
		stop("ENTRY")
		return {}
	var live := observe_runtime(game,film,master)
	if not silent_reduced_state(live,profile=="R"):
		stop("RUNTIME")
		return {}
	var w = game.world
	var frozen: Vector2 = game.state.position
	var time: float = game.state.day_clock
	var chosen: Array = REDUCED_MARKS[scene] if profile=="R" else MARKS[scene]
	var end: int = chosen[-1] if profile=="R" else roundi(float(Cinema.LENGTH[scene])*FPS)
	var draw_count := 0
	var seen := 0
	var results: Array[Dictionary] = []
	RenderingServer.render_loop_enabled = false
	for tick in range(1,end+2):
		await process_frame
		var clock := float(tick)/FPS
		game._process(clock-film.t)
		if not game.cinema:
			if profile=="R" or tick<end or tick>end+1:
				stop("EARLY_END")
				return {}
			break
		if game.cinema!=film or film.y!=game.state or absf(film.t-clock)>.0000001 or game.state.position!=frozen or game.state.day_clock!=time or observe_runtime(game,film,master)!=live:
			stop("RUNTIME")
			return {}
		seen += 1
		if tick not in chosen:
			continue
		var lens: Camera3D = film.lens
		if not composition_bounds(game,film,wanted):
			stop("CANVAS")
			return {}
		var skip := game.opening_layer.get_node("Skip") as Button
		var skip_bounds: Rect2 = skip.get_global_rect()
		var logical: Vector2 = game.get_viewport_rect().size
		var skip_px := skip_bounds.size.y*float(wanted.y)/logical.y
		var canvas := Rect2(Vector2.ZERO,logical)
		if not skip.is_visible_in_tree() or skip.disabled or skip_px<43.5 or not canvas.encloses(skip_bounds):
			stop("SKIP")
			return {}
		var source_wh: Vector2i = w.viewport.size
		var shape := subjects(w,scene)
		var coordinates: Array = []
		for pt: Vector3 in shape.points:
			var uv := lens.unproject_position(pt)/Vector2(source_wh)
			if not uv.is_finite():
				stop("PROJECTION")
				return {}
			coordinates.append([uv.x,uv.y,not lens.is_position_behind(pt)])

		var file := ""
		var composed: Array = []
		if want_frame(scene,profile,tick):
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			if game.cinema!=film or root.size!=wanted or absf(film.t-clock)>.0000001 or observe_runtime(game,film,master)!=live or observe_backend()!=backend or not composition_bounds(game,film,wanted):
				stop("AFTER_DRAW")
				return {}
			var image := root.get_texture().get_image()
			var content: Image = w.viewport.get_texture().get_image()
			if image==null or content==null or image.is_empty() or content.is_empty() or image.get_size()!=wanted or content.get_size()!=source_wh:
				stop("PIXELS")
				return {}
			var matches := movie_matches(image,content)
			if matches.x<18 or matches.y<2:
				stop("COMPOSITE")
				return {}
			composed = [matches.x,matches.y]
			image.convert(Image.FORMAT_RGBA8)
			file = "%s-%s-%s-%03d.png"%[arm,profile,scene,tick]
			if image.save_png(out.path_join(file))!=OK:
				stop("PNG")
				return {}
			draw_count += 1

		var pose := (str(lens.global_transform)+":"+"%.6f"%lens.fov).sha256_text()
		var fixture := (str(game.state.position)+":"+"%.6f"%game.state.day_clock+":"+"%.6f"%w.ticker+":"+str(game.state.field.seed_value)).sha256_text()
		var env: Environment = film.environment
		var sun: DirectionalLight3D = w.sun
		results.append({"tick":tick,"file":file,"pose":pose,"fixture":fixture,"fov":lens.fov,
			"canvas":[logical.x,logical.y],"source":[source_wh.x,source_wh.y],"match":composed,
			"uv":coordinates,"shape_angle":shape.angle,"stream_visible":shape.stream,"skip_h_px":skip_px,
			"key":light_state(film.light),"rim":light_state(film.rim),"lights":film.find_children("*","Light3D",true,false).size(),
			"grade":[sun.light_energy,env.ambient_light_energy,env.adjustment_brightness,env.adjustment_contrast,env.adjustment_saturation]})
		if profile=="R" and tick==end:
			break
	if profile=="R":
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.pressed = true
		root.push_input(esc,true)
		esc.pressed = false
		root.push_input(esc,true)
	var restored: bool = not game.cinema and w.cam.current and not game.opening_layer and not game._story_open()
	restored = restored and game.overlay_name=="" and game.move_finger==-2 and game.combat_finger==-2 and game.purchase_pointers.is_empty()
	restored = restored and game.state.position==frozen and game.state.day_clock==time
	if scene=="loader":
		restored = restored and game.state.shovel.repaired and not game.state.shovel.occupied and is_zero_approx(w.bucket.rotation.x)
	else:
		var foundry = w.civic_view.additions["foundry"]
		restored = restored and game.state.civic.has("foundry") and is_zero_approx(foundry.tool.rotation.z) and not foundry.stream.visible
	if not restored or results.size()!=chosen.size():
		stop("EXIT")
		return {}
	var result := {"seed":game.state.field.seed_value,"live":live,"checked_ticks":seen,
		"checked_after_draw":draw_count,"restored":restored,"mode":"escape" if profile=="R" else "natural","ticks":results}
	game.queue_free()
	await frames(2)
	return result

func want_frame(scene: String,profile: String,tick: int) -> bool:
	if scene=="loader":
		return tick==181
	return tick==109 or (profile!="R" and tick==101)

func subjects(w,scene: String) -> Dictionary:
	if scene=="loader":
		var bucket: Node3D = w.bucket
		var pts: Array[Vector3] = [(w.eyes[0].global_position+w.eyes[1].global_position)*.5,
			bucket.to_global(Vector3(-.84,.02,.335)),bucket.to_global(Vector3(.84,.02,.335)),
			w.loader_gauge.global_position]
		return {"points":pts,"angle":bucket.rotation.x,"stream":false}
	var model = w.civic_view.additions["foundry"]
	# The coordinates are the center and lip of the real baked mould from civic_workshops.gd.
	var coords: Array[Vector3] = [model.tool.global_position,model.stream.global_position,
		model.to_global(Vector3(.392,.803,.76)),model.to_global(Vector3(.605,.803,.76))]
	return {"points":coords,"angle":model.tool.rotation.z,"stream":model.stream.is_visible_in_tree()}

func light_state(light: OmniLight3D) -> Array:
	var p := light.global_position
	var c := light.light_color
	return [light.light_energy,light.omni_range,light.omni_attenuation,light.light_specular,p.x,p.y,p.z,c.r,c.g,c.b,int(light.shadow_enabled)]

func observe_backend() -> Dictionary:
	var version := Engine.get_version_info()
	return {
		"display":DisplayServer.get_name(),"render_method":RenderingServer.get_current_rendering_method(),
		"render_driver":RenderingServer.get_current_rendering_driver_name(),"audio_driver":AudioServer.get_driver_name(),
		"engine_hash":version["hash"],"engine_status":version["status"],"engine_build":version["build"],
		"engine_major":version["major"],"engine_minor":version["minor"],"engine_patch":version["patch"],
	}

func usable_backend(backend: Dictionary) -> bool:
	return backend.display=="X11" and backend.render_method=="gl_compatibility" and backend.render_driver=="opengl3" and backend.audio_driver=="Dummy"

func playing_count(players: Array) -> int:
	var result := 0
	for player in players:
		if is_instance_valid(player) and player.playing:
			result += 1
	return result

func observe_runtime(game, film, master: int) -> Dictionary:
	var effects := playing_count(game.sfx.voices)+playing_count(game.sfx.beds.values())
	effects += playing_count(game.pickup_foley._players)+playing_count(game.biome_audio.players)
	effects += playing_count([game.sfx.motor,game.world.machine.voice,game.world.dog_bark])
	return {
		"reduced":film.y.reduced,"muted":film.y.muted,"music_muted":film.y.music_muted,
		"master_muted":AudioServer.get_bus_index("Master")==master and AudioServer.is_bus_mute(master),
		"film_effect_player":is_instance_valid(film.soundtrack.effects),
		"film_score_player":is_instance_valid(film.soundtrack.score),"film_score_cues":film.soundtrack.phrases.size(),
		"world_score_playing":playing_count(game.score.players),"world_fx_playing":effects,
	}

func silent_reduced_state(state: Dictionary, expected_reduced: bool) -> bool:
	return state.reduced==expected_reduced and state.muted and state.music_muted and state.master_muted and not state.film_effect_player and not state.film_score_player and state.film_score_cues==0 and state.world_score_playing==0 and state.world_fx_playing==0

func same_rect(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position)<1.1 and a.end.distance_to(b.end)<1.1

func composition_bounds(game,film,wanted: Vector2i) -> bool:
	var movie := game.opening_layer as TextureRect
	if movie==null or not movie.is_visible_in_tree() or not film.fade.is_visible_in_tree():
		return false
	var physical := Vector2(wanted)
	var ratio := minf(physical.x/DESIGN.x,physical.y/DESIGN.y)
	var logical: Rect2 = game.get_viewport_rect()
	if (logical.size-physical/ratio).abs().x>2. or (logical.size-physical/ratio).abs().y>2.:
		return false
	if not same_rect(game.get_global_rect(),logical) or not same_rect(movie.get_global_rect(),logical) or not same_rect(film.fade.get_global_rect(),logical):
		return false
	var v: SubViewport = game.world.viewport
	return movie.texture==v.get_texture() and v.get_camera_3d()==film.lens and film.fade.color.a<.01 and absf(Vector2(v.size).aspect()-physical.aspect())<=.008

func rgb_mean(img: Image, uv: Vector2) -> Vector3:
	var h := Vector2(img.get_size())
	var sum := Vector3.ZERO
	for y in range(-1,2):
		for x in range(-1,2):
			var at := Vector2i((uv+Vector2(x,y)*.002)*h)
			var c := img.get_pixel(at.x,at.y)
			sum += Vector3(c.r,c.g,c.b)
	return sum/9.

func movie_matches(frame: Image, source: Image) -> Vector2i:
	# All columns matter, especially the two sides. Captions and Saltar are below this grid.
	var matched := 0
	var min_col := 4
	for u: float in [.08,.28,.50,.72,.92]:
		var col := 0
		for v: float in [.12,.26,.42,.60]:
			var uv := Vector2(u,v)
			var d := (rgb_mean(frame,uv)-rgb_mean(source,uv)).abs()
			if maxf(d.x,maxf(d.y,d.z))<=.105:
				col += 1
		matched += col
		min_col = mini(min_col,col)
	return Vector2i(matched,min_col)
