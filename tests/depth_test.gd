extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	var rules = load("res://scripts/workbench.gd")
	var a = rules.new()
	var b = rules.new()
	if not a.has_method("accept_order") or not a.has_method("quote") or not a.has_method("begin_daily"):
		printerr("FAIL: contracts, quotes and daily progression are missing")
		quit(1)
		return

	a.start(41)
	check(a.next_part == 1 and a.place(5) and a.next_part == 3 and a.place(6) and a.next_part == 2, "first feed is authored and deterministic")
	check(a.accept_order(1) and not a.accept_order(3) and a.pulses == 1, "one commitment charges a real deposit; no switching")
	check(not a.place(5) and a.turn == 2 and a.order_remaining() == 3, "invalid repeat does not spend the deadline")
	var express: Dictionary = a.quote(5)
	check(express["total"] == 225 and express["order_bonus"] == 95, "express radio intercepts the right chain at the exact quoted value")
	check(a.break_chain(5).size() == 2 and a.score == 225 and a.pulses == 1 and a.orders_done == 1, "express pays once and refunds one charge")
	check(a.break_chain(5).is_empty() and not a.accept_order(1), "repeat cannot pay the same order or open another this lot")
	var route_a: int = finish_route(a)
	check(a.ended() and a.lot() >= 2 and route_a > 2, "express route runs into real escalating pressure and terminates")

	b.begin_daily(20261211)
	check(b.mode == "daily" and b.accept_order(3), "daily industrial route can invest first")
	# Place the starter three together, then two orthogonal neighbors from the seeded feed.
	b.place(5)
	b.place(6)
	b.place(9)
	var fourth: int = b.next_part
	if fourth == 4:
		b.place(0)
	b.place(1)
	b.place(4)
	var industrial: Dictionary = b.quote(5)
	check(industrial["order_bonus"] == 280 and industrial["count"] >= 5, "industrial wants a linked group of five, not an isolated radio")
	check(b.break_chain(5).size() >= 5 and b.pulses == 3 and b.order_points == 280, "industrial pays the deeper risk with two charges plus normal large-chain refund")
	var replay_seed: int = b.daily_key
	var route_b: int = finish_route(b)
	check(b.ended() and b.daily_best > 280 and b.best == 0 and route_b > 4, "daily route ends and only writes the daily record")
	var best_today: int = b.daily_best
	b.begin_daily(replay_seed)
	check(b.daily_best == best_today and b.score == 0 and b.next_part == 1, "same-date retry keeps its separate record and starts the same feed")
	b.begin_daily(replay_seed + 1)
	check(b.daily_best == 0, "new local date has a new record")

	b.start(51)
	b.cells[5] = 1
	b.cells[6] = 8
	b.cells[9] = 8
	check(b.accept_order(2) and b.quote(5)["order_bonus"] == 0, "collecting three parts isn't enough when two are the same type")
	b.cells[9] = 2
	check(b.quote(5)["order_bonus"] == 160, "select order rewards three different types")
	b.start(13)
	b.accept_order(1)
	for i in [0,5,9]:
		b.place(i)
	check(b.order_remaining() == 0 and b.order_id == 1, "last allowed placement still leaves a break opportunity")
	b.place(10)
	check(b.order_id == 0 and b.pulses == 1 and not b.accept_order(1), "placing past deadline forfeits the already invested charge")

	b.start(22)
	for i in range(8):
		b.place(i)
	check(b.lot() == 2 and b.recharge_in() == 3, "lot change makes the next charge visibly slower")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(b.snapshot()))
	check(a.restore(saved) and a.snapshot() == b.snapshot(), "v2 round trip preserves progression and RNG")
	saved["version"] = 1
	for key in ["order_id","order_deadline","order_lot","order_points","orders_done","charge_progress","daily_key","daily_best","mode","starter"]:
		saved.erase(key)
	check(a.restore(saved) and a.turn == 8 and a.score == 0 and a.recharge_in() == 3, "valid pre-contract save migrates in place")
	var invalid: Dictionary = a.snapshot()
	invalid["order_id"] = 7
	check(not a.restore(invalid) and a.turn == 8, "invalid order cannot partially mutate the run")
	check(a.place(8) and b.place(8) and a.next_part == b.next_part and a.rng.state == b.rng.state, "migrated v1 save preserves exact 64-bit feed beyond tutorial")
	var legacy_rng := RandomNumberGenerator.new()
	legacy_rng.seed = -8123372036854775807
	var old_next := 0
	# v1 queued a random part at start and consumed a draw after every placement.
	for draw in range(9):
		old_next = legacy_rng.randi_range(1,8)
	var full_v1 := {
		"version":1,"cells":[1,2,3,7,5,6,8,2,0,0,0,0,0,0,0,0],
		"next_part":old_next,"pulses":2,"turn":8,"score":0,"best":0,
		"salvage":0,"bonuses":0,"biggest_chain":0,
		"seed":str(legacy_rng.seed),"rng":str(legacy_rng.state),
	}
	check(a.restore(JSON.parse_string(JSON.stringify(full_v1))), "v1 seed beyond IEEE-754 integer precision loads from JSON strings")
	check(a.place(8) and a.cells[8] == old_next and a.next_part == legacy_rng.randi_range(1,8) and a.rng.state == legacy_rng.state, "actual original v1 draw stream matches its uninterrupted RNG after migration")
	a.start(72)
	a.turn = 5
	a.cells[5] = 1
	a.cells[6] = 3
	a.accept_order(1)
	for index in [0,12,15]:
		a.place(index)
	var boundary: Dictionary = a.quote(5)
	check(a.lot() == 2 and a.order_remaining() == 0 and boundary["combo"] == 50 and boundary["order_bonus"] == 95, "lot-boundary last chance still quotes the radio combo and contract")
	var energy: int = a.pulses
	a.break_chain(5)
	check(a.score == boundary["total"] and a.pulses == energy and a.orders_done == 1, "lot-boundary commit credits the quote and recharge exactly once")
	check(a.break_chain(5).is_empty() and a.pulses == energy and a.offer_available(), "no duplicate settlement and next lot now offers contract")
	print("Workshop progression: ", "all checks passed." if failures == 0 else str(failures) + " failed")
	quit(0 if failures == 0 else 1)

func finish_route(session) -> int:
	for step in range(360):
		if session.ended():
			return step
		var cell: int = session.cells.find(0)
		if cell >= 0:
			session.place(cell)
		else:
			var smallest := -1
			for i in range(16):
				if smallest < 0 or session.chain(i).size() < session.chain(smallest).size():
					smallest = i
			session.break_chain(smallest)
	return -1
