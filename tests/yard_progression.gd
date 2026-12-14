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
	var before_coil := y.cash
	var before_bag := y.bag.duplicate()
	check(y.rewire() and y.cash==before_coil-Yard.COIL_REPAIR_COST and y.bag==before_bag,"Coil repair uses cash only")
	var clone := Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and clone.max_energy()==200 and clone.watch.fence_hp()==6,"Tiers persist")
	var legacy := y.snapshot()
	legacy.erase("battery_tier")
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
	quit(int(failures>0))
