extends SceneTree

var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var Yard = load("res://scripts/yard.gd")
	var yard = Yard.new()
	var muelle: Vector2 = Yard.COAST.RELAY
	yard.zone = 2
	yard.tool = 2
	yard.position = muelle
	yard.bag[0] = 4
	check(yard.unload_if_ready()==0 and yard.kg()==4,"Unpowered dock must not take the player's haul")
	yard.position = Yard.COAST.CACHES[2][0]
	check(yard.recover()==2 and yard.cash==325,"The component itself powers the rail station")
	yard.position = muelle+Vector2(1.15,0)
	check(yard.unload_if_ready()==0,"Walking past leaves the load available for contracts")
	yard.position = muelle
	check(yard.unload_if_ready()==4 and yard.money_pending==16 and yard.cash==325,"Automatic transfer gives the same price and wait as main press")
	var resumed = Yard.new()
	var encoded := JSON.stringify(yard.snapshot())
	check(resumed.restore(JSON.parse_string(encoded)) and resumed.mass_pending==4,"Restart safely resumes a shipment from the rail platform")
	resumed.tick(5)
	resumed.tick(5)
	check(resumed.cash==341 and resumed.mass_total==4 and resumed.day_mass==4 and resumed.money_pending==0,"Resumed shipment pays once, counts for closing the shift")
	var historical: Dictionary = yard.snapshot()
	historical.erase("batch_port")
	check(resumed.restore(historical) and resumed.batch_port==Yard.Port.MAIN,"Old saves with an existing batch still load")
	yard.bag[0] = 1
	check(yard.unload_if_ready()==0 and yard.kg()==1,"Shared press cannot take a second batch while busy")
	yard.tick(5)
	yard.phase = "night"
	check(yard.unload_if_ready()==0 and yard.kg()==1,"Rail platform stays shut at night")
	var before: float = Yard.COAST.DISMANTLE.distance_to(yard.SCALE)
	var after: float = Yard.COAST.DISMANTLE.distance_to(muelle)
	check(after < before*.20,"An example Muelle haul should remove most of the return leg")
	print("Relay: discovery unlock, walk-on, bypass, shared throughput, save, payout. Route %.1f → %.1f units." % [before,after])
	quit(1 if failures else 0)
