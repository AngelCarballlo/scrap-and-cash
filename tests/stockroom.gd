extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok:bool,why:String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func _initialize() -> void:
	var y = Yard.new()
	if not y.has_method("drop_piece"):
		check(false,"Backpack drops cannot be saved or retrieved")
		quit(1)
		return
	y.position = y.HOME
	y.bag[1] = 4
	check(not y.move_warehouse_piece(1,true),"No wireless storage from the yard")
	y.position = y.STOCKROOM
	y.energy = 0
	check(y.near_stockroom() and y.move_warehouse_piece(1,true) and y.bag[1]==3 and y.warehouse[1]==1,"A transfer only moves the selected piece and doesn't need energy")
	y.warehouse[2]=10
	y.warehouse[0]=1
	check(not y.move_warehouse_piece(1,true) and y.bag[1]==3 and y.stored()==33,"An overfull transfer makes no changes")
	y.warehouse[2]=0
	y.warehouse[0]=0
	y.bag[0]=2
	check(not y.move_warehouse_piece(1,false) and y.warehouse[1]==1 and y.kg()==8,"A full bag rejects retrieval")
	y.position = y.HOME
	check(y.drop_piece(1) and y.drop_piece(1) and y.ground_drops.size()==1 and y.ground_drops[0].count==2,"A drop atomically moves the selected piece into a nearby stack")
	for i in 180:
		y.walk_and_collect(Vector2.ZERO,1./60.)
	check(y.bag[1]==1 and y.ground_drops[0].count==2,"No automatic pickup, even after several seconds")
	var raw:Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	check(raw.version == 6,"Older builds cannot mistake a new warehouse for money to refund")
	var saved = Yard.new()
	check(saved.restore(raw),"New storage and ground save opens")
	check(saved.bag[1]==1 and saved.warehouse[1]==1 and saved.ground_drops[0].count==2 and saved.cash_claim==0,"Saving preserves both stores and doesn't refund materials")
	saved.position = saved.ground_drops[0].at
	var energy: int=saved.energy
	check(saved.pickup_drop(0) and saved.bag[1]==2 and saved.ground_drops[0].count==1 and saved.energy==energy,"Tap recovers a previously owned piece without another extraction cost")
	check(saved.pickup_drop(0) and saved.ground_drops.is_empty() and not saved.pickup_drop(0),"The last pickup removes the drop and cannot be duplicated")
	var legacy:Dictionary = raw.duplicate(true)
	legacy.erase("storage_layout")
	legacy.version=5
	legacy.erase("ground_drops")
	check(saved.restore(legacy) and saved.stored()==0 and saved.cash_claim==11,"Old storage follows the old one-time payout")
	var migrated:Dictionary = JSON.parse_string(JSON.stringify(saved.snapshot()))
	check(saved.restore(migrated) and saved.cash_claim==11 and saved.stored()==0,"The migrated save never pays the same parts again")
	var bad:Dictionary = raw.duplicate(true)
	bad.ground_drops[0][1]=1000
	check(not saved.restore(bad) and saved.cash_claim==11,"Malformed drop saves are rejected without overwriting linked progress")
	print("Stockroom conservation and legacy migration: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
