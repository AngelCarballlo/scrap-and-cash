extends "res://tools/test_input.gd"

const Project := preload("res://scripts/yard_projects.gd")
const BASE := "0892c37496235ba83a2a48fab736502458140db7"
const CINEMA_SHA256 := "0864944e013a42b52f3a0a9bc3b2e37cb64058d34e0200db1a3153292294c5eb"
const SEED := 114203
const PLATES := ["rampa", "almacen", "darsena"]
var arm := ""
var profile := ""
var dest := ""
var want := Vector2i.ZERO
var version_pin: Dictionary = {}
var captures: Array[Dictionary] = []
var cases: Array[Dictionary] = []

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0] not in ["A","B"] or args[1] not in ["H","V"] or not DirAccess.dir_exists_absolute(args[2]):
		printerr("Usage: A|B H|V /absolute/unused-output-directory")
		quit(2)
		return
	var cinema_sha := FileAccess.get_sha256("res://scripts/cinema.gd")
	if cinema_sha!=CINEMA_SHA256:
		printerr("Test #117 Cinema Grid is required; stale capture base.")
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
	dest = args[2]
	want = Vector2i(1056,594) if profile=="H" else Vector2i(390,844)
	var dir := DirAccess.open(dest)
	if not dir or not dir.get_files().is_empty() or not dir.get_directories().is_empty():
		printerr("Output must be an empty per-arm, per-profile directory.")
		quit(2)
		return
	root.size = want
	seed(SEED)
	TranslationServer.set_locale("es")
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://day-optics-%d.json"%Time.get_ticks_usec()
	var y: Yard = game.state
	y.field.seed_value = SEED
	y.muted = true
	y.music_muted = true
	root.add_child(game)
	game.set_process(false)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames(3)
	check(game.pause_reasons==0,"Main is still paused or unfocused after native startup.")
	check(composition(), "Unforced Main canvas/window/viewport does not match the requested profile.")
	check(y.civic.has("expansion")== (arm=="B"), "Wrong perimeter preimage, check the selected arm.")
	y.intro_step = Yard.Intro.DONE
	y.day = 4
	y.day_clock = 210.
	y.central_awake = true
	y.cash = 3234
	game.cash_visible = float(y.cash)
	y.muted = true
	y.music_muted = true
	y.energy = y.max_energy()
	if arm=="A":
		# Historic already-expanded geometry, but all three works still unpaid.
		check(y.civic.unpack(y,{"enabled":true,"built":2},0,4,0),"Could not seed the historical expansion only.")
		y._register_civic_solids()
		y.field.clear_civic_paths(y)
	check(y.civic.has("expansion") and not y.civic.has("warehouse") and not y.civic.has("ramp") and not y.projects.dispatch,"A/B is not an unpaid worksite comparison.")
	if not failed:
		await ramp()
	if not failed:
		await warehouse()
	if not failed:
		await dispatch()
	var path: String = game.save_path
	check(not FileAccess.file_exists(path),"Visual test unexpectedly wrote a save.")
	for suffix in ["",".bak"]:
		var local_path := ProjectSettings.globalize_path(path+suffix)
		if FileAccess.file_exists(local_path):
			DirAccess.remove_absolute(local_path)
	if not failed:
		var file := FileAccess.open(dest.path_join("receipt.json"),FileAccess.WRITE)
		check(file!=null and cases.size()==3 and captures.size()==(3 if arm=="A" else 6),"Incomplete receipt.")
		if not failed:
			file.store_string(JSON.stringify({"base":BASE,"cinema_sha256":cinema_sha,
				"arm":arm,"profile":profile,"engine":version_pin,
				"display":DisplayServer.get_name(),"render_method":str(RenderingServer.get_current_rendering_method()),
				"render_driver":str(RenderingServer.get_current_rendering_driver_name()),"adapter":RenderingServer.get_video_adapter_name(),
				"main_unpaused":game.pause_reasons==0,
				"physical":[want.x,want.y],"canvas":pair(game.size),"locale":"es","quality":"normal",
				"seed":SEED,"field_seed":y.field.seed_value,"day":y.day,"day_clock":y.day_clock,
				"cases":cases,"frames":captures}))
			file.close()
	game.queue_free()
	await frames(2)
	if not failed:
		print("DAY_WORK_OPTICS_OK ",arm," ",profile)
	quit(int(failed))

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
		check(false,key+" has wrong camera, focus, backend or composition before draw")
		return
	var camera: Camera3D = game.world.cam
	var pose := camera.global_transform
	var fov := camera.fov
	await RenderingServer.frame_post_draw
	if not composition() or game.world.cam!=camera or not camera.global_transform.is_equal_approx(pose) \
			or not is_equal_approx(camera.fov,fov):
		check(false,key+" changed camera or composition during capture")
		return
	var image := root.get_texture().get_image()
	if image==null or image.is_empty() or image.get_size()!=want:
		check(false,key+" returned no image of the native physical size")
		return
	var colors := {}
	for row in range(1,8):
		for col in range(1,8):
			colors[image.get_pixel(roundi(want.x*col/8.),roundi(want.y*row/8.)).to_rgba32()] = true
	var path := dest.path_join(key+".png")
	if colors.size()<7 or image.save_png(path)!=OK:
		check(false,key+" returned a blank frame or could not save the PNG")
		return
	var png_sha := FileAccess.get_sha256(path)
	if png_sha.length()!=64:
		check(false,key+" could not seal the saved PNG")
		return
	captures.append({"key":key,"file":key+".png","pixel_dims":[want.x,want.y],"camera":"world.cam","sha256":png_sha})

