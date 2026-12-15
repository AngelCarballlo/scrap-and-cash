extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	var at: Vector2 = y.sites[1]["at"]
	y.position = at + Vector2(0,1.3)
	y.walk_and_collect(Vector2.DOWN,.02)
	check(y.kg() == 0,"Passing too far from a pile must not pull scrap")
	y.position = at + Vector2(0,.7)
	y.walk_and_collect(Vector2.UP,.04)
	check(y.bag[1] == 1 and y.stock[1] == 5 and y.energy == 98,"Walking onto a pile alone must transfer one cable, with its normal energy charge")
	y.walk_and_collect(Vector2.ZERO,.25)
	check(y.bag[1] == 1,"Stopping does not bypass the normal tool cadence")
	var feet := y.position
	for i in range(25):
		y.walk_and_collect(Vector2.ZERO,.05)
	check(y.bag[1] >= 2 and y.energy < 98 and y.position == feet,"The same pile keeps feeding the bag at cadence while the player stands still")
	var before := y.bag[1]
	y.walk_and_collect(Vector2.DOWN,.25)
	for i in range(24):
		y.walk_and_collect(Vector2.ZERO,.05)
	check(y.bag[1] == before,"Stepping out clears the harvest focus")
	y.position = at
	y.energy = 0
	y.walk_and_collect(Vector2.ZERO,.25)
	check(y.bag[1] == before,"No idle harvest at zero energy")
	var stronger := Yard.new()
	stronger.cash = 86
	stronger.position = Yard.SHOP
	check(stronger.buy("tool"),"Can buy first upgrade")
	assert(stronger.pickup_radius()==y.pickup_radius())
	stronger.magnet_level=1
	stronger.position = at + Vector2(0,.96)
	stronger.walk_and_collect(Vector2.UP,.03)
	check(stronger.bag[1] == 2 and stronger.stock[1] == 4 and stronger.energy == 96,"The independent magnet must reach further and pull two cables in one pass")
	check(stronger.capacity() > y.capacity(),"Tools also increase carrying capacity")
	var heavy := Yard.new()
	heavy.position = heavy.sites[4]["at"]
	heavy.walk_and_collect(Vector2.LEFT,.02)
	check(heavy.bag[3] == 0,"Hands cannot free a bolted part")
	heavy.tool = 1
	heavy.bag[0] = heavy.capacity()-6
	heavy.walk_and_collect(Vector2.RIGHT,.02)
	check(heavy.bag[3] == 1 and heavy.stock[4] == 3 and heavy.kg() <= heavy.capacity(),"Only units that fit may be taken from a batch")
	heavy.phase = "night"
	heavy.bag[0] = 0
	heavy.walk_and_collect(Vector2.LEFT,.04)
	check(heavy.stock[4] == 3,"Night walking leaves scrap untouched")
	var locked := Yard.new()
	locked.tool = 3
	locked.position = locked.sites[6]["at"]
	locked.walk_and_collect(Vector2.UP,.04)
	check(locked.bag[4] == 0,"Reach must not pass a closed gate")
	var peak := Yard.new()
	peak.tool = 3
	peak.magnet_level = 3
	peak.position = peak.sites[0]["at"] + Vector2(0,1.61)
	peak.walk_and_collect(Vector2.UP,.04)
	check(peak.bag[0] == 4 and peak.capacity() == 16,"Max tool must clear four nearby pieces and carry double the starter load")
	peak.bag[0] = 13
	var legacy := Yard.new()
	check(legacy.restore(peak.snapshot()) and legacy.kg() == 13,"Save validation must accept a load above the old maximum")
	var restored := Yard.new()
	check(restored.restore(stronger.snapshot()) and restored.bag == stronger.bag and restored.stock == stronger.stock,"Pickups must survive a save round-trip exactly")
	if failures == 0:
		print("Walkover: radius, automatic pickup, batch size, energy, capacity, night, gate and save PASS")
	quit(1 if failures else 0)
