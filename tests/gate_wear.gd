extends SceneTree
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var model = load("res://scripts/yard.gd")
	var yard = model.new()
	if not yard.has_method("at_gate") or not yard.has_method("repair_gain"):
		printerr("No gate payment or real maintenance choices")
		quit(1)
		return
	yard.cash = 300
	yard.tool = 1
	yard.mass_total = 35
	yard.position = yard.SHOP
	check(not yard.buy("zone") and yard.zone==0,"Zones can't be bought remotely in the shop")
	for side in [-1,1]:
		yard.position = Vector2(side*(yard.GATE_POST_X+1),yard.gate_z()+.45)
		check(not yard.at_gate() and not yard.buy("zone") and yard.cash==300,"The side wall cannot accept payment")
	yard.position = Vector2(0,yard.gate_z()+.45)
	check(yard.at_gate() and yard.buy("zone") and yard.zone==1 and yard.cash==85,"The exact boundary takes the advertised payment once")
	yard.position = yard.SCALE
	yard.bag[0] = 9
	var mass: int = yard.feed()
	check(mass==9 and yard.integrity==100,"Loading only starts the cycle, no instant wear")
	yard.tick(10)
	check(yard.integrity==100,"A light batch accumulates wear gradually")
	yard.bag[0] = 10
	yard.feed()
	yard.tick(10)
	check(yard.integrity==99 and yard.wear_kg==1,"Quantized wear follows mass processed and retains the remainder")
	var resumed = model.new()
	check(resumed.restore(yard.snapshot()) and resumed.wear_kg==1,"Partial wear survives restart")
	yard.integrity=48
	yard.position = yard.SERVICE
	yard.warehouse[0]=1
	yard.warehouse[1]=1
	yard.warehouse[2]=1
	check(yard.can_repair("quick") and yard.can_repair("service"),"Nearby side panel can use scrap stored in the warehouse")
	check(yard.repair("service") and yard.integrity==86 and yard.warehouse[0]==1 and yard.warehouse[1]==0 and yard.warehouse[2]==0,"Full service spends exactly cable and pipe")
	check(not yard.repair("service") and yard.integrity==86,"Cannot double-spend parts")
	check(yard.repair("quick") and yard.integrity==100 and yard.warehouse[0]==0,"Quick service consumes one common piece, capped at 100")
	print("Gate payment and shop rejection, usage wear, precise repair receipts ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
