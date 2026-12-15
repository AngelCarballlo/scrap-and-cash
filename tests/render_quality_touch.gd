extends "res://tools/test_input.gd"

func exercise()->void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://scrap-render-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var original:Vector2i=game.world.viewport.size
	var y=game.state
	var setting:=game.find_child("YardSettings",true,false) as Button
	check(setting!=null,"Settings are reachable in the real HUD")
	if setting==null:
		quit(1)
		return
	await _touch_button(setting)
	var toggle:=_find_button("Gráficos: Alta")
	check(toggle!=null,"New sessions start in the original high-pixel mode")
	if toggle==null:
		quit(1)
		return
	await _touch_button(toggle)
	var next:=_find_button("Gráficos: Fluidez")
	check(next!=null and root.get_visible_rect().encloses(next.get_global_rect()),"The optional choice fits in the short viewport")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(6)
	check(game.world.viewport.size.x<original.x and game.world.viewport.size.y<original.y and game.world.viewport.msaa_3d==Viewport.MSAA_DISABLED,
		"Only the yard's 3D surface becomes lighter")
	check(game.world.size==game.size and game.top.size.x<=game.size.x,"HUD retains its logical size")
	var start: Vector2=y.position
	touch(Vector2(170,410),5,true)
	var drag := InputEventScreenDrag.new()
	drag.index=5
	drag.position=Vector2(220,410)
	root.push_input(drag,true)
	await frames(9)
	touch(drag.position,5,false)
	check(y.position.distance_to(start)>.12,"Drag still works at reduced resolution")
	var snapshot:Dictionary=y.snapshot()
	var old:Dictionary=snapshot.duplicate(true)
	old.erase("fast_render")
	var compatible:=Yard.new()
	compatible.fast_render=true
	check(compatible.restore(old) and not compatible.fast_render,"Existing saves default to untouched Alta graphics")
	snapshot["fast_render"]="Fluidez"
	check(not compatible.restore(snapshot),"A malformed graphics flag does not enter a native save")
	var save:String=game.save_path
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=save
	root.add_child(game)
	await frames(6)
	check(game.world.viewport.size.x<original.x,"Native reload remembers the optional graphic choice")
	var control:=game.find_child("YardSettings",true,false) as Button
	if control:
		await _touch_button(control)
		var restore:=_find_button("Gráficos: Fluidez")
		if restore:
			await _touch_button(restore)
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(6)
	check(game.world.viewport.size==original and game.world.viewport.msaa_3d==Viewport.MSAA_2X,"Alta restores the original world and MSAA exactly")
	game.queue_free()
	await frames(3)
	print("Rendering mode through the full touch opening: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
