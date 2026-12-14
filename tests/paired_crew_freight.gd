extends SceneTree

const Yard:=preload("res://scripts/yard.gd")
var failures:=0

func expect(ok:bool,what:String)->void:
	if not ok:
		failures+=1
		printerr(what)

func established(workers:int=2)->Yard:
	var y:=Yard.new()
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.tool=3
	y.day=8
	y.workers=workers
	y.projects["dispatch"]=true
	y.position=Yard.SHOP
	y.worker_focus=2
	y.day_mass=41
	y.mass_total=485
	return y

func _initialize()->void:
	var lone:=established(1)
	expect(not lone.request_worker_freight(9,true) and not lone.worker_has_freight(),"No second choice without a second hire")
	var y:=established()
	y.worker_clock=4.25
	var stock:int=y.stock[18]
	expect(y.request_worker_freight(9,true) and y.worker_has_freight(true) and not y.worker_has_freight() and y.worker_interval()==14.0 and is_equal_approx(y.worker_clock,7.0),
		"Sending the supporter preserves first work fraction at ordinary speed")
	expect(not y.request_worker_freight(8) and not y.request_worker_freight(8,true) and y.worker_site(true)==18,"Never two simultaneous freight shipments or unasked rerouting")
	var invalid:Dictionary=y.snapshot()
	invalid.workers=1
	expect(not Yard.new().restore(invalid),"Reject a forged second assignee missing their hire")
	invalid=y.snapshot()
	invalid.worker_freight_second=1
	expect(not Yard.new().restore(invalid),"Reject invalid optional flag values")
	for n in range(35):
		y.tick(.25)
	expect(y.warehouse[2]==1 and y.second_clock>8 and y.warehouse[9]==0,"The first does its real light work while the other carries freight")
	var partial:float=y.worker_clock
	expect(y.cancel_worker_freight() and y.second_clock==0.0 and y.worker_interval()==8.5 and is_equal_approx(y.worker_clock,partial*8.5/14.)
		and y.stock[18]==stock and y.warehouse[9]==0,"Explicit cancellation restores support speed and preserves first progress without crediting stock")
	expect(y.request_worker_freight(9,true),"A new explicit trip after cancellation is allowed")
	for n in range(65):
		y.tick(.25)
	var second_before:float=y.second_clock
	var first_before:float=y.worker_clock
	expect(second_before>14.0 and y.stock[18]==stock,"No fake delivery at the old regular-worker duration")
	var loaded:=Yard.new()
	expect(loaded.restore(y.snapshot()) and loaded.worker_freight_second and is_equal_approx(loaded.second_clock,second_before)
		and is_equal_approx(loaded.worker_clock,first_before),"The proper second long-clock and unaffected first clock survive")
	loaded.position=Yard.REST
	expect(loaded.close_shift(),"Ordinary bed can close while the worker is in an unfinished shipment")
	for n in range(12):
		loaded.tick(.25)
	expect(loaded.phase=="night" and loaded.worker_freight_second and loaded.second_clock==second_before and loaded.worker_clock==first_before
		and loaded.stock[18]==stock and loaded.warehouse[9]==0,"Both original clocks pause through the raid; nothing duplicated")
	var overnight:=Yard.new()
	expect(overnight.restore(loaded.snapshot()) and overnight.second_clock==second_before and overnight.worker_has_freight(true),"A true in-progress night snapshot preserves its route")
	for n in range(70):
		overnight.tick(.25)
	expect(overnight.day==9 and overnight.stock[18]==stock-1 and overnight.warehouse[9]==1 and overnight.worker_freight<0
		and not overnight.worker_freight_second and overnight.second_clock==0.0 and overnight.worker_interval()==8.5,"After dawn one delivery retires only its state and restores support")
	var original:=established()
	expect(original.request_worker_freight(9),"Old primary path remains valid")
	var legacy:=original.snapshot()
	legacy.erase("worker_freight_second")
	var prior:=Yard.new()
	expect(prior.restore(legacy) and prior.worker_has_freight() and not prior.worker_has_freight(true),"Old saves without flag continue with the first helper")
	original=established()
	expect(original.request_worker_freight(9,true),"New secondary starts to filled warehouse when authored capacity allows")
	for n in range(40):
		original.tick(.25)
	var halted:float=original.second_clock
	original.warehouse[0]=original.storage_capacity()-original.stored()
	original.tick(.25)
	expect(original.second_clock==halted and original.worker_has_freight(true) and original.stock[18]==stock and original.warehouse[9]==0,
		"Filling storage holds the second worker's place without reserving or respawning any item")
	original.stock[18]=0
	original.tick(.25)
	expect(original.second_clock==0.0 and not original.freight_waits_for_space(true) and original.worker_freight_site==18,
		"A truly exhausted source still resets the countdown without switching the pinned pile")
	print("Paired freight: ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
