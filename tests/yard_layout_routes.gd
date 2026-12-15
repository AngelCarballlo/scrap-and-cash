extends "res://tools/test_input.gd"

func reach(y: Yard, points: Array[Vector2]) -> bool:
	for target in points:
		for i in 240:
			if y.position.distance_to(target)<.09:
				break
			y.walk(y.position.direction_to(target),1./60.)
		if y.position.distance_to(target)>=.09:
			printerr("Blocked reaching ",target," from ",y.position)
			for item in y.solids:
				if item.grow(.7).has_point(y.position):
					print("Nearby solid ",item)
			return false
	return true

func exercise() -> void:
	root.size = Vector2i(320,568)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://layout-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y: Yard = game.state
	var world = game.world
	for point in [Yard.SCALE,Yard.SHOP,Yard.STOCKROOM,Yard.REST]:
		check(point.y < 6. and point.x < -2.,"Station is on the north frontage: "+str(point))
	var complex := world.stage.find_child("NorthYardComplex",false,false) as Node3D
	check(complex!=null,"The frontage has a shared physical structure")
	if complex:
		for label in ["RetailShop","IndustrialWarehouse","CabinExterior","MandibulaHeader"]:
			check(complex.find_child(label,true,false)!=null,"Shared building contains "+label)
	var front := 5.91
	var scale_approach := Vector2(Yard.SCALE.x,front)
	y.position = Vector2(0,8.0)
	check(reach(y,[Vector2(-1.65,front),scale_approach,Yard.SCALE]),"Reach loading pad without colliding")
	y.bag[0] = 1
	check(y.feed()==1 and y.mass_pending==1,"New apron preserves physical sale")
	y.position = Vector2(-2.8,8.0)
	check(y._port_at(.92)==Yard.Port.NONE,"Old location is no longer an intake")
	y.position = Yard.SCALE
	check(reach(y,[scale_approach,Vector2(Yard.STOCKROOM.x,front),Yard.STOCKROOM]),"Walk between the horizontal warehouse and press")
	check(y.near_stockroom() and not y.near(Yard.SHOP),"Warehouse interaction remains exclusive")
	y.position = Vector2(0,8.0)
	check(reach(y,[Vector2(-3.30,7.50),Vector2(-3.45,8.35)]) and y.position.distance_squared_to(Yard.VAULT)<.82*.82,"Original cash safe remains reachable beyond the loading turn")
	var old_yard := Yard.new()
	old_yard.position = Yard.STOCKROOM+Vector2(0,-1.97) # Old open ground now occupied by the warehouse.
	var loaded_yard := Yard.new()
	check(loaded_yard.restore(JSON.parse_string(JSON.stringify(old_yard.snapshot()))),"An old save inside the new warehouse footprint can load")
	loaded_yard.solids.assign(y.solids)
	loaded_yard.solid_unlocks.assign(y.solid_unlocks)
	check(reach(loaded_yard,[Yard.STOCKROOM]),"A previously walkable saved position can escape the new wall")
	# A repaired and loaded pala can still drive to and unload from the south yard.
	y.tick(2.)
	y.zone = 1
	y.intro_step = Yard.Intro.DONE
	y.position = Vector2(Yard.SCALE.x,10.60)
	y.shovel.at = y.position
	y.shovel.heading = PI
	y.shovel.repaired = true
	y.shovel.cargo[0] = 2
	check(y.use_loader() and not y.shovel.can_dump(y),"Outside the marked bay the loaded pala cannot dump")
	for i in 105:
		if y.shovel.can_dump(y):
			break
		y.walk(Vector2.UP,1./60.)
	check(y.shovel.can_dump(y) and y.shovel.start_dump(y),"New loading bay accessible by vehicle with cargo")
	y.tick(y.shovel.DUMP_SECONDS+.01)
	check(y.shovel.cargo[0]==0 and y.mass_pending==2,"Loaded vehicle deposits once in the new bay")
	var freight = world.freight_view
	for j in freight.curves.size():
		var curve: Curve3D = freight.curves[j]
		var end := curve.get_point_position(curve.point_count-1)
		check(Vector2(end.x,end.z).is_equal_approx(Vector2(freight.press_at.x,freight.press_at.z)),"Every transport ends at the physical receiver")
	for point in y.field.points:
		for piece in point:
			check(not Yard.starter_paving_contains(piece),"No loose scrap spawned inside loading or pedestrian lanes")
	var previous := Yard.new()
	previous.zone = 1
	previous.intro_step = Yard.Intro.DONE
	previous.position = Vector2(-2.8,8.0)
	previous.shovel.at = previous.position
	previous.shovel.repaired = true
	previous.shovel.occupied = true
	previous.shovel.cargo[0] = 2
	previous.shovel.dump_left = .25
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(previous.snapshot()))),"An old mid-dump save is still valid")
	if restored.shovel.occupied:
		restored.tick(.26)
		check(restored.mass_pending==2 and restored.shovel.cargo[0]==0 and not restored.shovel.can_dump(restored),"A previously started dump settles once, without reactivating the old pad")
	previous.position = Yard.PREVIOUS_PATIO_SCALE
	previous.shovel.at = previous.position
	restored = Yard.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(previous.snapshot()))),"The previous patio layout can finish an in-progress dump")
	if restored.shovel.occupied:
		restored.tick(.26)
		check(restored.mass_pending==2 and restored.shovel.cargo[0]==0,"An in-progress dump from the previous patio settles only once")
	print("Yard layout routes: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
