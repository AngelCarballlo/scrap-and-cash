extends SceneTree

# Use the same script and seed on both revisions, with an actual GL display.
# godot --fixed-fps 60 -s tools/exterior_art_views.gd -- /tmp/exteriors
const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")
const SHOTS := [
	["starter",Vector2(12.,5.8),Vector3(12.,.9,5.8)],
	["pump",Vector2(-63.,-2.),Vector3(-63.,1.4,1.3)],
	["central-west",Vector2(40.2,-2.5),Vector3(40.2,3.8,1.)],
	["central-east",Vector2(51.8,-2.5),Vector3(51.8,3.8,1.)],
	["central-tesla",Vector2(63.5,-6.5),Vector3(63.5,2.,-3.1)],
	["wreck-west",Vector2(-38.,-46.),Vector3(-38.,1.,-41.8)],
	["wreck-east",Vector2(-18.,-46.),Vector3(-18.,1.,-41.8)],
	["quarry",Vector2(30.,-53.6),Vector3(30.,1.5,-50.1)],
	["island-salt",Vector2(-39.4,-74.5),Vector3(-39.4,2.,-77.65)],
]
var y := Yard.new()
var w := World.new()
var out := ""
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
	seed(5712)
	y.field.seed_value = 5712
	y.intro_step = Yard.Intro.DONE
	y.day = 4
	y.day_clock = Yard.DAY_LIMIT*.45
	y.zone = 3
	y.ridge_open = true
	y.civic.start_new()
	y.civic._built = 15
	y._register_civic_solids()
	root.size = Vector2i(1280,720)
	w.size = Vector2(root.size)
	root.add_child(w)
	w.setup(y)
	for size in [Vector2i(1280,720),Vector2i(720,1280)]:
		root.size = size
		w.size = Vector2(size)
		await process_frame
		var wide: bool = size.x>size.y
		var orientation := "wide" if wide else "portrait"
		for shot in SHOTS:
			y.position = shot[1]
			w.snap_camera_next = true
			w.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			for i in 16:
				w.update_yard(y,.1,-1,Vector2.ZERO)
			await capture(orientation+"-"+shot[0]+"-play")
			var focus: Vector3 = shot[2]
			w.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			w.cam.fov = 40. if wide else 59.
			w.cam.position = focus+Vector3(6.,4.5,9.)
			w.cam.look_at(focus)
			await capture(orientation+"-"+shot[0]+"-detail")
			if shot[0]=="central-west":
				var camera_pose := w.cam.transform
				for i in 24:
					w.update_yard(y,.1,-1,Vector2.ZERO)
					w.cam.transform = camera_pose
					w.cam.fov = 40. if wide else 59.
					await RenderingServer.frame_post_draw
					write_image(orientation+"-rotor-%03d"%i)
	w.queue_free()
	await process_frame
	quit(int(failed))

func write_image(key: String) -> void:
	var image := w.viewport.get_texture().get_image()
	if image==null or image.is_empty() or image.save_png(out.path_join(key+".png"))!=OK:
		printerr("Capture failed: "+key)
		failed = true

func capture(key: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	var frame_times := PackedFloat64Array()
	var draws := PackedInt32Array()
	var primitives := PackedInt32Array()
	var last := Time.get_ticks_usec()
	for i in 16:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frame_times.append((now-last)/1000.)
		last = now
		draws.append(w.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		primitives.append(w.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	frame_times.sort()
	draws.sort()
	primitives.sort()
	print(JSON.stringify({"shot":key,"viewport":str(w.viewport.size),"frame_p50_ms":frame_times[8],"frame_p90_ms":frame_times[14],"draw_calls":draws[8],"primitives":primitives[8]}))
	write_image(key)
