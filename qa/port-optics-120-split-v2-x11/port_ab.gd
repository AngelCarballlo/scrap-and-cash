extends SceneTree
# Optical probe. Never reaches the payment handler; no test-only on-screen labels.
const Yard := preload("res://scripts/yard.gd")
const BASE := "1c178ddfe4de199d5cd616094eae1fac85ea0380"
const TREES := {"A":"ce90af8f25d60ee1cde2345260ff71932a2de0a5","B":"55c90fc3a783555e8fce6653624440a261579306"}
const MAIN := {"A":"1c71ab3e57e188a2e7349e700f3b87163235e034d66a8088ad78fae54bcbd493",
	"B":"b1205f7dcc3c5b32f89003c06ccb298a2a10f129f682a08a386c809ab132e57f"}
const OUT_SIZE := {"V":Vector2i(320,568),"H":Vector2i(568,320)}
const ENGINE := "4.8.stable.official.6b1d9928d"
const STEPS := 60
const SEED := 120
const CASH := 335
const BOOTS := 1
const SUFFIXES := ["",".bak",".tmp",".bak.tmp",".recovered",".recovered.tmp"]
var failed := false

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, key: String) -> bool:
	if not ok:
		printerr("PORT_OPTICS:",key)
		failed = true
	return ok

func exercise() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size()!=3 or not a[0].is_absolute_path() or a[1] not in MAIN or a[2] not in OUT_SIZE:
		quit(2)
		return
	var out: String = a[0]
	var arm: String = a[1]
	var orientation: String = a[2]
	var physical: Vector2i = OUT_SIZE[orientation]
	var xdg := OS.get_environment("XDG_DATA_HOME")
	var home := ProjectSettings.globalize_path("user://").simplify_path()
	var release := Engine.get_version_info()
	if not check(release["major"]==4 and release["minor"]==8 and release["patch"]==0 and release["status"]=="stable" and release["build"]=="official" and str(release["hash"]).begins_with("6b1d9928d"),"ENGINE"):
		quit(2)
		return
	if not check(OS.has_feature("linux") and DisplayServer.get_name()=="X11","DISPLAY_BACKEND"):
		quit(2)
		return
	if not check(RenderingServer.get_current_rendering_method()=="gl_compatibility","RENDERING_METHOD"):
		quit(2)
		return
	if not check(RenderingServer.get_video_adapter_name().to_lower().contains("llvmpipe"),"RENDERING_DEVICE"):
		quit(2)
		return
	if not check(xdg.is_absolute_path() and xdg.get_file().begins_with("port-ab-data-") and home.begins_with(xdg.simplify_path().path_join("godot/app_userdata")+"/"),"PRIVATE_PROFILE"):
		quit(2)
		return
	if not check(DirAccess.dir_exists_absolute(out) and DirAccess.get_files_at(out).is_empty() and DirAccess.get_directories_at(out).is_empty(),"OUTPUT"):
		quit(2)
		return
	if not check(FileAccess.get_sha256("res://scripts/main.gd")==MAIN[arm],"MAIN_HASH"):
		quit(2)
		return
	var path := "user://port-ab-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	for suffix: String in SUFFIXES:
		if not check(not FileAccess.file_exists(path+suffix),"SAVE_ALREADY_EXISTS"):
			quit(2)
			return
	root.size = physical
	await process_frame
	seed(SEED)
	TranslationServer.set_locale("es")
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = path
	game.state.field.seed_value = SEED
	game.state.music_muted = true
	game.state.muted = true
	root.add_child(game)
	game.set_process(false)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var y: Yard = game.state
	y.day = 3
	y.day_clock = 0.
	y.zone = 0
	y.cash = CASH
	y.energy = 100
	y.boots = BOOTS
	y.phase = "day"
	y.intro_step = Yard.Intro.DONE
	y.arms_port_day = 0
	y.visit_time = 3.
	y.merchant_intro_seen = false
	y.position = Yard.ARMS_PORT
	y.muted = true
	y.music_muted = true
	y.reduced = false
	game.world.snap_camera_next = true
	await process_frame
	game._fit()
	game.world.update_yard(y,0.,-1,Vector2.ZERO)
	game._hud()
	await RenderingServer.frame_post_draw

	var fixture := fixture_stamp(y)
	var pre := ""
	if check(game.pause_reasons==0 and not game.opening_layer and not game.cinema and game.overlay_name=="" and game.world.arms_merchant.is_visible_in_tree() and good_fixture(y),"NONCE_D3"):
		if check(root.size==physical and (game.size.x>game.size.y)==(physical.x>physical.y) and Rect2(Vector2.ZERO,game.size).encloses(root.get_visible_rect()),"VIEWPORT"):
			var at := dock_target(game)
			if check(at.is_finite(),"NO_HIT_ON_REAL_DOCK"):
				var cam: Camera3D = game.world.cam
				pre = str([cam.global_transform,cam.fov,game.size,game.world.viewport.size,at]).sha256_text()
				var touch := InputEventScreenTouch.new()
				touch.index = 0
				touch.position = at
				touch.pressed = true
				root.push_input(touch,true)
				check(game.pressed_object=="arms_port" and game.move_finger==0,"DOCK_PRESS")
				var release_event := InputEventScreenTouch.new()
				release_event.index = 0
				release_event.position = at
				root.push_input(release_event,true)
				check(game.overlay_name=="arms_port" and game.move_finger==-2,"DOCK_RELEASE")
	if not failed:
		for i in STEPS:
			game._process(1./60.)
		await process_frame
		await RenderingServer.frame_post_draw
		var record := observe(game,arm,pre,fixture,physical,orientation)
		if not failed:
			var frame := root.get_texture().get_image()
			if check(frame!=null and not frame.is_empty() and frame.get_size()==physical and root.size==physical,"NATIVE_FRAMEBUFFER"):
				frame.convert(Image.FORMAT_RGB8)
				if check(frame.save_png(out.path_join("dock.png"))==OK,"PNG_WRITE"):
					record["png_sha256"] = FileAccess.get_sha256(out.path_join("dock.png"))
					record["nav"] = {}
					if arm=="B":
						record["nav"] = await verify_dock_return(game)
					if not failed:
						var f := FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
						if check(f!=null,"RECEIPT_OPEN"):
							f.store_string(JSON.stringify(record))
							f.flush()
							check(f.get_error()==OK,"RECEIPT_WRITE")
							f.close()
	game.sfx.hush()
	game.score.advance(0,0.,false)
	game.biome_audio.hush()
	game.pickup_foley.hush()
	game.queue_free()
	await process_frame
	await process_frame
	for suffix: String in SUFFIXES:
		var file := ProjectSettings.globalize_path(path+suffix)
		if FileAccess.file_exists(file):
			check(DirAccess.remove_absolute(file)==OK,"NONCE_CLEANUP")
	if not failed:
		print("PORT_OPTICS:PASS ",arm,"-",orientation)
	quit(int(failed))

