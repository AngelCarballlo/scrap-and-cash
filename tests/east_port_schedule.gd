extends SceneTree
const Yard := preload("res://scripts/yard.gd")
func _initialize():
	var y := Yard.new()
	var failures := 0
	for d in range(1,10):
		y.day=d
		y.visit_time=3.
		y.arms_port_day=0
		if y.merchant_present()!=(d>=3 and d%2==1):
			failures+=1
		y.arms_port_day=d
		if y.merchant_present()!=(d>=3 and d%2==1):
			failures+=1
	if failures:
		printerr("Visits depend on repairs or the wrong calendar")
	quit(int(failures>0))
