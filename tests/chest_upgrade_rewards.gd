extends SceneTree
const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(pass_: bool, label: String) -> void:
	if not pass_:
		printerr("FAIL: " + label)
		failures += 1

func _initialize() -> void:
	_check_every_payoff()
	_check_load_bearings()
	_check_old_crane_and_ocean()
	var y := Yard.new()
	y.zone = 3
	y.tool = 3
	y.ridge_open = true
	y.boat.repaired = true
	y.circuits.fill(Yard.Siding.COMPLETE)
	y.cash = 403
	# A full bag should never prevent discovering a permanent upgrade.
	y.bag[0] = y.capacity()
	for slot in y.DROP_LIMIT:
		y.ground_drops.append({"part":0,"count":1,"at":Vector2(slot*.02,0.)})
	var inventory := y.bag.duplicate()
	var ground := y.ground_drops.duplicate()
	var credits := y.cash
	var claim := y.cash_claim
	check(Yard.COAST.CACHE_NAMES.size()==Yard.COAST.CACHES.size() and Yard.COAST.CACHE_REWARDS.size()==Yard.COAST.CACHES.size(), "every model reward has a player-facing payoff")
	for i in Yard.COAST.CACHES.size():
		if i==Yard.Wrecks.STORE_CACHE:
			y.position = Yard.Wrecks.LOCKER
			check(y.recover()==-1 and not y.has_cache(i),"closed gate protects the core")
			y.maul = 2
			y.position = Yard.Wrecks.CENTERS[Yard.Wrecks.STORE]+Vector2.DOWN
			check(y.dismantle_wreck(),"normal N2 gate action")
		y.position = Yard.COAST.CACHES[i][0]
		check(y.recover()==i, "cache %d claims the upgrade" % i)
		check(y.has_cache(i) and y.recover()==-1, "cache %d grants exactly once" % i)
		check(y.cash==credits and y.cash_claim==claim and y.event_value==0, "cache %d is not a coin payment" % i)
		check(y.bag==inventory and y.ground_drops==ground, "cache %d is not a scrap source" % i)
	# Reload all 19 at their actual coordinates; a full bag, cash and reward
	# flags must survive without re-emitting a single acquisition event.
	y.position = Yard.HOME
	var copy := Yard.new()
	var save := preload("res://scripts/local_save.gd")
	var save_file := "user://all-chest-receipts-%d.json"%Time.get_ticks_usec()
	check(save.write(save_file,y) and save.read(save_file,copy),"all 19 loaded through the game save system")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))
	check(copy.bag==inventory and copy.cash==credits and copy.cash_claim==claim,"reloading preserves bag and cash")
	for i in Yard.COAST.CACHES.size():
		copy.position = Yard.COAST.CACHES[i][0]
		check(copy.has_cache(i) and copy.recover()==-1 and copy.state_event!="cache_opened","restored cache %d stays installed, silent and single-use"%i)
	check(y.crew_parts()==4, "the four crate discoveries still feed crane progression")
	check(y.start_jump(Vector2.RIGHT,1.)==false, "owning the jump upgrade does not grant the boots")
	var before := Yard.new()
	var charge_rate_before := float(before.call("jump_charge_rate")) if before.has_method("jump_charge_rate") else 1.
	var max_jump := 0.
	before.jump_boots = 1
	if before.start_jump(Vector2.RIGHT,1.):
		max_jump = before.jump_vector.length()
	var upgrade := Yard.new()
	var legacy := upgrade.snapshot()
	legacy["salvage"] = (1<<12)|(1<<13)
	legacy["jump_boots"] = 1
	legacy["cash"] = 305
	legacy["bag"][3] = 1
	check(upgrade.restore(JSON.parse_string(JSON.stringify(legacy))), "old opened cache save is still accepted")
	check(upgrade.cash==305 and upgrade.bag[3]==1, "old found cash and material are not confiscated")
	upgrade.position = Yard.COAST.CACHES[12][0]
	var charge_rate_after := float(upgrade.call("jump_charge_rate")) if upgrade.has_method("jump_charge_rate") else 1.
	check(charge_rate_after>=charge_rate_before*1.4, "corral makes the gesture noticeably faster")
	check(upgrade.recover()==-1 and upgrade.start_jump(Vector2.RIGHT,1.) and is_equal_approx(upgrade.jump_vector.length(),max_jump),
		"old corral stays open and faster charge does not extend the jump reach")
	upgrade.position = Vector2.ZERO
	var base_moto := before._ride(Vector2.RIGHT,.1).length()
	check(upgrade._ride(Vector2.RIGHT,.1).length()>=base_moto*1.19, "tower upgrade is a noticeable motorcycle speed gain")
	check(upgrade._ride(Vector2.ZERO,.1)==Vector2.ZERO, "motorcycle still stops when the input is released")
	upgrade.driving = true
	upgrade.shovel.occupied = true
	check(is_equal_approx(upgrade.speed(),Yard.CAR_SPEED),"shared speed query never applies motorcycle gearing aboard the loader")
	print("Cache rewards: %d/19 upgrade flags, %d failure(s)" % [Yard.COAST.CACHES.size(),failures])
	quit(int(failures>0))

