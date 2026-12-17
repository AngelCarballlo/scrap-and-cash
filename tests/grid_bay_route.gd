extends "res://tests/grid_reading.gd"

func drag_east():
	var at:=screen(S.ORIGIN+Vector3(-2.96,0.,2.99))
	check(game._object_at(at)=="","Move gesture starts on the ordinary west floor")
	touch(at,7,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=7
	drag.position=at+Vector2.RIGHT*108.
	drag.relative=Vector2.RIGHT*108.
	root.push_input(drag,true)
	await frames(61)
	touch(drag.position,7,false)
	await frames(3)

func exercise():
	await start()
	y.position=S.DOORS[S.GRID]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.GRID))
	await frames(4)
	check(y.in_siding and y.station==S.GRID and y.room_position.x< -2.0,"The original west-side hatch enters the west intake")
	check(y.in_siding and S.walk(S.GRID,Vector2(-1.9,3.55),Vector2(.94,0.0)).x< -1.60,
		"West partition blocks a large direct motion; do not walk through a wall")
	check(y.in_siding and S.walk(S.GRID,Vector2(-1.90,2.1),Vector2(.94,0.0)).x> -.99,
		"Opening between west bay and center is walkable")
	if not y.in_siding:
		game.queue_free()
		await frames(2)
		quit(1)
		return
	await drag_east()
	check(y.room_position.x>-1.90 and y.room_position.x<=-1.59 and y.room_position.y>3.,
		"Held direction reaches the pier but does not walk through it")
	var foreground:=screen(S.ORIGIN+Vector3(.60,0.,3.54))
	check(game._object_at(foreground)=="","Central floor is not the western exit")
	tap(foreground)
	await settle()
	check(y.in_siding and y.room_position.distance_to(Vector2(.60,3.54))<.32,
		"Actual tap routes around the solid pier through its real doorway")
	await press_grid(0)
	check(absf(y.room_position.x)<1.15 and y.circuits[S.GRID]==100,"Cross the first opening and isolate the centered breaker")
	await press_grid(1)
	check(y.room_position.x< -1.65 and y.circuits[S.GRID]==110,"Walk back into west intake to seat fuse A")
	var restored:=Yard.new()
	var saved:Dictionary=JSON.parse_string(JSON.stringify(y.snapshot()))
	check(restored.restore(saved) and restored.circuits[S.GRID]==110 and not restored.indoors
		and restored.position.distance_to(S.DOORS[S.GRID])<.64,
		"Mid-puzzle save keeps exactly one seated fuse and returns to the real outside hatch")
	await press_grid(2)
	check(y.room_position.x>1.65 and y.circuits[S.GRID]==111,"Route across both openings to seat fuse B in east cooling")
	await press_grid(0)
	check(absf(y.room_position.x)<1.15 and y.station_open(S.GRID),"Return to the center and re-energize")
	tap(target("siding_exit"))
	await settle()
	await frames(100)
	check(not y.indoors and y.position.distance_to(S.DOORS[S.GRID])<.6,"Follow the return route through the original western hatch")
	game.queue_free()
	await frames(2)
	print("Central west–center–east ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
