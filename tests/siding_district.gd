extends "res://tests/siding_touch.gd"

const SOLUTIONS := [[0,1,2,0],[],[0,2,0,2,1],
	[0,0,0,1,2],[],[0,0,1,2,2],[0,1,2],[2,0,1]]

func follow(to:Vector2):
	var route:=Route.new()
	route.plan(y,to)
	for i in 900:
		if route.path.is_empty() or y.position.distance_to(to)<.23:
			break
		y.walk(route.steer(y,.05),.05)

func exercise():
	await start()
	y.energy=100
	for id in S.DOORS.size():
		var chest:int=S.CACHES[id]
		var point:Vector2=Yard.COAST.CACHES[chest][0]
		y.position=point
		check(not y.land(point) and y.recover()==-1,"Sealed "+str(id))
		y.position=Yard.Arch.PORTS[[2,3,4,6,7,8,9,10][id]][1]
		follow(S.DOORS[id]+Vector2.DOWN*.48)
		check(y.enter_siding(id),"Route to door %d at %s"%[id,y.position])
		if not y.in_siding:
			continue
		var initial:=y.energy
		check(not y.operate_station(-1),"Invalid control")
		if id==S.LOFT:
			y.room_position=S.LOFT_HOOK
			check(y.operate_station(0),"Engage the loft hook")
			y.walk_inside(Vector2.RIGHT,.52)
			check(S.digit(y.circuits[id],1)==1 and not y.station_open(id),"Partial pull")
			var copy:=Yard.new()
			check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and copy.circuits==y.circuits and not copy.indoors,"Partial loft restore")
			y.leave_siding()
			check(y.enter_siding(id),"Re-enter loft")
			y.room_position=S.LOFT_HOOK
			y.walk_inside(Vector2.RIGHT,1.30)
		if id==S.LIGHT:
			y.room_position=Vector2(.65,2.75)
			check(not y.operate_station(1),"Optics no longer has a control socket")
			y.walk_inside(Vector2.UP,.14)
			check(not y.station_open(id),"Parallel path leaves optics closed")
			y.room_position=Vector2(0.,2.75)
			y.walk_inside(Vector2.UP,.14)
		for i in SOLUTIONS[id].size():
			var slot:int=SOLUTIONS[id][i]
			y.room_position=S.controls(id)[slot]
			check(y.operate_station(slot),"Station %d step %d code %d"%[id,i,y.circuits[id]])
			if i==0:
				var copy:=Yard.new()
				check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and copy.circuits==y.circuits and not copy.indoors,"Partial restore "+str(id))
				y.leave_siding()
				check(y.enter_siding(id),"Re-enter")
		check(y.station_open(id) and not y.operate_station(1) and y.energy==initial,"Latched once without energy")
		var legacy:=y.snapshot()
		legacy.installations.version=1
		var loaded:=Yard.new()
		check(loaded.restore(legacy) and loaded.station_open(id),"Legacy completion "+str(id))
		y.leave_siding()
		check(y.land(point),"Bay opens "+str(id))
		follow(point)
		check(y.recover()==chest and y.recover()==-1,"Reach reward %d at %s"%[id,y.position])
		var saved:=Yard.new()
		check(saved.restore(y.snapshot()) and saved.station_open(id) and saved.has_cache(chest),"Permanent reward "+str(id))
	game.queue_free()
	await frames(2)
	print("Industrial routes and progress ","FAIL" if failed else "PASS")
	quit(int(failed))