func _check_load_bearings() -> void:
	var standard := Yard.new()
	var modified := Yard.new()
	modified.salvage = 1
	var standard_empty := standard.speed()
	var modified_empty := modified.speed()
	check(is_equal_approx(modified_empty-standard_empty,.15),"the unloaded bearings retain their preexisting flat +.15 only")
	standard.bag[0] = standard.capacity()
	modified.bag[0] = modified.capacity()
	check(standard.kg()==modified.kg() and modified.kg()==modified.capacity(),"same full backpack for isolated perk check")
	var standard_drag := standard_empty-standard.speed()
	var modified_drag := modified_empty-modified.speed()
	check(is_equal_approx(standard_drag,.35) and is_equal_approx(modified_drag,.09),"only cache 0 changes the full-backpack walking penalty by .26")

func _check_old_crane_and_ocean() -> void:
	var old := Yard.new()
	old.zone = 3
	old.tool = 3
	old.ridge_open = true
	old.boat.repaired = true
	old._credit(old.vault_capacity()+77)
	var preserved: Array[int] = [0,1,2,3,14,15,16,17,18]
	for i in preserved:
		old.salvage |= 1<<i
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(old.snapshot()))),"a pre-upgrade crane/boat save restores without revisiting a chest")
	check(restored.cash==old.cash and restored.cash_claim==77 and restored.crew_parts()==4,"stored cash, overflow and all crane parts survive")
	for i in preserved:
		restored.position = Yard.COAST.CACHES[i][0]
		check(restored.has_cache(i) and restored.recover()==-1,"old cache %d stays claimed" % i)
		var bay := Yard.Siding.CACHES.find(i)
		check(bay<0 or restored.station_open(bay),"old cache %d keeps its workshop unlocked" % i)
	check(restored.cash==old.cash and restored.cash_claim==old.cash_claim,"revisiting old chest positions neither adds nor consumes currency")
	var control := Yard.new()
	var berth: Vector2 = Yard.Arch.PORTS[0][2]
	for test_y in [control,restored]:
		test_y.boat.at = berth
		test_y.boat.repaired = true
		test_y.boat.occupied = true
		test_y.boat.tick(test_y,Vector2.DOWN,.10)
	check(restored.boat.velocity.length()>control.boat.velocity.length()*1.19,"a restored marine governor takes effect without another opening")

# Baseline, actual claim and fresh load per ID. Read mechanics, not the
# description or just the discovery bit; simulation probes get fresh states.
func _check_every_payoff() -> void:
	for i in Yard.COAST.CACHES.size():
		var y := Yard.new()
		y.zone=3
		y.tool=3
		y.ridge_open=true
		y.boat.repaired=true
		y.circuits.fill(Yard.Siding.COMPLETE)
		y.intro_step=Yard.Intro.DONE
		if i==Yard.Wrecks.STORE_CACHE:
			y.maul=2
			y.position=Yard.Wrecks.CENTERS[Yard.Wrecks.STORE]+Vector2.DOWN
			check(y.dismantle_wreck(),"fixture opens the cargo gate")
		y.position=Yard.COAST.CACHES[i][0]
		var base := Yard.new()
		check(base.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"baseline save accepted for %d"%i)
		var ordinary := _payoff(base,i)
		check(y.recover()==i,"claims catalogued reward %d"%i)
		var loaded := Yard.new()
		check(loaded.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"claimed save accepted for %d"%i)
		var improved := _payoff(y,i)
		var persisted := _payoff(loaded,i)
		check(is_finite(ordinary) and is_finite(improved) and improved>ordinary+.000001 and is_equal_approx(improved,persisted),
			"cache %d: effect in real mechanics before %.5f, after %.5f, reload %.5f"%[i,ordinary,improved,persisted])
		print("%02d | %s | %.5f -> %.5f -> %.5f"%[i,Yard.COAST.CACHE_NAMES[i],ordinary,improved,persisted])

func _payoff(y: Yard, i: int) -> float:
	match i:
		0:
			var empty := y.speed()
			y.bag[0]=y.capacity()
			return y.speed()-empty # Higher = less penalty with a full bag.
		1: return y.throughput()
		2: return -y.work_duration(0)
		3,5: return y.pickup_radius()
		4: return y.speed()
		6,7:
			y.phase="night"
			y.watch.begin(y)
			if i==6:
				y.watch.combat_energy=0.
				y.watch.advance(y,1.)
			else:
				check(y.watch.fire(0,Vector2.ZERO,Vector2.RIGHT),"test stroke fired")
			return y.watch.combat_energy
		8:
			y.shovel.charge=100.
			y.shovel.travel_power(y,10.)
			return y.shovel.charge
		9,11:
			var m = y.boat if i==9 else y.digger
			m.occupied=true
			m.at=m.sources()[0]
			check(m.begin(y,0),"real extraction begins")
			m.tick(y,Vector2.ZERO,.25)
			return 2.-m.remaining
		10:
			y.position=Yard.Loader.MUD.get_center()
			return y._ride(Vector2.RIGHT,.1).length()
		12: return y.jump_charge_rate()
		13: return y._ride(Vector2.RIGHT,.1).length()
		14,16,17,18:
			var boat = y.boat
			boat.occupied=true
			boat.at=Yard.Recovery.SUBMERGED[0]
			boat.heading=0.
			if i==17: boat.cargo=2
			if i in [17,18]: boat.velocity=Vector2.DOWN*8.
			var dir := Vector2.RIGHT if i==16 else Vector2.DOWN
			boat.tick(y,dir,.5 if i in [17,18] else .02)
			return absf(boat.heading) if i==16 else boat.velocity.length()
		15:
			y.boat.at=Vector2(-9.,-43.)
			y.boat.cargo=2
			y.boat.occupied=true
			check(y.boat.use(y),"real harbor delivery")
			return y.money_pending
	return -INF
