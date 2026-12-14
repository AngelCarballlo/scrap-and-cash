extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)
func _initialize() -> void:
	var y := Yard.new()
	y.cash = 4500
	y.position = Yard.ARMS_PORT
	check(y.repair_arms_port() and y.cash==3600,"Port uses cash")
	check(not y.merchant_present(),"No immediate visit")
	y.day=4
	check(y.merchant_present() and y.buy_weapon(1),"Merchant sells gun after three nights")
	check(not y.buy_weapon(2),"Missile not affordable")
	y.day=5
	y.phase="night"
	y.watch.begin(y)
	check(y.watch.enemies[-1].kind=="boss_hammer","First boss")
	y.watch.advance(y,2.0)
	var target: Dictionary = y.watch.enemies[0]
	var before: float = y.watch.combat_energy
	var hp: int = target.hp
	var at: Vector2 = target.at
	check(y.watch.fire(0,at-Vector2.LEFT,at+Vector2.LEFT) and target.hp<hp and y.watch.combat_energy<before,"Swipe damages and consumes energy")
	var clone := Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and clone.watch.arsenal[1]==1 and clone.arms_port_day==1,"Arsenal save")
	y.watch.arsenal[2]=1
	var point: Vector2 = target.at
	check(y.watch.fire(2,point,point),"Missile is delayed")
	check(y.watch.missiles.size()==1,"Projectile waits before impact")
	y.watch.advance(y,2.7)
	check(y.watch.missiles.is_empty(),"Missile detonates")
	y.day=10
	y.watch.begin(y)
	check(y.watch.enemies[-1].kind=="boss_spider","Second boss")
	y.day=15
	y.watch.begin(y)
	check(y.watch.enemies[-1].kind=="boss_king","Third boss")
	quit(int(failures>0))
