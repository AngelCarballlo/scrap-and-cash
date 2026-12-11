extends SceneTree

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
	if not ok:
		printerr("FAIL: escalation, reproducible variety, defensive counters or fortification")
		quit(1)
		return
	print("Raid checks: types, escalation, readable timing and targeted defenses PASS")
	quit()
