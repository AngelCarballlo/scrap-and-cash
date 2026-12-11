extends SceneTree

var failures := 0

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	var rules := load("res://scripts/workbench.gd") as GDScript
	if not rules:
		printerr("FAIL: workbench rules are not implemented")
		quit(1)
		return
	var a = rules.new()
	var b = rules.new()
	a.start(41)
	b.start(41)
	check(a.next_part == b.next_part and a.next_part in range(1, 9), "next part is valid and seeded")
	var initial: int = a.next_part
	check(a.place(0) and a.cells[0] == initial, "place consumes the exact queued part")
	var tick: int = a.turn
	check(not a.place(0) and not a.place(-1) and a.turn == tick, "occupied and invalid taps don't spend the turn")
	a.start(111)
	a.cells[5] = 1
	a.cells[6] = 2
	a.cells[9] = 3
	a.cells[7] = 8
	check(a.chain(5) == [5, 6, 9], "battery chains orthogonal pieces, not diagonals")
	check(a.preview(5) == 180, "preview accounts for the radio and the chain bonus")
	check(a.chain(5) == a.chain(5) and a.score == 0 and a.pulses == 2, "preview is side-effect-free")
	var removed: Array = a.break_chain(5)
	check(removed == [5, 6, 9] and a.score == 180 and a.pulses == 1, "break matches its preview and costs one charge")
	check(a.cells[5] == 0 and a.cells[6] == 0 and a.cells[9] == 0 and a.cells[7] == 0 and a.cells[4] == 8, "selected chain detaches and fan wraps only surviving row pieces")
	a.start(12)
	a.cells[1] = 4
	check(a.place(0) and a.cells[1] == 0, "fuse from the earlier turn expires on the next placement")
	a.start(456)
	a.cells.fill(1)
	check(a.break_chain(5).size() == 16 and a.pulses == 2 and a.cells.count(0) == 16, "cycles visit each cell once; large chains refund a charge")
	a.cells.fill(8)
	a.pulses = 1
	check(not a.ended(), "full bench can recover with one charge")
	a.pulses = 0
	check(a.ended() and a.break_chain(2).is_empty() and not a.place(2), "full bench with no charge is terminal")
	var frozen: Dictionary = a.snapshot()
	check(b.restore(frozen) and b.snapshot() == frozen and b.ended(), "snapshot round-trips the finished bench")
	check(not b.restore({"version": 999}), "reject unsupported save versions")
	frozen["cells"][0] = 22
	check(not b.restore(frozen), "reject corrupt part IDs without applying them")
	a.start(23)
	a.cells[3] = 3
	a.break_chain(3)
	var before: int = a.best
	a.start(56)
	check(before > 0 and a.best == before and a.score == 0, "retry resets the run but preserves the record")
	a.start(765)
	a.place(8)
	var swapped: Dictionary = JSON.parse_string(JSON.stringify(a.snapshot()))
	check(b.restore(swapped), "save restores from real JSON")
	a.place(9)
	b.place(9)
	check(a.next_part == b.next_part and a.cells == b.cells, "saving restores the exact RNG feed")
	print("Scrap & Cash rules: ", "all checks passed." if failures == 0 else str(failures) + " failed")
	quit(0 if failures == 0 else 1)
