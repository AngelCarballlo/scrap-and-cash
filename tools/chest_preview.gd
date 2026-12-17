extends SceneTree
const Yard := preload("res://scripts/yard.gd")
const Siding := Yard.Siding
var game
var y: Yard
var w
var out: String
var failed := false

func _initialize() -> void:
	run.call_deferred()

func shot(name_: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame==null or frame.save_jpg(out.path_join(name_+".jpg"),.92)!=OK:
		failed = true

func step(seconds: float) -> void:
	for i in roundi(seconds*60.):
		w.update_yard(y,1./60.,-1,Vector2.ZERO)

func stamp(name_: String,seconds: float) -> void:
	step(seconds)
	await shot(name_)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var portrait := args[1]!="wide"
	root.size = Vector2i(1056,594) if not portrait else (Vector2i(320,568) if args[1]=="small" else Vector2i(390,844))
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://chest-preview-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 68131
	root.add_child(game)
	for i in 5:
		await process_frame
	game.set_process(false)
	y = game.state
	w = game.world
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
	y.enter_siding(id)
	step(.10)
	# Deterministic point immediately after a successful workshop. The
	# scene transitions, crate, camera, receipt and player all run normally.
	y.circuits[id] = Siding.COMPLETE
	step(.05)
	y.leave_siding()
	w.snap_camera_next = true
	await stamp("01-shutter",.12)
	await stamp("02-first-light",.42)
	await stamp("03-discovery",.32)
	step(1.15)
	y.position = y.COAST.CACHES[cache][0]+Vector2.DOWN*.85
	w.snap_camera_next = true
	step(.17)
	game._hud()
	await shot("04-chest")
	if y.recover()!=cache:
		push_error("Could not claim workshop reward")
		quit(1)
		return
	game._event()
	game._hud()
	await stamp("05-latch",.10)
	await stamp("06-core",.27)
	await stamp("07-installed",.51)
	y.position = y.COAST.CACHES[4][0]+Vector2.DOWN*.7
	w.snap_camera_next = true
	step(.17)
	if y.recover()!=4:
		push_error("Could not claim field reward")
		quit(1)
		return
	game._event()
	game._hud()
	await stamp("08-field-core",.43)
	quit(int(failed))
