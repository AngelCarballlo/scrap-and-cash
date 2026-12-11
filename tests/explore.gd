extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y = Yard.new()
	check(Yard.PARTS.size() >= 22 and y.sites.size() >= 64,"Exploration needs new resource types and placed deposits")
	check(y.has_method("recover"),"Walking off the rails must discover real salvage")
	if failures:
		quit(1)
		return
	var sites: Array = y.get_script().get_script_constant_map()["COAST"].CACHES
	var goal: Vector2 = y.get_script().get_script_constant_map()["COAST"].CRANE
	y.position = Vector2(-10,8)
	y.walk_and_collect(Vector2.LEFT,.05)
	check(y.position.x < -10,"The original narrow yard must actually be traversable at its sides")
	y.position = sites[1][0]
	check(y.recover() == -1,"Locked districts cannot pay")
	y.position = sites[0][0]
	check(y.recover() == 0 and y.cash > 0 and y.crew_parts() == 1,"First route pays and grants a crane component")
	var paid: int = y.cash
	check(y.recover() == -1 and y.cash == paid,"Discovery is one-time")
	var old: Dictionary = y.snapshot()
	old.version = 1
	old.stock = old.stock.slice(0,24)
	old.bag = old.bag.slice(0,11)
	old.warehouse = old.warehouse.slice(0,11)
	old.x = 0.0
	old.erase("salvage")
	old.erase("crane")
	var restored = Yard.new()
	check(restored.restore(old) and restored.cash == paid and restored.bag.size() >= 22 and restored.stock.size() >= 64,"Old yard saves migrate without spending cash or discarding new deposits")
	check(restored.restore(y.snapshot()) and restored.crew_parts() == 1 and restored.recover() == -1,"New saves cannot repay a recovered cache")
	y.zone = 3
	y.tool = 3
	y.position = goal
	check(not y.start_crane(),"The crane cannot skip the discoveries")
	for i in [1,2,3]:
		y.position = sites[i][0]
		check(y.recover() == i,"Each new district holds an earned component")
	y.position = goal
	check(y.start_crane() and not y.start_crane(),"Final objective can be completed only once")
	y.bag[0] = 4
	check(y.feed() == 4 and y.money_pending > 16,"The restored crane accepts loads with a tangible premium")
	check(restored.restore(y.snapshot()) and restored.crane and restored.crew_parts() == 4,"The completed crane and its payout survive reload")
	if failures == 0:
		print("Exploration: expanded map, gated caches, one-time rewards, v1 migration and final crane PASS")
	quit(0 if failures==0 else 1)
