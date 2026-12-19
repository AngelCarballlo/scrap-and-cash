extends "res://tools/test_input.gd"

const Project := preload("res://scripts/yard_projects.gd")
const BASE := "c525c7961a8b62ef1626d6a2c4d22bb561cf00da"
const CINEMA_SHA256 := "0864944e013a42b52f3a0a9bc3b2e37cb64058d34e0200db1a3153292294c5eb"
const SEED := 114203
const PLATES := ["rampa", "almacen", "cruce", "darsena"]
const DEFAULT_SLOT := "user://scrap-yard-v1.json"
const SLOT_FILES := ["",".bak",".recovered",".tmp",".bak.tmp",".recovered.tmp"]
var ramp_step := ""
var ramp_failed_step := ""
var ramp_code := ""
var payment := {}
var slot := ""
var arm := ""
var profile := ""
var dest := ""
var want := Vector2i.ZERO
var version_pin: Dictionary = {}
var captures: Array[Dictionary] = []
var cases: Array[Dictionary] = []

func exercise() -> void:
	if not private_profile():
		printerr("SIGNS_OPTICS_INFRA invalid isolated profile")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0]!="B" or args[1]!="V" or not DirAccess.dir_exists_absolute(args[2]):
		printerr("Usage: A|B H|V /absolute/unused-output-directory")
		quit(2)
		return
	draw_phase("BACKEND",args[0],args[1])
	var cinema_sha := FileAccess.get_sha256("res://scripts/cinema.gd")
	if cinema_sha!=CINEMA_SHA256:
		printerr("Test #122 Cinema Grid is required; stale capture base.")
		quit(2)
		return
	var version := Engine.get_version_info()
	if OS.has_feature("web") or DisplayServer.get_name()=="headless" or version.major!=4 or version.minor!=8 \
			or version.patch!=0 or version.status!="stable" or version.build!="official" \
			or not str(version.hash).begins_with("6b1d9928d") or not backend_ok():
		printerr("Pinned native Godot 4.8 official and GL Compatibility/opengl3 required.")
		quit(2)
		return
	version_pin = {"major":version.major,"minor":version.minor,"patch":version.patch,"status":version.status,
		"build":version.build,"hash":str(version.hash)}
	arm = args[0]
	profile = args[1]
	draw_phase("PROFILE")
	dest = args[2]
	want = Vector2i(1056,594) if profile=="H" else Vector2i(390,844)
	var dir := DirAccess.open(dest)
	if not dir or not dir.get_files().is_empty() or not dir.get_directories().is_empty():
		printerr("Output must be an empty per-arm, per-profile directory.")
		quit(2)
		return
	draw_phase("SCENE")
	root.size = want
	seed(SEED)
	TranslationServer.set_locale("es")
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	slot = "user://qa-signs-day-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	if not slot_unused(slot):
		printerr("SIGNS_OPTICS_INFRA synthetic save already exists")
		game.free()
		quit(2)
		return
	game.save_path = slot
	var y: Yard = game.state
	y.field.seed_value = SEED
	y.muted = true
	y.music_muted = true
	root.add_child(game)
	game.set_process(false)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames(3)
	draw_phase("COMPOSITION")
	check(game.pause_reasons==0,"Main is still paused or unfocused after native startup.")
	check(composition(), "Unforced Main canvas/window/viewport does not match the requested profile.")
	check(not y.civic.has("expansion"), "Signs-only probe must not change a fresh district's perimeter.")
	y.intro_step = Yard.Intro.DONE
	y.day = 4
	y.day_clock = 210.
	y.central_awake = true
	y.cash = 3234
	game.cash_visible = float(y.cash)
	y.muted = true
	y.music_muted = true
	y.energy = y.max_energy()
	# The same historical expanded layout in both arms isolates the visible
	# work signs. The fresh-day transition is checked above in both arms.
	check(y.civic.unpack(y,{"enabled":true,"built":2},0,4,0),"Could not seed identical historical expansion in A/B.")
	y._register_civic_solids()
	y.field.clear_civic_paths(y)
	check(y.civic.has("expansion") and not y.civic.has("warehouse") and not y.civic.has("ramp") and not y.projects.dispatch,"A/B is not an unpaid worksite comparison.")
	if not failed:
		draw_phase("RAMP")
		await ramp()
	ramp_step = "NO_SAVE"
	ramp_check(slot_unused(slot) and slot_unused(DEFAULT_SLOT),"Ramp did not write in either slot.","SAVE_WRITTEN")
	game.queue_free()
	await frames(2)
	if not failed:
		print("SIGNS_RAMP_OBSERVATION RAMP PASS")
	elif not ramp_code.is_empty():
		print("SIGNS_RAMP_OBSERVATION ",ramp_failed_step," ",ramp_code)
	quit(int(failed))