func good_fixture(y: Yard) -> bool:
	return y.day==3 and y.day_clock==0. and y.zone==0 and y.cash==CASH and Yard.ARMS_PORT_PRICE==120 and y.phase=="day" and y.intro_step==Yard.Intro.DONE and y.boots==BOOTS and y.arms_port_day==0 and y.visit_time==3. and y.merchant_present() and not y.merchant_intro_seen and y.field.seed_value==SEED and y.position==Yard.ARMS_PORT and y.near_arms_port()

func fixture_stamp(y: Yard) -> Dictionary:
	return {"day":y.day,"cash":y.cash,"repair_price":Yard.ARMS_PORT_PRICE,"port_day":y.arms_port_day,
		"visit_time":y.visit_time,"merchant":y.merchant_state(),"seen":y.merchant_intro_seen,
		"intro_done":y.intro_step==Yard.Intro.DONE,"boots":y.boots,"day_clock":y.day_clock,"field_seed":y.field.seed_value}

func dock_target(game) -> Vector2:
	var cam: Camera3D = game.world.cam
	var viewport_size := Vector2(game.world.viewport.size)
	for mesh: MeshInstance3D in game.world.interact_meshes.get("arms_port",[]):
		if not mesh.is_visible_in_tree() or mesh.mesh==null:
			continue
		var center := mesh.to_global(mesh.get_aabb().get_center())
		if cam.is_position_behind(center):
			continue
		var at: Vector2 = cam.unproject_position(center)*game.world.size/viewport_size+game.world.global_position
		if not root.get_visible_rect().has_point(at) or game._object_at(at)!="arms_port":
			continue
		var clear := true
		for bar in [game.top,game.bottom]:
			for child in bar.get_children():
				if child is Button and child.is_visible_in_tree() and child.get_global_rect().has_point(at):
					clear = false
		if clear:
			return at
	return Vector2.INF

