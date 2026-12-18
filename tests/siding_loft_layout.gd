extends "res://tests/siding_touch.gd"

const LEFT_BAY := Vector2(-3.55,.59)
const RIGHT_BAY := Vector2(3.55,.59)
const BENCH_AISLE := Vector2(-3.39,-1.92)
const REEL_APRON := Vector2(3.55,-1.08)
var output := ""
var reference := false

func photo(label:String):
	if output.is_empty():
		return
	w.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	await frames(2)
	await RenderingServer.frame_post_draw
	var pic:Image=root.get_texture().get_image()
	check(pic!=null and pic.save_jpg(output+"-"+label+".jpg",.9)==OK,"Save "+label)

func go(at:Vector2):
	var pixel:=screen(S.ORIGIN+Vector3(at.x,0.,at.y))
	check(game.get_global_rect().has_point(pixel),"Traversable point on-screen "+str(at))
	tap(pixel)
	await settle()
	check(y.room_position.distance_to(at)<.19,"Touch reaches "+str(at)+", got "+str(y.room_position))

func guard_stops(name:String,destination:Vector2):
	var guard:MeshInstance3D=w.siding_room.find_child(name,true,false)
	check(guard!=null,"A real guardrail bounds "+name)
	if guard==null:
		return
	var face:Vector3=guard.to_global(Vector3(0.,0.,guard.get_aabb().end.z))-S.ORIGIN
	# Both tap routing and continuous movement reach the visible boundary.
	tap(screen(S.ORIGIN+Vector3(destination.x,0.,face.z-.5)))
	await settle()
	check(y.room_position.y>=face.z and y.room_position.y-face.z<.35,"Tap stops at the actual guard front "+name+" ("+str(y.room_position.y)+" vs "+str(face.z)+")")
	for i in 45:
		y.walk_inside(Vector2.UP,1./60.)
	check(y.room_position.y>=face.z and y.room_position.y-face.z<.18,"Walking stops against "+name+", with contact clearance")

func exercise():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("photo="):
			output=arg.trim_prefix("photo=")
		if arg=="reference":
			reference=true
	await start()
	y.energy=100
	y.position=S.DOORS[S.LOFT]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(5)
	await photo("fachada")
	tap(target("workshop_%d"%S.LOFT))
	await frames(5)
	check(y.in_siding and y.station==S.LOFT,"Enter Aparejos via the exterior hatch")
	if not output.is_empty():
		await frames(26) # Show the room after the doorway fade.
	await photo("entrada")
	if not reference:
		await go(LEFT_BAY)
		check(w.siding_room.find_child("SailmakingBay",true,false)!=null,"Left gable visibly houses sailmaking")
		await go(BENCH_AISLE)
		await guard_stops("RearSailGuard",BENCH_AISLE)
		await photo("izquierda")
		await go(LEFT_BAY)
		for i in 45:
			y.walk_inside(Vector2.RIGHT,1./60.)
		check(y.room_position.x< -2.80,"High gable partition stops drag movement, not an invisible fence")
		await go(RIGHT_BAY)
		check(w.siding_room.find_child("WindingBay",true,false)!=null,"Right metallic annex visibly houses the winding gear")
		var layout = w.siding_room.coast_art.loft_layout
		check(layout.pennants.size()==3 and layout.reel!=null,"The left sail samples and right reel are visible physical objects")
		check(not is_zero_approx(layout.pennants[0].rotation.x),"Sail samples move subtly in the draft")
		y.reduced=true
		await frames(2)
		check(is_zero_approx(layout.pennants[0].rotation.x),"Reduced motion keeps the sail samples still")
		y.reduced=false
		await go(REEL_APRON)
		await guard_stops("ReelGuard",REEL_APRON)
		await photo("derecha")
		await go(RIGHT_BAY)
		for i in 45:
			y.walk_inside(Vector2.LEFT,1./60.)
		check(y.room_position.x>2.80,"Winder partition blocks dragging back; portal remains accessible")
		check(not y.station_open(S.LOFT),"Exploring annexes never changes the rope puzzle")
	var hook:=screen(w.siding_room.knobs[0].global_position)
	check(game._object_at(hook)=="siding_0","Wordless hook tap remains visible")
	tap(hook)
	await settle()
	check(w.siding_room.haul_rope.visible,"Existing rope attaches from its approach")
	if not reference:
		# With the sling attached, take the south walkway to the right wing.
		# Its floor shares the marked aisle's depth, but not its rails.
		var rail_bypass_y:=3.34
		await go(Vector2(S.LOFT_HOOK.x,rail_bypass_y))
		await go(Vector2(3.43,rail_bypass_y))
		await go(Vector2(3.43,2.54))
		check(not w.siding_room.haul_rope.visible,"Rope should not pass through the annex partition")
		var wing_start:=y.loft_pull
		var winding_start:float=w.siding_room.coast_art.loft_layout.reel.rotation.x
		await go(Vector2(4.05,2.54))
		check(is_equal_approx(y.loft_pull,wing_start) and not y.station_open(S.LOFT),
			"Lateral annex cannot pull the freight outside the tracks: %f -> %f"%[wing_start,y.loft_pull])
		check(is_equal_approx(w.siding_room.coast_art.loft_layout.reel.rotation.x,winding_start),
			"Side room walking cannot turn the reel")
		await go(Vector2(4.05,rail_bypass_y))
		await go(Vector2(S.LOFT_HOOK.x,rail_bypass_y))
		await go(S.LOFT_HOOK)
		check(w.siding_room.haul_rope.visible,"Returning to the main aisle shows the tether without reattaching")
	await go(Vector2(.25,S.LOFT_HOOK.y))
	check(not y.station_open(S.LOFT),"Partial walk still feeds the hoist without completing it")
	if not reference:
		check(w.siding_room.coast_art.loft_layout.reel.rotation.x<-.5,"The right-hand winding spindle follows actual hoist progress")
	await photo("traccion")
	await go(Vector2(S.LOFT_STOP+.15,S.LOFT_HOOK.y))
	check(y.station_open(S.LOFT) and not w.siding_room.haul_rope.visible,"Existing stop latches, releases rope and clears exterior")
	tap(target("siding_exit"))
	await settle()
	check(not y.in_siding and not y.indoors and y.position.distance_to(S.DOORS[S.LOFT])<.6,"Safe exit to same apron")
	await frames(140)
	tap(target("workshop_%d"%S.LOFT))
	await frames(5)
	check(y.in_siding and y.station_open(S.LOFT),"Re-entry keeps the finished hoist")
	tap(target("siding_exit"))
	await settle()
	game.queue_free()
	await frames(2)
	print("Aparejos floor and touch ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
