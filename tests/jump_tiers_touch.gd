extends "res://tools/test_input.gd"
const DT := 1./60.

func exercise() -> void:
	var wide := "wide" in OS.get_cmdline_user_args()
	root.size = Vector2i(1056,594) if wide else Vector2i(320,568)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://jump-tiers-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	await frames(3)
	var y: Yard = game.state
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	w.mover.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	y.intro_step = Yard.Intro.DONE
	y.day = 4
	y.zone = 1
	y.muted = true
	y.stock.fill(0)
	var results: Array[Dictionary] = []
	for tier in [1,2,3]:
		y.jump_boots = tier
		var entry := run_jump(y,w,75)
		results.append(entry)
		print("TIER ",tier," ",entry)
		check(absf(float(entry.hold)-(.85+.15*(tier-1)))<.019,"Touch charging reaches its own tier cap")
		check(absf(float(entry.distance)-(3.8+.22*(tier-1)))<.016,"Ask the existing control to travel the tier's full reach")
		check(absf(float(entry.height)-(2.18+.16*(tier-1)))<.016,"Full charge clears visibly higher")
		check(float(entry.crouch)>.10,"The real body flexes while holding")
		check(float(entry.land_bend)>.06,"The body compresses on actual landing")
		check(int(entry.dust)>0 and int(entry.dust)<=12,"Exactly one capped impact burst")
		check(entry.pressure == (tier>1),"Only overcharged boots show the directional pressure strips")
		check(absf(float(entry.visible_radius)-(.88+.13*(tier-1)))<.02,"Each tier reads as a distinct footprint")
	for i in [1,2]:
		check(results[i].crouch>results[i-1].crouch+.035,"Higher tiers visibly prime deeper")
		check(results[i].land_bend>results[i-1].land_bend+.018,"Higher kick has stronger impact body language")
		check(results[i].dust>=results[i-1].dust,"A stronger tier does not reduce landing dust")
	y.jump_boots = 3
	var original_hold := run_jump(y,w,51)
	check(original_hold.hold<=.8501 and absf(float(original_hold.distance)-3.8)<.015 and absf(float(original_hold.height)-2.30)<.016,"A release at the original 0.85 s reaches the same old tier-three arc")
	y.salvage |= 1 << y.COAST.Cache.JUMP_COIL
	var with_coil := run_jump(y,w,48)
	check(absf(float(with_coil.hold)-1.15)<.019 and absf(float(with_coil.distance)-float(results[2].distance))<.015,"The coil charges faster without creating a tier or increasing its arc")
	y.salvage &= ~(1 << y.COAST.Cache.JUMP_COIL)
	var short := run_jump(y,w,17)
	check(short.distance>1.8 and short.distance<2.6 and short.height<1.6,"Short charge retains the previous low jump")
	y.reduced = true
	var calm := run_jump(y,w,75)
	check(calm.crouch>.05 and calm.dust==0 and not calm.pressure and calm.visible_radius>.5,"Reduced motion retains a readable pose and footprint without particles or pressure animation")
	check(absf(calm.distance-results[2].distance)<.015 and absf(calm.height-results[2].height)<.015,"Reduced motion does not change the jump")
	y.reduced = false
	run_landing_rejoin(y,w)
	for burst in [5,8]: run_landing_rejoin(y,w,burst)
	y.reduced = true
	run_landing_rejoin(y,w)
	for burst in [5,8]: run_landing_rejoin(y,w,burst)
	y.reduced = false
	reset(y,w)
	var at := open_touch()
	touch(at,7,true)
	for i in 69: step(w)
	var release := InputEventScreenTouch.new()
	release.index=7
	release.position=at+Vector2.RIGHT*68.
	release.pressed=false
	release.canceled=true
	root.push_input(release,true)
	for i in 19: step(w)
	check(y.jump_left==0. and game.jump_hold==0. and not game.jump_armed,"Canceled touch never jumps or keeps a charge")
	check(not w.jump_ring.visible and not w.jump_pressure.visible,"Canceled touch hides both charge indicators")
	reset(y,w)
	at = open_touch()
	touch(at,7,true)
	for i in 45: step(w)
	check(game.jump_armed,"Pause arrives while the jump is visibly armed")
	game.guide()
	check(game.jump_hold==0. and not game.jump_armed and (w.get("jump_ring")==null or not w.get("jump_ring").visible),"Opening the pause menu cancels the gesture and indicator")
	game._close()
	touch(at+Vector2.RIGHT*68.,7,false)
	check(y.jump_left==0.,"A release after closing the menu never jumps")
	y.position=Yard.HOME
	y.driving=true
	check(not y.start_jump(Vector2.RIGHT,1.),"Vehicle still forbids jumping")
	y.driving=false
	y.zone=0
	y.position=Vector2(-23.,-1.)
	check(y.start_jump(Vector2.LEFT,1.,.30),"Try a fully overcharged jump toward an unopened district")
	y.tick(Yard.JUMP_TIME)
	check(y.zone==0 and y.Road.region(y.position)==0,"Overcharge never bypasses the unopened district")
	var fence: Vector2 = y.Raids.PORTS[1]
	y.position = fence+Vector2.RIGHT*1.65
	check(y.start_jump(Vector2.LEFT,1.,.30),"Try a fully overcharged jump across the defensive fence")
	y.tick(Yard.JUMP_TIME)
	check(y.position.x<fence.x-.19,"Overcharge still crosses a valid defensive fence")
	var copy := Yard.new()
	var save := y.snapshot()
	check(copy.restore(save) and copy.jump_boots==3 and copy.jump_left==0.,"Existing saves restore the level, not transient jump animation")
	game.queue_free()
	await frames(3)
	print("Jump tiers touch: ","FAIL" if failed else "PASS")
	quit(int(failed))

