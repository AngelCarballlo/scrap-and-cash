extends "res://tools/test_input.gd"

const Save := preload("res://scripts/local_save.gd")
const DT:=1./60.
const EPS:=.00016
var y:Yard

func settings(yr:Yard):
	yr.zone=3
	yr.day=5
	yr.mass_total=475
	yr.tool=3
	yr.pack=3
	yr.central_awake=true
	yr.intro_step=Yard.Intro.DONE
	yr.ridge_open=true
	yr.digger.repaired=true
	yr.energy=95
	yr.cash=1642

func fresh(path:String):
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path=path
	y=game.state
	y.field.seed_value=161226
	root.add_child(game)
	game.set_process(false)
	await frames(2)

func dispose_game():
	game.queue_free()
	await frames(2)

func set_vehicle(at:Vector2,heading:=0.):
	y.digger.occupied=true
	y.driving=true
	y.digger.velocity=Vector2.ZERO
	y.digger.heading=heading
	y.digger.at=at
	y.position=at

func hits(at:Vector2,grow:float) -> Array[int]:
	var found:Array[int]=[]
	for i in y.solids.size():
		if y.solid_active(i) and y.solids[i].grow(grow-EPS).has_point(at):
			found.append(i)
	return found

func motion(name_:String,goal:Vector2,close_to:=.68):
	game.route.plan(y,goal)
	var outside:=0
	for p in game.route.path:
		if not Yard.Recovery.QUARRY.grow(.001).has_point(p) or Yard.Road.region(p)!=4:
			outside+=1
	var invalid:=0
	var n:=0
	var distance:=0.
	var footprint:=PackedVector2Array()
	for k in 820:
		if game.route.path.is_empty():
			break
		var prev:=y.position
		y.walk(game.route.steer(y,DT),DT)
		footprint.append(y.position)
		distance+=prev.distance_to(y.position)
		n+=1
		if not hits(y.position,.42).is_empty() or not Yard.Recovery.QUARRY.grow(.001).has_point(y.position):
			invalid+=1
	print("RUTA ",name_," goal=",goal," at=",y.position," n=",n," distance=",distance,
		" hash=",hash(footprint)," outside=",outside," hits=",invalid)
	check(n>0 and invalid==0 and outside==0 and y.position.distance_to(goal)<close_to,name_)

func obstruction_table():
	for test: Array in [
		[Vector2(28.5,-52.7),Vector2(1.,1.),"laminadora oblicua"],
		[Vector2(32.,-61.),Vector2.UP,"S2"],
		[Vector2(37.8,-56.8),Vector2(.83,-.55),"rampa y estratos este"],
		[Vector2(12.,-47.),Vector2.DOWN,"borde sur"],
		[Vector2(35.8,-67.4),Vector2.UP,"borde norte"],
		[Vector2(6.15,-54.),Vector2.LEFT,"borde oeste"],
		[Vector2(59.8,-53.1),Vector2.RIGHT,"borde este"],
		[Vector2(54.4,-48.7),Vector2(.6,.8),"curva de costa"],
	]:
		set_vehicle(test[0],atan2(test[1].x,test[1].y))
		var invalid:=0
		for n in 24:
			y.walk(test[1],.125 if n%2==0 else DT)
			invalid += int(not hits(y.position,.42).is_empty()
				or not Yard.Recovery.QUARRY.grow(.001).has_point(y.position) or Yard.Road.region(y.position)!=4)
		print("MUESTREO ",test[2]," inicio=",test[0]," final=",y.position," invalid=",invalid)
		check(invalid==0,"Driving sweep: "+test[2])

func legacy_edge(boundary: float,direction: Vector2):
	# A saved centre just inside the swept chassis margin is not a legal
	# stop. _walk_axis permits an already embedded actor to leave a solid.
	var path := "user://cantera-edge-%d.json"%Time.get_ticks_usec()
	var sample := Yard.new()
	settings(sample)
	sample.field.seed_value = 161226
	sample.digger.at = Vector2(30.,boundary)+direction*.00004
	sample.position = sample.digger.at
	sample.digger.occupied = true
	sample.driving = true
	check(Save.write(path,sample),"Write a centre one hair inside the rolling mill")
	await fresh(path)
	var rescued := y.position
	var crossed := 0
	for i in 120:
		y.walk(direction,DT)
		crossed += int(not hits(y.position,0.).is_empty())
	print("EDGE before=",sample.position," recovered=",rescued," stop=",y.position," crossed=",crossed)
	check((rescued.y-boundary)*direction.y<0. and crossed==0,"Slight penetration must not bypass a whole solid")
	check(y.position.y==boundary and y.position==y.digger.at,"Stop exactly at the swept edge")
	y.rescue_legacy_digger()
	check(y.position.y==boundary,"Exact edge must not trigger a second rescue")
	await dispose_game()

func valid_save():
	var path:="user://cantera-v04-legal-%d.json"%Time.get_ticks_usec()
	var sample:=Yard.new()
	settings(sample)
	sample.field.seed_value=161226
	sample.digger.at=Vector2(30.,-52.15)
	sample.position=sample.digger.at
	sample.digger.occupied=true
	sample.driving=true
	check(Save.write(path,sample),"Save legal scrape on the sweep stop")
	await fresh(path)
	check(y.digger.at==sample.digger.at and y.position==sample.position,"A legal stop on the exact edge is not migrated")
	check(y.digger.use(y) and not y.driving and y.land(y.position,false),"Dismount at wall without jumping through it")
	await dispose_game()

