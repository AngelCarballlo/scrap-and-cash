extends SceneTree
const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func _initialize() -> void:
	for day in [9,10,15]:
		var y := Yard.new()
		y.zone = 2
		y.day = day
		y.position = Yard.REST
		y.energy = 0
		y.cash = 1600
		y.watch.panels.fill(0)
		check(y.close_shift() and not y.watch.is_expanded,"Unexpanded night %d"%day)
		y.tick(16.1)
		if day==15:
			# Trigger both king rallies before he crosses the perimeter.
			var king := y.watch.enemies.size()-1
			for i in 31:
				check(y.watch.tap(king),"The king can be hit before crossing")
		y.tick(42.)
		var expected := 17 if day==15 else (13 if day==10 else 12)
		check(y.last_shift.crossed==expected,"Night %d: %d raiders crossed, expected %d" % [day,y.last_shift.crossed,expected])
		var raw: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
		var copy := Yard.new()
		check(copy.restore(raw) and copy.last_shift==y.last_shift and copy.cash==y.cash,"Night %d: load the %d-entry report and exact balance" % [day,expected])
		raw.last_shift.crossed += 1
		check(not copy.restore(raw),"An impossible extra entry is rejected on night %d"%day)
	print("Raid receipt: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
