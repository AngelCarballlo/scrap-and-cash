extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	y.cash = 800
	y.position = y.SHOP
	y.bag[1] = 1
	y.warehouse[2] = 1
	check(not y.buy("dog") and not y.install(2,1),"Opening night has no paid help")
	check(not y.rewire() and y.bag[1]==1,"No partial repairs")
	y.position = y.REST
	y.energy = 0
	check(y.close_shift(),"Sleep")
	y.tick(43.)
	check(y.watch.barks==0 and y.watch.stopped==0 and y.watch.lost==172,"No passive help")
	for e in y.watch.enemies:
		check(e.panel in [1,4],"Existing gaps take priority")
	y.position = y.SHOP
	var funds := y.cash
	y.cash=y.COIL_REPAIR_COST-1
	check(not y.rewire() and y.cash==y.COIL_REPAIR_COST-1,"Insufficient cash leaves the coil broken")
	y.cash=funds
	check(y.rewire() and not y.rewire() and y.watch.towers[0]==1,"Repair once")
	check(y.bag[1]==1 and y.warehouse[2]==1 and y.cash==funds-y.COIL_REPAIR_COST,"Exact repair cost")
	check(y.buy("dog") and not y.buy("dog"),"Buy once")
	for i in [1,4]:
		y.bag[1] = 1
		y.bag[2] = 1
		check(y.mend(i),"Mend the mesh")
	check(y.watch.gaps()==0,"No gap")
	var copy := Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and copy.dog and copy.watch.towers[0]==1,"Purchases persist")
	copy.position = copy.REST
	copy.energy = 0
	check(copy.close_shift(),"Second night")
	copy.tick(1.9)
	check(copy.watch.barks==0 and copy.watch.entered==0,"Dog waits inside")
	copy.tick(42.)
	check(copy.watch.gaps()>0 and copy.watch.barks>0,"Breach triggers pursuit")
	print("Night simulation failures ",failures)
	quit(int(failures>0))
