extends SceneTree

const Yard=preload("res://scripts/yard.gd")

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/yard_raids.gd"):
		printerr("FAIL: varied raid model missing")
		quit(1)
		return
	var raids = load("res://scripts/yard_raids.gd")
	var one: Array = raids.plan(1,0)
	var mid: Array = raids.plan(3,1)
	var late: Array = raids.plan(8,3)
	var kinds := {}
	var before := 0.0
	var damage := 0
	for w in late:
		if w.at <= before or w.warning >= w.at or w.at >= 8.2 or w.side not in [-1,1]:
			printerr("FAIL: waves must be chronological, telegraphed, reachable, and within night")
			quit(1)
			return
		kinds[w.kind] = w
		before = w.at
		damage += raids.damage_for(w,false,false,false)
	var ok: bool = one.size()==1 and mid.size()==2 and late.size()==3 and kinds.size()==3 and raids.plan(8,3)==late
	ok = ok and damage > raids.damage_for(one[0],false,false,false)
	var runner: Dictionary = kinds.get("runner",{})
	var sapper: Dictionary = kinds.get("sapper",{})
	var scavenger: Dictionary = kinds.get("scavenger",{})
	if runner.is_empty() or sapper.is_empty() or scavenger.is_empty():
		ok = false
	else:
		ok = ok and raids.damage_for(runner,true,false,false)<raids.damage_for(runner,false,true,false)
		ok = ok and raids.damage_for(sapper,false,false,true)<raids.damage_for(sapper,true,false,false)
		ok = ok and raids.damage_for(scavenger,false,true,false)<raids.damage_for(scavenger,false,false,true)
		ok = ok and raids.damage_for(sapper,true,true,true,true)<raids.damage_for(sapper,true,true,true,false)
		ok = ok and raids.damage_for(sapper,true,true,true,true)>=0
	ok = _trap_placement_model() and ok
	if not ok:
		printerr("FAIL: escalation, reproducible variety, defensive counters or placement")
		quit(1)
		return
	print("Raid checks: types, escalation, readable timing and targeted defenses PASS")
	quit()

func _trap_placement_model() -> bool:
	var yard:=Yard.new()
	yard.zone=3
	yard.tool=3
	yard.day=5
	yard.trap=true
	yard.position=Yard.SHOP
	var ok:=yard.trap_plates(false)==1 and yard.trap_plates(true)==0 and not yard.place_traps(Yard.TrapPlacement.VAULT)
	yard.day=8
	ok = ok and yard.trap_plates(false)==1 and yard.trap_plates(true)==1
	ok = ok and yard.place_traps(Yard.TrapPlacement.TILL) and yard.trap_plates(false)==0 and yard.trap_plates(true)==2
	ok = ok and yard.place_traps(Yard.TrapPlacement.VAULT) and yard.trap_plates(false)==2 and yard.trap_plates(true)==0
	yard.day_mass=yard.close_quota()
	yard.mass_total=yard.day_mass
	yard.position=Yard.REST
	ok = ok and yard.close_shift()
	# Moving to the shop in the live night cannot change loadout.
	yard.position=Yard.SHOP
	ok = ok and not yard.place_traps(Yard.TrapPlacement.SPLIT)
	yard.tick(8.2)
	ok = ok and yard.day==9 and yard.trap_placement==Yard.TrapPlacement.VAULT
	var save:Dictionary=JSON.parse_string(JSON.stringify(yard.snapshot()))
	var restored:=Yard.new()
	ok = ok and restored.restore(save) and restored.trap_placement==Yard.TrapPlacement.VAULT
	var invalid:=save.duplicate(true)
	invalid["trap_placement"]=3
	ok = ok and not restored.restore(invalid)
	invalid=save.duplicate(true)
	invalid["trap"]=false
	ok = ok and not restored.restore(invalid)
	save.erase("trap_placement")
	return ok and restored.restore(save) and restored.trap_plates(false)==1 and restored.trap_plates(true)==1
