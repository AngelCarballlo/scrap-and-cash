extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)
func _initialize() -> void:
	var y := Yard.new()
	y.zone=1
	y.day = 2
	y.cash = 3600+Yard.ARMS_PORT_PRICE
	y.position = Yard.ARMS_PORT
	check(y.repair_arms_port() and y.cash==3600,"Port uses cash")
	check(not y.merchant_present(),"No immediate visit")
	y.day=3
	check(not y.buy_weapon(1),"No trade before mooring")
	y.tick(3.)
	check(y.merchant_present() and y.buy_weapon(1),"Merchant sells gun on the third day")
	check(not y.buy_weapon(2),"Missile not affordable")
	y.day=5
	y.phase="night"
	y.watch.begin(y)
	check(y.watch.enemies[-1].kind=="boss_hammer","First boss")
	y.watch.advance(y,2.0)
	var target: Dictionary = y.watch.enemies[0]
	var before: float = y.watch.combat_energy
	var hp: int = target.hp
	var at: Vector2 = target.at
	check(y.watch.fire(0,at-Vector2.LEFT,at+Vector2.LEFT) and target.hp<hp and y.watch.combat_energy<before,"Swipe damages and consumes energy")
	var clone := Yard.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and clone.watch.arsenal[1]==1 and clone.arms_port_day==2,"Arsenal save")
	y.watch.arsenal[2]=1
	var point: Vector2 = target.at
	check(y.watch.fire(2,point,point),"Missile is delayed")
	check(y.watch.missiles.size()==1,"Projectile waits before impact")
	y.watch.advance(y,2.7)
	check(y.watch.missiles.is_empty(),"Missile detonates")
	var boss: Dictionary = y.watch.enemies[-1]
	boss.state = "breach"
	boss.panel = 3
	boss.at = Vector2(0,12.9)
	boss.ability_wait = 0.
	y.watch.panels[2]=3
	y.watch.panels[3]=3
	y.watch.panels[4]=3
	y.watch._boss_ability(boss)
	check(boss.slam_pending,"Hammer telegraphs slam")
	boss.windup = 0.
	y.watch._boss_ability(boss)
	check(y.watch.panels[2]<3 and y.watch.panels[4]<3,"Hammer damages neighboring panels")
	y.day=10
	y.watch.towers[0]=1
	y.watch.begin(y,true) # A saved night with an electrical guard.
	check(y.watch.enemies[-1].kind=="boss_spider","Second boss")
	var spider: Dictionary = y.watch.enemies[-1]
	spider.at = y.watch.PADS[0]
	spider.ability_wait = 0.
	y.watch._boss_ability(spider)
	check(y.watch.jammed[0]>2.,"Spider interrupts electrical defenses")
	y.watch.retire_posts()
	y.day=15
	y.watch.begin(y)
	check(y.watch.enemies[-1].kind=="boss_king","Third boss")
	var king: Dictionary = y.watch.enemies[-1]
	king.hp = int(king.max*.5)
	king.panel=1
	king.state="inside"
	y.watch._boss_ability(king)
	check(y.watch.reinforcements.size()==2 and king.boss_stage==1,"King summons reinforcements")
	y.watch._hurt(king,100,"missile")
	check(y.watch.boss_rewards.size()==1,"Boss reward generated once")
	y.watch._hurt(king,100,"missile")
	check(y.watch.boss_rewards.size()==1,"Dead boss cannot award twice")
	y.phase="day"
	y.night_loot.assign([{"kind":2,"x":0.,"z":9.,"cash":600}])
	y.position=Vector2(0,9)
	y.collect_night_loot()
	check(y.night_loot.is_empty() and y.watch_modules[2]==1,"Persistent module picked up")
	y.collect_night_loot()
	check(y.watch_modules[2]==1,"No duplicate loot")
	var first := Yard.new()
	first.cash = 500
	first.phase = "night"
	first.watch.begin(first)
	var finished := false
	for k in 300:
		var clock := float(k)*.15
		if first.watch.advance(first,clock):
			finished = true
			break
		var active: Dictionary = {}
		for enemy in first.watch.enemies:
			if enemy.state not in ["waiting","done"]:
				active = enemy
				break
		if not active.is_empty():
			var pos: Vector2 = active.at
			first.watch.fire(0,pos-Vector2(1,0),pos+Vector2(1,0))
	check(finished and first.watch.lost==0,"First night is winnable with base blade and no defenses")
	quit(int(failures>0))
