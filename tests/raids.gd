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
	check(not y.buy("dog") and not y.buy("fence"),"Opening night has no paid help")
	y.position = y.REST
	y.energy = 0
	check(y.close_shift(),"Sleep")
	y.tick(43.)
	check(y.watch.barks==0 and y.watch.stopped==0 and y.watch.lost==172,"No passive help")
	for e in y.watch.enemies:
		check(e.panel in [1,4],"Existing gaps take priority")
	y.position = y.SHOP
	var funds := y.cash
	for command in ["rewire","install","mend_post"]:
		check(not y.has_method(command),"No alternate post purchase or repair: "+command)
	for id in ["tower","mortar","coil","flak"]:
		check(not y.buy(id),"The store cannot sell a Foundry defense: "+id)
	check(y.cash==funds and y.bag[1]==1 and y.warehouse[2]==1,"Rejected purchases consume nothing")
	check(y.buy("dog") and not y.buy("dog"),"Buy once")
	for i in [1,4]:
		y.bag[1] = 1
		y.bag[2] = 1
		check(y.mend(i),"Mend the mesh")
	check(y.watch.gaps()==0,"No gap")
	var copy := Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and copy.dog and copy.watch.towers.count(0)==5,"Tuerca persists without a starter post")
	copy.position = copy.REST
	copy.energy = 0
	check(copy.close_shift(),"Second night")
	copy.tick(1.9)
	check(copy.watch.barks==0 and copy.watch.entered==0,"Dog waits inside")
	copy.tick(42.)
	check(copy.watch.gaps()>0 and copy.watch.barks>0,"Breach triggers pursuit")
	print("Night simulation failures ",failures)
	quit(int(failures>0))