func reset(y: Yard,w) -> void:
	y.position=Vector2(1.,9.5)
	w.snap_camera_next=true
	for old in w.fx.find_children("Jump*","Node3D",false,false): old.free()
	for i in 24: step(w)

func open_touch() -> Vector2:
	for uv in [Vector2(.65,.62),Vector2(.58,.68),Vector2(.46,.59),Vector2(.45,.69)]:
		var at: Vector2 = uv*Vector2(root.size)
		if game._object_at(at)=="": return at
	return Vector2(.62,.67)*Vector2(root.size)

func run_jump(y: Yard,w,hold_frames: int) -> Dictionary:
	reset(y,w)
	var at := open_touch()
	var before: Vector2 = y.position
	var neutral: float = w.gait.hips.position.y
	touch(at,7,true)
	for i in hold_frames: step(w)
	var charge: float = game.jump_hold
	var crouch: float = neutral-w.gait.hips.position.y
	var pressure: bool = w.jump_pressure!=null and w.jump_pressure.visible
	var visible_radius: float = w.jump_ring.scale.x if w.jump_ring!=null and w.jump_ring.visible else 0.
	var drag := InputEventScreenDrag.new()
	drag.index=7
	drag.position=at+Vector2.RIGHT*68.
	drag.relative=Vector2.RIGHT*68.
	root.push_input(drag,true)
	touch(drag.position,7,false)
	check(y.jump_left>0.,"Release after aiming uses the actual touch jump action")
	var height := 0.
	var elapsed := 0
	while y.jump_left>0. and elapsed<46:
		step(w)
		height=maxf(height,y.jump_height())
		elapsed+=1
	check(elapsed in [34,35,36],"The flight still lasts .58 seconds")
	var land_bend: float = neutral-w.gait.hips.position.y
	var touchdown: Vector2 = y.position
	for i in 6:
		step(w)
		land_bend = maxf(land_bend,neutral-w.gait.hips.position.y)
		check(y.position.distance_to(touchdown)<.001,"Landing animation stays on the resolved ground position")
	var dust: Array[Node] = w.fx.find_children("JumpDust*","Node3D",false,false)
	check(dust.size()<=1,"A landing resolves once, not once per body frame")
	return {"hold":charge,"crouch":crouch,"pressure":pressure,"visible_radius":visible_radius,"height":height,"distance":y.position.distance_to(before),"land_bend":land_bend,"dust":dust[0].get_child_count() if dust else 0}

func run_landing_rejoin(y: Yard,w,walk_frames := 14) -> void:
	reset(y,w)
	check(y.start_jump(Vector2.RIGHT,1.,.30),"Prepare a full jump into the next walking gesture")
	while y.jump_left>0.:
		step(w)
	var landing := y.position
	var at := open_touch()
	touch(at,7,true)
	var drag := InputEventScreenDrag.new()
	drag.index=7
	drag.position=at+Vector2.UP*68.
	drag.relative=Vector2.UP*68.
	root.push_input(drag,true)
	var separation := 0.
	for i in walk_frames:
		step(w)
		var left: Vector3 = w.worker.to_local(w.gait.boots[0].global_position)
		var right: Vector3 = w.worker.to_local(w.gait.boots[1].global_position)
		separation = maxf(separation,absf(left.z-right.z))
	touch(drag.position,7,false)
	var walked := y.position.distance_to(landing)
	print("LANDRUN ", "reduced" if y.reduced else "normal"," ",walked, " foot separation ",separation)
	check(walked>.058*walk_frames,"Recovery never delays the next move")
	check(separation>.12,"Moving immediately after touchdown steps instead of sliding on both boots")
	if walk_frames<14:
		var before_stop := y.position
		var boots_before: Array[Vector3] = []
		for boot in w.gait.boots: boots_before.append(boot.global_position)
		step(w)
		var snap := 0.
		for i in 2:
			var delta: Vector3 = w.gait.boots[i].global_position-boots_before[i]
			snap = maxf(snap,Vector2(delta.x,delta.z).length())
		print("LANDSTOP ", "reduced" if y.reduced else "normal"," ",walk_frames, " walked frames; boot travel ",snap)
		check(y.position.distance_to(before_stop)<.001 and snap<.08,"Letting go brakes normally without snapping both feet to center")
		if walk_frames==5:
			var retry := open_touch()
			var last: Vector3 = w.gait.boots[0].global_position
			touch(retry,7,true)
			step(w)
			var early: Vector3 = w.gait.boots[0].global_position-last
			check(Vector2(early.x,early.z).length()<.09,"A quick new hold does not override the walk recovery on its first frame")
			for i in 28: step(w)
			check(game.jump_armed and w.jump_ring.visible and not w.gait.jump_stride,"The next intentional hold still builds a readable new charge")
			touch(retry,7,false)

func step(w) -> void:
	game._process(DT)
	w.mover.advance(DT)
