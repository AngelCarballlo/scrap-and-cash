extends "res://tools/test_input.gd"

const GREETING := "¿Has arreglado tú el puerto? No contaba con poder amarrar aquí."
const SOLAR := "Desde que volvió el sol"

func exercise() -> void:
	var flags := OS.get_cmdline_user_args()
	root.size = Vector2i(320,568) if "small" in flags else Vector2i(430,768) if "photo" in flags else Vector2i(1056,594) if "wide" in flags else Vector2i(390,844)
	TranslationServer.set_locale("en" if "other-locale" in flags else "es")
	var visit_day := 7 if "day7" in flags else 5 if "day5" in flags else 3
	var file := "user://merchant-late-%d.json"%Time.get_ticks_usec()
	await boot(file)
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.reduced = "reduced" in flags
	y.day = 2
	y.cash = 1100
	y.position = Yard.ARMS_PORT
	await tap_port()
	var repair := game.overlay.find_child("RepairPort",true,false) as Button
	check(repair!=null and not repair.disabled,"Day 2 port repair is available by touch")
	if repair!=null:
		await _touch_button(repair)
	check(y.arms_port_day==2 and not y.merchant_intro_seen,"Repair the pier without speaking")
	game._close()
	for wanted_day in range(3,visit_day+1):
		y.position = Yard.REST
		y.energy = 0
		check(y.close_shift() and y.phase=="night","Close the shift without speaking")
		if game._story_open():
			game._end_story()
		y.tick(42.)
		check(y.day==wanted_day and y.phase=="day" and is_zero_approx(y.visit_time),"Dawn preserves the actual scheduled day")
		y.tick(3.1)
		check(y.merchant_present()==(wanted_day%2==1) and not y.merchant_intro_seen,"Skipping earlier visits neither changes the schedule nor consumes the intro")

	# The direct path and a reload must both show the very first greeting.
	y.position = Yard.ARMS_PORT
	await tap_port()
	var card := game.overlay.get_node("Card") as Control
	var close := card.get_node("CloseModal") as Button
	await ready(close)
	check(game.merchant_line==0 and body_ready(card,GREETING),"First greeting is readable on the real visit before reloading")
	await _touch_button(close)
	check(game.overlay_name.is_empty() and not y.merchant_intro_seen,"Closing before speaking restores exploration without consuming the intro")
	game._save()
	check(game.good_save,"Write the late visit to the game save file")
	game.queue_free()
	await frames(3)
	await boot(file)
	y = game.state
	check(y.arms_port_day==2 and y.day==visit_day and y.merchant_present() and not y.merchant_intro_seen,"Fresh scene loaded the repaired but unheard visit")
	await tap_port()
	card = game.overlay.get_node("Card") as Control
	var next := card.get_node("MerchantNext") as Button
	var read := card.get_node("MerchantRead") as Button
	check(read.get_theme_stylebox("disabled") is StyleBoxEmpty,"Disarmed hitbox must not paint over the visible dialogue body")
	if not y.reduced:
		var at := next.get_global_rect().get_center()
		touch(at,7,true)
		emulated_mouse(at,true)
		await frames(50)
		check(card.modulate.a>=.99 and read.disabled and next.disabled,"Hold a finger through the complete fade without advancing")
		check(body_ready(card,GREETING),"First words remain readable under the disarmed hitbox")
		touch(at,7,false)
		emulated_mouse(at,false)
		await frames(3)
	check(game.merchant_line==0 and body_ready(card,GREETING),"First greeting survives save/reload and appears before the first advance")
	await ready(next)
	await _touch_button(next)
	if not y.reduced:
		check(not card.visible,"The existing interruption hides the full panel rather than the words only")
		await frames(80)
	check(game.merchant_line==1 and body_ready(card,SOLAR),"Whole second line returns after the dodge")
	await _touch_button(read)
	check(game.merchant_line==2 and body_ready(card,"motillo vieja"),"Reading-area touch advances once")
	await _touch_button(next)
	check(game.merchant_line==3 and body_ready(card,"Anda, acércate"),"Final line remains readable")
	await _touch_button(next)
	check(y.merchant_intro_seen and game.overlay.find_child("MerchantNext",true,false)==null and game.overlay.find_children("*","Button",true,false).size()==4,"Last touch opens the three-offer store")
	game.queue_free()
	await frames(2)
	await boot(file)
	y = game.state
	check(y.merchant_intro_seen and y.day==visit_day,"Fully heard conversation persists independently of the skipped nights")
	await tap_port()
	check(game.overlay.find_child("MerchantNext",true,false)==null and game.overlay.find_children("*","Button",true,false).size()==4,"Reloaded completed intro opens store without replay")
	print("Late merchant dialogue day %d %s %s: %s"%[visit_day,root.size,TranslationServer.get_locale(),"FAIL" if failed else "PASS"])
	game.queue_free()
	await frames(2)
	quit(int(failed))

func boot(file: String) -> void:
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = file
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func tap_port() -> void:
	var w = game.world
	w.snap_camera_next = true
	await frames(3)
	for mesh: MeshInstance3D in w.interact_meshes.get("arms_port",[]):
		var screen: Vector2 = w.cam.unproject_position(mesh.global_transform*mesh.get_aabb().get_center())
		var at: Vector2 = screen*w.size/Vector2(w.viewport.size)+w.global_position
		if game.get_global_rect().has_point(at) and game._object_at(at)=="arms_port":
			touch(at,1,true)
			touch(at,1,false)
			await frames(2)
			break
	check(game.overlay_name=="arms_port","Tap of the physical port interaction opens its actual panel")
	if game.overlay_name!="arms_port":
		quit(2)

func ready(button: Button) -> void:
	for i in 70:
		if not button.disabled:
			break
		await process_frame
	check(not button.disabled,"Dialogue button re-arms once readable")

func body_ready(card: Control, fragment: String) -> bool:
	var body := card.get_node("MerchantLine") as Label
	var read := card.get_node("MerchantRead") as Button
	var panel := card.get_node("ModalPanel") as Panel
	var next := card.get_node("MerchantNext") as Button
	var lines := body.get_line_count()
	var visible_lines := body.get_visible_line_count()
	var style := "disabled" if read.disabled else "normal"
	var transparent := read.get_theme_stylebox(style) is StyleBoxEmpty
	print("MERCHANT-INK day=%d line=%d box=%s glyph_rows=%d/%d card=%.2f text=%.2f tap=%s transparent=%s"%[game.state.day,game.merchant_line,body.get_global_rect(),visible_lines,lines,card.modulate.a,body.self_modulate.a,style,transparent])
	return transparent and body.is_visible_in_tree() and card.modulate.a>=.99 and body.self_modulate.a>.99 and body.text.contains(fragment) and lines>0 and visible_lines==lines and panel.get_global_rect().encloses(body.get_global_rect()) and not body.get_global_rect().intersects(next.get_global_rect())
