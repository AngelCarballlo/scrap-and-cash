extends SceneTree

var failed := 0

func check(condition: bool, why: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: ",why)

func _initialize() -> void:
	var model = load("res://scripts/yard.gd")
	var y = model.new()
	if not y.has_method("mend") or not y.has_method("visitor_available"):
		printerr("FAIL: shop energy, waves and yard activities are not wired")
		quit(1)
		return
	check(y.energy == 100 and not y.dog and y.workers==0,"starter has hands and energy, no free automation")
	y.position = y.SHOP
	y.cash = 3000
	check(y.buy("efficiency") and y.efficiency==1 and y.cash==2840,"shop sells first efficiency upgrade once")
	y.position = y.sites[1]["at"]
	for i in range(10):
		if y.work(1,.1): break
	check(y.energy == 98 and y.bag[1]==1,"completion spends energy once for cable")
	y.energy = 0
	var count: int = y.bag[1]
	for i in range(14):
		if y.work(1,.1): break
	check(y.energy==0 and y.bag[1]==count,"Fatigue blocks work until recovery")
	y.position = y.REST
	check(y.close_shift(),"A drained player can always sleep")
	y.tick(43)
	check(y.energy==100,"Sleep resets energy for free")
	y.position = y.SHOP
	y.day = 4
	y.zone = 1
	check(y.buy("dog") and y.dog and not y.buy("dog"),"one adoption, not a recurring purchase")
	check(y.buy("worker") and y.workers==1,"hire a first worker")
	var old_storage: int = y.stored()
	var old_cash: int = y.cash
	for i in range(72): y.tick(.25)
	check(y.stored() > old_storage and y.cash == old_cash,"workers carry into the store, not straight to cash")
	y.position = y.VISITOR
	y.bag[1] = 2
	y.bag[4] = 1
	check(not y.visitor_available() and not y.complete_visitor() and y.cash==old_cash,"Visitor missions are paused without taking stock or paying a reward")
	y.visitor_done = true # Preserve this historical flag for players who had completed it.
	y.position = y.REST
	y.day_mass = y.close_quota()
	y.mass_total = y.day_mass
	check(y.close_shift(),"deliberate closure enters the evening")
	y.tick(1.2)
	check(y.watch.tap(0),"Hit the first intruder")
	var restored = model.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and restored.workers==1 and restored.visitor_done,"Midnight snapshot")
	restored.tick(.1)
	y.tick(.1)
	check(restored.watch.enemies[0].hp==y.watch.enemies[0].hp,"Replay includes the tap exactly once")
	restored.tick(43.)
	y.tick(43.)
	check(restored.day==5 and restored.cash==y.cash and restored.last_shift==y.last_shift,"Identical result after loading")
	var legacy: Dictionary = y.snapshot()
	for key in ["energy","efficiency","fortified","dog","workers","worker_clock","visitor_done","watch"]: legacy.erase(key)
	var from_old = model.new()
	check(from_old.restore(legacy) and from_old.energy==100,"older snapshots get safe new defaults")
	print("Yard life: ", "all checks passed" if failed==0 else str(failed)+" failed")
	quit(0 if failed==0 else 1)
