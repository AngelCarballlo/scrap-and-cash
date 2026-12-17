extends "res://tests/siding_touch.gd"

const DRIVE := Vector2(-3.74,2.18)
const FURNACE := Vector2(3.74,2.18)

func walk_to(at:Vector2):
	var point:=screen(S.ORIGIN+Vector3(at.x,0.,at.y))
	check(game.get_global_rect().has_point(point) and game._object_at(point)=="","Ore gallery floor is a clear touch destination: "+str(at))
	tap(point)
	await settle()
	check(y.room_position.distance_to(at)<.27,"Can reach the ore gallery at "+str(at)+" by walking")

func guard_bounds(name:String) -> AABB:
	var guard:=w.siding_room.assembly.get_node_or_null(name) as MeshInstance3D
	check(guard!=null and guard.mesh!=null,"The walk boundary has a solid visible rail: "+name)
	return AABB() if guard==null or guard.mesh==null else guard.transform*guard.get_aabb()

func push(delta:Vector2):
	var at:Vector2=y.room_position
	var start:=screen(S.ORIGIN+Vector3(at.x,0.,at.y+.38))
	check(game._object_at(start)=="","The held gesture begins on neutral gallery floor")
	touch(start,9,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=9
	drag.position=start+delta
	drag.relative=delta
	root.push_input(drag,true)
	check(game.movement.y< -.5,"The held gesture resolves to rearward movement")
	await frames(72)
	touch(start+delta,9,false)
	await frames(3)

func verify_rear_guard(name:String):
	var edge:=guard_bounds(name)
	if not edge.has_volume():
		return
	var x:=edge.get_center().x
	check(absf(edge.end.z-S.room_floor(S.ORE).position.y)<.015 and edge.size.y>.55,"Rear rail visibly ends at the physical stop")
	await walk_to(Vector2(x,edge.end.z+.72))
	var beyond:=screen(S.ORIGIN+Vector3(x,0.,edge.position.z-.22))
	tap(beyond)
	await settle()
	check(absf(y.room_position.x-x)<.25 and absf(y.room_position.y-edge.end.z)<.25,"Tap behind the guard stops at the actual gallery edge")
	await walk_to(Vector2(x,edge.end.z+.72))
	await push(Vector2(0,-95))
	check(absf(y.room_position.x-x)<.25 and absf(y.room_position.y-edge.end.z)<.065,"Held drag hits the rear guard without tunnelling: "+str(y.room_position)+" vs "+str(edge.end.z))

func ore_control(slot:int):
	var at:=screen(w.siding_room.knobs[slot].global_position)
	check(game._object_at(at)=="siding_%d"%slot,"Ore control is visible and tappable: %d"%slot)
	tap(at)
	await settle()

func exercise():
	await start()
	y.position=S.DOORS[S.ORE]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.ORE))
	await frames(4)
	check(y.in_siding and y.station==S.ORE and absf(y.room_position.x)<.2,"Enter through the central mill hatch")
	if not y.in_siding:
		quit(1)
		return

	for landmark in [Vector3(-4.37,2.4,-3.69),Vector3(0,3.10,-3.50),Vector3(3.07,3.10,-1.96)]:
		var pixel:=screen(S.ORIGIN+landmark)
		check(pixel.x>7. and pixel.x<w.size.x-7. and pixel.y>65. and pixel.y<w.size.y-50.,"Each bay silhouette fits below the HUD: "+str(pixel))
	var exit_target:=screen(S.ORIGIN+Vector3(0,.1,4.4))
	check(exit_target.y<w.size.y-55.,"The shutter remains above the bottom screen edge")
	check(S.room_obstacles(S.ORE).size()>=4,"Physical walls split the mill into three bays")
	var blocked:=S.walk(S.ORE,Vector2(0.,3.37),Vector2(-3.5,0.))
	check(blocked.x> -1.61,"A large held step cannot tunnel through the drive partition")
	for index in 4:
		var rear:=guard_bounds("OreRearGuard%d"%index)
		check(absf(rear.end.z-S.room_floor(S.ORE).position.y)<.015,"All four rear rails meet the same physical stop")
	for index in 2:
		var front:=guard_bounds("OreFrontGuard%d"%index)
		check(absf(front.position.z-S.room_floor(S.ORE).end.y)<.015,"Front rail begins at the physical edge, leaving the shutter gap")
		if front.has_volume():
			var x:=front.get_center().x
			var pressed:=S.walk(S.ORE,Vector2(x,front.position.z-.44),Vector2(0.,2.8))
			check(absf(pressed.y-front.position.z)<.015,"A long forward push ends at the visible front rail")
	await verify_rear_guard("OreRearGuard0")
	await verify_rear_guard("OreRearGuard3")
	await walk_to(DRIVE)
	await ore_control(0)

	var partial:=Yard.new()
	check(partial.restore(y.snapshot()) and partial.circuits[S.ORE]==100 and not partial.indoors,"Partial adjustment is retained when loaded outside")
	await walk_to(FURNACE)
	await ore_control(2)
	await ore_control(2)
	await ore_control(0)
	check(y.circuits[S.ORE]==202 and not y.station_open(S.ORE),"Both real station controls align before the clutch")
	await ore_control(1)
	check(y.station_open(S.ORE),"Clutch opens the original route after alignment")
	var complete:=Yard.new()
	check(complete.restore(y.snapshot()) and complete.station_open(S.ORE) and not complete.indoors,"Completed mill is retained when loaded outside")
	check(not w.siding_room.notice.visible and w.siding_room.action_labels.is_empty(),"Ore layout does not introduce instructional labels")
	y.reduced=true
	await frames(4)
	check(y.station_open(S.ORE),"Reduced motion does not hide the unlocked state")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[S.ORE])<.6,"Safe return to the original center shutter")
	game.queue_free()
	await frames(2)
	print("Ore mill room traversal ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
