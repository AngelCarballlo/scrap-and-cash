extends "res://tools/test_input.gd"

const Route := preload("res://scripts/route.gd")
const CELL := Vector2(-38.27,-8.88)
const STARTS := [
	Vector2(-38.27,-2.55),Vector2(-42.45,-3.18),Vector2(-43.1,-7.42),Vector2(-42.08,-11.25),
	Vector2(-38.27,-12.52),Vector2(-33.85,-10.65),Vector2(-33.86,-7.73),Vector2(-34.1,-3.30)]
const DT := 1./60.
var service_pump_stage := 0

func drained_pump_fixture() -> int:
	var pump := Yard.new()
	pump.zone = 1
	pump.day = 6
	pump.arms_port_day = 2
	pump.position = Yard.Pump.DOOR
	if not pump.enter_pump():
		check(false, "The real pumping-station entrance opens before the bay tests")
		return 0
	# Standing at each control is fixture setup; the game owns each transition.
	pump.room_position = Yard.Pump.EAST
	check(pump.operate_pump("pump_rake") and pump.pump_stage == 1, "The first pump control alone does not drain the lane")
	pump.room_position = Yard.Pump.WEST
	for _notch in 3:
		check(pump.operate_pump("pump_wheel"), "Turn the real pump wheel one notch")
	pump.room_position = Yard.Pump.EXIT
	check(pump.operate_pump("pump_exit") and not pump.indoors and not pump.in_pump and pump.pump_stage == 2, "Pump the service road dry before testing maul access")
	return pump.pump_stage

func yard(at: Vector2,mode: int,mask: int,pump_stage_override := -1) -> Yard:
	var y := Yard.new()
	y.solids.assign(game.state.solids)
	y.solid_unlocks.assign(game.state.solid_unlocks)
	y.zone=2
	y.pump_stage = service_pump_stage if pump_stage_override < 0 else pump_stage_override
	y.day=6
	y.arms_port_day=2
	y.tool=2
	y.maul=0
	y.position=at
	y.jump_boots=3
	y.driving=mode!=0
	y.car_repaired=true
	y.car_position=at if mode==1 else y.CAR_HOME
	y.shovel.occupied=mode==2
	y.shovel.repaired=true
	y.shovel.at=at if mode==2 else y.Loader.HOME
	y.shovel.heading=atan2((CELL-at).x,(CELL-at).y)
	y.shovel.charge=20.
	y.cleared=mask
	return y

func drive_direct(y: Yard,goal: Vector2,n: int) -> void:
	for frame in n:
		if y.position.distance_to(goal)<.10:
			break
		y.walk(y.position.direction_to(goal),DT)

func route_to(y: Yard,goal: Vector2) -> float:
	var route := Route.new()
	route.plan(y,goal)
	var walked := 0.
	for frame in 720:
		if route.path.is_empty():
			break
		var p := y.position
		y.walk(route.steer(y,DT),DT)
		walked+=p.distance_to(y.position)
	return walked

func bay_vehicle_transfers(mode: int) -> void:
	var flank := Vector2(-41.17,-8.88)
	# Drive up to the public side in the old bike and loader placements.
	var pickup := Vector2(-42.48,-4.5)
	var mounted := yard(pickup+Vector2.UP*.8,mode,0)
	mounted.driving=false
	mounted.shovel.occupied=false
	mounted.position=pickup
	check(mounted.board_car() if mode==1 else mounted.use_loader(),"Board from the legal side of parked vehicle")
	drive_direct(mounted,Vector2(-42.48,-8.88),150)
	drive_direct(mounted,Vector2(-39.98,-8.88),150)
	check(mounted.position.distance_to(flank)<.16,"Reach physical flank without intervention")
	check(mounted.exit_car() and mounted.position.x<-40.75 and not Yard.Wrecks.CHARGING_BAY.has_point(mounted.position),"Dismount outside without crossing the solid")
	for opened in [0,1]:
		var inner := yard(Vector2(-39.30,-8.88),mode,opened)
		inner.driving=false
		inner.shovel.occupied=false
		inner.position=Vector2(-41.06,-8.88)
		check(not (inner.board_car() if mode==1 else inner.use_loader()),"Boarding cannot jump the fixed flank in either state")
		if opened==1:
			var across := yard(Vector2(-38.27,-7.86),mode,1)
			check(across.exit_car() and across.position.distance_to(Vector2(-38.27,-7.86))<2.5,"Safe dismount inside the open bay")
			check(across.board_car() if mode==1 else across.use_loader(),"Safe reboard inside the bay")
			drive_direct(across,Vector2(-38.27,-3.3),150)
			check(across.position.y>-3.6 and across.exit_car(),"Open entrance gives both vehicles a valid exit")
	# Older saves at these poses were on the far edge of the T-01 track.
	# Each now intersects one vehicle collision by inches, not its visible mesh.
	for legacy_at in [Vector2(-41.11,-8.88),Vector2(-38.27,-4.60)]:
		var old := yard(legacy_at,mode,0)
		old.shovel.charge=0.
		old.shovel.used_cells=2
		old.shovel.cargo[1]=7
		var loaded := Yard.new()
		loaded.solids.assign(game.state.solids)
		loaded.solid_unlocks.assign(game.state.solid_unlocks)
		check(loaded.restore(JSON.parse_string(JSON.stringify(old.snapshot()))),"Read legacy parked at outer collision")
		check(loaded.position.y>-4.0 and loaded.shovel.charge==0. and loaded.shovel.used_cells==2 and loaded.shovel.cargo[1]==7,"Repark old collision poses without giving charge")
		check(loaded.exit_car(),"Old edge save has a legal exit")
	# A current save pressed against, not inside, the pipe must survive in place.
	var parked := yard(flank,mode,0)
	var same := Yard.new()
	check(same.restore(JSON.parse_string(JSON.stringify(parked.snapshot()))) and same.position.is_equal_approx(flank),"A valid current parking pose is not migrated")

