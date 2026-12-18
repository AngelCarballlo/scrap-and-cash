extends SceneTree
# QA-only replay of one natural dawn; state-only mode never requests a framebuffer.
const Yard := preload("res://scripts/yard.gd")
const DT := 1./60.
const NIGHT_DT := .05
var game
var stamp := 0

func _initialize() -> void:
	exercise.call_deferred()

func insist(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		quit(1)
	return ok

func p2(v: Vector2) -> Array:
	return [v.x,v.y]

func p3(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func rgb(c: Color) -> Array:
	return [c.r,c.g,c.b]

func view(pt: Vector3) -> Array:
	var w = game.world
	return p2(w.cam.unproject_position(pt)*w.size/Vector2(w.viewport.size)+w.global_position)

func basis(transform: Transform3D) -> Array:
	return [p3(transform.basis.x),p3(transform.basis.y),p3(transform.basis.z),p3(transform.origin)]

func touch(at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 7
	ev.position = at
	ev.pressed = down
	root.push_input(ev,true)

func step(dt: float) -> void:
	game._process(dt)
	game.world.mover.advance(dt)
	stamp+=1

func new_game(path: String) -> Object:
	seed(782013) # Same saved field and local scene random sequence in both runs.
	var scene := load("res://main.tscn") as PackedScene
	if not insist(scene!=null,"Load the real Main scene"):
		return null
	var instance := scene.instantiate()
	instance.play_cutscenes = false
	instance.save_path = path
	root.add_child(instance)
	if not insist(is_instance_valid(instance.world),"Initialize real World"):
		return null
	instance.set_process(false)
	instance.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	instance.world.mover.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return instance

func blocked(y: Yard,at: Vector2) -> bool:
	return y.fence_walls().any(func(r: Rect2):
		return at.x>r.position.x and at.x<r.end.x and at.y>r.position.y and at.y<r.end.y)

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if not insist(args.size()==4 and args[0].is_absolute_path() and DirAccess.dir_exists_absolute(args[0])
		and args[1] in ["compact","wide"] and args[2] in ["A","B"] and args[3] in ["state-only","native-post-draw"],"Exact QA invocation"):
		return
	var out := args[0]
	var profile := args[1]
	var arm := args[2]
	var native := args[3]=="native-post-draw"
	var display := DisplayServer.get_name().to_lower()
	if not insist((display=="x11") if native else (display=="headless"),"Never mistake a headless receipt for native pixels"):
		return
	var wide := profile=="wide"
	var dims := Vector2i(1056,594) if wide else Vector2i(320,568)
	root.size = dims
	var path := "user://sunset-witness-%d.json"%Time.get_ticks_usec()
	game = new_game(path)
	if game==null:
		return
	await process_frame
	await process_frame
	var y: Yard = game.state
	var w = game.world
	y.day = 6
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.arms_port_day = 2
	y.jump_boots = 1
	y.muted = true
	y.music_muted = true
	y.reduced = wide
	if wide:
		y.civic.unpack(y,{"enabled":true,"built":2},0,6,0)
		y._register_civic_solids()
	var panel: Vector2 = y.civic_ports()[1]
	var witness_z := 13.45 if wide else 11.45
	var side := -1. if wide else 1.
	y.position = Vector2(panel.x+1.65*side,witness_z)
	var start := y.position
	y.day_clock = y.DAY_LIMIT-4.
	w.snap_camera_next = true
	for _frame in 48:
		step(DT)
	var at := Vector2.INF
	for uv in [Vector2(.65,.62),Vector2(.58,.68),Vector2(.46,.59),Vector2(.45,.69)]:
		var candidate: Vector2 = uv*Vector2(root.size)
		if game._object_at(candidate)=="":
			at = candidate
			break
	if not insist(at.is_finite() and not blocked(y,start) and y.land(start,false),"A real gesture starts on valid terrain"):
		return
	touch(at,true)
	for _frame in 60:
		step(DT)
	if not insist(game.move_finger==7 and game.jump_armed and game.jump_hold>=.849,"Actual touch holds a full jump"):
		return
	y.day_clock = y.DAY_LIMIT-.25
	var tripod: Transform3D = w.cam.global_transform
	var fov: float = w.cam.fov
	var projection: int = w.cam.projection
	var toward := Vector2.LEFT*side
	var aim := Vector2(toward.dot(w.ground_direction(Vector2.RIGHT)),toward.dot(w.ground_direction(Vector2.DOWN)))*68.
	var input := {"start":p2(start),"hold_60hz_frames":60,"touch_px":p2(at),"release_px":p2(at+aim),"left_at_release_s":.25}
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = at+aim
	drag.relative = aim
	root.push_input(drag,true)
	touch(drag.position,false)
	if not insist(y.jump_left>0. and y.jump_vector.normalized().dot(toward)>.99,"Actual swipe starts the requested cross-wall jump"):
		return
	var release := stamp
	for _frame in 40:
		if y.phase!="day":
			break
		step(DT)
	var dusk := {"frame_after_release":stamp-release,"where":p2(y.position),"phase":y.phase,"day":y.day,
		"blocked":blocked(y,y.position),"remaining_jump":y.jump_left,"blackout_left":y.blackout_left,"energy":y.energy}
	if not insist(y.phase=="night" and y.passive_watch and y.jump_left==0.,"Normal passive night begins at cutoff"):
		return
	game._save()
	if not insist(game.good_save,"Normal game save succeeded"):
		return
	game.queue_free()
	await process_frame
	await process_frame
	game = new_game(path)
	if game==null:
		return
	await process_frame
	await process_frame
	y = game.state
	w = game.world
	var reloaded := {"where":p2(y.position),"phase":y.phase,"day":y.day,"blocked":blocked(y,y.position),"blackout_left":y.blackout_left}
	if not insist(y.phase=="night" and y.day==6 and y.position.is_equal_approx(Vector2(dusk.where[0],dusk.where[1])),"The new live scene really loaded the saved position"):
		return
	var ticks := 0
	while y.phase=="night" and ticks<1000:
		step(NIGHT_DT)
		ticks+=1
	if not insist(y.phase=="day" and y.day==7,"Actual scheduler reaches dawn; no manual phase change"):
		return
	for _frame in 90:
		step(DT)
	if not insist(root.size==dims and y.phase=="day" and y.day==7 and absf(y.day_clock-1.5)<.001
		and y.blackout_left==0. and w.worker.visible and not game._story_open(),"Natural dawn view at the exact shutter tick shows the actual robot"):
		return
	var physical_point := Vector3(y.position.x,.03,y.position.y)
	var scene_point: Vector3 = w.worker.position
	if not insist(scene_point.distance_to(physical_point)<.001 and blocked(y,y.position)==dusk.blocked,"Node position and fixed fence stay faithful to loaded physics"):
		return
	var ordinary_feet := view(scene_point)
	# Temporarily align a projection to the unchanged common pre-jump camera.
	w.cam.global_transform = tripod
	w.cam.fov = fov
	var common_feet := view(scene_point)
	var common_body := view(scene_point+Vector3.UP*.90)
	var fence_bottom := view(Vector3(panel.x,.03,witness_z))
	var fence_top := view(Vector3(panel.x,1.79,witness_z))
	var field_stays_visible: bool = not w.cam.is_position_behind(scene_point)
	if not insist(field_stays_visible and blocked(y,y.position)==(arm=="A"),"Matched fixture has its expected collision and framing"):
		return
	var dawn := {"where":p2(y.position),"phase":y.phase,"day":y.day,"blocked":blocked(y,y.position),
		"day_clock":y.day_clock,"night_ticks_20hz":ticks,"blackout_left":y.blackout_left,"visible":w.worker.visible,
		"robot_world_node":p3(scene_point),"cash":y.cash,"field_seed":y.field.seed_value,"sun_energy":w.sun.light_energy,"ambient_energy":w.env.ambient_light_energy,
		"sun_rgb":rgb(w.sun.light_color),"fill_rgb":rgb(w.env.ambient_light_color),"fog":w.env.fog_enabled,
		"feet_px_natural":ordinary_feet,"feet_px_common":common_feet,"body_px_common":common_body,
		"fence_bottom_px_common":fence_bottom,"fence_top_px_common":fence_top}
	var digest := ""
	if native:
		# Lock simulation, not presentation. Render the real root framebuffer
		# once after the exact common camera is applied; it includes the HUD.
		w.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not insist(y.day==7 and absf(y.day_clock-1.5)<.001 and w.cam.global_transform.is_equal_approx(tripod),
			"Shutter never advances the model or changes the camera"):
			return
		var image := root.get_texture().get_image()
		if not insist(image!=null and not image.is_empty() and image.get_size()==dims,"Exact root framebuffer without crop or resize"):
			return
		var png := out.path_join("dawn.png")
		if not insist(not FileAccess.file_exists(png) and image.save_png(png)==OK,"Save one real PNG"):
			return
		digest = FileAccess.get_sha256(png)
	var receipt := {"mode":args[3],"profile":profile,"arm":arm,"png_sha256":digest,"window":p2(Vector2(root.size)),
		"reduced":y.reduced,"panel_x":panel.x,"fixed_span_z":witness_z,"gesture":input,
		"common_pre_jump_camera":{"basis_origin":basis(tripod),"fov":fov,"projection":projection},
		"dusk":dusk,"reloaded":reloaded,"dawn":dawn}
	var path_out := out.path_join("receipt.json")
	if not insist(not FileAccess.file_exists(path_out),"No pre-existing receipt"):
		return
	var report := FileAccess.open(path_out,FileAccess.WRITE)
	if not insist(report!=null,"Write the receipt only in the isolated QA directory"):
		return
	report.store_string(JSON.stringify(receipt)+"\n")
	report.close()
	print("SUNSET_QA_OK ",arm," ",profile," ",args[3])
	game.queue_free()
	await process_frame
	for entry in [path,path+".bak",path+".tmp"]:
		if FileAccess.file_exists(entry):
			DirAccess.remove_absolute(entry)
	quit(0)
