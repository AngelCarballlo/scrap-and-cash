extends SceneTree
const Yard = preload("res://scripts/yard.gd")
const Save = preload("res://scripts/local_save.gd")
var failures := 0

func check(ok: bool, label_: String) -> void:
	print(("PASS " if ok else "FAIL "),label_)
	if not ok:
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	y.day = 505
	y.phase = "night"
	y.watch.begin(y)
	for i in 100:
		y.night_loot.append({"kind":3,"cash":75,"x":5.,"z":9.})
	var old = Yard.new()
	check(old.restore(JSON.parse_string(JSON.stringify(y.snapshot()))), "100 previous pickups load")
	var boss: Dictionary = y.watch.enemies[-1]
	boss.state="breach"
	boss.panel=3
	boss.at=Vector2(5.,9.)
	y.watch._hurt(boss,999,"defense")
	y.tick(42.)
	check(y.phase=="day" and y.night_loot.size()==101, "actual boss drop crosses 100 at dawn")
	var data := y.snapshot()
	var payload := Save._encode_browser_snapshot(y)
	check(payload.to_utf8_buffer().size() < Save.MAX_BYTES and not payload.is_empty(), "ordinary web envelope is within byte cap")
	print("bytes=",payload.to_utf8_buffer().size()," drops=", y.night_loot.size())
	var fresh := Yard.new()
	check(Save._read_browser_payload(payload,fresh)==Save.BrowserRead.OK, "101 pending awards reopen from the browser save")
	if fresh.night_loot.size()==101:
		var before := fresh.cash+fresh.cash_claim
		fresh.position=Vector2(5.,9.)
		fresh.collect_night_loot()
		check(fresh.watch_modules[1]==1 and fresh.night_loot.is_empty() and fresh.cash+fresh.cash_claim-before==8000,"collect every coin, one boss module, leave no duplicate")
		fresh.collect_night_loot()
		var again := Yard.new()
		check(Save._read_browser_payload(Save._encode_browser_snapshot(fresh),again)==Save.BrowserRead.OK and again.cash+again.cash_claim-before==8000 and again.watch_modules[1]==1, "second load and touch do not duplicate")
	var bad: Dictionary = data.duplicate(true)
	bad.night_loot[100].kind=4
	check(not Yard.new().restore(bad),"invalid 101st reward is still rejected")
	quit(1 if failures>0 else 0)
