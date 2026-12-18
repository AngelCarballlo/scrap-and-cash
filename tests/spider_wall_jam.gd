extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Raids := preload("res://scripts/yard_raids.gd")
const RULE := "civic_jam_rules"
const TEST_MASK := 1279 # Builds expanded perimeter and every defense, without hiring collectors.
var failures := 0

func check(ok: bool, issue: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",issue)

func sample_yard() -> Yard:
	var y := Yard.new()
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.arms_port_day = 2
	y.zone = 2
	y.day = 10
	y.position = Yard.REST
	y.cash = 1500
	y.energy = 0
	y.civic.start_new()
	y.civic._built = TEST_MASK
	y._register_civic_solids()
	check(y.close_shift(),"Open a normal, expanded night 10")
	return y

func saved_roundtrip(y: Yard) -> Dictionary:
	return JSON.parse_string(JSON.stringify(y.snapshot()))

func resume(data: Dictionary) -> Yard:
	var y := Yard.new()
	check(y.restore(data),"Saved night must load through Yard.restore")
	return y

func step_trace(y: Yard, to_clock: float) -> Dictionary:
	var tower_ticks: Dictionary = {}
	var first := -1
	var radius := 0.
	while y.phase=="night" and y.night_clock+.00001<to_clock:
		y.tick(Raids.STEP)
		var w := y.watch
		for fx: Dictionary in w.combat_fx:
			if fx.kind=="jam":
				var d := Vector2(fx.b).distance_to(w.civic_origin("tower"))
				if d<6. and first<0:
					first = roundi((float(fx.end)-.55)/Raids.STEP)
					radius = d
		for shot: Dictionary in w.civic_shots:
			if shot.kind=="tower":
				var on := roundi((float(shot.end)-.28)/Raids.STEP)
				tower_ticks[on] = true
	var ordered := tower_ticks.keys()
	ordered.sort()
	return {"ticks":ordered,"first":first,"radius":radius}

func totals(y: Yard) -> Dictionary:
	return {"day":y.day,"cash":y.cash,"report":y.last_shift.duplicate(true)}

func check_mounts() -> void:
	var w := sample_yard().watch
	var tower: Vector2 = w.civic_origin("tower")
	var coil: Vector2 = w.civic_origin("coil")
	var spider := {"boss":1,"ability_wait":0.,"at":tower}
	var target: Dictionary = w.enemies[0]
	target.at = tower+Vector2.LEFT
	target.state = "approach"
	target.panel = 0
	w.time = 10.
	w._boss_ability(spider)
	w._defend_civic()
	check(w.civic_shots.is_empty(),"Nearby tower cannot fire on an eligible target during the pulse")
	check(w.civic_jammed("tower") and w._civic_ready["tower"]==0. and not w.civic_jammed("mortar"),
		"Pulse reaches the tower but not the mortar within the same six metres")
	check(not w.civic_jammed("coil") and not w.civic_jammed("flak"),"Remote mounts are unaffected")
	w.time = 12.79
	w._defend_civic()
	check(w.civic_shots.is_empty(),"Shot still blocked before 2.8 seconds")
	w.time = 12.80
	w._defend_civic()
	check(w.civic_shots.any(func(shot): return shot.kind=="tower"),"Tower fires again as soon as the pulse expires")

	spider.ability_wait = 0.
	spider.at = coil+Vector2.DOWN*6.
	w._boss_ability(spider)
	check(not w.civic_jammed("coil"),"The strict radius excludes a mount exactly six metres away")
	spider.ability_wait = 0.
	spider.at = coil+Vector2.DOWN*5.99
	w._boss_ability(spider)
	check(w.civic_jammed("coil"),"Nearby defensive coil is jammed too")
	w._civic_ready["coil"] = 20.
	spider.ability_wait = 0.
	w._boss_ability(spider)
	check(w.civic_jammed("coil") and w._civic_ready["coil"]==20.,"Pulse never shortens a cooldown already in progress")

func _initialize() -> void:
	var y := sample_yard()
	var from_dusk := saved_roundtrip(y)
	check(from_dusk.watch.get(RULE,false),"New night records its combat rules from dusk")
	var trace := step_trace(y,42.)
	var first: int = trace.first
	var inside: Array = trace.ticks.filter(func(t): return t>=first and t<first+84)
	check(first>0 and trace.radius>0. and trace.radius<6.,"Araña actually pulses near the west tower")
	check(trace.ticks.any(func(t): return t<first),"Tower worked before the pulse")
	check(inside.is_empty(),"New Araña pulse blocks the tower for 2.8 seconds: "+str(inside))
	print("Current pulse=",first," distance=",trace.radius," tower fire in pulse=",inside," dawn=",totals(y))

	var old_dusk := from_dusk.duplicate(true)
	old_dusk.watch.erase(RULE)
	var old := resume(old_dusk)
	var old_trace := step_trace(old,42.)
	var old_inside: Array = old_trace.ticks.filter(func(t): return t>=first and t<first+84)
	check(old_trace.ticks==range(48,569,20) and old_inside==[528,548,568],
		"Old dusk replay matches the actual unpatched tower shot trace")
	check(totals(old)=={"day":11,"cash":1322,"report":{"shift":10,"kg":0,"stolen":178,
		"repelled":17,"gaps":0,"crossed":3}},"Old dusk replay preserves every reported result and cash")
	print("Legacy tower_ticks=",old_trace.ticks," fire in pulse=",old_inside," dawn=",totals(old))

	var saved_current := resume(from_dusk)
	step_trace(saved_current,17.8)
	var spider := saved_current.watch.enemies.find_custom(func(e): return e.get("boss",-1)==1)
	check(saved_current.watch.aurora(spider),"Record a real player action to replay during the pulse")
	var mid := saved_roundtrip(saved_current)
	check(mid.watch.get(RULE,false),"New night persists its rules when saved inside the pulse")
	var loaded := resume(mid)
	check(saved_roundtrip(loaded).watch.get(RULE,false),"Re-save before ticking retains the new rule")
	check(not loaded.watch.advance(loaded,loaded.night_clock,loaded.night_clock),"Mid-pulse save restores its active night")
	check(loaded.watch.enemies[spider].hp==saved_current.watch.enemies[spider].hp and
		is_equal_approx(loaded.watch.combat_energy,saved_current.watch.combat_energy),
		"Replay restores the player's actual Aurora hit and energy cost")
	var invalid: Dictionary = mid.duplicate(true)
	invalid.watch[RULE] = 1
	check(not Yard.new().restore(invalid),"Rule flag accepts only a boolean")
	step_trace(saved_current,42.)
	step_trace(loaded,42.)
	check(totals(saved_current)==totals(loaded),"New rules replay identically after saving in the active pulse")

	var saved_old := resume(old_dusk)
	step_trace(saved_old,18.1)
	var resaved_legacy := saved_roundtrip(saved_old)
	check(not resaved_legacy.watch.get(RULE,false),"Re-saving an old night does not opt it in")
	var loaded_old := resume(resaved_legacy)
	step_trace(loaded_old,42.)
	check(totals(loaded_old)==totals(old),"Old rules replay identically after saving in the active pulse")
	check_mounts()
	print("Spider wall jam: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
