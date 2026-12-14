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
	y.position = y.Conveyor.PANEL
	y.tool = 2
	y.energy = 0
	y.bag[0] = 2
	y.stock.fill(0)
	y.stock[12] = 1
	check(not y.conveyor.toggle(y),"Requires belt")
	y.belt = 1
	check(y.conveyor.toggle(y),"Connected")
	y.tick(.1)
	check(y.stock[12]==0 and y.conveyor.source==12,"Reserve once")
	y.conveyor.toggle(y)
	y.tick(30.)
	check(y.mass_pending==0 and y.cash==0,"Paused in transit")
	var copy := Yard.new()
	check(copy.restore(y.snapshot()) and copy.conveyor.toggle(copy),"Resume")
	copy.tick(4.)
	check(copy.kg()==2 and copy.cash==0 and copy.conveyor.processing,"Independent processing")
	var earned := copy.money_pending
	check(y.restore(copy.snapshot()),"Restore batch")
	for i in 20:
		y.tick(10.)
	check(y.cash==earned and earned>0 and y.stock[12]==0 and y.mass_pending==0,"Finite supply")
	quit(int(failures>0))
