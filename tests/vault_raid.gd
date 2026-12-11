extends SceneTree
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var model = load("res://scripts/yard.gd")
	var yard = model.new()
	if not yard.has_method("vault_capacity") or not yard.has_method("strike"):
		printerr("No capped vault or melee rule")
		quit(1)
		return
	yard.cash = yard.vault_capacity()-1
	yard.position = yard.SCALE
	yard.bag[0] = 4
	check(yard.feed()==4,"Haul enters the processor")
	yard.tick(10)
	check(yard.cash==yard.vault_capacity() and yard.cash_claim==15 and yard.mass_pending==0,"A full vault keeps the remainder payable without stalling the machine")
	var old = model.new()
	check(old.restore(JSON.parse_string(JSON.stringify(yard.snapshot()))) and old.cash_claim==15,"Overflow survives checkpoint and does not become spendable")
	yard.cash -= 7
	yard.tick(.1)
	check(yard.cash==yard.vault_capacity() and yard.cash_claim==8,"Buying something frees room for pending payout")
	yard.position = yard.REST
	yard.energy = 0
	check(yard.close_shift(),"Rest starts first fight even when exhausted from work")
	yard.tick(1.05)
	check(yard.raid_hp>=2 and yard.is_warning(),"First intruder has visible health and a fight window")
	check(not yard.strike(),"Cannot hit an intruder across the yard")
	yard.position = yard.raid_position()
	var starting_hp = yard.raid_hp
	check(yard.strike() and yard.raid_hp==starting_hp-1 and not yard.strike(),"Melee deals one and debounces repeated taps")
	check(yard.event_part==1,"Player strike is distinguishable from automatic defense for animation")
	var hold = model.new()
	check(hold.restore(yard.snapshot()) and hold.raid_hp==yard.raid_hp,"Mid-fight health survives a save")
	yard.tick(.35)
	yard.position = yard.raid_position()
	check(yard.strike() and yard.deterred,"Two timed hits stop the first intruder")
	var protected = yard.cash
	yard.tick(7.0)
	check(yard.cash==protected and yard.night_theft==0 and yard.phase=="day","Winning a fight preserves cash and closes night normally")
	var undefended = model.new()
	undefended.cash = 300
	undefended.energy = 0
	undefended.position = undefended.REST
	undefended.close_shift()
	var quoted: int = undefended.call("vault_exposure") if undefended.has_method("vault_exposure") else -1
	check(quoted>0 and undefended.cash==300,"The no-intercept quote forecasts loss without spending cash")
	undefended.tick(5.15)
	check(quoted==undefended.night_theft,"The quote equals actual theft when the player does not intervene")
	check(undefended.cash<300 and undefended.night_theft>0 and undefended.integrity==100,"A thief at the safe steals money but doesn't attack the press")
	undefended.tick(2.0)
	check(undefended.cash==300-undefended.night_theft,"No duplicate theft for the same raid wave")
	var advanced = model.new()
	advanced.cash = 4000
	advanced.position = advanced.SHOP
	check(not advanced.buy("baton") and not advanced.buy("turret"),"First night remains melee-only")
	advanced.day = 6
	advanced.zone = 2
	check(advanced.buy("baton") and advanced.buy("trap") and advanced.buy("foam") and advanced.buy("turret"),"Advanced districts gradually unlock fictional gear")
	advanced.energy = 0
	advanced.position = advanced.REST
	check(advanced.close_shift(),"Advanced gear does not hide the rest route")
	advanced.tick(2.85)
	check(advanced.raid_hp < advanced.raid_max_hp() or advanced.deterred,"Automatic trap/foam/turret affect enemy health late in the approach")
	check(advanced.event_part!=1,"Automatic defenses never animate a player swing")
	print("Vault/raid: cap, receivables, fair melee, payout, theft, save and staged defenses ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
