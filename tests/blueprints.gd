extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	y.zone = 3
	y.ridge_open = true
	y.circuits[Yard.Siding.ORE]=Yard.Siding.COMPLETE
	y.cash = 10000
	y.car_repaired = true
	y.shovel.repaired = true
	y.boat.repaired = true
	y.digger.repaired = true
	for i in [8,9,10,11]:
		var id: String = ["bucket","hold","grip","grab"][i-8]
		y.position = Yard.SHOP
		check(not y.buy(id),"No plan for "+id)
		if i==9:
			y.boat.at = y.Recovery.ISLAND+Vector2.RIGHT*1.5
			y.position = y.boat.at
			y.driving = true
			y.boat.occupied = true
			check(y.boat.use(y),"Disembark")
		else:
			y.position = Yard.COAST.CACHES[i][0]
		y.tool = 1
		check(y.recover()==-1,"Check tool")
		y.tool = 3
		var before := y.cash
		check(y.recover()==i and y.recover()==-1,"Explicit unlock")
		if i==9:
			check(y.boat.use(y),"Back to boat")
			y.boat.at = Vector2(-9.,-43.)
			y.position = y.boat.at
			check(y.boat.use(y),"Back to port")
		y.position = Yard.SHOP
		var price := y.price(id)
		if id=="grip":
			y.bag[5] = 1
			y.warehouse[2] = 2
		check(y.buy(id) and not y.buy(id),"One upgrade per plan")
		check(y.cash==before+Yard.COAST.CACHES[i][2]-price,"One payment")
	var copy := Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Save upgrades")
	check(copy.bike_grip and copy.shovel.capacity()==60 and copy.boat.capacity()==3 and copy.digger.capacity()==3,"Upgrade effect")
	var malformed := y.snapshot()
	malformed.salvage = 0
	check(not copy.restore(malformed),"No upgrades without plans")
	quit(int(failures>0))
