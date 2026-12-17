extends "res://tools/test_input.gd"

const Pump = preload("res://scripts/pump_station.gd")
const Route = preload("res://scripts/route.gd")
const DT := 1./60.

func walk_to(y:Yard,target:Vector2):
	var route := Route.new()
	route.plan(y,target)
	for i in 420:
		if route.path.is_empty() or not y.in_pump:
			break
		y.walk_inside(route.steer(y,DT),DT)
	check(y.room_position.distance_to(target)<.18,"Room route to "+str(target)+" ended at "+str(y.room_position))

func reload_at_threshold(y:Yard,stage:int):
	var copy := Yard.new()
	var data := y.snapshot()
	check(data.cabin.is_empty(),"Pump is not the cabin")
	check(copy.restore(JSON.parse_string(JSON.stringify(data))),"Restore stage %d"%stage)
	check(not copy.indoors and not copy.in_pump and copy.pump_stage==stage and copy.position.is_equal_approx(y.position),"Exterior return and progress only")
	check(copy.bag==y.bag and copy.cash==y.cash and copy.salvage==y.salvage and copy.cleared==y.cleared,"No duplicated rewards")

func lane(y:Yard,mode:int,a:Vector2,b:Vector2) -> int:
	y.position = a
	y.driving = mode!=0
	y.car_repaired = true
	y.car_position = a if mode==1 else y.CAR_HOME
	y.shovel.occupied = mode==2
	y.shovel.at = a if mode==2 else y.Loader.HOME
	y.shovel.repaired = true
	y.shovel.cargo[1] = 24
	y.shovel.speed = 0.
	y.shovel.charge = 100.
	var dir := a.direction_to(b)
	y.shovel.heading = atan2(dir.x,dir.y)
	y.car_heading = y.shovel.heading
	for i in 200:
		y.walk(dir,DT)
		if dir.dot(b-y.position)<=0.:
			return i+1
	return -1

func traction(y:Yard):
	for mode in 3:
		y.cleared = 0
		for stage in [0,1,2]:
			y.pump_stage = stage
			for pair in [[Vector2(-48.63,-8.1),Vector2(-42.5,-8.1)],[Vector2(-42.6,-2.8),Vector2(-42.6,-8.1)]]:
				y.cleared = 1
				var ticks := lane(y,mode,pair[0],pair[1])
				check((ticks>0)==(stage==2),"Flood gate %d, stage %d"%[mode,stage])
				check(Pump.lane(y.position)==(stage==2),"No steps into floodwater")
			if stage==2:
				check(y.near_freight()==(-1 if mode==1 else 0),"T-01 reach")
	y.driving = false
	y.shovel.occupied = false
	y.car_position = y.CAR_HOME
	y.shovel.at = y.Loader.HOME
	y.energy = 50
	y.jump_boots = 1
	y.pump_stage = 0
	y.position = Vector2(-46,-9.3)
	check(y.start_jump(Vector2.DOWN,1.),"Jump towards flooded lane")
	y._advance_jump(1.)
	check(y.position.y < -9.,"No jumping through the flood")
	var route := Route.new()
	route.plan(y,Pump.RETURN)
	check(not route.path.is_empty() and route.path[-1].distance_to(Pump.RETURN)<.3,"Dry route to pump")
	for point in route.path:
		check(not Pump.lane(point),"No route through the water")
	y.position = Vector2(-46,-8.1)
	var old := y.snapshot()
	var copy := Yard.new()
	check(copy.restore(old) and not Pump.lane(copy.position) and copy.position.distance_to(y.position)<3. and copy.bag==y.bag,"Dry legacy landing")
	y.pump_stage = 2
	check(copy.restore(y.snapshot()) and copy.position.is_equal_approx(y.position),"Drained saves stay in place")
	check(y.in_mud(Vector2(-40,-7)) and y.in_mud(Vector2(-46,-4)) and not y.in_mud(Vector2(-42.6,-4)),"Mud remains outside both arms")

func safe_exit(y:Yard):
	var route := Route.new()
	var street:Vector2 = Yard.Arch.PORTS[1][1]
	route.plan(y,street)
	for i in 550:
		if route.path.is_empty():
			break
		y.walk(route.steer(y,DT),DT)
	check(y.position.distance_to(street)<.2,"Unobstructed return to harbour, reached "+str(y.position))

