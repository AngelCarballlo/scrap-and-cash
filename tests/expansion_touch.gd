extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var game
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func settle() -> void:
	for i in 5:
		await process_frame

func tap(key: String,mouse := false) -> void:
	game.world.snap_camera_next = true
	await settle()
	var world = game.world
	for mesh in world.interact_meshes[world._interaction_key(key)]:
		var pixel: Vector2 = world.cam.unproject_position(mesh.global_transform*mesh.get_aabb().get_center())
		var point: Vector2 = pixel*world.size/Vector2(world.viewport.size)+world.global_position
		if not root.get_visible_rect().has_point(point) or game._object_at(point)!=key:
			continue
		for down in [true,false]:
			if mouse:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = point
				click.pressed = down
				root.push_input(click,true)
			else:
				var touch := InputEventScreenTouch.new()
				touch.position = point
				touch.index = 3
				touch.pressed = down
				root.push_input(touch,true)
		return
	check(false,"No tappable mesh for "+key)

func repair_from_parts() -> void:
	check(game.overlay_name=="vehicle_repair","Broken vehicle opens the piece recipe")
	if game.overlay_name!="vehicle_repair":
		return
	var button := game.overlay.get_node_or_null("Card/RepairVehicle") as Button
	check(button!=null and not button.disabled,"Repair confirm is available with pieces")
	if button==null:
		return
	var cash: int = game.state.cash
	for held in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = button.get_global_rect().get_center()
		click.pressed = held
		root.push_input(click,true)
		await process_frame
	check(game.overlay_name.is_empty() and game.state.cash==cash,"Repair uses no coins")

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://touch-expansion-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await settle()
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.arms_port_day = 1
	y.central_awake = true
	y.tool = 3
	y.mass_total = 600
	y.position = Yard.Road.GATES[0]+Vector2.RIGHT*.8
	y.cash = 1000
	await tap("gate")
	check(y.construction>0. and y.zone==0,"Touch begins work")
	await tap("gate",true)
	check(y.zone==1 and y.cash==785,"Mouse skips without second debit")
	y.zone = 2 # The loader is parked in the Central, beyond the second crossing.
	y.position = y.shovel.at+Vector2.RIGHT
	y.bag[2] = 1
	y.warehouse[3] = 1
	await tap("loader")
	await repair_from_parts()
	await tap("loader",true)
	check(y.shovel.occupied,"Mount loader")
	await tap("loader")
	check(not y.driving,"Dismount loader")
	y.zone = 3
	y.cash = 3000
	y.position = y.Recovery.PIER
	y.bag[6] = 1
	y.warehouse[7] = 1
	await tap("V03")
	await repair_from_parts()
	await tap("V03")
	check(y.boat.occupied,"Board boat")
	await tap("V03")
	check(not y.driving,"Leave boat")
	y.ridge_open = true
	y.position = y.digger.at+Vector2.LEFT
	y.bag[6] = 1
	y.warehouse[9] = 1
	await tap("V04")
	await repair_from_parts()
	await tap("V04")
	check(y.digger.occupied,"Board excavator")
	await tap("V04")
	check(not y.driving,"Leave excavator")
	y.position = Vector2(12.,-54.)
	await tap("cache")
	check(y.has_cache(8),"Explicit rare chest")
	y.position = Yard.SHOP
	game.shop_tab = "plans"
	game.shop()
	check(game.overlay_name=="shop","Blueprint menu")
	game._buy("bucket")
	check(y.shovel.upgraded,"Buy unlocked upgrade")
	game._close()
	y.position = Yard.ARMS_PORT
	y.arms_port_day = 1
	y.day = 3
	y.merchant_intro_seen = true
	y.visit_time = 3.
	y.cash = 0
	game.arms_port_menu()
	game._buy_arm(1,0)
	check(y.visor=="angry" and y.cash==0,"Insufficient cash leaves wallet intact")
	game._close()
	check(Yard.money(1234567)=="● 1.234.567","M01 groups without conversion")
	y.phase = "night"
	y.watch.told = true
	y.watch.begin(y)
	await settle()
	game.guide()
	var clock := y.night_clock
	await settle()
	check(y.night_clock==clock and game.combat_finger==-2,"Pause freezes night and cancels input")
	game._close()
	await settle()
	check(y.night_clock>clock and y.robot_action=="sleep","Resume simulation")
	game.queue_free()
	await settle()
	quit(int(failures>0))
