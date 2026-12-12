extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func _initialize() -> void:
	var yard = Yard.new()
	if not yard.has_method("can_deliver_workshop_order") or not yard.has_method("deliver_workshop_order"):
		printerr("FAIL: the optional workshop order does not exist yet")
		quit(1)
		return
	yard.begin_intro()
	yard.position = Yard.STASH
	yard.bag[1] = 2
	yard.bag[2] = 1
	check(not yard.can_deliver_workshop_order(),"Cannot skip ahead of buying the first boots")
	yard.boots = 1
	yard.intro_step = Yard.Intro.DONE
	yard.position = Yard.SHOP
	check(not yard.deliver_workshop_order(),"The workshop requires a visit to the storehouse")
	yard.position = Yard.STASH
	yard.bag[1] = 0
	yard.warehouse[1] = 1
	check(not yard.deliver_workshop_order() and yard.cash==0 and yard.warehouse[1]==1,"A partial order does not pay or consume pieces")
	yard.bag[1] = 2
	yard.bag[0] = 1
	check(yard.deliver_workshop_order(),"Stored and carried items can fill the same order")
	check(yard.cash==75 and yard.warehouse[1]==0 and yard.bag[1]==1 and yard.bag[2]==0 and yard.bag[0]==1,"Pay once and consume only the requested parts, storage first")
	yard.bag[1] = 2
	yard.bag[2] = 1
	check(not yard.deliver_workshop_order() and yard.cash==75,"A completed order cannot pay again")
	var restored = Yard.new()
	check(restored.restore(yard.snapshot()) and not restored.deliver_workshop_order() and restored.cash==75,"Payment and completion survive a real save/load")
	# Older installs have no completion flag. Reject malformed new flags.
	var legacy: Dictionary = yard.snapshot()
	legacy.erase("workshop_order_done")
	check(restored.restore(legacy) and restored.can_deliver_workshop_order(),"A compatible old boot save can take the new order")
	legacy["workshop_order_done"] = "yes"
	check(not restored.restore(legacy),"An invalid completion flag is rejected")
	restored.cash = restored.vault_capacity()-10
	check(restored.deliver_workshop_order() and restored.cash==restored.vault_capacity() and restored.cash_claim==65,"The vault credits the first $10 and preserves the remaining $65 as a claim")
	print("Workshop order: ", "PASS" if failures==0 else "FAIL (%d)" % failures)
	quit(failures)
