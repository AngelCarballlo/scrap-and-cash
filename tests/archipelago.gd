extends SceneTree
const Yard := preload("res://scripts/yard.gd")
const Route := preload("res://scripts/route.gd")
const Arch := Yard.Arch
var problems := 0
func check(ok:bool,message:String):
	if not ok:
		printerr(message)
		problems+=1
func _initialize():
	var initial := Yard.new()
	var island: Vector2 = Arch.CENTERS[2]
	check(not initial.land(island) and not initial.boat.can_board(initial),"No islands or boat before repairing in the ship graveyard")
	for i in Arch.PORTS.size():
		var y := Yard.new()
		y.zone=3
		y.ridge_open=true
		var port: Array = Arch.PORTS[i]
		var land:Vector2 = port[1]
		var berth:Vector2 = port[2]
		y.boat.repaired=true
		check(y.land(land),"Walkable landing at "+port[0])
		check(Arch.navigable(berth),"Safe berth at "+port[0])
		y.boat.occupied=true
		y.driving=true
		y.position=y.boat.at
		var route := Route.new()
		route.plan(y,land)
		check(not route.path.is_empty() and route.path[-1].distance_to(berth)<1.3,"Navigable route to "+port[0])
		for j in 1450:
			if y.boat.at.distance_to(berth)<.88 or route.path.is_empty():
				break
			y.walk(route.steer(y,.06),.06)
		check(y.boat.at.distance_to(berth)<1.3,"Sail all the way to "+port[0]+str(y.boat.at))
		if y.boat.at.distance_to(berth)>=1.3:
			continue
		check(y.boat.use(y) and not y.driving and y.position==land and y.boat.at==berth,"Moor and disembark in "+port[0])
		var copy := Yard.new()
		check(copy.restore(y.snapshot()) and copy.boat.at==berth and copy.boat.can_board(copy) and copy.boat.use(copy),"Reload and board at "+port[0])
		if i==6:
			copy._open_night(true)
			check(Yard.new().restore(copy.snapshot()),"Can save at night aboard the boat")
	var open_sea := Yard.new()
	open_sea.zone=3
	open_sea.boat.repaired=true
	open_sea.boat.occupied=true
	open_sea.driving=true
	for sea in [Vector2(0,30), Vector2(63,19)]:
		open_sea.boat.at=sea
		open_sea.position=sea
		check(not open_sea.boat.use(open_sea) and open_sea.boat.occupied and open_sea.position==sea,"No disembarking at sea or a shore without a berth")
	var locked := Yard.new()
	locked.zone=3
	locked.boat.repaired=true
	locked.boat.occupied=true
	locked.driving=true
	locked.boat.at=Arch.PORTS[4][2]
	locked.position=locked.boat.at
	check(not locked.boat.use(locked),"Do not unlock mountain from the water")
	quit(int(problems>0))
