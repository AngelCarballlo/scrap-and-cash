extends SceneTree

var game
var failures := 0

func check(ok: bool,reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

func _initialize() -> void:
	exercise.call_deferred()

func settle() -> void:
	for i in 3:
		await process_frame

func touch(at: Vector2,held: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position=at
	e.pressed=held
	e.index=0
	root.push_input(e,true)

func tap(at: Vector2) -> void:
	touch(at,true)
	touch(at,false)

func drag(from: Vector2,to: Vector2) -> void:
	touch(from,true)
	var e := InputEventScreenDrag.new()
	e.index=0
	e.position=to
	root.push_input(e,true)
	touch(to,false)

func center(node: Control) -> Vector2:
	return node.get_global_rect().get_center()

func exercise() -> void:
	root.size=Vector2i(390,844)
	game=load("res://main.tscn").instantiate()
	game.save_path="user://dynamo-touch-%d.json"%Time.get_ticks_usec()
	game.state.field.seed_value=48732
	root.add_child(game)
	await settle()
	var y=game.state
	y.intro_step=y.Intro.DONE
	y.zone=2
	y.day=6
	y.tool=2
	y.civic._built=15
	y.position=y.dynamo.FRONT
	y._register_civic_solids()
	y.field.clear_civic_paths(y)
	y.bag[23]=1
	y.warehouse[12]=2
	y.warehouse[13]=1
	game.world.snap_camera_next=true
	await settle()
	var w=game.world
	var shell: MeshInstance3D=w.interact_meshes.dynamo[0]
	var hit: Vector2=w.cam.unproject_position(shell.global_transform*shell.get_aabb().get_center())*w.size/Vector2(w.viewport.size)
	check(game._object_at(hit)=="dynamo","Physical shop has a unique hit target between workshops")
	tap(hit)
	await settle()
	if game.overlay_name!="dynamo":
		printerr("Touch did not open the dynamo booth")
		quit(1)
		return
	var menu=game.cargo_menu
	check(menu.slots.size()==4 and menu.sockets.size()==4 and menu.confirm.disabled,"Each piece and required unit gets its own icon")
	var rotor: Vector2=center(menu.slots[0].control)
	drag(rotor,center(menu.sockets[1]))
	check(menu.filled.count(-1)==4,"Wrong silhouette rejects a drop")
	drag(rotor,center(menu.sockets[0]))
	tap(center(menu.slots[1].control))
	check(menu.filled.count(-1)==2 and y.kg()==4 and y.stored()==5,"2/4 is provisional, not an inventory mutation")
	tap(center(menu.sockets[1]))
	check(menu.filled.count(-1)==3 and y.stored()==5,"Tap an occupied socket to undo")
	tap(center(menu.clue.get_node("Map")))
	await settle()
	var map=game.overlay.get_node("Card/CoastChart")
	check(game.overlay_name=="chart" and map.focus_part==12 and not map.pile_points().is_empty(),"Trace the selected part on the real island map")
	tap(center(game.overlay.get_node("Card/CloseModal")))
	await settle()
	if game.overlay_name!="dynamo":
		printerr("Map should return to the same assembly")
		quit(1)
		return
	check(game.cargo_menu.filled.count(-1)==3 and y.kg()==4,"Looking up a part preserves provisional slots")
	game._close()
	check(y.dynamo.level==0 and y.kg()==4 and y.stored()==5,"Cancellation returns all marked pieces")
	game._start_action("dynamo")
	await settle()
	menu=game.cargo_menu
	for slot in menu.slots:
		tap(center(slot.control))
	check(not menu.confirm.disabled and y.dynamo.level==0 and y.kg()==4,"4/4 still needs explicit confirmation")
	root.size=Vector2i(844,390)
	await settle()
	var screen:=Rect2(Vector2.ZERO,game.size)
	for node in menu.sockets+menu.lanes+[menu.confirm]:
		check(screen.encloses(node.get_global_rect()),"Layout remains usable after rotation")
	tap(center(menu.confirm))
	await settle()
	check(y.dynamo.level==1 and y.kg()==0 and y.stored()==0,"Confirmation installs from exactly the selected sources")
	var saved=load("res://scripts/yard.gd").new()
	check(game.Save.read(game.save_path,saved) and saved.dynamo.level==1,"Actual event handling saves the purchase")
	for i in [76,77]:
		var site: Dictionary=y.sites[i]
		var part: int=site.part
		check(y.field.clear_of_props(site.at,y) and y.can_order_worker(site.zone,part)==false,"Supply anchors off the road and require hired collectors")
		check(ResourceLoader.exists("res://assets/parts/thumbs/%02d.png"%part),"Round-trippable inventory art for each part")
		for p in y.field.points[i]:
			check(y.field.clear_of_props(p,y) and y.area_at(p)==site.zone,"All new parts are accessible in their intended district")
	game._close()
	y.energy=33
	y.workers=2
	check(y.order_worker(1,23) and y.order_worker(2,24,true),"Collectors can seek both biome materials")
	for i in 380:
		y.tick(.25)
		if y.parts_available(23)>0 and y.parts_available(24)>0:
			break
	check(y.parts_available(23)>0 and y.parts_available(24)>0 and y.energy==33,"Collectors deliver both without a battery bonus")
	game.queue_free()
	await settle()
	print("Dynamo touch: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
