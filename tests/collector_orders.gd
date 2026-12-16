extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func work(y: Yard, seconds: float) -> void:
	for i in roundi(seconds*4.):
		y.tick(.25)

func _initialize() -> void:
	var y := Yard.new()
	if not y.has_method("order_worker"):
		check(false,"Missing persistent orders for individual collectors")
		quit(1)
		return
	y.zone = 1
	y.tool = 1
	y.intro_step = Yard.Intro.DONE
	y.workers = 2
	y.position = Yard.SHOP
	check(not y.call("order_worker",3,-1),"Cannot send a collector to a locked biome")
	check(y.call("order_worker",1,3),"Accept radiators from the Vertedero")
	check(y.call("order_worker",0,-1,true),"Second collector accepts independent Todo order")
	check(y.call("worker_filter")==3 and y.call("worker_filter",true)==-1,"Orders are independent")
	var original := y.stock.duplicate()
	for id in ["shovel","speed","battery","load"]:
		var recipe: Dictionary = y.call("worker_upgrade_recipe",id)
		check(not recipe.is_empty() and not y.call("upgrade_worker",id),"Upgrade requires parts: "+id)
		for kind in recipe:
			y.warehouse[kind] = recipe[kind]
		check(y.call("upgrade_worker",id) and y.call("worker_upgrade_level",id)==1,"Build "+id)
		for kind in recipe:
			check(y.warehouse[kind]==0,"Consumes exactly the recipe for "+id)
	var loaded := Yard.new()
	check(loaded.restore(y.snapshot()) and loaded.call("worker_zone")==1 and loaded.call("worker_upgrade_level","shovel")==1,"Assignments and upgrades survive reload")

	for i in 220:
		y.tick(.25)
		if y.call("worker_load_count")>0:
			break
	check(y.call("worker_load_count")>1,"Shovel fills the rack with several matching real parts")
	check(y.call("order_worker",0,-1) and y.call("worker_zone")==0,"Accept next order while carrying without diverting existing cargo")
	for i in y.sites.size():
		if y.sites[i].zone==1 and y.sites[i].part!=3:
			check(y.stock[i]==original[i],"Filtered collector ignored other parts")
	var saved := Yard.new()
	check(saved.restore(y.snapshot()) and saved.call("worker_load_count")==y.call("worker_load_count"),"Collected pieces are not lost on reload")
	work(saved,43.)
	check(saved.warehouse[3]>0,"Filtered pieces arrive intact in storage")
	check(saved.cash>0,"Todo from Desguace goes to the working press and pays out")

	var remote := Yard.new()
	remote.zone = 1
	remote.tool = 1
	remote.intro_step = Yard.Intro.DONE
	remote.workers = 1
	remote.position = Yard.SHOP
	check(remote.call("order_worker",1,-1),"Can assign an open zone before repairing its tolva")
	var before := remote.stock.duplicate()
	work(remote,8.)
	check(before==remote.stock and remote.cash==0,"No remote cash or removed parts without repaired transport")
	remote.freight.open_mask = 1
	for i in 240:
		remote.tick(.25)
		if remote.freight.station_busy(0):
			break
	check(remote.freight.station_busy(0),"Unfiltered remote collector physically delivers to the repaired tolva")
	work(remote,13.)
	check(remote.cash>0,"Freight pays only after processing")
	print("Collector orders: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
