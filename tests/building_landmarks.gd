extends "res://tools/test_input.gd"

func reach(y: Yard, target: Vector2) -> bool:
	for i in 180:
		if y.position.distance_to(target)<.09:
			return true
		y.walk(y.position.direction_to(target),1./60.)
	return false

func exercise() -> void:
	root.size = Vector2i(320,568)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://building-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y: Yard = game.state
	var world = game.world
	check(Yard.SHOP.distance_to(Yard.STOCKROOM)>2.0*Yard.REACH,"Distinct use areas for the two buildings")
	for label in ["RetailShop","IndustrialWarehouse","CabinExterior","MandibulaHeader"]:
		check(world.stage.find_child(label,true,false)!=null,"World has separate in-engine landmark: "+label)
	check(not world.interact_meshes.get("shop",[]).is_empty() and not world.interact_meshes.get("stockroom",[]).is_empty(),"Both buildings have tappable meshes")
	y.walk(Vector2.ZERO,1./60.)
	y.position = Vector2(0,8.0)
	check(reach(y,Yard.SHOP),"Reach shop from central lane")
	check(not y.near_stockroom(),"Shop does not handle stockroom transfers")
	for point in [Vector2(Yard.SHOP.x,5.91),Vector2(Yard.SCALE.x,5.91),Yard.SCALE,Vector2(Yard.SCALE.x,5.91),Vector2(Yard.STOCKROOM.x,5.91),Yard.STOCKROOM]:
		check(reach(y,point),"Yard route reaches "+str(point))
	y.intro_step = Yard.Intro.DONE
	for part: int in y.civic.recipe("warehouse"):
		y.bag[part] = y.civic.recipe("warehouse")[part]
	check(y.civic.build(y,"warehouse"),"Warehouse entrance permits its real repair")
	y.bag[0] = 1
	check(y.move_warehouse_piece(0,true) and y.warehouse[0]==1 and y.move_warehouse_piece(0,false),"Existing warehouse transfer is reversible")
	y.position = Yard.REST_EXIT
	var thumb := Vector2(150,390)
	touch(thumb,4,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = thumb+Vector2.UP*48
	root.push_input(drag,true)
	await frames(19)
	touch(thumb,4,false)
	await frames(2)
	check(y.indoors,"Exterior shape preserves the real cabin threshold")
	y.leave_cabin()
	check(not y.indoors and y.position.is_equal_approx(Yard.REST_EXIT),"Exterior exit stays clear of the new facade")
	y.position = Yard.SCALE
	y.bag[0] = 1
	check(y.feed()==1 and y.mass_pending==1,"New shell leaves existing press intake working")
	print("Building landmarks: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
