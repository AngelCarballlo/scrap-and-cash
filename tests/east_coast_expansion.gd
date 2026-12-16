extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Route := preload("res://scripts/route.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	var new_shore := [Vector2(-20,17), Vector2(-68,-7), Vector2(69,-9), Vector2(-53,-43), Vector2(33,-76)]
	for district in new_shore.size():
		var p: Vector2 = new_shore[district]
		check(Yard.Road.region(p)==district,"New walkable coast for district %d" % district)
	y.zone=3
	y.ridge_open=true
	for i in 4:
		y.position = [Vector2(-45,-6),Vector2(41,-11),Vector2(53,-5),Vector2(31,-49)][i]
		var old := y.snapshot()
		old["hazard_cycle"]=fposmod(2.1-1.5*i,8.)
		old["exposure"]=-1
		check(y.restore(old),"Old hazard state still loads")
		var charge := y.energy
		y.tick(.25)
		check(y.energy==charge,"Old danger spot no longer drains energy: %d" % i)
	var legacy := y.snapshot()
	legacy["hazard_cycle"]=2.5
	legacy["exposure"]=3
	check(Yard.new().restore(legacy),"Old active-hazard save still loads")
	var start := Yard.new()
	var port := Yard.ARMS_PORT
	check(Yard.Road.region(port)==1 and port.distance_to(Yard.Arch.PORTS[1][1])<4.2,"Separate merchant and player berths share the Vertedero harbour")
	check(not start.land(port),"Merchant harbour requires the Vertedero bridge")
	start.zone=1
	start.cash=950
	start.position=port
	check(start.repair_arms_port(),"Visit the port after unlocking the Vertedero bridge")
	check(start.fence_walls().any(func(rect: Rect2): return rect.has_point(Vector2(10.3,12.72))),"Dock repair must not open the old south fence")
	start.position=Yard.Raids.HOUSE_GATE_CENTER+Vector2.UP
	var route := Route.new()
	route.plan(start,port)
	check(not route.path.is_empty() and route.path[-1].distance_to(port)<.3,"Reach merchant along land")
	quit(int(failures>0))
