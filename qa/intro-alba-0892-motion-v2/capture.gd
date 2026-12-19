extends SceneTree

const FPS := 24
const FIRST := 1836
const LAST := 2087
const PIXELS := Vector2i(390,844)
const DESIGN := Vector2(390.,844.)
const FRAME_BYTES := 987480
const BUDGET := 256*1024*1024
const MARKS := [1836,1870,1908,1992,2028,2038,2039,2040,2043,2070,2087]
const COMPOSITE := [1836,1870,1908,1992,2028,2038,2039,2040,2070,2087]
const LIGHT_MARKS := [1870,1908,1992,2028,2038,2039,2043,2070]
const FIELD_SEED := 1403604847
const POSE_MARKS := [1908,2039,2070]
const PROGRESS := [1836,1908,2039,2070,2087]
const ENGINE_HASH := "6b1d9928daae3867beddb1110a99468b4b09cf34"
const FIXTURE_SEED := 621362024
const CINEMA_SHA := "897f3ae50e955c8c165d6e749decaa4c30a127718559807f02cb5daed4eefac7"

var draw_tick := 0
var written_frames := 0

func _initialize() -> void:
	exercise.call_deferred()

func fail(reason: String) -> void:
	print("INTRO_ALBA_MOTION_V2:FAIL %s %d %d"%[reason,draw_tick,written_frames])
	RenderingServer.render_loop_enabled = true
	quit(1)

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not DirAccess.dir_exists_absolute(args[0]):
		fail("ARGS")
		return
	var out := args[0]
	if not DirAccess.get_files_at(out).is_empty() or not DirAccess.get_directories_at(out).is_empty():
		fail("OUTPUT")
		return
	if DisplayServer.get_name()!="X11" or FileAccess.get_sha256("res://scripts/cinema.gd")!=CINEMA_SHA or str(Engine.get_version_info()["hash"])!=ENGINE_HASH:
		fail("PRODUCT")
		return
	root.size = PIXELS
	var master := AudioServer.get_bus_index("Master")
	if master!=0:
		fail("MASTER")
		return
	AudioServer.set_bus_mute(master,true)
	TranslationServer.set_locale("es")
	seed(FIXTURE_SEED)
	var game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://intro-alba-motion-v2.json"
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	if root.size!=PIXELS:
		fail("SIZE")
		return
	game.state.reduced = false
	game.state.muted = true
	game.state.music_muted = true
	game.play_cutscenes = true
	game._screen("intro")
	var film = game.cinema
	if not film or film.key!="intro" or film.t!=0. or film.y!=game.state:
		fail("ENTRY")
		return
	var backend := observe_backend()
	if not usable_backend(backend):
		fail("BACKEND")
		return
	var initial := observe_runtime(game,film,master)
	if not silent_reduced_state(initial,false):
		fail("RUNTIME")
		return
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
	var last_runtime := initial
	var checked_ticks := 0
	var preroll_ticks := 0
	var field_seed: int = game.state.field.seed_value
	if field_seed!=FIELD_SEED:
		fail("SEED")
		return
	var capture := FileAccess.open(out.path_join("frames.pack"),FileAccess.WRITE)
	if not capture or not capture.store_buffer("SCRPALB\u0002".to_utf8_buffer()):
		fail("OUTPUT")
		return
	var marks := {}
	var lights := {}
	var matches := {}
	var total := 8
	var poses := {}
	# Reuse the still-capture path: simulate all ticks, only enable drawing for the requested window.
	RenderingServer.render_loop_enabled = false
	print("INTRO_ALBA_MOTION_V2:ENTRY")
	for tick in range(1,LAST+1):
		draw_tick = tick
		await process_frame
		var clock := float(tick)/FPS
		game._process(clock-film.t)
		if game.cinema!=film or absf(film.t-clock)>.0000001 or game.world.viewport.get_camera_3d()!=film.lens:
			fail("TICK")
			return
		last_runtime = observe_runtime(game,film,master)
		if last_runtime!=initial:
			fail("TICK_RUNTIME")
			return
		checked_ticks += 1
		if tick<FIRST:
			if RenderingServer.render_loop_enabled:
				fail("EARLY_DRAW")
				return
			preroll_ticks += 1
			if tick==FIRST-1:
				print("INTRO_ALBA_MOTION_V2:PREROLL_OK 1835")
			continue
		if tick==FIRST:
			RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		if observe_runtime(game,film,master)!=initial or observe_backend()!=backend:
			fail("DRAW_RUNTIME")
			return
		if absf(film.t-clock)>.0000001 or root.size!=PIXELS or not composition_bounds(game,film,PIXELS) or field_seed!=game.state.field.seed_value:
			fail("CANVAS")
			return
		var frame := root.get_texture().get_image()
		if frame==null or frame.is_empty() or frame.get_size()!=PIXELS:
			fail("PIXELS")
			return
		if tick in COMPOSITE:
			var view: SubViewport = game.world.viewport
			var source := view.get_texture().get_image()
			if source==null or source.is_empty() or source.get_size()!=view.size:
				fail("SOURCE")
				return
			var similarity := movie_matches(frame,source)
			if similarity.x<18 or similarity.y<2:
				fail("COMPOSITE")
				return
			matches[str(tick)] = [similarity.x,similarity.y]
		if tick in MARKS:
			var eyes: bool = game.world.eyes[0].is_visible_in_tree() and game.world.eyes[1].is_visible_in_tree()
			var beacon: bool = game.world.status_beacon.is_visible_in_tree()
			var charge: bool = game.world.helmet_charge.is_visible_in_tree()
			marks[str(tick)] = int(eyes)+2*int(beacon)+4*int(charge)
		if tick in LIGHT_MARKS:
			lights[str(tick)] = [
				float(film.light.light_energy),float(game.world.sun.light_energy),
				float(film.environment.background_energy_multiplier),
			]
		if tick in POSE_MARKS:
			var latch := reference_pose(game,film,visor)
			if latch.is_empty():
				fail("STILL_POSE")
				return
			poses[str(tick)] = latch
		frame.convert(Image.FORMAT_RGB8)
		var pixels := frame.get_data()
		if pixels.size()!=FRAME_BYTES:
			fail("PIXELS")
			return
		var packet := pixels.compress(FileAccess.COMPRESSION_DEFLATE)
		total += 8+packet.size()
		if packet.is_empty() or packet.size()>1048576 or total>BUDGET:
			fail("BUDGET")
			return
		if not capture.store_32(tick) or not capture.store_32(packet.size()) or not capture.store_buffer(packet):
			fail("STORE")
			return
		written_frames += 1
		if tick in PROGRESS:
			print("INTRO_ALBA_MOTION_V2:FRAME %d %d"%[tick,written_frames])
	capture.close()
	var receipt := FileAccess.open(out.path_join("draw.json"),FileAccess.WRITE)
	if receipt==null or written_frames!=LAST-FIRST+1 or checked_ticks!=LAST or preroll_ticks!=FIRST-1:
		fail("META")
		return
	var runtime := {"entry":initial,"last":last_runtime,"checked_ticks":checked_ticks,"checked_after_draw":written_frames}
	var record := {"schema":3,"ticks":written_frames,"preroll_ticks":preroll_ticks,"preroll_draws":0,"canvas":[390,844],
		"matches":matches,"marks":marks,"lights":lights,"poses":poses,"field_seed":field_seed,"backend":backend,"runtime":runtime}
	if not receipt.store_string(JSON.stringify(record)):
		fail("META")
		return
	receipt.close()
	print("INTRO_ALBA_MOTION_V2:OK")
	quit(0)

func reference_pose(game,film,visor: MeshInstance3D) -> Dictionary:
	var w = game.world
	var lens: Camera3D = film.lens
	var source_wh: Vector2i = w.viewport.size
	var logical: Vector2 = game.get_viewport_rect().size
	var tags: Array[Node3D] = [w.eyes[0],w.eyes[1],w.helmet_charge,w.status_beacon]
	var geometry: Array = []
	for tag: Node3D in tags:
		var uv := lens.unproject_position(tag.global_position)/Vector2(source_wh)
		if not uv.is_finite() or lens.is_position_behind(tag.global_position):
			return {}
		geometry.append([uv.x,uv.y])
	var pitch: float = wrapf(w.gait.head.rotation.x-film.head_rest.basis.get_euler().x,-PI,PI)
	return {"uv":geometry,"head_pitch":pitch,"fov":lens.fov,"canvas":[logical.x,logical.y],
		"source":[source_wh.x,source_wh.y],"visor":bounds(lens,visor,source_wh),
		"battery":cell_bounds(lens,w.helmet_bars,source_wh)}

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
