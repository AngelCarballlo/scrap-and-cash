extends "res://tools/test_input.gd"

const Save := preload("res://scripts/local_save.gd")
const DT := 1./60.
var tests := 0

func blocked(y: Yard, at: Vector2) -> bool:
	return y.fence_walls().any(func(wall: Rect2): return wall.has_point(at))

func setup(y: Yard, expanded: bool, side: float) -> Vector2:
	y.intro_step = Yard.Intro.DONE
	y.day = 6
	y.jump_boots = 1
	y.muted = true
	if expanded:
		y.civic.start_new()
		y.civic._built = 1<<y.Civic.IDS.find("expansion")
		y._register_civic_solids()
	var panel: Vector2 = y.civic_ports()[1] # West panel; never an automatic gate.
	y.position = panel+Vector2.RIGHT*1.65*side
	check(y.land(y.position,false) and not blocked(y,y.position),"Fixture starts on freely walkable land")
	return panel

func model_case(hz: int, sunset: float, expanded: bool, side: float) -> void:
	var y := Yard.new()
	var day := Yard.new()
	var panel := setup(y,expanded,side)
	setup(day,expanded,side)
	y.day_clock = y.DAY_LIMIT-sunset
	check(y.start_jump(Vector2.LEFT*side,1.) and day.start_jump(Vector2.LEFT*side,1.),"Full charge launches on both timelines")
	for _frame in 60:
		if y.phase!="day":
			break
		y.tick(1./hz)
		day.tick(1./hz)
	var hit_panel := is_equal_approx(sunset,.25)
	check(blocked(day,day.position)==hit_panel,"Control timeline positions match the fixture's clearance")
	check(day.jump_left>0. and not blocked(day,day.jump_safe_at),"Record a real safe sample during the active jump")
	var expected := day.jump_safe_at if hit_panel else day.position
	var direction := side if sunset<.3 else -side
	var label := "%d Hz · %s · %+.0f · %.2f" % [hz,"expanded" if expanded else "original",side,sunset]
	check(not blocked(y,y.position) and y.position.is_equal_approx(expected),"Dusk must use last safe position only while overlapping: "+label)
	check((y.position.x-panel.x)*direction>=.1899,"Keeps the correct side: "+label)
	check(y.phase=="night" and y.day==6 and y.night_clock==0. and y.energy==0 and y.jump_left==0.
		and y.passive_watch and y.blackout_left==y.BLACKOUT_SECONDS,"Still closes the same day with the existing passive watch")
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	var restored := Yard.new()
	check(restored.restore(decoded) and restored.phase=="night" and restored.day==6 and restored.jump_left==0.
		and restored.position.is_equal_approx(expected) and not blocked(restored,restored.position),"Night reload keeps the clear position: "+label)
	# A formerly saved embedded position has no jump history. No schema change
	# or guessed relocation: restoration still accepts the original coordinates.
	if hit_panel and hz==60 and side>0. and not expanded:
		decoded.x = panel.x
		decoded.z = panel.y
		var previous := Yard.new()
		check(previous.restore(decoded) and previous.position.is_equal_approx(panel),"Older valid saves are not arbitrarily moved")
	print("MODEL ",label," raw=",snappedf(day.position.x-panel.x,.0001)," expected=",snappedf(expected.x-panel.x,.0001),
		" dusk=",snappedf(y.position.x-panel.x,.0001)," reload=",snappedf(restored.position.x-panel.x,.0001))
	tests+=1

