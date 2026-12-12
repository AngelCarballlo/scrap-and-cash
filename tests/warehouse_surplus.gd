extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	var y = Yard.new()
	if not y.has_method("withdraw_surplus") or not y.has_method("surplus_load_kg"):
		printerr("FAIL: warehouse has no way to deliberately leave a review kit")
		quit(1)
		return
	y.boots=1
	y.service_jig=true
	y.workshop_order_done=true
	y.intro_step=Yard.Intro.DONE
	y.position=Yard.STASH
	y.warehouse[0]=1
	y.warehouse[1]=2
	y.warehouse[2]=2
	var before:Dictionary=y.snapshot()
	expect(y.surplus_load_kg()==6 and y.snapshot()==before,"Preview counts the available 6kg without moving any pieces or money")
	expect(y.withdraw_surplus()==3 and y.kg()==6 and y.warehouse[1]==1 and y.warehouse[2]==1,"Move the excess, leave one cable and tube")
	expect(y.withdraw_surplus()==0 and y.cash==0,"No second withdrawal or fake receipt after all excess is gone")
	expect(y.stash_all()==3,"The reversible trip can be put back into the warehouse normally")
	y.bag[0]=y.capacity()-2
	expect(y.surplus_load_kg()==2 and y.withdraw_surplus()==1,"A tube too large does not exclude the cable that fits")
	expect(y.warehouse[2]==2 and y.warehouse[1]==1 and y.kg()==y.capacity(),"Stay within capacity even after prioritizing the heavy item")
	y.bag.fill(0)
	y.position=Yard.SHOP
	expect(y.withdraw_surplus()==0,"No remote withdrawal")
	y.position=Yard.STASH
	y.phase="night"
	expect(y.withdraw_surplus()==0,"The new control works only during the day")
	y.phase="day"
	y.service_jig=false
	expect(y.withdraw_surplus()==0,"The option unlocks with the maintenance kit, after the first order")
	y.service_jig=true
	expect(y.withdraw()==3 and y.warehouse[1]==0 and y.warehouse[2]==0 and y.warehouse[0]==1,"Explicit take-all ignores reserve but respects capacity")
	print("Withdrawal above the maintenance reserve: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
