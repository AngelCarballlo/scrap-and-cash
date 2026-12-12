extends SceneTree
const Yard=preload("res://scripts/yard.gd")
var failures:=0
func expect(ok:bool,why:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",why)
func _initialize()->void:
	var y:=Yard.new()
	if not y.has_method("fit_service_jig"):
		expect(false,"The workshop order doesn't yet lead to a usable upgrade")
		quit(1)
		return
	y.boots=1
	y.cash=75
	y.warehouse[0]=3
	y.warehouse[1]=2
	y.bag[1]=1
	y.position=Yard.STASH
	expect(not y.fit_service_jig(),"No second project until the first workshop order is delivered")
	y.workshop_order_done=true
	y.integrity=99
	expect(y.jig_repair_edge()==0,"A nearly new press has no extra repair to gain")
	y.integrity=82
	expect(y.jig_repair_edge()==3,"A partially worn press benefits only up to the cap")
	y.integrity=65
	expect(y.jig_repair_edge()==8,"A worn press gets the whole upgrade")

	y.position=Yard.HOME
	expect(not y.fit_service_jig(),"Installation uses the real storehouse bench")
	y.position=Yard.STASH
	expect(y.fit_service_jig() and y.service_jig and y.cash==0 and y.warehouse[0]==0 and y.warehouse[1]==0 and y.bag[1]==1,"Pays once using cash and stocked pieces, without consuming the bag unnecessarily")
	expect(not y.fit_service_jig(),"Cannot pay for an already installed jig")
	y.position=Yard.SERVICE
	y.integrity=65
	expect(y.repair_gain("quick")==23 and y.repair_gain("service")==35,"The jig improves quick repair only")
	expect(y.repair("quick") and y.integrity==88 and y.bag[1]==0,"The new benefit works in the existing explicit repair action")
	var saved:=y.snapshot()
	var loaded:=Yard.new()
	expect(loaded.restore(saved) and loaded.service_jig and loaded.repair_gain("quick")==12,"The fitted jig survives reload and caps repair at full")
	saved.erase("service_jig")
	expect(loaded.restore(saved) and not loaded.service_jig,"Older saves default to no jig")
	saved["service_jig"]=true
	saved["workshop_order_done"]=false
	expect(not loaded.restore(saved),"A malformed save can't use the jig before the order")
	print("Workshop jig project and repair: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
