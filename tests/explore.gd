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
	# Discoveries are permanent upgrades, not a second cash/item payout.
	y.cash = 37
	var original_can_count: int = y.bag[0]
	y.bag[0] += 1
	var balance: int = y.cash
	var claim: int = y.cash_claim
	var bag_before: Array = y.bag.duplicate()
	y.position = sites[0][0]
	check(y.recover() == 0 and y.has_cache(0) and y.crew_parts() == 1,"First discovery grants one permanent crane component")
	check(y.cash == balance and y.cash_claim == claim and y.bag == bag_before,"Discovery preserves existing money and backpack contents")
	check(y.recover() == -1 and y.crew_parts() == 1 and y.cash == balance and y.cash_claim == claim and y.bag == bag_before,"Discovery cannot be repeated")
	var old: Dictionary = y.snapshot()
	old.version = 1
	old.stock = old.stock.slice(0,24)
	old.bag = old.bag.slice(0,11)
	old.warehouse = old.warehouse.slice(0,11)
	old.x = 0.0
	old.erase("salvage")
	old.erase("crane")
	var restored = Yard.new()
	check(restored.restore(old) and restored.cash == balance and restored.bag[0] == bag_before[0] and restored.bag.size() >= 22 and restored.stock.size() >= 64,"Old yard saves migrate without losing money, cargo or new deposits")
	check(restored.restore(y.snapshot()) and restored.has_cache(0) and restored.crew_parts() == 1,"New saves preserve the discovery")
	check(restored.recover() == -1 and restored.cash == balance and restored.cash_claim == claim and restored.bag == bag_before,"Reload cannot repay a recovered cache")
	# Restore the original unloaded precondition for the crane repair check.
	y.bag[0] = original_can_count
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
