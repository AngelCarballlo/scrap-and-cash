extends "res://tools/test_input.gd"

const DT:=1./60.
const FRONT:=Vector2(-53.,-10.65)
const LOCKER:=Vector2(-53.,-15.06)
const EGRESS:=Vector2(-53.,-13.75)
const PATHS:=[
	[Vector2(-50.85,-10.65),Vector2(-50.85,-13.75),EGRESS],
	[Vector2(-50.85,-10.65),Vector2(-50.85,-17.60),Vector2(-53.,-17.60),LOCKER],
	[Vector2(-55.63,-10.65),Vector2(-57.9,-12.1),Vector2(-57.9,-15.7),Vector2(-53.0,-17.6),LOCKER]
]
const ROAD_START:=Vector2(-50.,-4.)
const ROAD_END:=Vector2(-42.,-13.)

func travel(y:Yard, points:Array) -> void:
	for goal:Vector2 in points:
		for i in 280:
			var before:=y.position
			if before.distance_to(goal)<.075:
				break
			y.walk(((goal-before)/(y.speed()*DT)).limit_length(),DT)

func custom(at:Vector2,mode:int,closed:bool=true) -> Yard:
	var y:=Yard.new()
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.day=6
	y.arms_port_day=2
	y.pump_stage=2
	y.position=at
	y.solids.assign(game.state.solids)
	y.solid_unlocks.assign(game.state.solid_unlocks)
	y.cleared=0 if closed else 1<<1
	y.car_repaired=true
	y.car_position=at if mode==1 else y.CAR_HOME
	y.shovel.at=at if mode==2 else y.Loader.HOME
	y.shovel.repaired=true
	y.shovel.occupied=mode==2
	y.shovel.heading=PI
	y.driving=mode!=0
	return y

func saved_loose_drops() -> void:
	var caster:=custom(Vector2(-54.,-14.75),0)
	var open_drop:=[1,2,-53.,-14.75]
	var west_wall_drop:=[2,2,-54.78,-16.3]
	var open_gate_drop:=[0,1,-53.,-12.]
	var outside:=[0,3,-49.,-14.]
	var receipt:=[open_drop,west_wall_drop,open_gate_drop,outside]
	var data:=caster.snapshot()
	data["ground_drops"]=receipt.duplicate(true)
	var old:=custom(Vector2.ZERO,0)
	check(old.restore(JSON.parse_string(JSON.stringify(data))),"A synthetic pre-store save with cargo on the ground loads")
	check(old.blocked(1) and old.maul==0 and old.bag==caster.bag,"No forced opening, granted tool, or inventory changes")
	var placed:Array=old.snapshot()["ground_drops"]
	check(placed.size()==receipt.size() and placed[3]==outside,
		"Unrelated ground stack stays at its exact old location")
	for i in receipt.size():
		check(Array(placed[i]).slice(0,2)==Array(receipt[i]).slice(0,2),"Each stack preserves material and count at index %d"%i)
	for i in 3:
		check(i in old.nearby_drop_indices(),"Old ground stack %d is reachable from the reparked player without constructing a route"%i)
	var clone:=custom(Vector2.ZERO,0)
	check(clone.restore(JSON.parse_string(JSON.stringify(old.snapshot()))) and clone.snapshot()["ground_drops"]==placed,
		"Reload does not move, merge, or duplicate already rescued stacks")
	check(clone.pickup_drop(0) and clone.pickup_drop(0) and clone.bag[1]==2 and clone.ground_drops.size()==3,
		"Exactly both originals are collectible from the relocated first stack")
	check(clone.ground_drops[0].part==2 and clone.ground_drops[0].count==2,
		"No phantom duplicate of the collected stack")
	var claimed:=custom(Vector2.ZERO,0)
	check(claimed.restore(JSON.parse_string(JSON.stringify(clone.snapshot()))) and claimed.bag[1]==2 and claimed.ground_drops.size()==3,
		"Collected stack stays collected after another reload")
	data["cleared"]=1<<1
	data["x"]=-53.
	data["z"]=-13.75
	var open:=custom(Vector2.ZERO,0)
	check(open.restore(JSON.parse_string(JSON.stringify(data))) and not open.blocked(1),
		"Save with the reja already opened still loads")
	var retained:Array=open.snapshot()["ground_drops"]
	check(retained[0]==open_drop and retained[2]==open_gate_drop and retained[3]==outside,
		"An open cage preserves accessible interior, threshold and unrelated ground positions")
	check(Array(retained[1]).slice(0,2)==Array(west_wall_drop).slice(0,2) and Vector2(retained[1][2],retained[1][3]).distance_to(Vector2(west_wall_drop[2],west_wall_drop[3]))>1.,
		"Fixed wall embedding is corrected even with the reja already open")

	var crowded:=caster.snapshot()
	crowded["ground_drops"]=[]
	for i in Yard.DROP_LIMIT:
		var at:=Vector2(-53.,-14.75)+Vector2.from_angle(i*2.39996)*(.0148*i)
		crowded["ground_drops"].append([i%Yard.PARTS.size(),1+i%4,at.x,at.y])
	var full:=custom(Vector2.ZERO,0)
	check(full.restore(JSON.parse_string(JSON.stringify(crowded))),"Full old ground inventory can load")
	var unique:Dictionary={}
	for i in full.ground_drops.size():
		var loose: Dictionary=full.ground_drops[i]
		var at:Vector2=loose.at
		var legal:=full.land(at,false)
		for j in full.solids.size():
			legal=legal and not (full.solid_active(j) and full.solids[j].has_point(at))
		check(legal and not unique.has(at) and loose.part==crowded["ground_drops"][i][0] and loose.count==crowded["ground_drops"][i][1],
			"Full migration separates every stack on real walkable ground: "+str(at))
		unique[at]=true
		full.position=Vector2(-53.,-8.6)
		travel(full,[at])
		check(full.position.distance_to(at)<.1,"Can walk to every rescued pile: "+str(at))
	check(unique.size()==Yard.DROP_LIMIT,"Full migration keeps every old stack")

