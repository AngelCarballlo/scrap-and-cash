extends "res://tools/repair_touch.gd"

const PROFILE_SAVE := "user://all-modal-touch-proof.json"

func _gesture(at: Vector2, mouse_first: bool) -> void:
	if mouse_first:
		emulated_mouse(at,true)
		await frames(1)
		touch(at,8,true)
	else:
		touch(at,8,true)
		await frames(1)
		emulated_mouse(at,true)
	await frames(1)
	if mouse_first:
		emulated_mouse(at,false)
		await frames(1)
		touch(at,8,false)
	else:
		touch(at,8,false)
		await frames(1)
		emulated_mouse(at,false)
	await frames(2)

func _prove(name_: String, at: Vector2, mouse_first := false) -> bool:
	await _gesture(at,mouse_first)
	check(game.overlay_name==name_,"A full paired gesture opens and stays open: "+name_)
	if game.overlay_name!=name_:
		return false
	var x := game.overlay.get_node("Card/CloseModal") as Button
	var hit := x.get_global_rect()
	var opener := game.action_panel.get_global_rect() as Rect2
	var physical_scale := minf(float(root.size.x)/game.size.x,float(root.size.y)/game.size.y)
	var style := x.get_theme_stylebox("normal") as StyleBoxFlat
	check(x.text=="×" and style.bg_color.r>style.bg_color.g*2.0 and x.position.y<164,"Shared close is a red header X: "+name_)
	check(minf(hit.size.x,hit.size.y)*physical_scale>=43.99,"Close is physically reachable (44+ backing pixels): "+name_)
	check(not hit.has_point(at) and not hit.intersects(opener),"Close never overlaps the opener: "+name_)
	for button: Button in game.overlay.find_children("*","Button",true,false):
		if button!=x:
			check(not hit.intersects(button.get_global_rect()),"Close never covers another modal control: "+name_)
	return true

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-modal"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(844,390) if OS.get_cmdline_user_args().has("wide") else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_SAVE+tail))
	game.save_path = PROFILE_SAVE
	root.add_child(game)
	await frames(4)
	var y = game.state
	y.intro_step = y.Intro.DONE
	y.integrity = 50
	y.vending = true
	var scene := game.world.viewport as SubViewport
	for v: Array in [["machine",y.SERVICE],["shop",y.SHOP],["vault",y.VAULT],["jobs",y.STASH],["vending",y.VEND]]:
		y.position = v[1]
		await frames(2)
		if await _prove(v[0],game.action_panel.get_global_rect().get_center(),v[0]!="machine"):
			if v[0] in ["machine","shop"]:
				capture(v[0])
			await _gesture(close_center(),false)
			check(game.overlay_name=="","A fresh press closes "+str(v[0]))
		else:
			game._close()
		scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for v: Array in [["guide",Vector2(350,20)],["chart",Vector2(111,61)]]:
		scene.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		await frames(1)
		if await _prove(v[0],game.top.position+v[1]*game.top.scale,true):
			capture(v[0])
			if v[0]=="guide":
				await _gesture(_find_button("Ver guía").get_global_rect().get_center(),false)
				check(game.overlay_name=="how" and game.overlay.has_node("Card/CloseModal"),"Nested help uses the same corner X")
			await _gesture(close_center(),false)
			check(game.overlay_name=="","A fresh tap closes "+str(v[0]))
		else:
			game._close()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_SAVE+tail))
	game.queue_free()
	await process_frame
	await process_frame
	print("Modal touch: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
