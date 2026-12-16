extends SceneTree

const Yard = preload("res://scripts/yard.gd")
const World = preload("res://scripts/world.gd")
const Road = Yard.Road

func _initialize():
	run.call_deferred()

func traverse(y, points: Array) -> bool:
	var start_energy: int = y.energy
	var stock: Array = y.stock.duplicate()
	for p in points:
		var frames := maxi(220,ceili(y.position.distance_to(p)*60.0/1.4)+145)
		for frame in frames:
			var delta: Vector2 = p-y.position
			if delta.length()<.14:
				break
			y.walk_and_collect(delta.limit_length(1.),1./60.)
		if y.position.distance_to(p)>.16:
			printerr("Blocked ",p," from ",y.position)
			return false
	for i in 12:
		y.walk_and_collect(Vector2.ZERO,1./60.)
	return y.energy==start_energy and y.stock==stock and y.kg()==0 and y._mass(y.shovel.cargo)==0

func run():
	var y := Yard.new()
	y.zone=3
	y.ridge_open=true
	y.tool=3
	y.magnet_level=3
	y.salvage=1<<5
	y.field.seed_value=48732
	var w := World.new()
	root.add_child(w)
	w.setup(y)
	for i in y.field.points.size():
		for p in y.field.points[i]:
			assert(not Road.reserved(p) and y.field.clear_of_props(p,y))
	var route = preload("res://scripts/route.gd").new()
	for i in y.COAST.CACHES.size():
		if i==9 or i>=y.COAST.FIRST_JUMP_CACHE:
			continue # Requires the boat or the jump; neither is a walking route.
		var chest: Vector2 = y.COAST.CACHES[i][0]
		route.plan(y,chest)
		assert(not route.path.is_empty() and route.path[-1].distance_to(chest)<1.65,"Unreachable cache %d"%i)
	for mode in 3:
		y.position=Road.SPINE[0]
		y.driving=mode!=0
		y.car_repaired=true
		y.shovel.repaired=true
		y.car_position=y.CAR_HOME
		y.shovel.at=y.shovel.HOME
		y.shovel.occupied=mode==2
		for road in [Road.WEST,Road.EAST,Road.COVE,Road.PIER,Road.SPINE]:
			y.position=road[0]
			var back: Array=road.duplicate()
			back.reverse()
			if not traverse(y,road) or not traverse(y,back):
				printerr("Route failed in mode ",mode)
				quit(1)
				return
		if mode!=0:
			assert(y.exit_car())
		print("Return journey OK ", mode)
	y.shovel.at=y.shovel.HOME
	y.car_position=y.CAR_HOME
	y.position=y.HOME
	y._restock_at_dawn()
	assert(traverse(y,Road.SPINE))
	var copy := Yard.new()
	copy.solids.assign(y.solids)
	copy.solid_unlocks.assign(y.solid_unlocks)
	assert(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))))
	copy.field.build(copy)
	assert(copy.field.points==y.field.points)
	for line in Road.ROUTES:
		copy.position=line[0]
		assert(traverse(copy,line))
	print("Road, stock, max magnet and save PASS")
	quit()