func exercise():
	root.size=Vector2i(1056,594)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://wreck-store-%d.json"%Time.get_ticks_usec()
	game.state.field.seed_value=1807
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y:Yard=custom(FRONT,0)
	check(game.world.crates[5].position.distance_to(Vector3(LOCKER.x,.025,LOCKER.y))<.04,"Visible existing reward is inside reserved maintenance store")
	check(game.world.stage.find_child("MagnetStoreWalls",false,false)!=null,"Every new blocking flank must be physically drawn")
	for path in PATHS:
		y=custom(FRONT,0)
		travel(y,path)
		check(y.position.distance_to(LOCKER)>1.65 and y.blocked(1) and y.recover()==-1,"Closed ladder-side detour terminates outside locker: "+str(y.position))
		if path==PATHS[0]:
			check(y.position.x>-51.1,"Exact historic bypass must stop at visible east fence: "+str(y.position))
	y=custom(Vector2(-50.65,-13.75),0)
	y.jump_boots=3
	check(y.start_jump(y.position.direction_to(LOCKER),1.),"Attempt full level-3 aim at locker")
	for i in 45:
		y._advance_jump(DT)
	check(y.position.distance_to(LOCKER)>1.65 and y.recover()==-1,"Jump cannot access closed maintenance locker")
	y=custom(FRONT,0)
	y.maul=1
	check(not y.dismantle_wreck(),"Cannot break gates with wrong maul")
	y.maul=2
	check(y.dismantle_wreck() and not y.dismantle_wreck(),"Maul N2 opens original bit once")
	travel(y,[EGRESS])
	var before:=y.pickup_radius()
	check(y.position.distance_to(EGRESS)<.10 and y.nearby_cache()==5,"Path through physical front now reaches existing cache")
	check(y.recover()==5 and is_equal_approx(y.pickup_radius(),before+.28) and y.recover()==-1,"Exact magnet bonus once")
	var old:=custom(LOCKER,0)
	var restored:=custom(Vector2.ZERO,0)
	check(restored.restore(JSON.parse_string(JSON.stringify(old.snapshot()))),"Version-6 old foot position loads")
	check(restored.position.y>-11.2 and restored.blocked(1) and restored.recover()==-1,"Legacy player retreats to real entrance without freebies")
	var saved:=custom(Vector2.ZERO,0)
	check(saved.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and saved.has_cache(5) and not saved.blocked(1) and saved.recover()==-1,"Open state and magnet persist unchanged")
	for mode in 3:
		var day:=custom(ROAD_START,mode)
		day.zone=1
		travel(day,[Vector2(-48.,-10.),ROAD_END])
		check(day.blocked(1) and day.position.distance_to(ROAD_END)<.15,"Public road remains open without maul in mode %d: %s"%[mode,day.position])
	for mode in [1,2]:
		var parked:=custom(LOCKER,mode)
		var loaded:=custom(Vector2.ZERO,0)
		check(loaded.restore(JSON.parse_string(JSON.stringify(parked.snapshot()))) and loaded.position.y>-11.2 and loaded.driving,"Legacy vehicle is safely placed outside %d"%mode)
		parked.driving=false
		parked.shovel.occupied=false
		parked.position=Vector2(-50.68,-15.06)
		check(not (parked.board_car() if mode==1 else parked.use_loader()),"Boarding cannot jump the fixed flank %d"%mode)
	saved_loose_drops()
	print("Wreck store: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(2)
	quit(1 if failed else 0)
