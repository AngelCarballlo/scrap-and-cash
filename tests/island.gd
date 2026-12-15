extends SceneTree
const Yard = preload("res://scripts/yard.gd")
const Route = preload("res://scripts/route.gd")
const Road = Yard.Road

func _initialize():
	for tier in 5:
		var y := Yard.new()
		y.zone=mini(tier,3)
		y.ridge_open=tier==4
		for i in Road.LINKS.size():
			assert(y.land(Road.LINKS[i].get_center())==(tier>=Road.TIERS[i]))
		for i in 5:
			assert(not Geometry2D.triangulate_polygon(Road.contour(i)).is_empty())
	for i in Road.BLUFFS.size():
		assert(not Geometry2D.triangulate_polygon(Road.bluff(i)).is_empty())
	for mode in 5:
		var y := Yard.new()
		y.zone=3
		y.ridge_open=true
		y.position=Vector2(-19,-1)
		y.driving=mode!=0
		y.shovel.occupied=mode==2
		y.boat.occupied=mode==3
		y.digger.occupied=mode==4
		var goal := Vector2(-36,-1)
		if mode>=3:
			y.position=y.active_machine().at
			goal=y.active_machine().sources()[1]
		var route := Route.new()
		route.plan(y,goal)
		assert(not route.path.is_empty())
		for frame in 900:
			y.walk(route.steer(y,.033),.033)
			if route.path.is_empty():
				break
		print("Destination ",mode," ",y.position," / ",goal)
		assert(y.position.distance_to(goal)<.55)
	var old := Yard.new()
	var save := old.snapshot()
	save.erase("island_layout")
	save.x=13.
	save.z=-20.
	save.zone=2
	save.cash=270
	assert(old.restore(save) and old.position==Yard.HOME and old.cash==270)
	assert(old.restore(old.snapshot()))
	print("Island gates, navigation and legacy relocation PASS")
	quit()
