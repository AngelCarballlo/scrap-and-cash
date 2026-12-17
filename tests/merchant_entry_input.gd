extends "res://tools/test_input.gd"

func drag(start: Vector2, end: Vector2) -> void:
	var moved := InputEventScreenDrag.new()
	moved.index = 7
	moved.position = end
	moved.relative = end-start
	root.push_input(moved,true)
	var mouse := InputEventMouseMotion.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.position = end
	mouse.global_position = end
	mouse.relative = end-start
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(mouse,true)

func exercise():
	var flags := OS.get_cmdline_user_args()
	root.size = Vector2i(320,568) if "small" in flags else Vector2i(390,844) if "portrait" in flags else Vector2i(1056,594)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://merchant-entry-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var yard = game.state
	yard.intro_step = yard.Intro.DONE
	yard.reduced = "reduced" in flags
	yard.day = 3
	yard.zone = 1
	yard.arms_port_day = 2
	yard.position = yard.ARMS_PORT
	yard.visit_time = 3.
	w.snap_camera_next = true
	await frames(4)
	game.arms_port_menu()
	var card := game.overlay.get_node("Card") as Control
	var next := card.get_node("MerchantNext") as Button
	var read := card.get_node("MerchantRead") as Button
	if yard.reduced:
		check(is_equal_approx(card.modulate.a,1.),"Reduced motion displays the greeting immediately")
		await _touch_button(next)
		check(game.merchant_line==1 and w.merchant_scare_time<0.,"Reduced motion accepts immediate tap without scare")
	else:
		check(card.modulate.a<.05,"Reproduce tap before the dialogue fades in")
		await _touch_button(next)
		check(game.merchant_line==0 and w.merchant_scare_time<0.,"Invisible greeting cannot be skipped by an early tap")
		print("EARLY merchant_line=%d alpha=%.3f scare=%.3f" % [game.merchant_line,card.modulate.a,w.merchant_scare_time])
		if game.merchant_line==0:
			await frames(7)
			check(card.modulate.a>0. and card.modulate.a<.98,"Reproduce tap during the fade")
			await _touch_button(read)
			check(game.merchant_line==0 and w.merchant_scare_time<0.,"Reading-area taps during fade cannot skip greeting")
			var at := next.get_global_rect().get_center()
			touch(at,7,true)
			emulated_mouse(at,true)
			await frames(28)
			check(is_equal_approx(card.modulate.a,1.),"Card now fully visible under pre-fade finger")
			check(next.disabled and read.disabled,"Continue and read stay disarmed until old press lifts")
			drag(at,at+Vector2(-13,-12))
			drag(at+Vector2(-13,-12),at)
			touch(at,7,false)
			emulated_mouse(at,false)
			await frames(3)
			check(game.merchant_line==0 and w.merchant_scare_time<0.,"Holding, dragging, and releasing across fade cannot advance")
			check(not next.disabled and not read.disabled,"A fresh input is available after lifting")
			await _touch_button(next)
			check(game.merchant_line==1 and w.merchant_scare_time>=0.,"One fresh tap advances exactly once and starts existing scare")
			await frames(76)
			check(w.merchant_scare_time<0. and not next.disabled,"Fresh input works again after the scare")
			await _touch_button(read)
			check(game.merchant_line==2,"A fresh tap on the visible copy still advances")
	game.queue_free()
	await frames(2)
	print("Merchant entry ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