func project_point(point: Vector3) -> Vector2:
	var w = game.world
	if w.cam.is_position_behind(point):
		return Vector2.INF
	return w.cam.unproject_position(point)*w.size/Vector2(w.viewport.size)+w.global_position

func tapped(label: String, point: Vector3, expected: String, expected_overlay: String, row: Dictionary) -> void:
	if not composition() or game.move_finger!=-2 or not game.purchase_pointers.is_empty() or game.overlay_name!="":
		check(false,label+" cannot start a real world touch: paused, stale pointer or other camera")
		return
	var at := project_point(point)
	var px := root.get_stretch_transform()*at
	var inside := at.is_finite() and Rect2(Vector2.ZERO,Vector2(want)).has_point(px)
	if not inside:
		check(false,label+" is outside the actual viewport")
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
	check(press_received and release_received,label+" Main did not receive and release the touch")
	var overlay: String = game.overlay_name
	row["taps"].append({"label":label,"world":triple(point),"pixel":pair(px),"hit":hit,"overlay":overlay,
		"press_received":press_received,"release_received":release_received})
	if arm=="B":
		check(hit==expected and overlay==expected_overlay,label+" unexpected physical hit or overlay: "+hit+" / "+overlay)
	check(economy(y)==previous,label+" charged, built or spent materials on tap")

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
			check(false,"Missing quote in "+str(row["scene"]))
		return
	var card := game.overlay.get_node_or_null("Card") as Control
	var close := card.get_node_or_null("CloseModal") as Button if card else null
	var title := card.get_node_or_null("ModalTitle") as Label if card else null
	check(close!=null and control_inside(close,44.),"Close control is clipped, missing, or smaller than 44 physical px.")
	if not close:
		return
	var previous := economy(game.state)
	if arm=="B" and show and card and title:
		var key: String = row["scene"]
		var build := card.find_child("GateBuild" if key=="darsena" else ("CivicBuild_ramp" if key=="rampa" else "CivicBuild_warehouse"),true,false) as Button
		var title_expected := "Muelle de expedición" if key=="darsena" else ("Rampa" if key=="rampa" else "Almacén")
		check(control_inside(title) and title.text==title_expected and control_inside(build) and build.disabled,"Wrong, clipped, or unexpectedly payable quote.")
		row["quote"] = {"title":title.text,"enabled":false}
		if key=="darsena":
			var fee := card.get_node_or_null("GatePrice") as Label
			var requirement := card.get_node_or_null("GateRequirement") as Label
			check(fee!=null and requirement!=null and control_inside(fee) and control_inside(requirement)
				and fee.text==Yard.money(3235).replace(" "," ") and requirement.text.contains("Faltan"), "Quote lost the exact fee or short-funds hint.")
			row["quote"]["fee"] = 3235
		else:
			row["quote"]["materials"] = game.state.civic.recipe("ramp" if key=="rampa" else "warehouse")
		await grab(key+"-ficha")
		if build:
			# Even the disabled confirm must not purchase anything.
			await _touch_button(build)
			check(game.overlay_name!="" and economy(game.state)==previous,"Disabled button spent money/materials or closed quote.")
	elif arm=="B" and show:
		check(false,"Missing quote title")
	if not is_instance_valid(close):
		check(false,"Quote disappeared before close control")
		return
	await _touch_button(close)
	check(game.overlay_name=="" and economy(game.state)==previous,"Could not close the quote without spending.")
	row["closed_without_cost"] = game.overlay_name=="" and economy(game.state)==previous

