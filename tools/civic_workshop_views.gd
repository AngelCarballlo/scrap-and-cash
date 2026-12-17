extends SceneTree
# Run with a display, e.g. godot --fixed-fps 60 -s tools/civic_workshop_views.gd -- /tmp/workshops
# Use the game's camera for travel and raids. Only the detail plates move it.
const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")

var yard := Yard.new()
var world := World.new()
var out: String
var failed := false

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		printerr("Supply an output directory and a display")
		quit(1)
		return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(4512)
	yard.field.seed_value = 48732
	yard.civic.start_new()
	yard.intro_step = Yard.Intro.DONE
	yard.day = 4
	yard.day_clock = Yard.DAY_LIMIT*.45
	yard.night_clock = Yard.Raids.LIMIT*.35
	yard.civic._built = 15
	yard._register_civic_solids()
	root.size = Vector2i(1280,720)
	world.size = Vector2(root.size)
	root.add_child(world)
	world.setup(yard)
	for size in [Vector2i(1280,720),Vector2i(720,1280)]:
		root.size = size
		world.size = Vector2(size)
		await process_frame
		var wide: bool = size.x>size.y
		var orientation := "wide" if wide else "portrait"
		for phase in ["day","night"]:
			yard.phase = phase
			for id in ["foundry","robotics"]:
				yard.position = Yard.Civic.site(id)+Vector2(0,1.3)
				world.snap_camera_next = true
				world.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
				for step in 16:
					world.update_yard(yard,.1,-1,Vector2.ZERO)
				var key := "%s-%s-" % [orientation,phase]
				# The night watch uses one overhead view of the entire district.
				if phase=="day" or id=="foundry":
					await capture(key+(id if phase=="day" else "district"))
				var station: Node3D = world.civic_view.additions[id]
				var focus := station.global_position+Vector3.UP*1.65
				world.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
				world.cam.fov = 36. if wide else 59.
				world.cam.position = focus+Vector3(1.7,3.35,6.6)
				world.cam.look_at(focus)
				await capture(key+id+"-detail")
	world.queue_free()
	await process_frame
	quit(int(failed))

func capture(key: String) -> void:
	var view := world.viewport
	for frame in 2:
		await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	if image==null or image.get_size()!=root.size or image.save_png(out.path_join(key+".png"))!=OK:
		printerr("Failed capture "+key)
		failed = true
	print(key," ",view.size," draws ",view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		" primitives ",view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
