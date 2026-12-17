extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool,reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

func _initialize() -> void:
	var y = Yard.new()
	if not ("dynamo" in y):
		printerr("No workshop in the active Yard")
		quit(1)
		return
	y.civic.start_new()
	y.day=4
	y.tool=1
	y.zone=1
	y.energy=68
	y.bag[23]=1
	y.warehouse[12]=2
	y.bag[13]=1
	y.position=y.dynamo.FRONT
	check(not y.dynamo.install(y,0,[0,1,1,0]),"Expansion is required")
	y.civic._built=3
	y.position=Yard.SHOP
	check(not y.dynamo.install(y,0,[0,1,1,0]),"Cannot fit from the normal store")
	y.position=y.dynamo.FRONT
	check(not y.dynamo.install(y,0,[0,0,1,0]) and y.bag[23]==1 and y.warehouse[12]==2,"Cannot borrow from the other lane silently")
	check(not y.dynamo.install(y,0,[0,1,1,-1]) and y.bag[13]==1,"Empty socket does not consume stock")
	y.warehouse[12]=1
	check(not y.dynamo.install(y,0,[0,1,1,0]),"One copper cannot fill two sockets")
	y.bag[12]=1
	check(y.dynamo.install(y,0,[0,1,0,0]) and y.dynamo.level==1 and y.kg()==0 and y.stored()==0,"Consumes exactly selected sources once")
	check(not y.dynamo.install(y,0,[0,1,0,0]) and y.energy==68 and y.cash==0,"No repeat purchase or extra charge")
	for stage in [1,2]:
		for part in y.dynamo.RECIPES[stage]:
			y.warehouse[part]+=1
		check(not y.dynamo.install(y,stage,[1,1,1,1]),"Cannot skip to a locked biome")
		y.zone=stage+1
		y.tool=y.zone
		check(y.dynamo.install(y,stage,[1,1,1,1]) and y.stored()==0,"Next biome opens a material-only upgrade")
	check(not y.dynamo.install(y,3,[1,1,1,1]),"Maximum stage is final")
	y.position=y.SCALE
	y.bag[23]=2
	y.bag[24]=2
	check(y.feed()==14 and y.energy==71 and y.dynamo.gain==3 and y.money_pending==128,"Real first intake recharges without changing the sale")
	check(y.feed()==0 and y.energy==71,"Empty intake doesn't pay")
	y.bag[23]=2
	check(y.feed()==0 and y.energy==71,"Busy intake without a queue doesn't pay")
	y.freight.press_upgraded=true
	check(y.feed()==8 and y.energy==73,"Queued personal load pays at handoff")
	var copy = Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and copy.dynamo.level==3 and copy.dynamo.returned==5,"Pending load and partial daily budget survive JSON")
	for i in 55:
		copy.tick(.25)
	check(copy.energy==73 and copy.mass_total==22,"Starting the queued batch cannot pay again")
	copy.energy=0
	copy.bag[10]=1
	check(copy.feed()==12 and copy.energy==0,"No last-effort recharge loop; can still unload at zero")
	copy.energy=49
	copy.dynamo.returned=copy.dynamo.LIMIT[3]-1
	copy.bag[10]=1
	check(copy.feed()==12 and copy.energy==50,"Last return is clamped to the remaining daily budget")
	copy.tick(12.)
	copy.tick(.25)
	copy.bag[23]=1
	check(copy.feed()==4 and copy.energy==50,"Daily budget cannot be overdrawn")
	copy.tick(12.)
	copy.tick(.25)
	copy.tick(2.)
	copy.position=Yard.REST
	check(copy.close_shift(),"Normal end of day")
	copy.tick(43.)
	check(copy.dynamo.returned==0 and copy.energy==copy.max_energy(),"Rearm on actual dawn")
	copy.position=Yard.SCALE
	copy.energy=99
	copy.bag[10]=1
	check(copy.feed()==12 and copy.energy==100 and copy.dynamo.returned==1,"Returns never overfill the pack or debit lost energy")
	copy.tick(6.)
	copy.energy=33
	copy.shovel.repaired=true
	copy.shovel.at=Yard.SCALE
	copy.shovel.occupied=true
	copy.shovel.cargo[23]=3
	check(copy.shovel.start_dump(copy),"Loader starts")
	copy.tick(1.3)
	check(copy.mass_pending==12 and copy.energy==33 and copy.dynamo.gain==0,"Loader does not recover energy")
	copy.shovel.occupied=false
	copy.tick(5.)
	copy.workers=1
	check(copy.order_worker(0,-1),"Collector starts")
	var mass: int=copy.mass_total
	for i in 220:
		copy.tick(.25)
		if copy.mass_total>mass:
			break
	check(copy.mass_total>mass and copy.energy==33 and copy.dynamo.returned==1,"Collector does not pay energy")
	verify_feedback()
	verify_legacy()
	print("Dynamo: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))

func verify_feedback() -> void:
	var y := Yard.new()
	var d = y.dynamo
	d.recover(y,12)
	check(d.gain==0 and d.reason=="Dínamo sin rotor","Level zero explains the missing rotor")
	d.level=1
	y.energy=0
	d.recover(y,12)
	check(d.gain==0 and d.reason=="Batería vacía","Empty battery explains why the lot did not recharge")
	y.energy=y.max_energy()
	d.recover(y,12)
	check(d.gain==0 and d.reason=="Batería llena","A full battery does not use the budget")
	y.energy=50
	d.recover(y,7)
	check(d.gain==0 and "8 kg" in d.reason,"Small lot shows the actual level threshold")
	d.recover(y,12,false)
	check(d.gain==0 and d.reason=="Solo en La Mandíbula","Other outlets explain where to recharge")
	d.returned=d.LIMIT[1]
	d.recover(y,12)
	check(d.gain==0 and d.reason=="Límite diario alcanzado","Spent budget explains zero gain")
	d.reset_day()
	d.recover(y,12)
	check(d.gain==1 and d.reason.is_empty() and d.returned==1,"Successful return replaces stale feedback")

func verify_legacy() -> void:
	var y = Yard.new()
	y.zone=2
	y.day=8
	y.tool=2
	y.civic.start_new()
	y.civic._built=3
	y.bag[7]=1
	y.warehouse[8]=2
	y.shovel.repaired=true
	y.shovel.cargo[15]=2
	y.field.seed_value=14512
	y.field.build(y)
	y.stock[0]-=1
	y.field.masks[0] &= ~8
	var raw:Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	raw.erase("dynamo")
	for key in ["stock","field_masks"]:
		raw[key]=raw[key].slice(0,76)
	for key in ["bag","warehouse"]:
		raw[key]=raw[key].slice(0,23)
	raw.loader.cargo=raw.loader.cargo.slice(0,23)
	var old = Yard.new()
	check(old.restore(raw),"Load an exact pre-workshop save")
	old.field.build(old)
	check(old.field.masks[0]==y.field.masks[0] and old.field.points[0]==y.field.points[0],"Keep original seeded positions and removed slots")
	check(old.dynamo.level==0 and old.bag[7]==1 and old.warehouse[8]==2 and old.shovel.cargo[15]==2 and old.bag[23]==0,"Keep legacy inventories without gifting upgrades")
	check(old.stock[76]==5 and old.stock[77]==5 and raw.stock.size()==76,"Only add new physical deposits; input remains immutable")
	var corrupt: Dictionary=old.snapshot()
	corrupt.dynamo.level=3
	check(not old.restore(corrupt) and old.dynamo.level==0,"Reject upgrades locked by biome")
	raw.bag.pop_back()
	check(not old.restore(raw),"Do not heal malformed legacy vectors")
