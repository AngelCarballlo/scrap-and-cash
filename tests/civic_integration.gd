extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool,reason: String) -> void:
	if not ok:
		printerr(reason)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	if not ("civic" in y):
		check(false,"Yard must own and serialize the normal-game civic progression")
		quit(1)
		return
	y.begin_intro()
	y.intro_step = Yard.Intro.DONE
	y.position = y.Civic.site("warehouse")
	y.bag[1] = 1
	check(y.civic.enabled and not y.civic.has("warehouse"),"A fresh game leaves the warehouse broken")
	check(not y.can_move_warehouse_piece(1,true),"A broken warehouse does not accept pieces")
	y.bag[2] = 1
	y.bag[11] = 1
	check(y.civic.build(y,"warehouse") and y.civic.has("warehouse"),"Repair opens warehouse")
	y.bag[1] = 1
	check(y.move_warehouse_piece(1,true),"The repaired warehouse accepts physical inventory")
	y.position = y.Civic.site("expansion")
	y.day = 2
	y.bag[2] = 2
	y.warehouse[11] = 2
	# A day save predating the Foundry can have both paid and sabotaged devices.
	y.cash = y.vault_capacity()-10
	y.cash_claim = 12
	y.watch.panels[1] = 0
	var old_save: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	old_save.watch.posts = [1,1,2,3,0]
	old_save.watch.disabled_posts = 4
	var prior_funds := y.cash+y.cash_claim
	var refund := 90+320+180+255
	y = Yard.new()
	check(y.restore(old_save),"Restore the unexpanded yard")
	check(y.cash==y.vault_capacity() and y.cash_claim==12+refund-10,"Refund each old device once, including broken ones and vault overflow")
	check(y.watch.towers.count(0)==5 and y.watch.disabled_posts==0 and y.watch.panels[1]==0,"Retire the posts without repairing damage for free")
	var migrated: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	check(y.restore(migrated) and y.cash+y.cash_claim==prior_funds+refund,"Reload cannot pay twice")
	check(y.civic.build(y,"expansion"),"Build perimeter using a combined recipe")
	check(y.cash+y.cash_claim==prior_funds+refund,"Expanding the perimeter cannot pay again")
	check(y.civic_ports()[0].is_equal_approx(Vector2(-18.3,6.35)),"Expanded perimeter moves the porton west")
	check(y.fence_walls().any(func(r: Rect2): return r.has_point(Vector2(18.1,9.2))),"East fence is closed")
	y.position = Vector2(9.2,15.)
	check(y.automatic_gate_open(4),"The south porton opens on approach")
	y.phase = "night"
	check(not y.automatic_gate_open(4),"No automatic gate opening at night")
	y.phase = "day"
	y.position = y.Civic.site("robotics")
	y.bag[1] = 1
	y.warehouse[11] = 2
	y.warehouse[13] = 1
	check(y.civic.build(y,"robotics"),"Robotics available in its actual building")
	y.zone = 1
	y.warehouse[1] = 2
	y.warehouse[11] = 2
	y.warehouse[15] = 1
	check(y.civic.build(y,"collector_1") and y.workers==1,"Build first worker at Robotics, not at the store")
	y.position = y.Civic.site("foundry")
	for part: int in y.civic.recipe("tower"):
		y.warehouse[part] = y.civic.recipe("tower")[part]
	check(not y.civic.build(y,"tower"),"A complete recipe still requires the Foundry")
	for id in ["foundry","tower","ramp","coil"]:
		var recipe := y.civic.recipe(id)
		for part: int in recipe:
			y.warehouse[part] = recipe[part]
		y.position = Yard.SHOP
		check(not y.civic.build(y,id),"The shop cannot build "+id)
		y.position = y.Civic.site(id)
		check(y.civic.build(y,id),"Craft at the correct building: "+id)
	var snapshot := JSON.parse_string(JSON.stringify(y.snapshot())) as Dictionary
	var restored := Yard.new()
	check(restored.restore(snapshot) and restored.civic.has("robotics") and restored.civic.has("expansion") and restored.workers==1,"True save round trip preserves structures and workers")
	check(restored.civic.has("tower") and restored.civic.has("coil") and restored.cash+restored.cash_claim==prior_funds+refund,"Retain crafted defenses and migrated balance")
	snapshot.erase("civic")
	var legacy := Yard.new()
	check(legacy.restore(snapshot) and legacy.civic.has("warehouse") and legacy.workers==1 and not legacy.civic.has("expansion"),"Old saves keep warehouse and workers without forced expansion")
	print("Civic integration: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
