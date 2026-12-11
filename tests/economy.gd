extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func exercise() -> void:
	var model = load("res://scripts/yard.gd")
	if model == null:
		fail("yard model does not yet exist")
		return
	var y = model.new()
	if not y.has_method("work") or not y.has_method("buy"):
		fail("first collection, weighing and buying transitions missing")
		return
	check(y.cash == 0 and y.zone == 0 and y.tool == 0 and y.kg() == 0, "fresh entrant starts at hand + empty sack")
	var first: int = y.best_site()
	check(first >= 0 and not y.work(first,1.0), "worker cannot pick up from across the yard")
	go(y,y.sites[first]["at"])
	work_once(y,first)
	check(y.kg() > 0 and y.cash == 0, "hands physically collect without already increasing cash")
	check(y.feed() == 0, "selling requires the scale")
	go(y,y.SCALE)
	var before_receipt: int = y.cash
	check(y.feed() > 0 and y.cash == before_receipt and y.mass_pending > 0, "crusher feeds visible material before payout")
	while y.mass_pending > 0:
		y.tick(.1)
	var sold: int = y.cash-before_receipt
	check(sold > 0 and y.cash == sold and y.kg() == 0 and y.feed() == 0, "scale pays once and empties the carried sack")
	buy_after_funding(y,"tool",35)
	check(y.tool == 1, "early stock can actually fund the pry bar")
	var bolted := find_resource(y,3)
	go(y,y.sites[bolted]["at"])
	work_once(y,bolted)
	check(y.bag[3] == 1, "pry tool opens bolted starter scrap before the workshop")
	go(y,y.SCALE)
	feed_and_wait(y)
	buy_after_funding(y,"lights",60)
	check(y.lights and y.defense_rating() > 0, "early cash can legitimately buy the first defense")
	while not y.can_close():
		trip(y)
	go(y,y.SCALE)
	var saved: Dictionary = y.snapshot()
	var before = model.new()
	check(before.restore(saved), "valid yard snapshot loads")
	check(before.close_shift(),"physical completed load quota allows closing")
	var bank: int = before.cash
	var old_tool: int = before.tool
	before.tick(20.0)
	check(before.day == 2 and before.integrity < 100 and before.integrity >= 35 and before.cash == bank and before.tool == old_tool, "night sabotage damages machine only, not cash or tools")
	var compromised: float = before.throughput()
	var small := find_resource(before,0)
	go(before,before.sites[small]["at"]);work_once(before,small)
	go(before,before.SCALE);check(before.repair() and before.throughput() > compromised, "common local scrap repairs and improves day throughput")
	var direct = model.new()
	direct.restore(saved)
	direct.close_shift();direct.tick(2.6)
	go(direct,direct.INTRUDER)
	check(direct.deter() or (direct.phase == "day" and direct.integrity == 100), "reachable intruder interaction provides nonviolent counterplay")
	var corrupt := saved.duplicate(true)
	corrupt["bag"][0] = -1
	check(not before.restore(corrupt) and before.cash == bank, "corrupt state is rejected without partial mutation")

	var full = model.new()
	var crossed_five := false
	var stage_times: Array[float] = []
	for stage in range(1,4):
		buy_after_funding(full,"tool",180)
		if stage > 1:
			buy_after_funding(full,"pack",120)
		var prev := 0
		while not full.requirement("zone").is_empty() and prev < 500:
			if full.offer_valid():
				try_order(full)
			if full.can_close() and full.day < 4:
				go(full,full.SCALE)
				full.close_shift()
				full.tick(12.0)
			if full.elapsed >= 300.0 and full.zone < 3:
				crossed_five = true
			if full.requirement("zone").is_empty():
				break
			if not trip(full):
				check(false,"greedy route finds stock when gate is locked")
				break
			prev += 1
		go(full,full.SHOP)
		check(full.buy("zone") and full.zone == stage, "greedy route legitimately opens zone %d" % stage)
		stage_times.append(full.elapsed)
	check(crossed_five and stage_times.size() == 3 and stage_times[2] > 420.0, "final territory is still locked after a five minute optimized expedition")
	check(full.zone == 3 and full.jobs_done >= 3, "full seeded economy reaches all four areas without deadlock")
	if full.zone == 3:
		if full.capacity() < 12:
			buy_after_funding(full,"pack",120)
		var press := find_resource(full,10)
		go(full,full.sites[press]["at"])
		work_once(full,press)
		check(full.bag[10] > 0, "late press resource is legal after tool and capacity upgrades")
	print("Milestones (active seconds): ",stage_times)
	print("Yard economy: ", "all checks passed." if failures == 0 else str(failures)+" failed")
	quit(0 if failures == 0 else 1)

func fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)

func go(y, at: Vector2) -> void:
	for i in range(500):
		var difference: Vector2 = at - y.position
		if difference.length() <= .84:
			return
		var dt: float = minf(.12,difference.length()/y.speed())
		y.walk(difference.normalized(),dt)
		y.tick(dt)

func work_once(y, i: int) -> void:
	for tick in range(36):
		y.tick(.08)
		if y.work(i,.08):
			return

func trip(y) -> bool:
	var found := 0
	for n in range(36):
		var index: int = y.best_site()
		if index < 0:
			break
		go(y,y.sites[index]["at"])
		var before: int = y.kg()
		work_once(y,index)
		if y.kg() <= before:
			break
		found += 1
	if found == 0 and y.kg() == 0:
		return false
	go(y,y.SCALE)
	return feed_and_wait(y) > 0

func buy_after_funding(y, command: String, cap: int) -> void:
	for n in range(cap):
		go(y,y.SHOP)
		if y.buy(command):
			return
		if not trip(y):
			return

func find_resource(y, resource: int) -> int:
	for i in range(y.sites.size()):
		if y.sites[i]["part"] == resource:
			return i
	return -1

func feed_and_wait(y) -> int:
	var before: int = y.cash
	if not y.feed():
		return 0
	for i in range(300):
		if y.mass_pending == 0:
			break
		y.tick(.08)
	return y.cash-before

func try_order(y) -> void:
	var max_count := 30
	while not y.order_available() and max_count > 0:
		max_count -= 1
		var missing: Dictionary = y.order_missing()
		if missing.is_empty():
			break
		var chosen: int = y.best_site(int(missing.keys()[0]))
		if chosen < 0:
			if y.kg() == 0:
				break
			go(y,y.STASH)
			if not y.stash_all():
				break
			continue
		go(y,y.sites[chosen]["at"])
		var size_before: int = y.kg()
		work_once(y,chosen)
		if y.kg() <= size_before:
			break
	if y.order_available():
		go(y,y.STASH)
		y.deliver()