func scatter(y:Yard):
	for value in [48732,953,437,1048575,11705,62137]:
		var district := Yard.new()
		district.solids.assign(y.solids)
		district.solid_unlocks.assign(y.solid_unlocks)
		district.field.seed_value = value
		district.field.build(district)
		for i in district.sites.size():
			if district.sites[i].zone==1:
				for p in district.field.points[i]:
					check(not Pump.reserved(p),"Blocked exit or landing pad: "+str(p))
				district.stock[i] -= 1
		var legacy := district.snapshot()
		legacy.erase("pump_stage")
		var copy := Yard.new()
		copy.solids.assign(y.solids)
		copy.solid_unlocks.assign(y.solid_unlocks)
		check(copy.restore(JSON.parse_string(JSON.stringify(legacy))),"Pre-pump partially collected save")
		copy.field.build(copy)
		check(copy.field.points==district.field.points and copy.field.masks==district.field.masks,"Slot coordinates and depleted masks remain stable")

func exercise():
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.state.field.seed_value = 48732
	game.save_path = "user://pump-physics-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	var y:Yard = game.state
	scatter(y)
	y.position = Pump.RETURN
	check(not y.enter_pump(),"District not open")
	y.intro_step = Yard.Intro.DONE
	y.zone = 1
	y.day = 4
	y.energy = 0
	y.bag[0] = y.capacity()
	var old := y.snapshot()
	old.erase("pump_stage")
	check(y.restore(old) and y.pump_stage==0,"Legacy default")
	check(y.enter_pump() and y.position==Pump.RETURN,"Entrance at zero energy with full backpack")
	reload_at_threshold(y,0)
	walk_to(y,Pump.WEST)
	check(not y.at_bed() and not y.close_shift(true) and not y.operate_pump("pump_wheel"),"Wheel disengaged; no bed")
	walk_to(y,Pump.EAST)
	check(y.operate_pump("pump_rake") and not y.operate_pump("pump_rake"),"Lift only once")
	reload_at_threshold(y,1)
	y.leave_pump()
	check(y.enter_pump() and y.pump_stage==1,"Basket stays raised")
	walk_to(y,Pump.WEST)
	for i in 3:
		check(y.operate_pump("pump_wheel"),"Detent "+str(i))
		reload_at_threshold(y,2 if i==2 else 1)
	check(not y.operate_pump("pump_wheel") and y.freight.open_mask==0 and y.bag[0]==y.capacity(),"Permanent latch without loot or freight")
	y.day_clock = Yard.DAY_LIMIT-.01
	y.tick(DT)
	check(not y.indoors and not y.in_pump and y.phase=="night" and y.passive_watch and y.position==Pump.RETURN,"Automatic passive shift at safe landing")
	for i in 800:
		if y.phase=="day":
			break
		y.tick(.2)
	check(y.phase=="day" and y.position==Pump.RETURN and y.pump_stage==2,"Dawn at station")
	y.zone = 2
	y.bag.fill(0)
	y.freight.open_mask = 1
	y.freight.dispatch(0,2,20)
	for mode in [1,2]:
		y.car_repaired = mode==1
		y.shovel.repaired = mode==2
		y.car_position = Pump.RETURN if mode==1 else y.CAR_HOME
		y.shovel.at = Pump.RETURN if mode==2 else y.Loader.HOME
		y.position = Vector2(-58.5,4.2)
		game._use_pump("pump_door")
		for i in 250:
			if game.route.path.is_empty():
				break
			y.walk(game.route.steer(y,DT),DT)
		check(y.near(Pump.DOOR) and not y.indoors,"Walk up to the hatch around the parked vehicle: "+str(y.position))
		check(y.enter_pump(),"Parked vehicle entry")
		y.tick(.25)
		reload_at_threshold(y,2)
		y.leave_pump()
		check(y.land(y.position) and not y.parked_bounds().any(func(b):return b.has_point(y.position)),"Parked vehicle return")
		safe_exit(y)
	check(y.freight.jobs.size()==1 and y.freight.jobs[0].remaining==7.5,"Dispatch continues inside")
	y.boots = 1
	traction(y)
	game.queue_free()
	await frames(2)
	print("Pump station ", "FAIL" if failed else "PASS")
	quit(int(failed))