func ramp_check(ok: bool, issue: String, code: String) -> void:
	if not ok and not failed and not ramp_step.is_empty():
		ramp_failed_step = ramp_step
		ramp_code = code
	check(ok,issue)

func draw_phase(phase: String, arm_override := "", profile_override := "") -> void:
	if not failed:
		var a := arm if arm_override.is_empty() else arm_override
		var p := profile if profile_override.is_empty() else profile_override
		print("SIGNS_DRAW_PHASE ",a," ",p," ",phase)

func private_profile() -> bool:
	var scope := OS.get_environment("SCRAPYARD_SIGNS_QA_ROOT").simplify_path()
	if OS.has_feature("web") or not scope.is_absolute_path() or not scope.get_file().begins_with("scrapyard-signs-day."):
		return false
	if OS.get_environment("HOME")!=scope.path_join("home") or OS.get_environment("XDG_DATA_HOME")!=scope.path_join("data"):
		return false
	var actual := ProjectSettings.globalize_path("user://").simplify_path()
	return actual.begins_with(scope.path_join("data")+"/") and slot_unused(DEFAULT_SLOT)

func slot_unused(path: String) -> bool:
	for suffix: String in SLOT_FILES:
		if FileAccess.file_exists(path+suffix):
			return false
	return true

func pair(v: Vector2) -> Array:
	return [v.x,v.y]

