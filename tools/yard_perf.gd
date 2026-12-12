extends SceneTree

const SAVE := "user://scrap-performance-proof.json"

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	var wide := args.has("wide")
	var modal := args.has("menu")
	root.size = Vector2i(1056,488) if wide else (Vector2i(600,960) if args.has("hidpi") else Vector2i(390,844))
	await process_frame
	var t := Time.get_ticks_usec()
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = SAVE
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	root.add_child(game)
	var ready_ms := (Time.get_ticks_usec()-t)/1000.0
	game.state.position = game.state.HOME
	var v: SubViewport = game.world.viewport
	if args.has("samescale"):
		v.scaling_3d_scale = 1.0
	await RenderingServer.frame_post_draw
	var first_ms := (Time.get_ticks_usec()-t)/1000.0
	if modal:
		game.machine_menu()
	for i in range(10):
		await RenderingServer.frame_post_draw
	@warning_ignore("integer_division")
	var middle := (16 if args.has("quick") else 42)/2
	var frames := 16 if args.has("quick") else 42
	var times := PackedFloat64Array()
	var draws := PackedInt32Array()
	var prims := PackedInt32Array()
	var objects := PackedInt32Array()
	var last := Time.get_ticks_usec()
	for i in range(frames):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-last)/1000.0)
		last = now
		draws.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		prims.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		objects.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME))
	times.sort()
	draws.sort()
	prims.sort()
	objects.sort()
	print(JSON.stringify({"wide":wide,"menu":modal,"window":str(root.size),"target":str(v.size),"scale_3d":v.scaling_3d_scale,"ready_ms":ready_ms,"first_ms":first_ms,"frame_p50_ms":times[middle],"frame_p90_ms":times[ceili(.9*frames)-1],"draw_calls":draws[middle],"primitives":prims[middle],"visible_objects":objects[middle],"stage_nodes":game.world.stage.get_child_count()}))
	if not args.is_empty() and args[0].ends_with(".png"):
		root.get_texture().get_image().save_png(args[0])
	game.queue_free()
	await process_frame
	quit(0)
