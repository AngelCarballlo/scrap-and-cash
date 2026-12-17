extends SceneTree

var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var Yard = load("res://scripts/yard.gd")
	var yard = Yard.new()
	if not yard.has_method("begin_intro"):
		printerr("No fresh-game onboarding progression")
		quit(1)
		return
	yard.begin_intro()
	check(yard.watch.towers.count(0)==5 and yard.watch.disabled_posts==0,"No paid or broken guard at the start")
	check(yard.intro_step==0,"A fresh shift starts with a pickup objective")
	yard.position = yard.SHOP
	yard.cash = 500
	check(not yard.buy("tool") and not yard.buy("boots"),"Only boots, and only after learning to sell")
	yard.cash = 0
	yard.position = yard.sites[1]["at"]
	yard.walk_and_collect(Vector2.RIGHT,.02)
	check(yard.intro_step==1 and yard.kg()>0,"Walkover alone completes the pickup objective")
	yard.position = yard.SCALE
	yard.unload_if_ready()
	check(yard.money_pending>130 and yard.cash==0,"First invoice quotes an intro premium, not pay before processing")
	var spent_stock: int = yard.stock[1]
	yard.tick(10)
	check(yard.cash>130 and yard.intro_step==2 and yard.stock[1]==spent_stock,"Cash arrives after the batch without regenerating the pile")
	for i in range(6):
		if yard.cash>=500:
			break
		yard.bag[1] = 4
		yard.unload_if_ready()
		yard.tick(10)
	check(yard.cash>=500 and yard.cash<544 and yard.intro_step==2,"A short truthful sales loop reaches the $500 target")
	var saved = Yard.new()
	check(saved.restore(JSON.parse_string(JSON.stringify(yard.snapshot()))) and saved.intro_step==2,"Intro survives a real JSON save roundtrip")
	yard.position = yard.SHOP
	var speed: float = yard.speed()
	var before_boots: int = yard.cash
	check(yard.buy("boots") and yard.intro_step==3 and yard.cash==before_boots-500 and yard.speed()>speed*1.25,"First purchase equips meaningful boots and unlocks the rest of the shop")
	check(yard.requirement("tool").begins_with("Faltan"),"Full shop takes over after the boots are bought")
	yard.position = Vector2(9,8)
	yard.energy = 0
	yard.day_mass = 0
	check(yard.can_close() and not yard.close_shift(),"Fatigue alone does not close away from bed")
	yard.position = yard.REST
	check(yard.close_shift(),"Fatigue allows closing at the bed")
	yard.tick(1.05)
	check(yard.watch.wave==1,"First night announces a real intruder within about a second")
	var defender = Yard.new()
	check(defender.restore(yard.snapshot()),"Resume the first night")
	defender.tick(.1)
	var hp: int = defender.watch.enemies[0].hp
	check(defender.watch.tap(0) and defender.watch.enemies[0].hp==hp-1,"A manual hit works without an installed guard")
	var integrity_before: int = yard.integrity
	yard.tick(4.3)
	check(yard.watch.entered>0 and yard.integrity==integrity_before,"Ignoring the first threat resolves the attack at the safe, not the press")
	yard.tick(42)
	check(yard.day==2 and yard.energy==100 and yard.stock[1]>spent_stock,"Restocking and energy happen at dawn")
	check(yard.watch.towers.count(0)==5 and yard.watch.shots.is_empty() and yard.watch.stopped==0,"Dawn adds no automatic defenses")
	print("First shift: onboarding, earned boots, night alert, and slower restock ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
