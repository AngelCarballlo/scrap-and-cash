extends SceneTree

var failed := 0
func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failed += 1
func _initialize():
	run.call_deferred()
func run():
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://east-port-dialogue-%d-%d" % [int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	root.add_child(game)
	await process_frame
	var y = game.state
	y.intro_step = y.Intro.DONE
	y.reduced = true
	y.day = 3
	y.zone = 1
	y.position = y.ARMS_PORT
	y.visit_time = 3.
	game.arms_port_menu()
	for i in game.MERCHANT_LINES.size():
		var next = game.overlay.find_child("MerchantNext",true,false)
		check(is_instance_valid(next) and not y.merchant_intro_seen,"One tap per unheard line")
		if not is_instance_valid(next):
			break
		next.pressed.emit()
	check(y.merchant_intro_seen and game.world.merchant_scene,"Store opens with shot still active")
	check(game.overlay.find_child("MerchantNext",true,false)==null,"Dialogue does not repeat")
	check(game.overlay.find_children("*","Button",true,false).size()==4,"Three stock slots and close button")
	var restored = y.get_script().new()
	check(restored.restore(y.snapshot()) and restored.merchant_intro_seen,"First conversation flag survives reload")
	for i in 35:
		game.world.update_yard(y,1./60.,-1,Vector2.ZERO)
	var cam: Camera3D = game.world.cam
	var pos: Vector3 = game.world.worker.position
	var merchant: Node3D = game.world.art.head
	check((cam.position-pos).dot(merchant.global_position-pos)<0.,"Over-the-shoulder view faces the deck")
	check(not cam.is_position_behind(merchant.global_position),"Merchant stays in front of camera")
	game._close()
	check(not game.world.merchant_scene,"Closing restores roaming camera")
	y.zone = 3
	y.ridge_open = true
	var route = load("res://scripts/route.gd").new()
	for p in [Vector2(-20,17),Vector2(-68,-7),Vector2(69,-9),Vector2(-53,-43),Vector2(33,-76)]:
		route.plan(y,p)
		check(not route.path.is_empty() and route.path[-1].distance_to(p)<.33,"Expanded coastline is reachable: "+str(p))
	y.car_repaired=true
	y.car_position=Vector2(69,-9)
	check(restored.restore(y.snapshot()) and restored.car_position==y.car_position,"A vehicle can be saved on expanded land")
	game.queue_free()
	await process_frame
	quit(int(failed>0))
