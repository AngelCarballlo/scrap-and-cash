extends "res://tests/siding_touch.gd"

func enter(id:int):
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(5)
	tap(target("workshop_%d"%id))
	await frames(5)
	check(y.in_siding and y.station==id,"Enter "+str(id))

func push(slot:int):
	var at:=screen(w.siding_room.knobs[slot].global_position)
	check(game._object_at(at)=="siding_%d"%slot,"Tap slot "+str(slot))
	tap(at)
	await settle()
	await frames(14)

func part(key:String) -> Node3D:
	return w.siding_room.assembly.find_child(key,true,false) as Node3D

func quiet(id:int):
	check(w.siding_room.notice==null and w.siding_room.action_labels.is_empty(),"No visible instructional text in "+S.NAMES[id])

func expect_open_and_exit(id:int):
	check(y.station_open(id),"Finish "+S.NAMES[id])
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe exit "+str(id))
	await frames(140)

func exercise():
	await start()
	await enter(S.SALT)
	quiet(S.SALT)
	var shoe:=part("BrakeShoe")
	var gear:=part("DriveGear")
	var shaft:=part("DriveWheel")
	if shoe!=null and gear!=null and shaft!=null:
		var brake_x:float=shoe.position.x
		var loose_x:float=gear.position.x
		await push(2)
		check(y.circuits[S.SALT]==0,"Cannot start braked transmission")
		await push(0)
		check(shoe.position.x<brake_x-.3 and y.circuits[S.SALT]==100,"Shoe pulls off rotor")
		await push(1)
		check(gear.position.x<loose_x-.3 and y.circuits[S.SALT]==110,"Gears visibly mesh")
		await push(2)
		var spin:float=shaft.rotation.z
		await frames(12)
		check(absf(shaft.rotation.z-spin)>.1,"Transmission turns on completion")
		y.reduced=true
		await frames(2)
		spin=shaft.rotation.z
		await frames(12)
		check(is_equal_approx(shaft.rotation.z,spin),"Reduced motion freezes transmission")
		y.reduced=false
	else:
		check(false,"Salinas has a physical brake, movable gear and wheel")
		for slot in [0,1,2]: await push(slot)
	await expect_open_and_exit(S.SALT)
	await enter(S.REED)
	quiet(S.REED)
	var outlet:=part("WaterOutlet")
	var debris:=part("GrateDebris")
	var sluice:=part("WaterSluice")
	var flow:=part("CanalFlow")
	if outlet!=null and debris!=null and sluice!=null and flow!=null:
		var outlet_height:float=outlet.position.y
		var sluice_height:float=sluice.position.y
		check(debris.visible and not flow.visible,"Clog and still water initially visible")
		await push(0)
		check(y.circuits[S.REED]==0 and debris.visible,"Grate blocked until downstream opens")
		await push(2)
		check(outlet.position.y>outlet_height+.4 and not flow.visible,"Outlet lifts but water stays blocked")
		await push(0)
		check(not debris.visible and not flow.visible,"Clearing debris does not bypass sluice")
		var cue:=part("NextControl1")
		var entry_head:=screen(S.ORIGIN+Vector3(S.ENTRY.x,1.43,S.ENTRY.y))
		check(cue!=null and cue.visible and screen(cue.global_position).y<entry_head.y-25.,
			"Central sluice cue must clear the robot at the entrance")
		await push(1)
		check(sluice.position.y>sluice_height+.4 and flow.visible,"Sluice lifts and the stream becomes visible")
		y.reduced=true
		await frames(2)
		var stripe:Vector3=flow.get_child(0).position
		await frames(12)
		check(flow.visible and flow.get_child(0).position.is_equal_approx(stripe),"Reduced motion keeps a static stream")
		y.reduced=false
	else:
		check(false,"Acequia has physical outlet, removable debris, sluice and stream")
		for slot in [2,0,1]: await push(slot)
	await expect_open_and_exit(S.REED)
	game.queue_free()
	await frames(2)
	print("Southern workshop cues ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
