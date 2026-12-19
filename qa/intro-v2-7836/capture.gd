extends SceneTree

const FPS := 24
const FIXTURE_SEED := 621362024
const DESIGN := Vector2(390.,844.)
const LAST := 2070
const SAMPLES := {1620:"01-dormido",1992:"02-sol",2070:"03-despierto"}

func _initialize() -> void:
	exercise.call_deferred()

func fail(reason: String) -> void:
	print("INTRO_AB_FIXTURE:"+reason)
	RenderingServer.render_loop_enabled = true
	quit(1)

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0] not in ["A","B"] or args[1] not in ["H","V"] or not DirAccess.dir_exists_absolute(args[2]):
		fail("ARGS")
		return
	if DisplayServer.get_name()=="headless":
		fail("NATIVE")
		return
	var edition := args[0]
	var orientation := args[1]
	var out := args[2]
	var wanted := Vector2i(768,432) if orientation=="H" else Vector2i(390,844)
	root.size = wanted
	TranslationServer.set_locale("es")
	seed(FIXTURE_SEED)
	var game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://intro-ab-%s-%s-%d.json"%[edition,orientation,Time.get_ticks_usec()]
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	if root.size!=wanted:
		fail("SIZE")
		return
	game.state.reduced = false
	game.state.muted = true
	game.state.music_muted = true
	game.play_cutscenes = true
	game._screen("intro")
	var film = game.cinema
	if not film or film.key!="intro" or film.t!=0.:
		fail("ENTRY")
		return
	var w = game.world
	var actual_field_seed: int = game.state.field.seed_value
	var frames: Array[Dictionary] = []
	# Keep normal scene-tree animation and production movie processing between samples.
	# Suppress GPU drawing only between checkpoints; the sampled frame is rendered.
	RenderingServer.render_loop_enabled = false
	for tick in range(1,LAST+1):
		await process_frame
		game._process(1./FPS)
		if not SAMPLES.has(tick):
			continue
		if game.cinema!=film or absf(film.t-float(tick)/FPS)>.0002 or w.viewport.get_camera_3d()!=film.lens:
			fail("TICK")
			return
		if not composition_bounds(game,film,wanted):
			fail("CANVAS")
			return
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		if absf(film.t-float(tick)/FPS)>.0002 or root.size!=wanted or w.viewport.get_camera_3d()!=film.lens:
			fail("DRAW")
			return
		var frame := root.get_texture().get_image()
		if frame==null or frame.is_empty() or frame.get_size()!=wanted:
			fail("PIXELS")
			return
		if not composition_bounds(game,film,wanted) or game.state.field.seed_value!=actual_field_seed:
			fail("CANVAS")
			return
		var scene_frame: Image = w.viewport.get_texture().get_image()
		if scene_frame==null or scene_frame.is_empty() or scene_frame.get_size()!=w.viewport.size:
			fail("SOURCE")
			return
		var matches := movie_matches(frame,scene_frame)
		if matches.x<18 or matches.y<2:
			fail("COMPOSITE")
			return
		frame.convert(Image.FORMAT_RGBA8)
		var filename := "%s-%s-%s.png"%[edition,orientation,SAMPLES[tick]]
		if frame.save_png(out.path_join(filename))!=OK:
			fail("PNG")
			return
		var gazes := w.eyes as Array
		var scene_points: Array[Node3D] = [gazes[0],gazes[1],w.helmet_charge]
		var uv: Array = []
		for pt: Node3D in scene_points:
			var projected: Vector2 = film.lens.unproject_position(pt.global_position)/Vector2(w.viewport.size)
			if not projected.is_finite():
				fail("PROJECTION")
				return
			uv.append([projected.x,projected.y,not film.lens.is_position_behind(pt.global_position)])
		var logical: Vector2 = game.get_viewport_rect().size
		var source_wh := scene_frame.get_size()
		var pitch: float = wrapf(w.gait.head.rotation.x-film.head_rest.basis.get_euler().x,-PI,PI)
		frames.append({
			"file":filename,"tick":tick,"t_seconds":float(tick)/FPS,"width":wanted.x,"height":wanted.y,
			"fixture_seed":FIXTURE_SEED,"field_seed":actual_field_seed,
			"canvas_wh":[logical.x,logical.y],"source_wh":[source_wh.x,source_wh.y],
			"viewport_matches":[matches.x,matches.y],
			"camera":"intro_lens","eye_pair_visible":gazes[0].is_visible_in_tree() and gazes[1].is_visible_in_tree(),
			"beacon_visible":w.status_beacon.is_visible_in_tree(),"charge_visible":w.helmet_charge.is_visible_in_tree(),
			"head_pitch_delta_rad":pitch,"warm_light_energy":film.light.light_energy,
			"sun_energy":w.sun.light_energy,"helmet_and_eye_uv":uv,
		})
	var receipt := FileAccess.open(out.path_join("%s-%s.json"%[edition,orientation]),FileAccess.WRITE)
	if receipt==null or frames.size()!=3:
		fail("META")
		return
	receipt.store_string(JSON.stringify(frames))
	receipt.close()
	RenderingServer.render_loop_enabled = true
	print("INTRO_AB_FIXTURE:OK")
	quit(0)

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
