extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func _initialize() -> void:
	var y := Yard.new()
	if not y.has_method("move_warehouse_piece"):
		expect(false,"The warehouse only moves the whole sack")
		quit(1)
		return
	y.bag[0] = 2
	y.bag[1] = 2
	expect(not y.move_warehouse_piece(1,true),"Cannot put parts in the remote warehouse")
	y.position = Yard.STASH
	expect(y.move_warehouse_piece(1,true) and y.bag[1]==1 and y.warehouse[1]==1 and y.bag[0]==2,"One cable is stored, not the whole mixed load")
	var serial: int = y.serial
	expect(not y.move_warehouse_piece(-1,true) and not y.move_warehouse_piece(y.bag.size(),true) and y.serial==serial,"Invalid part indices do not affect either store")
	y.phase = "night"
	expect(not y.move_warehouse_piece(1,false),"Cannot retrieve in combat")
	y.phase = "day"
	y.energy = 0
	expect(not y.move_warehouse_piece(1,false) and y.warehouse[1]==1,"Exhaustion blocks a transfer without loss")
	y.energy = 100
	y.warehouse[0] = y.storage_capacity()-2
	expect(not y.move_warehouse_piece(1,true) and y.bag[1]==1,"A full warehouse does not consume a piece")
	y.warehouse[0] = 0
	y.bag[0] = 5
	expect(not y.move_warehouse_piece(1,false),"A seven-kilogram bag cannot add a two-kilogram cable")
	y.bag[0] = 2
	y.position = Yard.SCALE
	expect(y.feed()==4,"Only unreserved parts enter the press")
	y.tick(4)
	expect(y.cash==19 and y.warehouse[1]==1,"Sale pays $19 and preserves the reserved cable")
	y.position = Yard.STASH
	expect(y.move_warehouse_piece(1,false) and y.bag[1]==1 and y.warehouse[1]==0,"Retrieve only the reserved cable")
	print("Selective warehouse transfer: ", "PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
