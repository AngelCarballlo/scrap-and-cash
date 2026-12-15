extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func _initialize() -> void:
	var y = Yard.new()
	if not y.watch.has_method("post_disabled"):
		check(false, "Raids cannot disable an installed defense persistently")
		quit(1)
		return
	y.zone=1
	y.day=3
	y.cash=1000
	y.phase="night"
	y.watch.towers[3]=2
	y.watch.panels.fill(0)
	y.watch.begin(y)
	var marked := 0
	for e in y.watch.enemies:
		if e.get("can_sabotage",false):
			marked += 1
	check(marked==1,"Exactly one enemy is assigned to sabotage")
	var mid := 0.
	for i in range(1,1261):
		mid=i/30.
		if y.watch.advance(y,mid) or y.watch.post_disabled(3):
			break
	check(y.watch.post_disabled(3) and y.watch.towers[3]==2,"A sabotage blanks the light, not its installation")
	check(y.watch.post_repair_cost(3)==60 and y.watch.post_repair_cost(0)==0,"Sabotage creates a positive and repairable bill")
	check(y.watch.lost>0,"Other intruders keep stealing from the vault")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(y.watch.pack()))
	var replay = Yard.new()
	replay.zone=1
	replay.day=3
	replay.cash=1000
	replay.phase="night"
	replay.night_clock=mid
	check(replay.watch.unpack(saved) and not replay.watch.post_disabled(3),"An in-progress save starts from the dusk snapshot")
	replay.watch.advance(replay,mid)
	check(replay.watch.post_disabled(3) and y.watch.lost==replay.watch.lost and y.watch.entered==replay.watch.entered,"Detour and sabotage replay exactly")
	var next := mid+1.
	y.watch.advance(y,next)
	for shot in y.watch.shots:
		check(shot.post!=3,"A disabled defense cannot fire")
	y.watch.advance(y,42.)
	var live: Dictionary = JSON.parse_string(JSON.stringify(y.watch.pack()))
	var next_day = Yard.new()
	check(next_day.watch.unpack(live) and next_day.watch.post_disabled(3),"Damage remains after the raid and reload")
	check(next_day.watch.restore_post(3) and not next_day.watch.post_disabled(3) and next_day.watch.towers[3]==2 and not next_day.watch.restore_post(3),"Repair recovers the original defense once")
	var old = Yard.new()
	old.day=3
	old.zone=1
	old.phase="night"
	old.night_clock=14.
	saved.erase("disabled_posts")
	saved.erase("sabotage_rules")
	check(old.watch.unpack(saved),"Old save without sabotage remains compatible")
	old.watch.advance(old,40.)
	check(not old.watch.post_disabled(3),"An older raid replay does not gain a new detour retroactively")
	var stop = Yard.new()
	stop.zone=1
	stop.day=3
	stop.cash=1000
	stop.phase="night"
	stop.watch.towers[3]=2
	stop.watch.panels.fill(0)
	stop.watch.begin(stop)
	var interrupted := false
	for i in range(1,1261):
		if stop.watch.advance(stop,i/30.):
			break
		for e in stop.watch.enemies:
			if e.has("sabotage_until") and e.state!="done":
				stop.watch._hurt(e,e.hp)
				interrupted = true
	check(interrupted and not stop.watch.post_disabled(3),"Stopping the telegraphed saboteur saves the defense")
	live.disabled_posts=1
	check(not next_day.watch.unpack(live),"Cannot sabotage an empty defense pad in a save")
	print("Night sabotage and replay: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
