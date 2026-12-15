extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func press_for(y, n: int, step := .25) -> void:
	for i in n:
		y.tick(step)

func copy_yard(y):
	var clone = Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))), "Freight save can load via JSON")
	return clone

func _initialize() -> void:
	var y = Yard.new()
	if not y.has_method("begin_freight_repair"):
		check(false, "Paid stations and free freight are not available")
		quit(1)
		return
	var f = y.freight
	var west: Vector2 = f.STATIONS[0]
	var east: Vector2 = f.STATIONS[1]
	for i in f.STATIONS.size():
		check(y.Road.open(f.STATIONS[i], i+1), "Each station is on walkable unlocked terrain")
	y.intro_step = y.Intro.DONE
	y.cash = 1000
	y.position = west
	check(y.near_freight()==-1 and not y.begin_freight_repair(0), "Vertedero is not available before opening the bridge")
	y.zone = 1
	y.position = west+Vector2.RIGHT*3
	check(not y.begin_freight_repair(0), "Cannot buy a remote station from outside the intake range")
	y.position = west
	check(y.near_freight()==0 and y.begin_freight_repair(0) and y.cash==680, "Pay once for the first repair")
	check(not y.begin_freight_repair(0) and not y.dispatch_freight(0) and y.cash==680, "No double bill and no early dispatch")
	press_for(y,4)
	y=copy_yard(y)
	check(y.freight.building==0 and y.freight.build_left>0., "A repair resumes after reload")
	press_for(y,40)
	check(y.freight.repaired(0) and y.state_event=="freight_repaired" and y.event_value==0 and y.event_part==1, "First repair emits the tutorial flag once")
	press_for(y,19)
	y=copy_yard(y)
	check(y.freight.repaired(0) and not y.begin_freight_repair(0) and y.cash==680 and y.state_event!="freight_repaired", "Completed repairs are permanent and don't replay")
	y.bag[0]=4
	var expected: int = y._sale_amount(y.Port.MAIN)
	var before_stock: Array = y.stock.duplicate()
	check(y.dispatch_freight(0) and y.cash==680 and y.kg()==0 and y.stock==before_stock, "Dispatch consumes the sack once without a fee or extra world harvest")
	y.bag[0]=1
	check(not y.dispatch_freight(0) and y.kg()==1, "A sent lot occupies the station until it reaches the press")
	y=copy_yard(y)
	check(y.freight.jobs.size()==1 and y.freight.jobs[0].mass==4 and y.freight.jobs[0].value==expected, "Saved shipment retains full un-taxed price")
	press_for(y,34)
	check(y.cash==680 and y.freight.active_origin==0 and y.mass_pending==4, "Arrival enters the real press without credit before processing")
	y=copy_yard(y)
	press_for(y,12)
	check(y.cash==680+expected and y.mass_total==4 and y.freight.active_origin==-1, "An active saved shipment sells exactly once")
	press_for(y,50)
	check(y.cash==680+expected and y.mass_total==4, "No repeated payout")
	y.zone=2
	y.position=east
	y.cash=2000
	check(y.begin_freight_repair(1) and y.cash==1350, "Central station is independently repairable")
	press_for(y,30)
	check(y.freight.repaired(1) and y.event_part==0, "Second repair does not show tutorial")
	y.position=west
	y.bag[0]=7
	check(y.dispatch_freight(0), "First of two stations can dispatch")
	y.position=east
	y.bag[0]=8
	check(y.dispatch_freight(1) and y.freight.jobs.size()==2, "Second biome can add its own cargo")
	y.position=y.SHOP
	y.bag[6]=1
	y.warehouse[8]=1
	check(y.buy_press_upgrade() and y.freight.press_upgraded and y.cash==1350 and not y.buy_press_upgrade(), "The extra intake is a permanent parts-only purchase")
	y.position=y.SCALE
	y.bag[0]=7
	check(y.feed_touched(y.Port.MAIN)==7 and y.mass_pending==7, "Existing feed still starts the main press immediately")
	y.bag[0]=3
	check(y.feed_touched(y.Port.MAIN)==3 and y.mass_pending==7 and y.freight.waiting.mass==3 and y.kg()==0, "Upgrade accepts only one waiting load rather than replacing the live load")
	y.bag[0]=1
	check(y.feed_touched(y.Port.MAIN)==0 and y.kg()==1, "A full second mouth cannot absorb another sack")
	y=copy_yard(y)
	var order := PackedInt32Array()
	for i in 120:
		var old_origin: int=y.freight.active_origin
		y.tick(.25)
		if y.freight.active_origin>=0 and y.freight.active_origin!=old_origin:
			order.append(y.freight.active_origin)
	check(Array(order)==[0,1] and y.mass_total==29 and y.kg()==1, "Local and remote work retain order and stock without overlaps")
	var broken: Dictionary=y.snapshot()
	broken.freight.jobs=[{"station":3,"remaining":9.,"mass":7,"value":10}]
	check(not y.restore(broken) and y.cash>0, "Invalid locked-station shipment is rejected without replacing the state")
	var old: Dictionary=y.snapshot()
	old.erase("freight")
	var clean=Yard.new()
	check(clean.restore(old) and not clean.freight.press_upgraded and clean.freight.jobs.is_empty(), "Existing v5 saves load without freight fields")
	# The remote intake can take a full pala without tossing the hand inventory.
	y.position=west
	y.driving=true
	y.shovel.repaired=true
	y.shovel.occupied=true
	y.shovel.at=west
	y.shovel.cargo[2]=16
	y.shovel.dump_left=.5
	check(y.near_freight()==0 and not y.dispatch_freight(0), "Cannot dispatch a loader mid-unload")
	y.shovel.dump_left=0.
	check(y.freight_load()==48 and y.dispatch_freight(0) and y.kg()==1 and y.freight_load()==0, "Loader sends its 48 kg, retaining the player's hand inventory")
	y=copy_yard(y)
	check(y.freight.jobs.size()==1 and y.freight.jobs[0].mass==48 and y.shovel.occupied, "Heavy loader shipment and occupied vehicle round-trip through save")
	print("Freight repair, transfer, upgrade and save: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
