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
	expect(not lone.request_worker_freight(9,true),"No job without a second hire")
	var y:=established()
	y.stock.fill(0)
	y.stock[18]=1
	y.stock[21]=1
	y.stock[2]=1
	expect(y.request_worker_freight(9,true) and not y.request_worker_freight(9),"One freight order at a time")
	expect(y.freight_source(9)==18 and y.worker_has_freight(true),"Primary source locked")
	for i in 200:
		y.tick(.25)
		if y.worker_cargo[1]>=0:
			break
	expect(y.worker_cargo[1]==18 and y.stock[18]==0 and y.stock[21]==1,"Reserve exactly one unit on arrival")
	var loaded:=Yard.new()
	expect(loaded.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Restore both workers mid-route")
	for i in 300:
		loaded.tick(.25)
	expect(loaded.cash==Yard.PARTS[9][2]+Yard.PARTS[2][2],"Two direct sales without duplication")
	expect(loaded.worker_freight==-1 and loaded.stock[21]==1,"Order ends without taking alternate stock")
	expect(loaded.request_worker_freight(9,true) and loaded.freight_source(9)==21,"Next order selects the other pile")
	expect(loaded.cancel_worker_freight() and loaded.stock[21]==1,"Cancel before pickup")
	quit(int(failures>0))
