extends SceneTree

const FPS := 24
const FIRST := 1440
const LAST := 2135
const PIXELS := Vector2i(390,844)
const DESIGN := Vector2(390.,844.)
const FRAME_BYTES := 987480
const BUDGET := 512*1024*1024
const MARKS := [1440,1455,1532,1620,1728,1872,1968,1992,2026,2028,2038,2039,2040,2070,2135]
const COMPOSITE := [1440,1620,1872,1992,2038,2039,2040,2135]
const FIXTURE_SEED := 621362024
const CINEMA_SHA := "6836460c135c4b83791f8cea7f6743ab4759333e456674b30093a95a39befa53"

func _initialize() -> void:
	exercise.call_deferred()

func fail(reason: String) -> void:
	print("INTRO_CLIP:"+reason)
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
	if DisplayServer.get_name()!="X11" or FileAccess.get_sha256("res://scripts/cinema.gd")!=CINEMA_SHA or not str(Engine.get_version_info()["hash"]).begins_with("6b1d9928d"):
		fail("PRODUCT")
		return
	root.size = PIXELS
	TranslationServer.set_locale("es")
	seed(FIXTURE_SEED)
	var game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://intro-v3-clip.json"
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
	if not film or film.key!="intro" or film.t!=0.:
		fail("ENTRY")
		return
	var field_seed: int = game.state.field.seed_value
	var capture := FileAccess.open(out.path_join("frames.pack"),FileAccess.WRITE)
	if not capture or not capture.store_buffer("SCRAPV3\u0001".to_utf8_buffer()):
		fail("OUTPUT")
		return
	var marks := {}
	var matches := {}
	var total := 8
	var frame_count := 0
	# Preroll genuinely draws from the opening, preserving the scene tree and point effects.
	for tick in range(1,LAST+1):
		await process_frame
		var clock := float(tick)/FPS
		game._process(clock-film.t)
		if game.cinema!=film or absf(film.t-clock)>.0000001 or game.world.viewport.get_camera_3d()!=film.lens:
			fail("TICK")
			return
		await RenderingServer.frame_post_draw
		if tick<FIRST:
			continue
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
		frame_count += 1
	capture.close()
	var receipt := FileAccess.open(out.path_join("draw.json"),FileAccess.WRITE)
	if receipt==null or frame_count!=696:
		fail("META")
		return
	if not receipt.store_string(JSON.stringify({"schema":1,"ticks":frame_count,"canvas":[390,844],"matches":matches,"marks":marks,"field_seed":field_seed})):
		fail("META")
		return
	receipt.close()
	print("INTRO_CLIP:OK")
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
