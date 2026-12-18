extends "res://tools/test_input.gd"

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event,true)

func click(button: Button) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = down
		root.push_input(event,true)
	await frames(2)

func exercise() -> void:
	root.size = Vector2i(844,390) if "wide" in OS.get_cmdline_user_args() else Vector2i(390,844)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://merchant-cinema-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.zone = 1
	y.day = 3
	y.arms_port_day = 2
	y.position = Yard.ARMS_PORT
	y.visit_time = 3.
	y.films_seen["biome_%d"%Yard.Road.region(y.position)] = true
	game.world.snap_camera_next = true
	await frames(3)
	# The premiere interrupts a live gesture. Its release belongs to the film.
	var at := game.size*.5 as Vector2
	touch(at,1,true)
	game.play_cutscenes = true
	await frames(2)
	check(game.cinema and game.cinema.key=="merchant","Automatic merchant premiere")
	touch(at,1,false)
	var frozen := y.day_clock
	await frames(4)
	check(y.day_clock==frozen and game.move_finger==-2,"Clock and movement stop during film")
	var skip := game.opening_layer.get_node("Skip") as Button
	check(skip.size.y*game.notice_pixels>=44. and game.notice_safe.encloses(skip.get_global_rect()),"Skip fits safe area and touch target")
	await _touch_button(skip)
	check(not game.cinema and game.world.cam.current and y.day_clock>frozen,"Touch skip restores gameplay")
	check(game.purchase_pointers.is_empty(),"No stranded pointer after skip")
	key(KEY_SPACE)
	await frames(25)
	check(game.overlay_name=="arms_port","Open physical port via keyboard")
	var card := game.overlay.get_node("Card") as Control
	var next := card.get_node("MerchantNext") as Button
	check(not next.disabled,"Fresh dialogue accepts input")
	key(KEY_ENTER)
	check(game.merchant_line==1 and not card.visible,"Enter advances once and starts dodge")
	key(KEY_SPACE)
	await frames(85)
	check(game.merchant_line==1 and not next.disabled,"No queued advance through dodge")
	await click(card.get_node("MerchantRead"))
	check(game.merchant_line==2,"Mouse click on text advances once")
	await _touch_button(next)
	check(game.merchant_line==3,"Touch plus emulated mouse advances once")
	key(KEY_SPACE)
	check(y.merchant_intro_seen and not game.overlay.has_node("Card/MerchantNext"),"Space opens shop")
	key(KEY_ESCAPE)
	check(game.overlay_name.is_empty() and not game.world.merchant_scene,"Escape restores roaming")
	game._screen("merchant")
	key(KEY_ESCAPE)
	check(not game.cinema and game.world.cam.current and game.overlay_name.is_empty(),"Escape skips only the film")
	await frames(2)
	game._screen("merchant")
	await click(game.opening_layer.get_node("Skip"))
	check(not game.cinema and game.world.cam.current,"Mouse skip restores camera")
	touch(at,3,true)
	check(game.move_finger==3,"Walking accepts a new touch")
	touch(at,3,false)
	game.queue_free()
	await frames(3)
	print("Merchant cinema input ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
