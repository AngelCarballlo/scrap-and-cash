extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func night() -> RefCounted:
	var y := Yard.new()
	y.cash = 90
	y.position = Yard.REST
	y.day_mass = y.close_quota()
	y.mass_total = y.day_mass
	y.close_shift()
	return y

func _initialize() -> void:
	var y = night()
	if not y.has_method("recover_raid_stock"):
		printerr("There is no physical reward for a repelled raid")
		quit(1)
		return
	y.tick(1.0)
	y.position = y.raid_position()
	expect(y.strike(),"First timed melee strike lands")
	y.tick(.30)
	y.position = y.raid_position()
	expect(y.strike() and y.deterred,"Second timed strike repels the first raider")
	y.tick(4.0)
	y.position = y.get_script().get_script_constant_map()["DAWN_SALVAGE"]
	expect(y.raid_salvage and not y.recover_raid_stock(),"Stock is earned but not collectible at night")
	var restored := Yard.new()
	expect(restored.restore(y.snapshot()) and restored.raid_salvage,"A saved raid after resolution preserves the unclaimed parcel")
	y = restored
	y.tick(4.0)
	expect(y.day==2 and y.cash==90,"Successfully defending still prevents theft")
	y.bag[0] = 4
	expect(not y.recover_raid_stock() and y.raid_salvage,"An overfull bag does not consume any stock")
	y.bag[0] = 0
	y.position = Yard.HOME
	expect(not y.recover_raid_stock(),"Cannot collect the parcel remotely")
	y.position = y.get_script().get_script_constant_map()["DAWN_SALVAGE"]
	y.walk_and_collect(Vector2.ZERO,.016)
	expect(y.bag[1]==1 and y.bag[2]==1 and not y.raid_salvage,"Walking over the parcel recovers one cable and one tube")
	y.walk_and_collect(Vector2.ZERO,.016)
	expect(y.kg()==5,"An extra contact cannot duplicate anything")
	var sale := Yard.new()
	expect(sale.restore(y.snapshot()) and not sale.raid_salvage,"Saving after recovery saves contents and removes the parcel together")
	y.integrity = 50
	y.position = Yard.SERVICE
	expect(y.repair("service") and y.kg()==0 and y.integrity==88 and y.cash==90,"Full repair keeps all $90 and trades parcel stock for integrity")
	sale.position = Yard.SCALE
	expect(sale.feed()==5,"The same stock can be sold without repairs")
	sale.tick(4)
	expect(sale.cash==117 and sale.integrity==100,"The clean base press pays $27 with no repair bonus")
	var ignored = night()
	ignored.tick(9)
	expect(ignored.cash<90 and not ignored.raid_salvage,"Ignoring the raid earns no parcel")
	var legacy: Dictionary = ignored.snapshot()
	legacy.erase("raid_salvage")
	expect(restored.restore(legacy) and not restored.raid_salvage,"Old saves default to no waiting reward")
	legacy["raid_salvage"] = "yes"
	expect(not restored.restore(legacy),"An invalid reward flag fails validation")
	print("Dawn salvage: ", "PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