func record_case(name_: String) -> Dictionary:
	var y: Yard = game.state
	var camera: Camera3D = game.world.cam
	var row := {"scene":name_,"pose":pair(y.position),"heading":pair(y.heading),"camera":triple(camera.global_position),
		"camera_fov":camera.fov,"cash":y.cash,"taps":[]}
	cases.append(row)
	return row

func ramp() -> void:
	var y: Yard = game.state
	var p: Vector2 = Yard.Civic.RAMP
	y.position = p+Vector2(1.9,.61)
	var origin := y.position
	var goal := p+Vector2(0.,.40)
	check(y.land(origin,false) and origin.y>p.y and not y.near(p),"Ramp approach must start on southern dry ground, outside reach.")
	var steps := 0
	for step in 90:
		if y.near(p) and y.position.distance_to(goal)<.45:
			break
		y.walk(y.position.direction_to(goal),1./60.)
		steps += 1
	check(y.near(p) and y.position.y>p.y and steps>0,"Could not walk from the south into real reach.")
	await inspect(y.position)
	var w = game.world
	var ruin: MeshInstance3D = w.civic_view.ruins.ramp.site
	var old := w.civic_view.find_child("RampSite",true,false) as Node3D
	check(ruin!=null and ruin.is_visible_in_tree(),"Unfinished ramp is not visible")
	check((old!=null and old.is_visible_in_tree()) if arm=="A" else old==null,"Historic RampSite sign does not match arm")
	if not ruin:
		return
	var row := record_case(PLATES[0])
	row["walk"] = {"from":pair(origin),"steps":steps,"distance_to_site":y.position.distance_to(p)}
	row["independent_sign"] = old!=null
	await grab("rampa-mundo")
	await tapped("quicio",ruin.to_global(Vector3(.15,.01,-.33)),"civic_ramp","civic_ramp",row)
	await close_quote(row,true)
	if arm=="B" and not failed:
		await tapped("riel",ruin.to_global(Vector3(1.11,.31,.19)),"civic_ramp","civic_ramp",row)
		await close_quote(row)
		await tapped("antiguo-poste",Vector3(p.x,.79,p.y),"","",row)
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
	var row := record_case(PLATES[2])
	await grab("darsena-mundo")
	await tapped("cimiento",Vector3(p.x,.06,p.y),"dispatch","work_dispatch",row)
	await close_quote(row,true)
	if arm=="B" and ruin and not failed:
		await tapped("suelo",ruin.to_global(Vector3(1.2,0.,.65)),"","",row)
		var water := Vector2(3.4,-20.3)
		check(Yard.Road.region(water)==-1 and not y.land(water,false),"Negative is not real seawater")
		await tapped("agua",Vector3(water.x,-.1,water.y),"","",row)