func legacy(name_:String,at:Vector2,occupied:bool,job:bool):
	var sample:=Yard.new()
	settings(sample)
	sample.field.seed_value=161226
	sample.warehouse[1]=2
	sample.bag[0]=1
	sample.digger.at=at
	sample.digger.heading=.51
	sample.digger.turret=-.71
	sample.digger.occupied=occupied
	sample.driving=occupied
	sample.position=at if occupied else Vector2(36.1,-63.2)
	sample.digger.cargo=1
	sample.digger.extracted=1
	if job:
		sample.digger.target=1
		sample.digger.remaining=1.31
	var path:="user://cantera-v04-%s-%d.json"%[name_,Time.get_ticks_usec()]
	check(Save.write(path,sample),"Write legacy fixture "+name_)
	var probe:=Yard.new()
	check(Save.read(path,probe) and probe.digger.at.is_equal_approx(at),"The old payload is accepted before scene collision "+name_)
	await fresh(path)
	print("LEGACY ",name_," original=",at," pose=",y.digger.at," actor=",y.position," blocked=",hits(y.digger.at,.42),
		" cargo=",y.digger.cargo," extracted=",y.digger.extracted," target=",y.digger.target," progress=",y.digger.remaining)
	check(y.digger.repaired and y.digger.occupied==occupied and y.driving==occupied,"Do not reset machine or seat "+name_)
	check(y.cash==1642 and y.bag[0]==1 and y.warehouse[1]==2 and y.digger.cargo==1 and y.digger.extracted==1,"Keep economy/source state "+name_)
	check(is_equal_approx(y.digger.heading,.51) and is_equal_approx(y.digger.turret,-.71),"Keep orientation "+name_)
	check(hits(y.digger.at,.42).is_empty() and Yard.Road.region(y.digger.at)==4 and Yard.Recovery.QUARRY.grow(.001).has_point(y.digger.at),
		"Restored machine must be on free legal ground "+name_)
	check(y.position.is_equal_approx(y.digger.at if occupied else sample.position),"Move only occupied actor "+name_)
	check(y.digger.at.distance_to(at)<5. && y.digger.at.distance_to(at)>.01,"Local legacy rescue, no reset to spawn "+name_)
	if job:
		check(y.digger.target==1 and is_equal_approx(y.digger.remaining,1.31),"Preserve active extraction progress")
		check(not y.digger.use(y),"Cannot dismount during extraction")
		for n in 110:
			y.walk(Vector2.ZERO,DT)
		check(y.digger.cargo==2 and y.digger.extracted==3 and y.digger.target==-1,"Restored job yields exactly one deposit")
	if occupied:
		check(y.digger.use(y) and not y.digger.occupied and not y.driving,"Can get out after legacy recovery "+name_)
		check(hits(y.position,0.).is_empty() and y.land(y.position,false),"Get out onto real dry ground "+name_)
	var saved:=Yard.new()
	check(Save.write(path,y) and Save.read(path,saved) and saved.digger.extracted==y.digger.extracted
		and saved.digger.cargo==y.digger.cargo,"Save again retains V04 state "+name_)
	await dispose_game()

func exercise():
	seed(622564)
	await fresh("user://cantera-v04-empty-%d.json"%Time.get_ticks_usec())
	settings(y)
	for dt in [DT,.25]:
		set_vehicle(Vector2(30.,-54.))
		var raw:=0
		var physical:=0
		var trace:=PackedVector2Array()
		for n in range(roundi(2./dt)):
			y.walk(Vector2.DOWN,dt)
			trace.append(y.position)
			raw+=int(not hits(y.position,0.).is_empty())
			physical+=int(not hits(y.position,.42).is_empty())
		print("MANUAL laminadora dt=",dt," end=",y.position," raw=",raw," vehicle=",physical,
			" steps=",trace.size()," hash=",hash(trace))
		check(raw==0 and physical==0,"Manual V04 must not drive through laminadora")
		check(y.position.y>-53.9,"Does not simply freeze controls")
	obstruction_table()
	set_vehicle(Vector2(35.1,-54.))
	await motion("under conveyor northbound",Vector2(35.1,-47.))
	set_vehicle(Vector2(35.1,-47.),PI)
	await motion("under conveyor southbound",Vector2(35.1,-54.))
	set_vehicle(Vector2(30.,-54.))
	await motion("detour laminadora",Vector2(30.,-47.))
	set_vehicle(Vector2(36.1,-64.5),PI)
	game.route.plan(y,Vector2(33.,-76.))
	check(not game.route.path.is_empty(),"Mirador tap returns to the legal quarry edge")
	for p in game.route.path:
		check(Yard.Recovery.QUARRY.grow(.001).has_point(p) and Yard.Road.region(p)==4,"V04 route must not cross the quarry limits")
	var mill := hits(Vector2(30.,-51.),0.)
	if mill.is_empty():
		printerr("No rolling mill footprint in the scene")
		await dispose_game()
		quit(1)
		return
	var wall := y.solids[mill[0]].grow(.42)
	await dispose_game()
	await legacy_edge(wall.position.y,Vector2.DOWN)
	await legacy_edge(wall.end.y,Vector2.UP)
	await legacy("occupied",Vector2(32.,-67.),true,false)
	await legacy("parked",Vector2(32.,-67.),false,false)
	await legacy("extracting",Vector2(29.18,-64.),true,true)
	await valid_save()
	print("V04 CANTERA ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
