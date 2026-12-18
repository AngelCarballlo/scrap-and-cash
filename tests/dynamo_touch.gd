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
	var card: Control=game.overlay.get_node("Card")
	var button:=card.find_child("MountDynamo",true,false) as Button
	check(button!=null and not button.disabled and not card.has_node("DynamoMenu/ChargeGuide"),"Complete inventory must enable installation immediately, without staging any pieces")
	if button==null or button.disabled:
		quit(1)
		return
	check(y.dynamo.level==0 and y.kg()==4 and y.stored()==5,"Viewing requirements does not charge")
	game._close()
	y.warehouse[12]=1
	game._dynamo_menu()
	await settle()
	card=game.overlay.get_node("Card")
	button=card.find_child("MountDynamo",true,false)
	check(button.disabled and "Faltan" in button.text,"One missing unit disables installation")
	tap(center(button))
	check(y.dynamo.level==0 and y.warehouse[12]==1 and y.bag[23]==1,"Rejected tap is atomic")
	game._close()
	var original_stock=y.stock.duplicate()
	y.bag[23]=0
	for i in y.sites.size():
		if y.sites[i].part==23:
			y.stock[i]=0
	game._dynamo_menu()
	await settle()
	var optional:Button=game.overlay.get_node("Card/DynamoMenu").finder
	check(optional!=null and not optional.disabled and str(y.PARTS[12][0]) in optional.text,"When the first missing part is depleted, locate a different reachable ingredient")
	game._close()
	y.stock.fill(0)
	game._dynamo_menu()
	await settle()
	optional=game.overlay.get_node("Card/DynamoMenu").finder
	check(optional!=null and optional.disabled and optional.text=="Hasta mañana","An exhausted island never opens an empty map")
	game._close()
	y.stock=original_stock
	y.bag[23]=1
	y.bag[12]=1
	game._dynamo_menu()
	await settle()
	card=game.overlay.get_node("Card")
	button=card.find_child("MountDynamo",true,false)
	for size in [Vector2i(320,568),Vector2i(844,390)]:
		root.size=size
		await settle()
		var screen:=Rect2(Vector2.ZERO,game.size)
		for tile in card.find_children("Piece","TextureRect",true,false):
			check(screen.encloses(tile.get_global_rect()),"Each part is fully visible after rotation")
		check(screen.encloses(button.get_global_rect()) and screen.encloses(card.get_node("CloseModal").get_global_rect()),"Action and close remain accessible")
	var pos:=center(button)
	tap(pos)
	tap(pos)
	await settle()
	check(y.dynamo.level==1 and y.kg()==0 and y.stored()==0,"One tap installs from the real split inventories; second tap cannot double charge")
	var copper:=card.find_child("Part12",true,false) as Panel
	check(is_instance_valid(copper) and copper.get_node("Count").text=="2 usadas" and not copper.accessibility_name.contains("disponibles"),"Paid receipt identifies consumed pieces, never claims spent stock is available")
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