func changing_wall_case(expanded: bool, gate: int, step: float, side: float, mode: String) -> void:
	var y := Yard.new()
	var day := Yard.new()
	var repair := mode=="repair"
	var from_gap := mode=="inside"
	var oblique := mode=="oblique"
	var axis := Vector2.RIGHT if repair or gate==Yard.Raids.PRESS_GATE else Vector2.DOWN
	var center: Vector2
	for match_state: Yard in [y,day]:
		setup(match_state,expanded,side)
		center = match_state.civic_ports()[1] if repair else match_state.civic_gate_center(gate)
		match_state.position = center if from_gap else center+axis*side*(1.7 if oblique else 1.65)
		match_state.cash = 1000
		if repair or mode=="torn":
			match_state.watch.panels[1 if repair else gate] = 0
		check(not blocked(match_state,match_state.position),"Start from legal terrain in the day's open geometry")
		var aim := axis.orthogonal()*side if from_gap else -axis.rotated(.23 if oblique else 0.)*side
		if oblique:
			match_state.jump_boots = 3
		check(match_state.start_jump(aim,1.,.30 if oblique else 0.),"Take off toward a real closing or repaired span")
		if repair:
			for _frame in 60:
				if absf((match_state.position-center).dot(axis))<.16:
					break
				match_state.tick(step)
			var cost := match_state.fence_repair_cost(1)
			check(match_state.nearby_panel()==1 and match_state.mend(1) and match_state.cash==1000-cost,
				"Rearm the breaching panel with the normal repair action and exactly one payment")
	var remaining := .001 if repair else .008 if from_gap else .235 if oblique else .34 if mode=="crossed" else .25
	y.day_clock = y.DAY_LIMIT-remaining
	for _frame in 60:
		if y.phase!="day":
			break
		y.tick(step)
		day.tick(step)
	var should_move := mode not in ["torn","crossed"]
	var label := "%s %s %.0f Hz %+.0f (%d)" % [mode,"expanded" if expanded else "original",1./step,side,gate]
	check(blocked(y,day.position)==should_move,"Fixture matches the actual closed fence: "+label)
	var correction := y.position.distance_to(day.position)
	check(not blocked(y,y.position) and y.land(y.position,false),"Find a walkable spot just beside the obstruction: "+label)
	if should_move:
		check(correction>.0001 and correction<.60,"Local correction must not teleport across the map: "+label)
		if not from_gap:
			check((y.position-center).dot(axis)*side>=.19,"Stay on the approach side: "+label)
	else:
		check(correction<.0001,"An open breach or completed crossing does not move: "+label)
	var copy := Yard.new()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	check(copy.restore(saved) and copy.phase=="night" and copy.day==6 and copy.jump_left==0.
		and copy.cash==y.cash and copy.position.is_equal_approx(y.position),
		"Reload keeps the chosen position, payment and phase: "+label)
	tests+=1

func contact_control(expanded: bool, side: float) -> void:
	var y := Yard.new()
	var day := Yard.new()
	var center := setup(y,expanded,side)
	setup(day,expanded,side)
	check(y.start_jump(Vector2.LEFT*side,.5) and day.start_jump(Vector2.LEFT*side,.5),"Short jump grazes the wall")
	for _frame in 60:
		if absf(absf(day.position.x-center.x)-.19)<.00001:
			break
		y.tick(DT)
		day.tick(DT)
	y.day_clock = y.DAY_LIMIT-.001
	y.tick(DT)
	day.tick(DT)
	check(y.phase=="night" and day.jump_left>0. and absf(absf(day.position.x-center.x)-.19)<.00001
		and y.position.is_equal_approx(day.position),"Exact contact with the fence face is not penetration")
	tests+=1

func resting_controls() -> void:
	var y := Yard.new()
	setup(y,false,1.)
	var before := y.position
	y.day_clock = y.DAY_LIMIT-.001
	y.tick(DT)
	check(y.phase=="night" and y.passive_watch and y.position.is_equal_approx(before),"Waiting on foot without a jump does not move")
	var bed := Yard.new()
	setup(bed,false,1.)
	var energy := bed.energy
	bed.enter_cabin()
	bed.room_position = Vector2(-1.,0.)
	check(bed.at_bed() and bed.close_shift(true) and bed.phase=="night" and not bed.passive_watch
		and bed.position.is_equal_approx(bed.REST_EXIT) and bed.energy==energy,"Voluntary rest still leaves from the normal door")
	tests+=2

