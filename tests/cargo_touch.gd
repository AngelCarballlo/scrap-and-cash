extends SceneTree

var failures := 0
var game

func _initialize() -> void:
	exercise.call_deferred()

func check(ok:bool,why:String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func frames(n:=3) -> void:
	for i in n:
		await process_frame

func touch(at:Vector2,pressed:bool,finger:=0) -> void:
	var event := InputEventScreenTouch.new()
	event.position=at
	event.pressed=pressed
	event.index=finger
	root.push_input(event,true)

func drag(at:Vector2,finger:=0) -> void:
	var event := InputEventScreenDrag.new()
	event.position=at
	event.index=finger
	root.push_input(event,true)

func tap(at:Vector2) -> void:
	touch(at,true)
	touch(at,false)

func exercise() -> void:
	root.size=Vector2i(390,844)
	game=load("res://main.tscn").instantiate()
	game.save_path="user://cargo-touch-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y=game.state
	y.intro_step=y.Intro.DONE
	y.position=y.STOCKROOM
	for part: int in y.civic.recipe("warehouse"):
		y.bag[part] = y.civic.recipe("warehouse")[part]
	await frames()
	var rect: Rect2=game.cargo_button.get_global_rect()
	check(rect.end.x<=game.size.x and rect.end.y<=game.size.y and rect.position.x>game.size.x*.65,"Backpack icon is in the portrait phone safe canvas")
	var door: MeshInstance3D=game.world.stage.find_child("WarehouseDoor",true,false)
	check(is_instance_valid(door),"Warehouse has a physical roll-up door")
	if not is_instance_valid(door): quit(1);return
	var target: Vector2=game.world.cam.unproject_position(door.to_global(Vector3(0,0,.06)))
	target*=game.world.size/Vector2(game.world.viewport.size)
	check(game._object_at(target)=="stockroom","The physical warehouse door is tappable from the yard")
	tap(target)
	await frames()
	var fix := game.overlay.find_child("CivicBuild_warehouse",true,false) as Button
	check(fix!=null and not fix.disabled,"Tapping the broken warehouse shows its repair recipe")
	if not is_instance_valid(fix): quit(1);return
	tap(fix.get_global_rect().get_center())
	await frames()
	check(y.civic.has("warehouse"),"Screen tap repairs the warehouse")
	y.bag[1] = 3
	y.warehouse[0] = 1
	game._close()
	tap(target)
	await frames()
	var menu=game.cargo_menu
	check(is_instance_valid(menu) and menu.dual and menu.lanes.size()==2,"Tapping the warehouse door opens both grouped inventories")
	if not is_instance_valid(menu): quit(1);return
	check(menu.lists[0] is GridContainer and menu.lists[1] is GridContainer,"Both inventories are grids")
	check(menu.slots.size()==4 and menu.slots[0].part==1 and menu.slots[1].part==1 and menu.slots[2].part==1,
		"Three identical cables are three individual slots, not a row with a quantity")
	check(menu.slots[0].control.find_children("*","TextureRect",true,false).size()==1
		and menu.slots[0].control.find_children("*","Label",true,false).is_empty(),
		"An occupied slot displays exactly one icon, with no item text")
	check(menu.gauges[0].get_global_rect().end.y < menu.slots[0].control.get_global_rect().position.y,
		"The weight bar stays above the first slot without overlap")
	var first: Dictionary=menu.slots[0]
	var start: Vector2=first.control.get_global_rect().get_center()
	var dest: Vector2=menu.lanes[1].get_global_rect().get_center()
	touch(start,true)
	drag(dest)
	touch(dest,false)
	await frames()
	check(y.bag[1]==2 and y.warehouse[1]==1,"A real screen drag puts one piece in storage")
	var from_storage: Dictionary=menu.slots[2]
	var at: Vector2=from_storage.control.get_global_rect().get_center()
	tap(at)
	await frames()
	check(y.bag[0]==1 and y.warehouse[0]==0,"A real screen tap takes one piece out")
	var held: int=y.bag[1]
	var dual_grip: Vector2=menu.slots[0].control.get_global_rect().get_center()
	var outside: Vector2=Vector2(195,menu.lanes[0].get_global_rect().end.y+25)
	touch(dual_grip,true)
	drag(outside)
	touch(outside,false)
	await frames()
	check(y.bag[1]==held and y.ground_drops.is_empty(),"Missing an inventory lane never throws away a piece")
	game._close()
	y.position=y.HOME
	game._show_backpack()
	await frames()
	menu=game.cargo_menu
	check(not menu.dual and menu.lanes.size()==1,"The bottom icon opens a backpack alone")
	at=menu.slots[0].control.get_global_rect().get_center()
	tap(at)
	await frames()
	check(y.bag[0]==1 and y.ground_drops.is_empty(),"A tap in the backpack never drops a piece")
	start=menu.slots[0].control.get_global_rect().get_center()
	dest=Vector2(menu.lanes[0].get_global_rect().get_center().x,menu.lanes[0].get_global_rect().end.y+25)
	touch(start,true)
	drag(dest)
	touch(dest,false)
	await frames()
	check(y.bag[0]==0 and y.ground_drops.size()==1,"A deliberate outside drag puts a piece in the world")
	game._close()
	await frames()
	var drop: Vector2=y.ground_drops[0].at
	var pixel: Vector2=game.world.cam.unproject_position(Vector3(drop.x,.33,drop.y))
	pixel*=game.world.size/Vector2(game.world.viewport.size)
	check(game._object_at(pixel)=="drop_0","The dropped scrap has a real world hit target")
	tap(pixel)
	await frames()
	check(y.bag[0]==1 and y.ground_drops.is_empty(),"Screen tap picks up the actual dropped piece exactly once")
	root.size=Vector2i(844,390)
	await frames()
	game._open_cargo(false)
	await frames()
	menu=game.cargo_menu
	check(Rect2(Vector2.ZERO,game.size).encloses(menu.lanes[0].get_global_rect()),"Backpack layout fits the landscape canvas")
	game.queue_free()
	await frames()
	print("Warehouse and backpack touch: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
