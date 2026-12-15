extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Route := preload("res://scripts/route.gd")

func _init() -> void:
	var yard := Yard.new()
	var route := Route.new()
	for i in Yard.Road.LINKS.size():
		var rect: Rect2 = Yard.Road.LINKS[i]
		var tier: int = Yard.Road.TIERS[i]
		var axis := Vector2.RIGHT if i<2 else Vector2.DOWN
		var reach := rect.size.dot(axis)*.5+1.
		yard.zone = tier-1
		yard.ridge_open = false
		assert(not yard.land(rect.get_center()))
		yard.zone = mini(tier,3)
		yard.ridge_open = tier==4
		for direction in [axis,-axis]:
			yard.position = rect.get_center()-direction*reach
			var goal: Vector2 = rect.get_center()+direction*reach
			route.plan(yard,goal)
			assert(not route.path.is_empty())
			for _frame in 450:
				if route.path.is_empty():
					break
				yard.walk(route.steer(yard,1./60.),1./60.)
			assert(yard.position.distance_to(goal)<.3,"Crossing %d failed toward %s" % [i,direction])
	print("All six crossings traversable both ways")
	quit()
