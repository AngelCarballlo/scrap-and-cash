extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0
func check(ok: bool,why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)
func _initialize() -> void:
	var y := Yard.new()
	check(y.watch.gaps()==0,"First day fence is intact")
	y.zone=1
	y.day=2
	y.cash=3500
	y.position=y.SHOP
	y.bag[1]=2
	y.warehouse[1]=2
	check(y.buy("battery") and y.max_energy()==140 and y.energy==140,"Battery adds real capacity")
	y.energy=25
	check(y.buy("battery") and y.max_energy()==200 and y.energy==85,"Battery adds only new capacity")
	y.watch.panels[1]=0
	y.watch.panels[4]=0
	var cost := y.fence_repair_cost(1)
	var cash := y.cash
	check(y.mend(1) and y.cash==cash-cost and y.watch.panels[1]==3,"Repair consumes only money")
	check(y.buy("fence") and y.watch.fence_hp()==6 and y.watch.panels[1]==6,"Fence upgrade increases health")
	check(y.fence_repair_cost(4)>cost,"Higher tier repairs cost more")
	var before_mend := y.cash
	var before_bag := y.bag.duplicate()
	var steel_cost := y.fence_repair_cost(4)
	check(y.mend(4) and y.cash==before_mend-steel_cost and y.bag==before_bag,"Steel fence repair uses cash only")
	var clone := Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and clone.max_energy()==200 and clone.watch.fence_hp()==6,"Tiers persist")
	var legacy := y.snapshot()
	legacy.erase("battery_tier")
	legacy.erase("storage_layout")
	legacy.erase("ground_drops")
	legacy.energy=80
	legacy.version=2
	legacy.warehouse[0]=2
	var old := Yard.new()
	check(old.restore(legacy) and old.stored()==0 and old.cash_claim>=8,"Warehouse inventory refunded")
	y.day=4
	y.watch.begin(y)
	var kinds := {}
	for enemy in y.watch.enemies:
		kinds[enemy.kind]=true
	check(kinds.has("dasher") and kinds.has("sapper") and kinds.has("shield") and kinds.has("brute"),"Four distinct enemy abilities")
	var first := Yard.new()
	first.watch.begin(first)
	check(first.watch.gaps()==2,"Opening breaches happen when night begins")
	var helper := Yard.new()
	helper.zone=1
	helper.workers=1
	helper.day=2
	helper.worker_clock=13.95
	helper.tick(.1)
	check(helper.cash>0 and helper.stored()==0,"Collector sells without any warehouse")
	var car := Yard.new()
	car.zone = 1
	car.cash=600
	car.position=Yard.CAR_HOME+Vector2(1.7,0)
	check(not car.board_car(),"Broken motorcycle cannot be driven")
	car.bag[1] = 1
	car.warehouse[2] = 2
	check(car.repair_car() and car.cash==600,"Vehicle repair costs pieces only")
	check(car.board_car() and car.driving,"Board repaired motorcycle")
	var old_at := car.position
	car.stock.fill(0)
	var energy_before := car.energy
	car.walk_and_collect(Vector2.RIGHT,.2)
	check(is_equal_approx(car.bike_speed,Yard.CAR_SPEED),"Full input reaches bike speed immediately")
	for frame in 35:
		car.walk_and_collect(Vector2.RIGHT,1./60.)
	check(car.position.distance_to(old_at)>1.9 and car.position==car.car_position and car.energy==energy_before,"Drive faster without spending energy on empty ground")
	var saved_car := Yard.new()
	check(saved_car.restore(JSON.parse_string(JSON.stringify(car.snapshot()))) and saved_car.driving and saved_car.car_position==car.position,"Vehicle persists")
	check(car.exit_car() and not car.driving and car.position.distance_to(car.car_position)>1.5,"Exit safely")
	quit(int(failures>0))
