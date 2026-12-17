extends SceneTree

# Disposable QA fixture only. No extra camera, mock HUD, asset edit or image edit.
const Yard := preload("res://scripts/yard.gd")
const Siding := Yard.Siding
const NATIVE_SIZE := Vector2i(320,568)

var game
var y: Yard
var w

func _initialize() -> void:
	run.call_deferred()

func _stop(reason: String) -> void:
	printerr("QA FAIL: ",reason)
	quit(1)

func _step(seconds: float) -> void:
	for tick in roundi(seconds*60.):
		w.update_yard(y,1./60.,-1,Vector2.ZERO)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].ends_with("/06-core.png"):
		_stop("Expected one absolute output path ending in /06-core.png")
		return
	var output: String = args[0]
	if not output.is_absolute_path() or FileAccess.file_exists(output):
		_stop("Output must be absolute and must not already exist")
		return
	root.size = NATIVE_SIZE
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://qa-chest-06-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 68131
	game.state.fast_render = true
	root.add_child(game)
	game.set_process(false)
	y = game.state
	w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await process_frame
	y.zone = 3
	y.ridge_open = true
	y.boat.repaired = true
	y.day = 6
	y.day_clock = Yard.DAY_LIMIT*.31
	y.arms_port_day = 2
	y.central_awake = true
	y.intro_step = Yard.Intro.DONE
	y.tool = 3
	y.belt = 1
	y.energy = Yard.Energy.MAX_ENERGY
	var id := Siding.ORE
	var cache: int = Siding.CACHES[id]
	y.position = Siding.DOORS[id]+Vector2.DOWN*.3
	if not y.enter_siding(id):
		_stop("Could not start at the real Trituración entrance")
		return
	_step(.10)
	y.circuits[id] = Siding.COMPLETE
	_step(.05)
	y.leave_siding()
	w.snap_camera_next = true
	for elapsed: float in [.12,.42,.32,1.15]:
		_step(elapsed)
	y.position = Yard.COAST.CACHES[cache][0]+Vector2.DOWN*.85
	w.snap_camera_next = true
	_step(.17)
	game._hud()
	if y.recover()!=cache:
		_stop("Visible chest could not award its permanent upgrade")
		return
	game._event()
	game._hud()
	_step(.10)
	_step(.27)
	# Checkpoint 06: same time, standing spot and natural camera as the
	# native first-round frame. The real HUD is refreshed before drawing.
	game._hud()
	await process_frame
	if root.size!=NATIVE_SIZE or not y.fast_render or y.reduced or not w.crate_contents[cache].visible:
		_stop("Native canvas, graphics preset or showcase pose drifted")
		return
	var notice: String = Yard.COAST.CACHE_NAMES[cache]+"\n"+Yard.COAST.CACHE_REWARDS[cache]
	if game.status_label.text!=notice or game.status_label.get_line_count()!=2 or game.gain_pill.visible or game.intro_card.visible:
		_stop("Reward HUD must show two lines without tutorial or payout")
		return
	print("06-core: viewport=",w.viewport.size," scale_3d=",w.viewport.scaling_3d_scale,
		" camera=",w.cam.global_transform," fov=",w.cam.fov," pose=",y.position,
		" highlight=",w.crate_contents[cache].global_position," time=",w.crate_open[cache])
	w.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if frame==null or frame.is_empty() or frame.get_size()!=NATIVE_SIZE:
		_stop("First frame is absent or did not match the native canvas")
		return
	var colors := {}
	for sy in range(20,NATIVE_SIZE.y-20,32):
		for sx in range(20,NATIVE_SIZE.x-20,32):
			colors[frame.get_pixel(sx,sy).to_html(false)] = true
	if colors.size()<8:
		_stop("Frame is unexpectedly blank")
		return
	if frame.save_png(output)!=OK:
		_stop("Could not preserve the native image")
		return
	print("06-core native original: ",frame.get_size())
	quit(0)
