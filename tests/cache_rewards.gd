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
	var old_radius := y.pickup_radius()
	check(y.recover()==5 and y.pickup_radius()>old_radius,"Magnetic upgrade")
	var clone := Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and clone.has_cache(4) and clone.has_cache(5),"Permanent rewards persist")
	check(clone.recover()==-1,"Reload cannot pay twice")
	y.zone=3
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
	quit(int(failures>0))
