extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func _initialize() -> void:
	var y := Yard.new()
	y.zone=3
	y.tool=3
	y.position=Yard.COAST.DISPATCH
	y.bag[9]=1
	y.bag[1]=2
	y.warehouse[0]=y.storage_capacity()-3
	expect(not y.at_dispatch() and y.stash_all()==0,"Having the zone doesn't use the unbuilt project")
	y.projects["dispatch"]=true
	var base: Dictionary=y.snapshot()
	expect(y.at_dispatch() and y.dispatch_load_kg()==2 and y.snapshot()==base,"Preview finds one fitting cable, not the heavier compressor, and has no side effects")
	expect(y.stash_all()==1 and y.bag[1]==1 and y.bag[9]==1 and y.stored()==y.storage_capacity()-1,"The same finite warehouse accepts one unit and leaves the excess in the sack")
	expect(y.withdraw()==0 and not y.can_move_warehouse_piece(0,false),"The freight siding can't withdraw stock")
	expect(y.stash_all()==0 and y.dispatch_load_kg()==0 and y.cash==0 and y.day_mass==0,"Can't resend the same unit or exceed capacity, pay, or progress shift")
	y.phase="night"
	expect(not y.at_dispatch() and y.stash_all()==0,"The siding can't handle cargo at night")
	var restored := Yard.new()
	expect(restored.restore(base) and restored.at_dispatch() and restored.dispatch_load_kg()==2,"Projects already saved as installed gain the actual siding without a new flag or recipe")
	print("Existing dispatch saves and finite shared storage: ","FAIL" if failures else "PASS")
	quit(1 if failures else 0)
