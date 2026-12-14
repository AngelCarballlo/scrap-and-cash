extends SceneTree
const Yard = preload("res://scripts/yard.gd")
const Route = preload("res://scripts/route.gd")
var failures := 0
func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	y.zone = 3
	y.tool = 3
	y.cash = 10000
	y.position = Yard.COAST.PASS
	y.walk(Vector2.UP,.25)
	check(y.position.y>=-41.66 and y.begin_work(),"Ridge locked")
	var fresh := Yard.new()
	check(fresh.restore(y.snapshot()) and fresh.advance_work(3.) and fresh.ridge_open,"Resume landslide")
	check(not fresh.begin_work() and fresh.cash==2400,"Single payment")
	var route := Route.new()
	route.plan(fresh,Vector2(12.,-55.))
	for i in 200:
		fresh.walk(route.steer(fresh,.05),.05)
	check(fresh.position.distance_to(Vector2(12.,-55.))<.2,"Reach rare cache through open pass")
	check(y.restore(fresh.snapshot()) and y.ridge_open,"Save on mountain")
	y.tool = 2
	check(y.recover()==-1,"Requires tool")
	y.tool = 3
	check(y.recover()==8 and y.recover()==-1,"Exclusive plan")
	y.position = Yard.SHOP
	check(not y.buy("bucket"),"Broken machine")
	y.shovel.repaired = true
	check(y.buy("bucket") and not y.buy("bucket") and y.shovel.capacity()==60,"Capacity upgrade")
	for i in 4:
		y.position = Yard.COAST.HAZARDS[i][1]
		y.hazard_cycle = fposmod(-1.5*i,8.)
		var before := y.energy
		y.tick(1.)
		check(y.hazard_state(i)=="warning" and y.energy==before,"Telegraph")
		y.tick(1.1)
		check(y.energy==before-4 and fresh.restore(y.snapshot()),"One exposure")
		fresh.tick(.2)
		check(fresh.energy==y.energy,"Reload does not repeat exposure")
		y.tick(2.)
		check(y.hazard_state(i)=="recovery","Safe interval")
	quit(int(failures>0))