func exercise():
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://maul-bay-%d.json"%Time.get_ticks_usec()
	game.state.field.seed_value=48732
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	service_pump_stage = drained_pump_fixture()
	if failed:
		game.queue_free()
		await frames(2)
		quit(1)
		return
	check(Yard.Loader.CELLS[1].distance_to(CELL)<.06,"Reuse real Vertedero battery in the enclosed bay")
	for mode in 3:
		for i in STARTS.size():
			var source: Vector2 = STARTS[i]
			var y := yard(source,mode,0)
			check(y.land(source),"Approach starts on land")
			for solid in y.solids:
				check(not solid.grow(.42 if mode>0 else 0.).has_point(source),"Approach is not teleported into a solid")
			drive_direct(y,CELL,210)
			var blocked_direct := y.position.distance_to(CELL)
			check(blocked_direct>1.55 and y.shovel.used_cells==0,"Closed direct path: %d from %d at %s"%[mode,i,y.position])
			if mode==0:
				check(y.start_jump(y.position.direction_to(CELL),1.),"Charged jump begins")
				for frame in 40:
					y._advance_jump(DT)
				check(y.position.distance_to(CELL)>1.55,"Maximum jump cannot enter from %d"%i)
			y=yard(source,mode,0)
			var closed_distance := route_to(y,CELL)
			check(y.position.distance_to(CELL)>1.55 and y.shovel.used_cells==0,"Closed navigation path: %d from %d at %s"%[mode,i,y.position])
			y=yard(source,mode,1)
			var opened := route_to(y,CELL)
			check(y.position.distance_to(CELL)<.39,"Open navigation must reach from %d mode %d, at %s"%[i,mode,y.position])
			if mode==2:
				check(y.shovel.used_cells==2 and y.shovel.charge>50.,"Exactly the one existing +40 battery")
			print("Bay mode ",mode," from ",i," stopped ",snappedf(blocked_direct,.01)," m away; partial ",snappedf(closed_distance,.01)," m, open ",snappedf(opened,.01)," m.")
	for mode in 3:
		var start := Vector2(-42.6,.02)
		var at := Vector2(-42.5,-8.1)
		var zone := 2 if mode==2 else 1
		check(Yard.Pump.lane(at) and Yard.Road.open(at,zone),"T-01 test target is an ordinary road point within the floodable lane")
		for stage in [0,1]:
			for gate in [0,1]:
				var wet := yard(start,mode,gate,stage)
				wet.zone=zone
				check(wet.land(start,false) and not wet.land(at,false),"Until the pump completes, flooded T-01 blocks this target independently of the bay gate")
				drive_direct(wet,at,240)
				check(wet.position.distance_to(at)>.50 and wet.land(wet.position,false),"Foot or vehicle stops on dry terrain before the flooded service road")
		var y := yard(start,mode,0)
		y.zone=zone
		drive_direct(y,at,240)
		check(y.position.distance_to(at)<.16 and y.near_freight()==(-1 if mode==1 else 0),"After pumping, the ordinary service approach is open without a maul")
		var dry_pass := y.position
		y=yard(start,mode,1)
		y.zone=zone
		drive_direct(y,at,240)
		check(y.position.is_equal_approx(dry_pass),"Breaking the gate does not move or replace ordinary T-01 access")
	# A mobile loader or an old save already inside may never deadlock or
	# silently get a second battery. Normal expedition unlocks stay the same.
	var legacy := yard(CELL,2,0)
	legacy.shovel.charge=0.
	legacy.shovel.cargo[1]=7
	legacy.shovel.used_cells=2
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(legacy.snapshot()))),"Read legacy parked in new footprint")
	check(restored.position.y>-5 and restored.shovel.at==restored.position and restored.shovel.charge==0. and restored.shovel.used_cells==2 and restored.shovel.cargo[1]==7,"Repark closed legacy bay safely, without free energy or loss")
	check(restored.exit_car(),"Can always step out without a maul")
	for mode in [1,2]:
		bay_vehicle_transfers(mode)
	var open := yard(CELL,2,1)
	open.shovel.travel_power(open,0.)
	check(open.shovel.charge==60. and open.shovel.used_cells==2,"Exactly +40")
	var saved := Yard.new()
	check(saved.restore(JSON.parse_string(JSON.stringify(open.snapshot()))),"Read charge and opened bit")
	saved.shovel.travel_power(saved,0.)
	check(saved.shovel.charge==60. and saved.shovel.used_cells==2 and not saved.blocked(0),"Not awarded again when loading")
	game.queue_free()
	await frames(2)
	print("Maul bay: ","FAIL" if failed else "PASS")
	quit(int(failed))