func observe(game, arm: String, pre: String, fixture: Dictionary, physical: Vector2i, orientation: String) -> Dictionary:
	if not check(is_instance_valid(game.overlay) and game.overlay_name=="arms_port" and not game.cinema and not game.opening_layer and good_fixture(game.state),"STATE_AFTER_TAP"):
		return {}
	var b := arm=="B"
	var merchant_scene: bool = game.world.merchant_scene
	var merchant_blend: float = game.world.merchant_blend
	check(merchant_scene==(not b) and is_equal_approx(merchant_blend,0. if b else 1.),"MERCHANT_PANEL_ROUTE")
	var card: Control = game.overlay.get_node("Card")
	var button := card.get_node_or_null("RepairPort") as Button
	var secondary := card.get_node_or_null("PortTrade" if b else "MerchantNext") as Button
	var usable := is_instance_valid(secondary) and secondary.is_visible_in_tree() and not secondary.disabled
	check(usable and is_equal_approx(card.modulate.a,1.),"PANEL_NOT_READY")
	var visible := is_instance_valid(button) and button.is_visible_in_tree()
	var enabled := visible and not button.disabled
	var safe := false
	var hit: Array = []
	if b and check(enabled and button.text=="Reparar · "+Yard.money(Yard.ARMS_PORT_PRICE),"REPAIR_NATIVE_TEXT"):
		var r := button.get_global_rect()
		var px: float = game.notice_pixels
		hit = [r.size.x*px,r.size.y*px]
		safe = game.notice_safe.encloses(r) and hit[0]>=43.99 and hit[1]>=43.99
		check(safe and usable and secondary.text=="Hablar","REPAIR_AND_TRADE")
	elif not b:
		check(button==null and card.get_node_or_null("MerchantLine")!=null,"BASE_STILL_HAS_REPAIR")
		for n in game.overlay.find_children("*","Button",true,false):
			check(not (n is Button and n.text.begins_with("Reparar")),"UNEXPECTED_BASE_REPAIR")
	return {"schema":"scrapyard-port-compare/3","base":BASE,"product_tree":TREES[arm],"arm":arm,"orientation":orientation,
		"size":[physical.x,physical.y],"main":MAIN[arm],"engine":ENGINE,"renderer":"gl_compatibility","display":"X11","device":"llvmpipe",
		"tick":STEPS,"fixture":fixture,"pre_view":pre,"merchant_scene":merchant_scene,"merchant_blend":merchant_blend,"open_mode":"repair_sheet" if b else "greeting","target":"arms_port",
		"repair":{"present":visible,"enabled":enabled,"safe":safe,"hit_px":hit},"secondary_control":usable,"button_up":game.move_finger==-2}

# B-only layout/GUI check after the one framebuffer is already closed.
# No other snapshots: this does not exercise a purchase or payment.
func verify_dock_return(game) -> Dictionary:
	var trade := dock_button(game,"PortTrade")
	var trade_px := safe_hit(game,trade,"PORT_TRADE")
	if failed:
		return {}
	if not (await click_button(game,trade,"PORT_TRADE")):
		return {}
	await settle_gui(game,60)
	if not check(game.merchant_line==0 and dock_button(game,"MerchantNext")!=null,"GREETING_NOT_OPEN"):
		return {}
	for i in 4:
		if not (await click_button(game,dock_button(game,"MerchantNext"),"MERCHANT_NEXT")):
			return {}
		await settle_gui(game,90 if i==0 else 2) # 1.14 s of authored wrench dodge; never skip or shorten it.
		var advanced: bool = game.merchant_line==i+1 and not game.state.merchant_intro_seen if i<3 else game.merchant_line==0 and game.state.merchant_intro_seen
		if not check(advanced,"GREETING_ADVANCE"):
			return {}
	var back := dock_button(game,"PortBack")
	var back_px := safe_hit(game,back,"PORT_BACK")
	if failed:
		return {}
	if not (await click_button(game,back,"PORT_BACK")):
		return {}
	await settle_gui(game,2)
	var returned := dock_button(game,"PortTrade")
	check(is_instance_valid(returned) and returned.text=="Ver armas" and dock_button(game,"RepairPort")!=null
		and game.state.cash==CASH and game.state.arms_port_day==0 and game.state.day==3
		and game.state.day_clock==0. and game.state.merchant_intro_seen and game.state.position==Yard.ARMS_PORT
		and not game.opening_layer and not game.cinema,"RETURN_NOT_UNREPAIRED_DOCK")
	return {"PortTrade":trade_px,"PortBack":back_px,"returned":not failed}

func dock_button(game, key: String) -> Button:
	if not is_instance_valid(game.overlay) or game.overlay_name!="arms_port":
		return null
	return game.overlay.get_node_or_null("Card/"+key) as Button

func safe_hit(game,button: Button, key: String) -> Array:
	if not check(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled,key+"_MISSING"):
		return []
	var box := button.get_global_rect()
	var size_px: Vector2 = box.size*game.notice_pixels
	check(game.notice_safe.encloses(box) and size_px.x>=43.99 and size_px.y>=43.99,key+"_44PX")
	return [size_px.x,size_px.y]

func click_button(game,button: Button,key: String) -> bool:
	if not check(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and
		game.purchase_pointers.is_empty() and not game.opening_layer,key+"_GUI_NOT_READY"):
		return false
	var at := button.get_global_rect().get_center()
	if not check(root.get_visible_rect().has_point(at),key+"_GUI_OUTSIDE"):
		return false
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event,true)
	await process_frame
	return check(game.purchase_pointers.is_empty(),key+"_GUI_RELEASE")

func settle_gui(game,ticks: int) -> void:
	for i in ticks:
		game._process(1./60.)
	await process_frame
