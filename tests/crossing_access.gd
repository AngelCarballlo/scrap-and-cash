extends "res://tools/test_input.gd"

const Route := preload("res://scripts/route.gd")
const Save := preload("res://scripts/local_save.gd")
const World := preload("res://scripts/world.gd")

func travel(yard: Yard, goal: Vector2) -> bool:
	var route := Route.new()
	route.plan(yard,goal)
	for frame in 450:
		if route.path.is_empty():
			break
		yard.walk(route.steer(yard,1./60.),1./60.)
	return yard.position.distance_to(goal)<.3

func exercise() -> void:
	var yard := Yard.new()
	var world := World.new()
	root.add_child(world)
	world.setup(yard) # Include the solid scenery the main scene registers.
	for i in Yard.Road.LINKS.size():
		var rect: Rect2 = Yard.Road.LINKS[i]
		var tier: int = Yard.Road.TIERS[i]
		var axis := Vector2.RIGHT if i<2 else Vector2.DOWN
		var reach := rect.size.dot(axis)*.5+1.
		yard.zone = tier-1
		yard.ridge_open = false
		check(not yard.land(rect.get_center()),"Closed crossing %d" % i)
		for mode in 3: # Foot, bike, loader. The loader lives beyond the second gate.
			yard.zone = maxi(mode,mini(tier,3))
			yard.ridge_open = tier==4
			yard.driving = mode!=0
			yard.car_repaired = mode==1
			yard.shovel.repaired = mode==2
			yard.shovel.occupied = mode==2
			for direction in [axis,-axis]:
				var label := "Crossing %d, mode %d toward %s" % [i,mode,direction]
				yard.position = rect.get_center()-direction*reach
				yard.car_position = yard.position if mode==1 else Yard.CAR_HOME
				yard.shovel.at = yard.position if mode==2 else yard.shovel.HOME
				yard.shovel.speed = 0.
				check(travel(yard,rect.get_center()),label+": enter span")
				var restored := Yard.new()
				restored.solids.assign(yard.solids)
				restored.solid_unlocks.assign(yard.solid_unlocks)
				var payload := Save._encode_browser_snapshot(yard)
				check(Save._read_browser_payload(payload,restored)==Save.BrowserRead.OK,label+": save midspan")
				check(restored.position.distance_to(yard.position)<.001,label+": resume at the same spot")
				check(restored.driving==yard.driving and restored.shovel.occupied==yard.shovel.occupied,label+": same vehicle")
				check(travel(restored,rect.get_center()+direction*reach),label+": reach opposite bank")
	world.queue_free()
	await process_frame
	print("Six crossings, both directions, on foot, bike and loader: ", "FAIL" if failed else "PASS")
	quit(int(failed))