func exercise() -> void:
	var wide := "wide" in OS.get_cmdline_user_args()
	var panel := Vector2.ZERO
	if not wide:
		for expanded in [false,true]:
			for side in [1.,-1.]:
				for hz in [30,60,120]:
					for sunset in [.20,.25,.34]:
						model_case(hz,sunset,expanded,side)
		for expanded in [false,true]:
			for side in [1.,-1.]:
				contact_control(expanded,side)
				for hz in [30.,60.,120.]:
					changing_wall_case(expanded,0,1./hz,side,"gate")
					changing_wall_case(expanded,1,1./hz,side,"repair")
				changing_wall_case(expanded,0,DT,side,"torn")
				for gate in ([-3,4] if expanded else [-3]):
					changing_wall_case(expanded,gate,DT,side,"inside")
					changing_wall_case(expanded,gate,DT,side,"oblique")
					changing_wall_case(expanded,gate,DT,side,"crossed")
		resting_controls()
	root.size = Vector2i(1056,594) if wide else Vector2i(320,568)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://fence-sunset-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	await frames(3)
	var y: Yard = game.state
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var side := -1. if wide else 1.
	panel = setup(y,wide,side)
	if wide:
		panel = y.civic_gate_center(Yard.Raids.PRESS_GATE)
		y.position = panel+Vector2.RIGHT*1.65*side
		check(y.automatic_gate_open(Yard.Raids.PRESS_GATE),"The landscape touch approaches a real open gate")
	y.reduced = wide
	w.snap_camera_next = true
	for _frame in 18:
		game._process(DT)
	var at := Vector2.INF
	for uv in [Vector2(.65,.62),Vector2(.58,.68),Vector2(.46,.59),Vector2(.45,.69)]:
		var candidate: Vector2 = uv*Vector2(root.size)
		if game._object_at(candidate)=="":
			at = candidate
			break
	check(at.is_finite(),"Find free terrain in the real game view")
	if failed and not at.is_finite():
		quit(1)
		return
	touch(at,7,true)
	for _frame in 60:
		game._process(DT)
	check(game.jump_armed and game.jump_hold>=.849,"Actual touch holds a full jump")
	y.day_clock = y.DAY_LIMIT-.25
	var toward := Vector2.LEFT*side
	var aim := Vector2(toward.dot(w.ground_direction(Vector2.RIGHT)),toward.dot(w.ground_direction(Vector2.DOWN)))*68.
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = at+aim
	drag.relative = aim
	root.push_input(drag,true)
	touch(drag.position,7,false)
	check(y.jump_left>0. and y.jump_vector.normalized().dot(toward)>.99,"Actual swipe jumps toward the west fence")
	for _frame in 40:
		if y.phase!="day":
			break
		game._process(DT)
	check(y.phase=="night" and y.day==6 and y.energy==0 and y.jump_left==0. and y.passive_watch,
		"Real game enters its normal dusk sequence")
	check(y.blackout_left==(0. if wide else y.BLACKOUT_SECONDS),"Reduced/normal blackout timing does not change")
	check((y.position.is_equal_approx(y.jump_safe_at) if not wide else y.position.distance_to(y.jump_safe_at)<.60)
		and not blocked(y,y.position) and (y.position.x-panel.x)*side>=.1899,
		"Actual touch at dusk must return to the last free side")
	game._save()
	var reloaded := Yard.new()
	check(game.good_save and Save.read(game.save_path,reloaded) and reloaded.phase=="night" and reloaded.day==6
		and reloaded.position.is_equal_approx(y.position) and not blocked(reloaded,reloaded.position),
		"The normal save path reloads the safe position")
	print("TOUCH ",root.size," reduced=",y.reduced," dusk=",snappedf(y.position.x-panel.x,.0001),
		" safe=",snappedf(y.jump_safe_at.x-panel.x,.0001)," reload=",snappedf(reloaded.position.x-panel.x,.0001))
	for path in [game.save_path,game.save_path+".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	game.queue_free()
	await frames(2)
	print("Fence at sunset, ",tests," model cases and real input: ","FAIL" if failed else "PASS")
	quit(int(failed))
