extends "res://tools/verify_outer_cut.gd"

const SEED := 20261218
const GATE := 2
const FRAMES := 12
var metadata_only := false

func cycle() -> void:
	await process_frame
	if not metadata_only:
		await RenderingServer.frame_post_draw

func vec2(v: Vector2) -> Array:
	return [v.x,v.y]

func vec3(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func evidence(crossing: Node3D, slab: Node3D, corners: PackedVector3Array, sea: float, frame: int, elapsed: float, name: String, images: Dictionary) -> Dictionary:
	var w = game.world
	var row := sample_span(crossing,slab,corners,sea)
	row["ordinal"] = frame
	row["elapsed_s"] = elapsed
	row["remote"] = w.showing_outer
	row["visible"] = slab.is_visible_in_tree() and crossing.is_visible_in_tree()
	row["camera"] = [vec3(w.cam.global_position),vec3(-w.cam.global_basis.z),w.cam.fov]
	row["corners"] = []
	for local in corners:
		var at := slab.to_global(local)
		row.corners.append([at.y-sea,vec2(native_point(at)),w.cam.is_position_behind(at)])
	var box: Rect2 = game.gate_skip.get_global_rect()
	row["skip_bounds"] = [vec2(root.get_stretch_transform()*box.position),vec2(root.get_stretch_transform()*box.end)]
	row["file"] = name
	if not metadata_only:
		# Only the unaltered main viewport at this real frame_post_draw.
		var image := root.get_texture().get_image()
		check(image != null and image.get_size()==root.size,"Native main viewport capture size")
		if image != null:
			images[name] = image
	return row

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 and args.size()!=3:
		quit(2)
		return
	var layout := args[0]
	var output := args[1]
	metadata_only = args.size()==3 and args[2]=="metadata-only"
	if (layout!="wide" and layout!="compact") or (DisplayServer.get_name()=="headless")!=metadata_only or not DirAccess.dir_exists_absolute(output):
		quit(2)
		return
	var screen := Vector2i(1056,594) if layout=="wide" else Vector2i(320,568)
	root.size = screen
	seed(SEED)
	var initial := Yard.new()
	var entry: Vector2 = Yard.Road.GATES[GATE]
	var axis: Vector2 = Yard.Road.OUT[GATE]
	initial.intro_step = Yard.Intro.DONE
	initial.arms_port_day = 2
	initial.day = 4
	initial.zone = GATE
	initial.tool = 3
	initial.mass_total = 600
	initial.fast_render = true
	initial.field.seed_value = SEED
	initial.position = entry-axis*3.2
	initial.cash = initial.price("zone")+10
	var slot := "user://bridge-qa-seed.json"
	check(Save.write(slot,initial),"Seed the initial state once")
	var seed_sha := FileAccess.get_sha256(slot)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=slot
	game.play_cutscenes=false
	root.add_child(game)
	await frames(7)
	var y: Yard = game.state
	var w = game.world
	if metadata_only:
		w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	check(root.size==screen and y.fast_render and y.field.seed_value==SEED and not y.reduced and y.zone==GATE and y.position.distance_to(initial.position)<.005 and y.land(y.position),"Unaltered seeded approach, Fluidez and native size")
	await walk_to(entry-axis*1.04,"Natural approach")
	await frames(8)
	check(y.at_gate() and game.gate_card.visible,"Ordinary purchase available")
	var tap: Vector2 = game.gate_card.get_global_rect().get_center()
	var receipt := {"cash_before":y.cash,"fee":y.price("zone"),"build_before":y.construction}
	touch(tap,7,true)
	touch(tap,7,false)
	# Input dispatch and the debit are synchronous; take the receipt before any
	# process_frame / post_draw await can advance the construction clock.
	receipt["cash_after"] = y.cash
	receipt["build_after"] = y.construction
	receipt["zone_after"] = y.zone
	check(receipt.build_before==0. and receipt.build_after==Yard.BUILD_SECONDS and y.zone==GATE
		and receipt.cash_before-y.cash==receipt.fee and y.cash==10,"One real paid construction starts exactly at full duration")
	await cycle()
	var first_observed_build_s: float = Yard.BUILD_SECONDS-y.construction
	var crossing: Node3D = w.island.links[GATE-2]
	var slab: Node3D = crossing.get_child(0)
	var corners := find_tread_corners(slab)
	var sea := waterline(w)
	check(corners.size()==4 and is_finite(sea) and absf(sea+.58)<.002,"Actual built tread mesh and world sea plane")
	if failed:
		quit(1)
		return
	var images := {}
	var frames_out: Array = []
	var matched := {}
	var closed := true
	var due: float = Yard.BUILD_SECONDS*float(w.island.OUTER_START)
	for step in 186:
		if y.construction<=0.:
			break
		var elapsed: float = Yard.BUILD_SECONDS-y.construction
		closed = closed and not y.land(Yard.Road.LINKS[GATE+2].get_center())
		if matched.is_empty() and y.construction<=Yard.BUILD_SECONDS*(1.-w.island.OUTER_START):
			matched = evidence(crossing,slab,corners,sea,-1,elapsed,"matched.png",images)
		if w.showing_outer and frames_out.size()<FRAMES:
			var frame_no := frames_out.size()
			frames_out.append(evidence(crossing,slab,corners,sea,frame_no,elapsed,"cut-%02d.png"%frame_no,images))
		await cycle()
	check(frames_out.size()==FRAMES and not matched.is_empty(),"Complete first cut and old-schedule match")
	check(closed and y.construction<=0. and y.cash==10 and y.zone==3 and y.land(Yard.Road.LINKS[GATE+2].get_center()),"Natural finish; one charge, collision closed until complete")
	await frames(44)
	check(w.bridge_camera==-1 and not w.showing_outer and game.route.path.is_empty(),"Normal camera restored")
	for progress in [1.6,4.2,6.8,8.]:
		await walk_to(entry+axis*progress,"Live post-build crossing")
	check(y.position.distance_to(entry+axis*8.)<.34 and max_step<.18 and route_distance>10.,"Crosses the same bridge without a snap")
	if failed:
		quit(1)
		return
	for name in images:
		var image: Image = images[name]
		var filename: String = output.path_join(name)
		check(image.save_png(filename)==OK,"Native PNG was saved")
	if failed:
		quit(1)
		return
	if not metadata_only:
		matched["png_sha256"] = FileAccess.get_sha256(output.path_join("matched.png"))
		for row in frames_out:
			row["png_sha256"] = FileAccess.get_sha256(output.path_join(row.file))
	var metadata := {"mode":"headless-state-only" if metadata_only else "native-post-draw",
		"window":[screen.x,screen.y],"layout":layout,"seed":SEED,"seed_sha256":seed_sha,
		"engine":Engine.get_version_info().string, "preset":"Fluidez","step_rate":60,"gate":GATE,
		"purchase":receipt,"first_observed_build_s":first_observed_build_s,"sea_y":sea,"old_due_s":due,"frames":frames_out,"matched":matched,
		"cash_after":y.cash,"normal_return":true,"real_crossing":true}
	var data := FileAccess.open(output.path_join("capture.json"),FileAccess.WRITE)
	if data==null:
		quit(1)
		return
	data.store_string(JSON.stringify(metadata))
	data.close()
	print("BRIDGE_CAPTURE_OK ",layout," ",metadata.mode," ",str(frames_out.size()))
	quit(0)
