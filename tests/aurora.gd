extends SceneTree
const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func night(zone: int, day := 10) -> Yard:
	var y := Yard.new()
	y.zone = zone
	y.day = day
	y.position = Yard.REST
	y.cash = 1100
	y.energy = 0
	y.watch.panels.fill(0)
	check(y.close_shift(),"Close shift")
	return y

func fireflies(y: Yard) -> Array:
	return y.watch.enemies.filter(func(e): return e.kind=="firefly")

func round_trip(y: Yard) -> Yard:
	var copy := Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Load real JSON night")
	copy.watch.advance(copy,copy.night_clock)
	return copy

func equal_raids(y: Yard, copy: Yard) -> void:
	var a = y.watch
	var b = copy.watch
	check(a.enemies==b.enemies and a.lost==b.lost and a.entered==b.entered and a.stopped==b.stopped,"Identical raiders, routing and totals after replay")
	check(is_equal_approx(a.combat_energy,b.combat_energy) and is_equal_approx(a.aurora_wait,b.aurora_wait),"Replay reproduces energy and cooldown")

func _initialize() -> void:
	var early := night(1)
	var y := night(2)
	check(fireflies(early).is_empty(),"No firefly before the power station")
	check(y.watch.enemies.size()==early.watch.enemies.size() and y.watch.enemies[-1].kind=="boss_spider","Replacement, not an extra body or lost boss")
	if fireflies(y).size()!=1 or not y.watch.has_method("aurora"):
		check(false,"Connecting the power station unlocks Aurora and exactly one firefly")
		quit(1)
		return
	var group := night(2)
	group.tick(4.)
	# Each relay is within reach of the previous link, not necessarily the first.
	for i in 4:
		var unit := group.watch.enemies[i]
		unit.at = Vector2(-9.+6.*i,9.)
		unit.shield = 0
	check(group.watch.aurora(0),"Ordinary arc starts")
	for i in 4:
		var unit := group.watch.enemies[i]
		check(unit.max-unit.hp==[5,4,3,0][i],"Each link hits once, no fourth bounce")
	var f: Dictionary = fireflies(y)[0]
	check(f.wave==2 and f.state=="waiting","The first encounter is in wave two")
	early.tick(2.)
	check(not early.watch.aurora(0) and early.watch.actions.is_empty(),"No attack before unlocking")
	check(not y.watch.aurora(0) and not y.watch.aurora(-1) and not y.watch.aurora(99),"No attack on pending or missing targets")
	y.tick(3.)
	var e: Dictionary = y.watch.enemies[0]
	var hp: int = e.hp
	var power := y.watch.combat_energy
	check(y.watch.aurora(0) and e.hp<hp and y.watch.combat_energy<power,"Target loses HP, player spends energy")
	check(not y.watch.aurora(0) and y.watch.actions.size()==1,"Cooldown cannot be bypassed")
	equal_raids(y,round_trip(y))
	for tick in 450:
		y.tick(1./30.)
		if y.watch.charging_firefly():
			break
	check(y.watch.charging_firefly() and f.state=="inside","The new attacker opens its wings inside the perimeter")
	var warning: Vector2 = f.at
	y.tick(.8)
	check(y.watch.charging_firefly() and f.at==warning,"Readable stationary windup")
	var ignored := round_trip(y)
	equal_raids(y,ignored)
	var other := -1
	for i in y.watch.enemies.size():
		var ally = y.watch.enemies[i]
		if ally.kind!="firefly" and ally.state not in ["done","waiting"]:
			other = i
			break
	check(other>=0 and y.watch.aurora(other),"Start a cooldown while the core is open")
	var spent := y.watch.combat_energy
	check(y.watch.aurora(y.watch.enemies.find(f)) and y.watch.combat_energy==spent,"The open core powers the counter even during cooldown")
	check(f.state=="done" and not y.watch.charging_firefly(),"A reversed charge cannot also accelerate the squad")
	check(y.watch.enemies.any(func(unit): return unit.kind!="firefly" and unit.get("stun",0.)>=1.),"Reversal feeds back to other active raiders")
	check(not y.watch.aurora(y.watch.enemies.find(f)),"Only one reversal")
	var replay := round_trip(y)
	equal_raids(y,replay)
	y.tick(1.2)
	replay.tick(1.2)
	equal_raids(y,replay)
	ignored.tick(1.7)
	check(ignored.watch.combat_fx.any(func(fx): return fx.kind=="rush") and ignored.watch.enemies.any(func(unit): return unit.kind!="firefly" and unit.get("dash",0.)>.2),"Ignoring an open core accelerates other looters")
	check(not ignored.watch.charging_firefly(),"No second windup")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	saved.watch.erase("aurora_rules")
	check(not Yard.new().restore(saved),"New actions need the matching simulation rules")
	saved.watch.actions.clear()
	var old := Yard.new()
	check(old.restore(saved),"Old mid-raid saves still load")
	old.watch.advance(old,old.night_clock)
	check(fireflies(old).is_empty() and not old.watch.aurora_online,"Do not retrofit a raid in flight")
	old.tick(42.)
	old.position = Yard.REST
	old.energy = 0
	check(old.close_shift() and old.watch.aurora_online and fireflies(old).size()==1,"New rules apply the next night")
	var empty := night(2)
	empty.tick(2.)
	empty.watch.combat_energy = 0.
	check(not empty.watch.aurora(0) and empty.watch.actions.is_empty(),"No ordinary cast without energy")
	print("Aurora and firefly: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
