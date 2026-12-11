extends SceneTree

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/yard_energy.gd"):
		printerr("FAIL: energy and cadence model missing")
		quit(1)
		return
	var e = load("res://scripts/yard_energy.gd")
	var ok: bool = e.cost(0,0) == 0 and e.spend(0,0,0) == 0
	ok = ok and e.cost(9,0)>e.cost(1,0) and e.cost(9,0)>e.cost(9,1) and e.cost(9,1)>e.cost(9,2) and e.cost(9,2)>0
	ok = ok and e.spend(100,9,2)>e.spend(100,9,0) and e.spend(2,9,0)==0
	ok = ok and e.seconds(1.0,3,100,0,9)<e.seconds(1.0,2,100,0,9)
	ok = ok and e.seconds(1.0,3,0,0,9)>e.seconds(1.0,3,100,0,9) and e.seconds(1.0,3,0,0,9)<2.0
	ok = ok and is_equal_approx(e.seconds(.2,0,0,0,0),e.seconds(.2,0,100,0,0))
	ok = ok and e.cost(-1,15) == 0 and e.spend(-5,9,0)==0
	if not ok:
		printerr("FAIL: free common scrap, tool speed, efficiency or exhausted work invariants")
		quit(1)
		return
	print("Energy checks: tool pace, upgrade savings, fatigue, free recovery scrap PASS")
	quit()