func triple(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func backend_ok() -> bool:
	return str(RenderingServer.get_current_rendering_method())=="gl_compatibility" \
		and str(RenderingServer.get_current_rendering_driver_name())=="opengl3"

func composition() -> bool:
	var w = game.world
	var canvas := Vector2(want)/minf(want.x/390.,want.y/844.)
	var stretch := root.get_stretch_transform()
	return root.size==want and game.get_global_rect().position.distance_to(Vector2.ZERO)<1.1 \
		and Vector2(game.size).distance_to(canvas)<2.5 and Vector2(w.size).distance_to(Vector2(game.size))<1.1 \
		and stretch.basis_xform(Vector2(game.size)).distance_to(Vector2(want))<2.5 \
		and absf(Vector2(w.viewport.size).aspect()-Vector2(want).aspect())<.015 \
		and w.cam.current and w.viewport.get_camera_3d()==w.cam and not is_instance_valid(game.opening_layer) \
		and game.pause_reasons==0 and backend_ok()

func inspect(at: Vector2) -> void:
	var y: Yard = game.state
	y.position = at
	y.heading = Vector2.UP
	var w = game.world
	w.snap_camera_next = true
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	game._hud()
	await frames(2)

func grab(key: String) -> void:
	if not composition():
		ramp_check(false,key+" has wrong camera, focus, backend or composition before draw","PREFRAME_COMPOSITION")
		return
	var camera: Camera3D = game.world.cam
	var pose := camera.global_transform
	var fov := camera.fov
	await RenderingServer.frame_post_draw
	if not composition() or game.world.cam!=camera or not camera.global_transform.is_equal_approx(pose) \
			or not is_equal_approx(camera.fov,fov):
		ramp_check(false,key+" changed camera or composition during capture","FRAME_COMPOSITION" if not composition() else "CAMERA_MOVED")
		return
	var image := root.get_texture().get_image()
	if image==null or image.is_empty() or image.get_size()!=want:
		ramp_check(false,key+" returned no image of the native physical size","FRAME_EMPTY_OR_SIZE")
		return
	var colors := {}
	for row in range(1,8):
		for col in range(1,8):
			colors[image.get_pixel(roundi(want.x*col/8.),roundi(want.y*row/8.)).to_rgba32()] = true
	var path := dest.path_join(key+".png")
	if colors.size()<7 or image.save_png(path)!=OK:
		var anomaly := "PNG_WRITE"
		if colors.size()<7:
			# Same image, no new render and no successful fallback. Report only
			# whether the sparse fixed grid hid colors present elsewhere.
			var dense := {}
			for j in range(1,32):
				for i in range(1,32):
					dense[image.get_pixel(roundi(want.x*i/32.),roundi(want.y*j/32.)).to_rgba32()] = true
			anomaly = "SPARSE_GRID_ONLY" if dense.size()>=32 else "LOW_IMAGE_DIVERSITY"
		ramp_check(false,key+" returned a blank frame or could not save the PNG",anomaly)
		return
	var png_sha := FileAccess.get_sha256(path)
	if png_sha.length()!=64:
		ramp_check(false,key+" could not seal the saved PNG","PNG_SEAL")
		return
	captures.append({"key":key,"file":key+".png","pixel_dims":[want.x,want.y],"camera":"world.cam","sha256":png_sha})

func project_point(point: Vector3) -> Vector2:
	var w = game.world
	if w.cam.is_position_behind(point):
		return Vector2.INF
	return w.cam.unproject_position(point)*w.size/Vector2(w.viewport.size)+w.global_position

func tapped(label: String, point: Vector3, expected: String, expected_overlay: String, row: Dictionary) -> void:
	if not composition() or game.move_finger!=-2 or not game.purchase_pointers.is_empty() or game.overlay_name!="":
		ramp_check(false,label+" cannot start a real world touch: paused, stale pointer or other camera","TOUCH_READY")
		return
	var at := project_point(point)
	var px := root.get_stretch_transform()*at
	var inside := at.is_finite() and Rect2(Vector2.ZERO,Vector2(want)).has_point(px)
	if not inside:
		ramp_check(false,label+" is outside the actual viewport","TOUCH_OUTSIDE_FRAME")
		return
	var y: Yard = game.state
	var previous := economy(y)
	var hit: String = game._object_at(at)
	touch(at,1,true)
	await frames(1)
	var press_received: bool = game.pause_reasons==0 and game.move_finger==1 and game.purchase_pointers.has(1) \
		and game.pressed_object==hit
	touch(at,1,false)
	await frames(2)
	var release_received: bool = game.pause_reasons==0 and game.move_finger==-2 and game.purchase_pointers.is_empty()
	var hud_covered := false
	if not press_received:
		for layer in [game.top,game.bottom]:
			for child in layer.get_children():
				if child is Button and child.is_visible_in_tree() and child.get_global_rect().has_point(at):
					hud_covered = true
	ramp_check(press_received and release_received,label+" Main did not receive and release the touch",
		"HUD_COVERED" if hud_covered else ("NO_PRESS" if not press_received else "NO_RELEASE"))
	var overlay: String = game.overlay_name
	row["taps"].append({"label":label,"world":triple(point),"pixel":pair(px),"hit":hit,"overlay":overlay,
		"press_received":press_received,"release_received":release_received})
	if arm=="B":
		ramp_check(hit==expected and overlay==expected_overlay,label+" unexpected physical hit or overlay: "+hit+" / "+overlay,
			"NO_PICK" if hit.is_empty() and not expected.is_empty() else ("UNEXPECTED_PICK" if hit!=expected else ("NO_OVERLAY" if overlay.is_empty() else "WRONG_OVERLAY")))
	elif label in ["barrera","cimiento"]:
		var old_hit := "gate" if label=="barrera" else ""
		check(hit==old_hit and overlay.is_empty(),label+" must match the old physical interaction, with no quote")
	ramp_check(economy(y)==previous,label+" charged, built or spent materials on tap","TOUCH_SPENT")

func economy(y: Yard) -> Array:
	return [y.cash,y.cash_claim,y.bag.duplicate(),y.warehouse.duplicate(),y.civic._built,y.projects.dispatch,y.serial]

func control_inside(node: Control, hit_min := 0.) -> bool:
	if not node or not node.is_visible_in_tree():
		return false
	var mat := root.get_stretch_transform()
	var safe: Rect2 = game.notice_safe
	var box := node.get_global_rect()
	var visible := Rect2(mat*safe.position,mat.basis_xform(safe.size))
	var physical := Rect2(mat*box.position,mat.basis_xform(box.size))
	return visible.grow(.5).encloses(physical) and minf(physical.size.x,physical.size.y)>=hit_min

func close_quote(row: Dictionary, show := false) -> void:
	if game.overlay_name=="":
		if arm=="B" and show:
			ramp_check(false,"Missing quote in "+str(row["scene"]),"QUOTE_MISSING")
		return
	var card := game.overlay.get_node_or_null("Card") as Control
	var close := card.get_node_or_null("CloseModal") as Button if card else null
	var title := card.get_node_or_null("ModalTitle") as Label if card else null
	ramp_check(close!=null and control_inside(close,44.),"Close control is clipped, missing, or smaller than 44 physical px.",
		"CLOSE_MISSING" if not close else "CLOSE_HITBOX")
	if not close:
		return
	var previous := economy(game.state)
	if arm=="B" and show and card and title:
		var key: String = row["scene"]
		var build_node: String = {"darsena":"GateBuild","cruce":"GateBuild","rampa":"CivicBuild_ramp","almacen":"CivicBuild_warehouse"}[key]
		var build := card.find_child(build_node,true,false) as Button
		var title_expected: String = {"darsena":"Muelle de expedición","cruce":Yard.WORKS[0],"rampa":"Rampa","almacen":"Almacén"}[key]
		ramp_check(control_inside(title) and title.text==title_expected and control_inside(build) and build.disabled,"Wrong, clipped, or unexpectedly payable quote.",
			"TITLE_BOUNDS" if not control_inside(title) else ("TITLE_COPY" if title.text!=title_expected else ("RECIPE_BOUNDS" if not control_inside(build) else "RECIPE_ENABLED")))
		row["quote"] = {"title":title.text,"enabled":false}
		if key in ["darsena","cruce"]:
			var fee := card.get_node_or_null("GatePrice") as Label
			var requirement := card.get_node_or_null("GateRequirement") as Label
			var exact_fee: int = 3235 if key=="darsena" else game.state.price("zone")
			var short_hint: bool = requirement!=null and ("Faltan" in requirement.text if key=="darsena" else not requirement.text.is_empty())
			check(fee!=null and requirement!=null and control_inside(fee) and control_inside(requirement)
				and fee.text==Yard.money(exact_fee).replace(" "," ") and short_hint, "Quote lost the exact fee or requirement.")
			row["quote"]["fee"] = exact_fee
		else:
			row["quote"]["materials"] = game.state.civic.recipe("ramp" if key=="rampa" else "warehouse")
		var original_ramp_step := ramp_step
		if ramp_step=="THRESHOLD_QUOTE":
			ramp_step = "QUOTE_FRAME"
		await grab(key+"-ficha")
		ramp_step = original_ramp_step
		if build:
			# Even the disabled confirm must not purchase anything.
			await _touch_button(build)
			ramp_check(game.overlay_name!="" and economy(game.state)==previous,"Disabled button spent money/materials or closed quote.",
				"DISABLED_CLOSED" if game.overlay_name.is_empty() else "DISABLED_SPENT")
	elif arm=="B" and show:
		ramp_check(false,"Missing quote title","TITLE_MISSING")
	if not is_instance_valid(close):
		ramp_check(false,"Quote disappeared before close control","CLOSE_FREED")
		return
	await _touch_button(close)
	ramp_check(game.overlay_name=="" and economy(game.state)==previous,"Could not close the quote without spending.","CLOSE_STILL_OPEN" if game.overlay_name!="" else "CLOSE_SPENT")
	row["closed_without_cost"] = game.overlay_name=="" and economy(game.state)==previous

func record_case(name_: String) -> Dictionary:
	var y: Yard = game.state
	var camera: Camera3D = game.world.cam
	var row := {"scene":name_,"pose":pair(y.position),"heading":pair(y.heading),"camera":triple(camera.global_position),
		"camera_fov":camera.fov,"cash":y.cash,"taps":[]}
	cases.append(row)
	return row

func ramp() -> void:
	ramp_step = "SETUP"
	var y: Yard = game.state
	var p: Vector2 = Yard.Civic.RAMP
	y.position = p+Vector2(1.9,.61)
	var origin := y.position
	var goal := p+Vector2(0.,.40)
	ramp_check(y.land(origin,false) and origin.y>p.y and not y.near(p),"Ramp approach must start on southern dry ground, outside reach.","ORIGIN")
	var steps := 0
	for step in 90:
		if y.near(p) and y.position.distance_to(goal)<.45:
			break
		y.walk(y.position.direction_to(goal),1./60.)
		steps += 1
	ramp_check(y.near(p) and y.position.y>p.y and steps>0,"Could not walk from the south into real reach.","WALK")
	await inspect(y.position)
	var w = game.world
	var ruin: MeshInstance3D = w.civic_view.ruins.ramp.site
	var old := w.civic_view.find_child("RampSite",true,false) as Node3D
	ramp_check(ruin!=null and ruin.is_visible_in_tree(),"Unfinished ramp is not visible","RUIN")
	ramp_check((old!=null and old.is_visible_in_tree()) if arm=="A" else old==null,"Historic RampSite sign does not match arm","OLD_SIGN")
	if not ruin:
		return
	var row := record_case(PLATES[0])
	row["walk"] = {"from":pair(origin),"steps":steps,"distance_to_site":y.position.distance_to(p)}
	row["independent_sign"] = old!=null
	ramp_step = "WORLD_FRAME"
	await grab("rampa-mundo")
	ramp_step = "THRESHOLD"
	await tapped("quicio",ruin.to_global(Vector3(.15,.01,-.33)),"civic_ramp","civic_ramp",row)
	ramp_step = "THRESHOLD_QUOTE"
	await close_quote(row,true)
	if arm=="B" and not failed:
		ramp_step = "RAIL"
		await tapped("riel",ruin.to_global(Vector3(1.11,.31,.19)),"civic_ramp","civic_ramp",row)
		ramp_step = "RAIL_QUOTE"
		await close_quote(row)
		ramp_step = "FORMER_POST"
		await tapped("antiguo-poste",Vector3(p.x,.79,p.y),"","",row)
		ramp_step = "WATER"
		await tapped("agua",Vector3(p.x+1.9,-.08,20.72),"","",row)

func warehouse() -> void:
	var p: Vector2 = Yard.STOCKROOM
	await inspect(p+Vector2.DOWN*.42)
	var view = game.world.civic_view
	var boards: Array[Node] = view.repairs.get_children()
	check(boards.size()==3 and view.repairs.is_visible_in_tree(),"Not the boarded unbuilt warehouse")
	if boards.size()!=3:
		return
	var row := record_case(PLATES[1])
	await grab("almacen-mundo")
	var board := boards[1] as MeshInstance3D
	await tapped("tablon-izquierda",board.to_global(Vector3(-.435,0.,.042)),"stockroom","civic_warehouse",row)
	await close_quote(row,true)
	if arm=="B" and not failed:
		await tapped("tablon-derecha",board.to_global(Vector3(.435,0.,.042)),"stockroom","civic_warehouse",row)
		await close_quote(row)
		await tapped("persiana",Vector3(p.x,.89,p.y-.972),"stockroom","civic_warehouse",row)
		await close_quote(row)
		await tapped("placa-fachada",Vector3(p.x,2.19,4.659),"stockroom","civic_warehouse",row)
		await close_quote(row)
		await tapped("suelo",Vector3(p.x,.01,p.y+1.32),"","",row)

func dispatch() -> void:
	var y: Yard = game.state
	y.zone = 3
	y.tool = 3
	y.arms_port_day = 2
	var p: Vector2 = Yard.COAST.DISPATCH
	await inspect(p+Vector2.DOWN*.68)
	var w = game.world
	var ruin := w.stage.find_child("DispatchRepair",true,false) as Node3D
	check(Project.price("dispatch")==3235 and not w.dispatch_siding.visible and not y.projects.dispatch,"Must be the uninstalled 3,235-coin work, not the finished scale")
	check((ruin!=null and ruin.is_visible_in_tree()) if arm=="B" else not ruin,"Unfinished physical scale not consistent with arm")
	var row := record_case(PLATES[3])
	await grab("darsena-mundo")
	await tapped("cimiento",Vector3(p.x,.06,p.y),"dispatch","work_dispatch",row)
	await close_quote(row,true)
	if arm=="B" and ruin and not failed:
		await tapped("suelo",ruin.to_global(Vector3(1.2,0.,.65)),"","",row)
		var water := Vector2(3.4,-20.3)
		check(Yard.Road.region(water)==-1 and not y.land(water,false),"Negative is not real seawater")
		await tapped("agua",Vector3(water.x,-.1,water.y),"","",row)

func gate_point() -> Vector3:
	var w = game.world
	for mesh: MeshInstance3D in w.interact_meshes.get("gate_0",[]):
		var hit: Vector3 = mesh.global_transform*mesh.get_aabb().get_center()
		var p := project_point(hit)
		if p.is_finite() and root.get_visible_rect().has_point(p) and game._object_at(p)=="gate":
			return hit
	return Vector3.INF

func crossing() -> void:
	var y: Yard = game.state
	y.arms_port_day = 0 # Blocked by port, not by opening the quote.
	y.zone = 0
	y.tool = 1
	await inspect(Yard.Road.GATES[0]-Yard.Road.OUT[0]*.8)
	game._hud_gate()
	var poster := game.find_child("FieldGate",true,false) as Control
	var old_visible := poster!=null and poster.is_visible_in_tree()
	check(old_visible if arm=="A" else poster==null,"Before has visible FieldGate; after does not have it at all.")
	var row := record_case(PLATES[2])
	row["floating_notice"] = old_visible
	await grab("cruce-mundo")
	var point := gate_point()
	check(point.is_finite(),"The crossing includes a physical hit in this viewport.")
	if point.is_finite() and arm=="B":
		await tapped("barrera",point,"gate","work_gate",row)
		await close_quote(row,true)
	elif point.is_finite():
		# A's physical click is safely blocked by the original port rule.
		await tapped("barrera",point,"gate","",row)
		await close_quote(row)

func funded_dispatch() -> void:
	var y: Yard = game.state
	y.cash = Project.price("dispatch")
	game.cash_visible = float(y.cash)
	var fee: int = y.cash
	var at := Vector3(Yard.COAST.DISPATCH.x,.06,Yard.COAST.DISPATCH.y)
	var row := {"taps":[]}
	await tapped("pagada-darsena",at,"dispatch","work_dispatch",row)
	if game.overlay_name!="work_dispatch":
		return
	var button := game.overlay.find_child("GateBuild",true,false) as Button
	check(button!=null and not button.disabled and control_inside(button,44.),"Funded Dársena physical confirmation is safe and enabled.")
	if not failed:
		await _touch_button(button)
		var good: bool = y.projects.dispatch and y.cash==0 and game.overlay_name=="" and FileAccess.file_exists(slot)
		check(good,"Physical confirmation alone spends the real Dársena price exactly once.")
		if good:
			payment["darsena"] = {"kind":"gui_touch","fee":fee,"closed":true}
		await inspect(y.position)
		check(y.at_dispatch() and not y.at_dispatch_site(),"Installed scale cannot offer another construction purchase.")

func funded_gate() -> void:
	var y: Yard = game.state
	# A separate zone-0 scenario, not a zone-3 Dársena save moved back in time.
	y.projects.dispatch = false
	y.reduced = true
	y.zone = 0
	y.tool = 1
	y.arms_port_day = y.day
	y.mass_total = 20
	var fee: int = y.price("zone")
	y.cash = fee
	game.cash_visible = float(y.cash)
	await inspect(Yard.Road.GATES[0]-Yard.Road.OUT[0]*.8)
	var at := gate_point()
	check(at.is_finite(),"Funded gate must be tappable without keyboard.")
	if not at.is_finite():
		return
	var row := {"taps":[]}
	await tapped("pagada-barrera",at,"gate","work_gate",row)
	if game.overlay_name!="work_gate":
		return
	var button := game.overlay.find_child("GateBuild",true,false) as Button
	var price := game.overlay.find_child("GatePrice",true,false) as Label
	check(button!=null and not button.disabled and control_inside(button,44.) and price!=null
		and price.text==Yard.money(fee).replace(" "," "),"Funded crossing displays and enables the exact price.")
	if not failed:
		await _touch_button(button)
		var good: bool = y.construction>0. and y.zone==0 and y.cash==0 and game.overlay_name==""
		check(good,"Physical confirmation alone funds the original crossing and starts its construction.")
		if good:
			payment["cruce"] = {"kind":"gui_touch","fee":fee,"closed":true}
