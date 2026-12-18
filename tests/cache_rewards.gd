extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0
func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1
func _initialize() -> void:
	var y := Yard.new()
	y.position = Vector2(10.3,8.1)
	var old_speed := y.speed()
	check(y.nearby_cache()==4,"Optional chest in reach")
	y.walk_and_collect(Vector2.ZERO,.05)
	check(not y.has_cache(4),"Walking near a chest must not open it")
	check(y.recover()==4 and y.speed()>old_speed,"Opening grants the servo")
	var paid: int = y.cash
	check(y.recover()==-1 and y.cash==paid,"No double reward")
	y.position = Yard.COAST.CACHES[5][0]
	check(y.recover()==-1,"Locked chest cannot pay")
	y.zone = 1
	check(y.recover()==-1,"Recovery requires opening the physical maintenance gate")
	y.position = Yard.Wrecks.CENTERS[Yard.Wrecks.STORE]+Vector2.DOWN
	y.maul = 2
	check(y.dismantle_wreck(),"Maintenance gate opens with maul N2")
	y.position = Yard.COAST.CACHES[5][0]
	var old_radius := y.pickup_radius()
	check(y.recover()==5 and y.pickup_radius()>old_radius,"Magnetic upgrade")
	var clone := Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and clone.has_cache(4) and clone.has_cache(5),"Permanent rewards persist")
	check(clone.recover()==-1,"Reload cannot pay twice")
	y.zone=3
	y.circuits.fill(Yard.Siding.COMPLETE)
	y.position=Yard.COAST.CACHES[6][0]
	check(y.recover()==6,"Night cell")
	y.position=Yard.COAST.CACHES[7][0]
	check(y.recover()==7,"Weapon reactor")
	y.phase="night"
	y.watch.begin(y)
	check(y.watch.reactor==1,"Auxiliary reactor works")
	y.watch.combat_energy=0.
	y.watch.advance(y,1.)
	check(y.watch.combat_energy>13.,"Night cell increases regeneration")
	var persistent := Yard.new()
	persistent.add_solid(Rect2(Vector2(10.3,9.3)-Vector2(.54,.385),Vector2(1.08,.77)),&"cache_closed_4")
	check(persistent.solid_active(0),"Unopened chest blocks movement")
	persistent.position = Yard.COAST.CACHES[4][0]
	check(persistent.recover()==4 and not persistent.solid_active(0),"Opening removes collision immediately")
	var saved := Yard.new()
	check(saved.restore(JSON.parse_string(JSON.stringify(persistent.snapshot()))),"Chest save is valid")
	saved.add_solid(Rect2(Vector2.ZERO,Vector2.ONE),&"cache_closed_4")
	check(not saved.solid_active(0) and saved.recover()==-1,"Reload does not restore chest or reward")
	var bonuses := Yard.new()
	var base_speed := bonuses.speed()
	var base_press := bonuses.throughput()
	var base_reach := bonuses.pickup_radius()
	var base_work := bonuses.work_duration(0)
	for i in range(4):
		bonuses.zone = 3
		bonuses.position = Yard.COAST.CACHES[i][0]
		check(bonuses.recover()==i,"Crane chest grants its discovery flag")
	check(bonuses.crew_parts()==4,"Crane progression preserved")
	check(bonuses.speed()>base_speed and bonuses.throughput()>base_press and bonuses.pickup_radius()>base_reach and bonuses.work_duration(0)<base_work,"Every crane component provides a passive bonus")
	bonuses.shovel.charge = 100.
	bonuses.shovel.travel_power(bonuses,10.)
	var ordinary_charge := bonuses.shovel.charge
	bonuses.salvage |= 1<<8
	bonuses.shovel.charge = 100.
	bonuses.shovel.travel_power(bonuses,10.)
	check(bonuses.shovel.charge>ordinary_charge,"Loader chest permanently reduces battery usage")
	quit(int(failures>0))
