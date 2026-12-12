extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func _initialize() -> void:
	var y := Yard.new()
	y.boots=1
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.tool=2
	y.day=6
	y.position=Yard.SHOP
	y.cash=1580
	if not y.has_method("workshop_kit_reserved"):
		expect(false,"There is no two-helper stock reservation")
		quit(1)
		return
	expect(y.buy("worker") and not y.set_worker_focus(Yard.WORKER_KIT,true),"A single hire retains its existing behavior")
	expect(y.buy("worker") and y.set_worker_focus(Yard.WORKER_KIT),"A second hire is available only through the usual upgrade")
	expect(not y.set_worker_focus(Yard.WORKER_KIT,true),"The jobs can't duplicate a specialized role")
	y.worker_clock=4.25
	expect(y.set_worker_focus(Yard.WORKER_ORDER,true) and y.worker_clock==7.0,"Opting in preserves primary route progress and starts the second route")
	y.warehouse[0]=y.storage_capacity()-2
	y.worker_clock=14.0
	y.second_clock=14.0
	var cable_index := y.worker_site()
	var cable_stock: int = y.stock[cable_index]
	y.tick(.25)
	expect(y.stored()==y.storage_capacity() and y.warehouse[1]==1 and y.stock[cable_index]==cable_stock-1,"Simultaneous arrivals resolve against the same finite remaining stock and weight")
	expect(y.second_clock==14.0 and y.worker_site(true)==-1,"Blocked second hire waits without carrying phantom pieces")
	y.warehouse[0]-=2
	y.tick(.25)
	expect(y.warehouse[1]==2 and y.second_clock==0.0,"Freeing exact weight lets the waiting second hire deliver")
	expect(y.workshop_order_missing().get(1)==1 and y.workshop_order_missing().get(2)==1,"The repair reserve isn't counted as workshop stock")
	var snapshot: Dictionary = y.snapshot()
	var loaded := Yard.new()
	expect(loaded.restore(snapshot) and loaded.second_focus==Yard.WORKER_ORDER and loaded.second_clock==0.0 and loaded.workshop_kit_reserved(),"The split and stock reservation survive save roundtrip")
	loaded.position=Yard.SHOP
	expect(loaded.set_worker_focus(Yard.WORKER_SUPPORT,true) and loaded.worker_interval()==8.5 and loaded.worker_site(true)==-1,"Returning to Support keeps first order, recovers old speed and clears second trip")
	var old := snapshot.duplicate()
	old.erase("second_focus")
	old.erase("second_clock")
	expect(loaded.restore(old) and loaded.worker_focus==Yard.WORKER_KIT and loaded.worker_interval()==8.5,"Legacy saves retain the existing speed boost and first assignment")
	snapshot["second_clock"]=15
	expect(not loaded.restore(snapshot),"Invalid second trip data isn't loaded")
	snapshot["second_clock"]=0
	snapshot["second_focus"]=Yard.WORKER_KIT
	expect(not loaded.restore(snapshot),"Conflicting saved roles aren't loaded")
	print("Second crew assignments, capacity, and legacy save: ","FAIL" if failures else "PASS")
	quit(1 if failures else 0)
