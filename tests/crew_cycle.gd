extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	y.zone = 2
	y.day = 2
	y.workers = 2
	y.position = Yard.SHOP
	y.energy = 50
	y.stock.fill(0)
	y.stock[1] = 1
	y.stock[2] = 1
	check(y.set_worker_focus(1) and y.set_worker_focus(2,true),"Independent assignments")
	y.add_solid(Rect2(-1.9,5.6,.5,1.8))
	for i in 29:
		y.tick(.25)
	check(y.worker_cargo==[1,2] and y.stock[1]+y.stock[2]==0 and y.cash==0,"Two real pieces in transit")
	check(not y.set_worker_focus(-1) and not y.can_work(1,false),"No competing claim")
	for path in y.worker_paths:
		for point in path:
			check(not y.solids[0].has_point(point),"Routes avoid solids")
	var clone := Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and clone.worker_cargo==[1,2],"Restore cargo")
	for i in 120:
		clone.tick(.25)
	check(clone.cash==Yard.PARTS[1][2]+Yard.PARTS[2][2] and clone.worker_cargo==[-1,-1],"One sale per piece")
	quit(int(failures>0))
