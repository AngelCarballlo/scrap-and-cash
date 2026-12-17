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
	check(y.watch.towers.count(0)==5,"No working coil at the start")
	while not y.can_close():
		trip(y)
	go(y,y.REST)
	var saved: Dictionary = y.snapshot()
	var before = model.new()
	check(before.restore(saved), "valid yard snapshot loads")
	check(before.close_shift(),"physical completed load quota allows closing")
	var bank: int = before.cash
	var old_tool: int = before.tool
	before.tick(43.)
	check(before.day == 2 and before.integrity == saved["integrity"] and before.cash == bank-before.last_shift.stolen and before.tool == old_tool, "A breach steals from the safe without damaging the press or tools")
	before.integrity = 71
	check(is_equal_approx(before.throughput(),model.new().throughput()) and not before.repair(),"Press has no maintenance mechanic")
	before.integrity = 100
	var direct = model.new()
	direct.restore(saved)
	direct.close_shift();direct.tick(1.05)
	check(direct.watch.tap(0) and direct.watch.enemies[0].hp==2,"One tap removes one hit point")
	var corrupt := saved.duplicate(true)
	corrupt["bag"][0] = -1
	check(not before.restore(corrupt) and before.cash == bank-before.last_shift.stolen, "corrupt state is rejected without partial mutation")

	var cache_tour := "--cache-tour" in OS.get_cmdline_user_args()
	var full = model.new()
	full.begin_intro()
	buy_after_funding(full,"boots",40)
	check(full.boots==1 and full.day==1,"Actual starter sales fund the boots on day one")
	if cache_tour:
		walk_claim(full,0)
		walk_claim(full,4)
	while not full.can_close():
		trip(full)
	sleep_safe(full)
	check(full.day==2,"The first night leads into the repair day")
	for attempt in 20:
		if full.cash>=full.ARMS_PORT_PRICE:
			break
		if not trip(full):
			break
	go(full,full.ARMS_PORT)
	check(full.day==2 and full.repair_arms_port(),"Actual day two scrap funds the port without subsidies or skipping a day")
	var crossed_five := false
	var stage_times: Array[float] = []
	for stage in range(1,4):
		buy_after_funding(full,"tool",180)
		if stage > 1:
			buy_after_funding(full,"pack",120)
		var prev := 0
		while not full.requirement("zone").is_empty() and prev < 500:
			if full.can_close() and (full.day < 4 or full.energy==0):
				sleep_safe(full)
			if full.elapsed >= 300.0 and full.zone < 3:
				crossed_five = true
			if full.requirement("zone").is_empty():
				break
			if not trip(full):
				if full.energy==0 and full.can_close():
					sleep_safe(full)
				elif full.can_close():
					sleep_safe(full)
				else:
					full.tick(.1) # The starter reserve prevents a completely empty yard.
			prev += 1
		go(full,full.Road.GATES[full.zone]-full.Road.OUT[full.zone]*.62)
		check(full.buy("zone") and full.zone == stage, "greedy route legitimately opens zone %d" % stage)
		stage_times.append(full.elapsed)
		if cache_tour and stage in [1,2]:
			walk_claim(full,stage)
	check(crossed_five and stage_times.size() == 3 and stage_times[2] > 420.0, "final territory is still locked after a five minute optimized expedition")
	# On foot with no collectors, the shipyard should be a choice between
	# the second and third boss nights, not a second mountain-sized toll.
	check(full.day >= 10 and full.day <= 15, "Solo shipyard route reached day %d (target 10–15)" % full.day)
	check(full.zone == 3 and full.jobs_done == 0, "Production and the port repair open all four areas")
	if full.zone == 3:
		if full.capacity() < 12:
			buy_after_funding(full,"pack",120)
		if cache_tour:
			verify_barge_from_sales(full)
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

func walk_claim(y,index: int) -> void:
	go(y,y.COAST.CACHES[index][0])
	var cash_before: int = y.cash
	check(y.recover()==index,"The walking route reaches cache %d" % index)
	print("Cache %d, day %d, currency change %d" % [index,y.day,y.cash-cash_before])

func verify_barge_from_sales(y) -> void:
	walk_claim(y,3)
	go(y,y.COAST.CRANE)
	check(y.start_crane(),"The four cache upgrades repair the crane")
	var reserve: int = y.cash
	var trips := 0
	for attempt in 4:
		if y.cash>=y.BARGE_REPAIR_COST:
			break
		trip(y)
		trips += 1
	go(y,y.COAST.BARGE_MOOR+Vector2.UP*.18)
	check(y.moor_barge() and trips<=3,"Real sale proceeds cover the barge without a new lengthy grind")
	print("Barge: day %d, reserve before sales %d, additional trips %d" % [y.day,reserve,trips])

func go(y, at: Vector2) -> void:
	for i in range(500):
		var difference: Vector2 = at - y.position
		if difference.length() <= (.28 if at in [y.SCALE,y.SERVICE,y.REST] else .84):
			return
		var dt: float = minf(.12,difference.length()/y.speed())
		var before: Vector2 = y.position
		y.walk(difference.normalized(),dt)
		y.tick(dt)
		if y.position.distance_squared_to(before)<.00001:
			# The economy route does not buy a maul. Walk the public detour.
			var route := preload("res://scripts/route.gd").new()
			route.plan(y,at)
			for step in 500:
				if route.path.is_empty():
					break
				y.walk(route.steer(y,.05),.05)
				y.tick(.05)
			return

func work_once(y, i: int) -> void:
	for tick in range(36):
		y.tick(.08)
		if y.work(i,.08):
			return

func trip(y) -> bool:
	if y.energy==0 and y.can_close():
		sleep_safe(y)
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
	if y.energy==0 and y.can_close():
		sleep_safe(y)
	go(y,y.SCALE)
	return feed_and_wait(y) > 0

func buy_after_funding(y, command: String, cap: int) -> void:
	for n in range(cap):
		if y.energy==0 and y.can_close():
			sleep_safe(y)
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


# Deterministic economy fixture: the player sleeps and defends each wave.
func sleep_safe(y) -> void:
	go(y,y.REST)
	if not y.close_shift():
		return
	for i in range(1100):
		if y.phase!="night":
			break
		for j in y.watch.enemies.size():
			if y.watch.tap(j): break
		y.tick(.04)
