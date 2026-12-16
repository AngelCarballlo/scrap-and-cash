extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	y.zone = 2
	y.cash = 1000
	y.position = y.shovel.at
	y.bag[0] = 1
	y.bag[2] = 1
	y.warehouse[3] = 1
	check(y.use_loader() and y.use_loader() and y.shovel.occupied,"Repair then occupy")
	var stock: int = y.stock[0]
	y.position = y.sites[0].at+Vector2.UP
	y.shovel.at = y.position
	y.shovel.speed = 1.
	y.shovel.heading = PI
	check(not y.shovel.scoop(y),"Rear pickup refused")
	y.shovel.heading = 0.
	check(y.shovel.scoop(y) and not y.shovel.scoop(y) and y.stock[0]==stock-1,"One physical piece")
	check(not y.shovel.start_dump(y),"Outside crusher")
	y.energy = 0
	y.position = Yard.SCALE
	y.shovel.at = y.position
	var before := y.cash
	check(y.shovel.start_dump(y) and not y.exit_car(),"Lock during unload")
	y.tick(.6)
	var copy := Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and copy.shovel.occupied,"Restore mid dump")
	copy.tick(.65)
	check(copy.cash==before and copy.mass_pending==1 and copy.kg()==1 and copy._mass(copy.shovel.cargo)==0,"Transfer without credit or bag loss")
	check(not copy.shovel.start_dump(copy),"No duplicate batch")
	var due := copy.money_pending
	check(y.restore(copy.snapshot()),"Restore processing")
	y.tick(30.)
	y.tick(30.)
	check(y.cash==before+due and due>0 and y.mass_pending==0 and y.energy==0,"One payout without energy")
	var invalid := y.snapshot()
	invalid.loader.cargo[0] = 49
	check(not copy.restore(invalid),"Reject overcapacity")
	quit(int(failures>0))
