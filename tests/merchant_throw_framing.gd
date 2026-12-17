extends "res://tools/test_input.gd"

var w

func screen(world_point: Vector3) -> Vector2:
	return w.cam.unproject_position(world_point)

func visor_rect() -> Rect2:
	var head: Node3D = w.art.head
	var box := Rect2(screen(head.to_global(Vector3(-.25,-.14,.29))),Vector2.ZERO)
	for x in [-.25,.25]:
		for y in [-.14,.14]:
			box = box.expand(screen(head.to_global(Vector3(x,y,.29))))
	return box

func spanner_rect() -> Rect2:
	var first := true
	var bounds := Rect2()
	for node in w.merchant_spanner.get_children():
		var mesh := node as MeshInstance3D
		if mesh==null:
			continue
		var spatial := mesh.get_aabb()
		for i in 8:
			var p := screen(mesh.to_global(spatial.get_endpoint(i)))
			if first:
				bounds = Rect2(p,Vector2.ZERO)
				first = false
			else:
				bounds = bounds.expand(p)
	return bounds

func exercise():
	var flags := OS.get_cmdline_user_args()
	root.size = Vector2i(320,568) if "small" in flags else Vector2i(390,844) if "portrait" in flags else Vector2i(1056,594)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://merchant-throw-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var y = game.state
	y.intro_step = y.Intro.DONE
	y.day = 3
	y.zone = 1
	y.arms_port_day = 2
	y.energy = 0
	y.position = y.ARMS_PORT
	y.visit_time = 3.
	w.snap_camera_next = true
	await frames(4)
	game.arms_port_menu()
	await frames(62)
	var card := game.overlay.get_node("Card") as Control
	var next := card.get_node("MerchantNext") as Button
	await _touch_button(next)
	var frames_checked := 0
	var deepest_dodge := 0.
	for i in 76:
		var t:float = w.merchant_scare_time
		if t>=.55 and t<=.72:
			var visor := visor_rect()
			var wrench := spanner_rect()
			var frame := Rect2(Vector2.ZERO,Vector2(w.viewport.size))
			print("Throw %.3f visor=%s wrench=%s"%( [t,visor,wrench] ))
			check(w.merchant_spanner.visible and frame.has_point(wrench.get_center()),"Prop remains visible through the peak of the dodge")
			check(not visor.grow(3.).intersects(wrench),"The throw must not cover the eyes through the readable peak at %.3f"%t)
			frames_checked += 1
			deepest_dodge = maxf(deepest_dodge,w.worker.rotation.x)
		await frames(1)
	check(frames_checked>=8 and deepest_dodge>.65,"Check the whole short flight interval and preserved dodge")
	check(w.merchant_scare_time<0. and not w.merchant_spanner.visible and card.visible and not next.disabled,"The same dialogue resumes without changing the narrative")
	game.queue_free()
	await frames(2)
	print("Merchant throw framing ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
