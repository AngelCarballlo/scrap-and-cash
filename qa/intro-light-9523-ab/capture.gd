extends SceneTree

const FPS := 24
const FIXTURE_SEED := 621362024
const DESIGN := Vector2(390.,844.)
const TICKS := [1620,1870,1908,1992,2028,2038,2039,2043,2070]
const NORMAL := [1620,1908,2039,2070]
const REDUCED := [1908,2070]
const SOURCE := {
	"A":"dae5339da2255ce394aa3ad7860ae0e3e64e8c53dd8c668c666aac34a66c9f05",
	"B":"2ea56bdac5887ec4b320ad1dbd398a18a80858e60ea741ccec18045052ae8451",
}

func _initialize() -> void:
	exercise.call_deferred()

func fail(reason: String) -> void:
	print("INTRO_LIGHT:"+reason)
	RenderingServer.render_loop_enabled = true
	quit(1)

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0] not in ["A","B"] or args[1] not in ["H","V","R"] or not DirAccess.dir_exists_absolute(args[2]):
		fail("ARGS")
		return
	var arm := args[0]
	var profile := args[1]
	var out := args[2]
	var chosen := REDUCED if profile=="R" else NORMAL
	var engine := Engine.get_version_info()
	if DisplayServer.get_name()!="X11" or FileAccess.get_sha256("res://scripts/cinema.gd")!=SOURCE[arm] or not str(engine["hash"]).begins_with("6b1d9928d"):
		fail("PRODUCT")
		return
	if not DirAccess.get_files_at(out).is_empty() or not DirAccess.get_directories_at(out).is_empty():
		fail("OUTPUT")
		return
	var wanted := Vector2i(768,432) if profile=="H" else Vector2i(390,844)
	root.size = wanted
	var master := AudioServer.get_bus_index("Master")
	if master!=0:
		fail("MASTER")
		return
	AudioServer.set_bus_mute(master,true)
	TranslationServer.set_locale("es")
	seed(FIXTURE_SEED)
	var game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://intro-light-ab.json"
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	if root.size!=wanted:
		fail("SIZE")
		return
	game.state.reduced = profile=="R"
	game.state.muted = true
	game.state.music_muted = true
	game.play_cutscenes = true
	game._screen("intro")
	var film = game.cinema
	if not film or film.key!="intro" or film.t!=0.:
		fail("ENTRY")
		return
	var backend := observe_backend()
	if not usable_backend(backend):
		fail("BACKEND")
		return
	var initial := observe_runtime(game,film,master)
	if not silent_reduced_state(initial,profile=="R"):
		fail("RUNTIME")
		return
	var last_runtime := initial
	var checked_ticks := 0
	var checked_after_draw := 0
	var w = game.world
	var visor: MeshInstance3D
	for child in w.gait.head.get_children():
		var mesh := child as MeshInstance3D
		if mesh and mesh.mesh.get_aabb().size.is_equal_approx(Vector3(.69,.083,.32)):
			visor = mesh
			break
	if not visor:
		fail("VISOR")
		return
	var skip := game.opening_layer.get_node("Skip") as Button
	var actual_seed: int = game.state.field.seed_value
	var results: Array[Dictionary] = []
	RenderingServer.render_loop_enabled = false
	for tick in range(1,TICKS[-1]+1):
		await process_frame
		var clock := float(tick)/FPS
		game._process(clock-film.t)
		if game.cinema!=film or film.y!=game.state:
			fail("TICK")
			return
		last_runtime = observe_runtime(game,film,master)
		if last_runtime!=initial:
			fail("RUNTIME")
			return
		checked_ticks += 1
		if tick not in TICKS:
			continue
		if game.cinema!=film or absf(film.t-clock)>.0000001 or w.viewport.get_camera_3d()!=film.lens or not composition_bounds(game,film,wanted):
			fail("TICK")
			return
		var lens: Camera3D = film.lens
		var source_wh: Vector2i = w.viewport.size
		var logical: Vector2 = game.get_viewport_rect().size
		var skip_bounds: Rect2 = skip.get_global_rect()
		var skip_height := skip_bounds.size.y*float(wanted.y)/logical.y
		var upright := Rect2(Vector2.ZERO,logical)
		if not skip.is_visible_in_tree() or skip.disabled or skip_height<43.5 or not upright.encloses(skip_bounds):
			fail("SKIP")
			return
		var tags: Array[Node3D] = [w.eyes[0],w.eyes[1],w.helmet_charge,w.status_beacon]
		var geometry: Array = []
		for tag: Node3D in tags:
			var uv := lens.unproject_position(tag.global_position)/Vector2(source_wh)
			if not uv.is_finite() or lens.is_position_behind(tag.global_position):
				fail("PROJECTION")
				return
			geometry.append([uv.x,uv.y])
		var visor_rect := bounds(lens,visor,source_wh)
		var battery_rect := cell_bounds(lens,w.helmet_bars,source_wh)
		var file := ""
		var composed: Array = []
		if tick in chosen:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			if game.cinema!=film or absf(film.t-clock)>.0000001 or root.size!=wanted or actual_seed!=game.state.field.seed_value or not composition_bounds(game,film,wanted):
				fail("DRAW")
				return
			if observe_runtime(game,film,master)!=initial or observe_backend()!=backend:
				fail("AFTER_DRAW_RUNTIME")
				return
			checked_after_draw += 1
			var frame := root.get_texture().get_image()
			var source: Image = w.viewport.get_texture().get_image()
			if frame==null or source==null or frame.is_empty() or source.is_empty() or frame.get_size()!=wanted or source.get_size()!=source_wh:
				fail("PIXELS")
				return
			var matches := movie_matches(frame,source)
			if matches.x<18 or matches.y<2:
				fail("COMPOSITE")
				return
			composed = [matches.x,matches.y]
			frame.convert(Image.FORMAT_RGBA8)
			file = "%s-%s-%d.png"%[arm,profile,tick]
			if frame.save_png(out.path_join(file))!=OK:
				fail("PNG")
				return
		var pitch: float = wrapf(w.gait.head.rotation.x-film.head_rest.basis.get_euler().x,-PI,PI)
		var mask := int(tags[0].is_visible_in_tree() and tags[1].is_visible_in_tree())+2*int(tags[3].is_visible_in_tree())+4*int(tags[2].is_visible_in_tree())
		var snow_visible := 0
		for flake: Node3D in film.sparks:
			snow_visible += int(flake.is_visible_in_tree())
		results.append({
			"tick":tick,"file":file,"canvas":[logical.x,logical.y],"source":[source_wh.x,source_wh.y],
			"match":composed,"uv":geometry,"head_pitch":pitch,"fov":lens.fov,"skip_h_px":skip_height,
			"visor":visor_rect,"battery":battery_rect,"mask":mask,"snow_visible":snow_visible,"warm":float(film.light.light_energy),
			"sun":float(w.sun.light_energy),"background":float(film.environment.background_energy_multiplier),
		})
	var trace := FileAccess.open(out.path_join("draw.json"),FileAccess.WRITE)
	var runtime := {"entry":initial,"last":last_runtime,"checked_ticks":checked_ticks,"checked_after_draw":checked_after_draw}
	var record := {"seed":actual_seed,"profile":profile,"arm":arm,"ticks":results,"backend":backend,"runtime":runtime}
	if not trace or results.size()!=TICKS.size() or not trace.store_string(JSON.stringify(record)):
		fail("META")
		return
	trace.close()
	RenderingServer.render_loop_enabled = true
	print("INTRO_LIGHT:OK")
	quit(0)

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

func bounds(lens: Camera3D, model: MeshInstance3D, wh: Vector2i) -> Array:
	var aabb := model.mesh.get_aabb()
	var result := Rect2()
	for i in 8:
		var point := lens.unproject_position(model.to_global(aabb.get_endpoint(i)))/Vector2(wh)
		result = Rect2(point,Vector2.ZERO) if i==0 else result.expand(point)
	return [result.position.x,result.position.y,result.end.x,result.end.y]

func cell_bounds(lens: Camera3D, bars: Array[MeshInstance3D], wh: Vector2i) -> Array:
	var result := bounds(lens,bars[0],wh)
	for bar: MeshInstance3D in bars:
		var b := bounds(lens,bar,wh)
		result = [minf(result[0],b[0]),minf(result[1],b[1]),maxf(result[2],b[2]),maxf(result[3],b[3])]
	return result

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
