extends "res://tests/southern_workshop_cues.gd"

const DECK := Vector2(4.65,3.35)
const RECEIVING_CLUTCH := Vector2(4.39,2.46)

func pixel(at:Vector2) -> Vector2:
	return screen(S.ORIGIN+Vector3(at.x,0.,at.y))

func drag_floor(at:Vector2, delta:Vector2):
	var from:=pixel(at)
	check(game._object_at(from).is_empty(),"Physical drag starts on the floor")
	touch(from,7,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=7
	drag.position=from+delta
	drag.relative=delta
	root.push_input(drag,true)
	await frames(36)
	touch(drag.position,7,false)
	await frames(3)

func exercise():
	await start()
	y.energy=100
	await enter(S.SALT)
	quiet(S.SALT)
	check(y.room_position.distance_to(S.ENTRY)<.01,"Mill entry is still aligned to the original hatch")
	check(S.controls(S.SALT)[2]==RECEIVING_CLUTCH,"The final lever belongs to the receiving platform")
	var floor_pixel:=pixel(DECK)
	check(game.get_global_rect().has_point(floor_pixel),"Receiving deck is in view")
	check(game._object_at(floor_pixel).is_empty(),"Receiving deck floor isn't overlaid by an interaction")
	tap(floor_pixel)
	await settle()
	check(y.room_position.distance_to(DECK)<.22,"Walk from the mill through the side opening into the receiving deck")
	# Movement is stopped at the same strip that is visible, never by magic
	# halfway into the connected floor. Both rails use real screen-drag input.
	tap(pixel(Vector2(3.13,2.13)))
	await settle()
	check(y.room_position.distance_to(Vector2(3.13,2.13))<.26,"Tap reaches the inside edge of the north rail")
	await drag_floor(Vector2(3.1,2.12),Vector2(0,-62))
	check(y.room_position.x>2.95 and y.room_position.y>=1.69 and y.room_position.y<1.78,"North rail stops a real drag")
	tap(pixel(DECK))
	await settle()
	await drag_floor(Vector2(4.62,3.35),Vector2(0,51))
	check(y.room_position.x>4.45 and y.room_position.y>=3.60 and y.room_position.y<3.69,"South rail stops a real drag")
	var shadows:=part("SaltContactShade") as MultiMeshInstance3D
	check(shadows!=null and shadows.multimesh.instance_count==7,"One contact-shade batch serves the heavy fixtures")
	check(part("MillCutaway")!=null and part("ReceivingDeck")!=null,"Two physical volumes are built")
	check(y.circuits[S.SALT]==0,"Walking around never operates the mill")
	var case_front:=S.walk(S.SALT,Vector2(4.39,2.52),Vector2(0,-.55))
	check(case_front.y>=2.38 and case_front.y<2.49,"The clutch's fitted housing is a solid obstacle")
	var right:=S.walk(S.SALT,Vector2(2.70,1.10),Vector2(.50,0.))
	check(right.x<2.90,"Operator cannot pass through the upper wall next to the side opening")
	var down:=S.walk(S.SALT,Vector2(4.61,3.60),Vector2(0.,.30))
	check(down.y<3.75,"Operator cannot pass through the outer rail")
	await push(2)
	check(y.circuits[S.SALT]==0,"Clutch alone cannot start the braked transmission")
	await push(0)
	check(y.circuits[S.SALT]==100,"Brake is accessible from the side deck")
	await push(1)
	check(y.circuits[S.SALT]==110,"Cog engages in the main mill")
	var saved:=Yard.new()
	check(saved.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and saved.circuits[S.SALT]==110 and not saved.indoors,"Partial mill operation reloads safely outside")
	await push(2)
	check(y.station_open(S.SALT) and y.room_position.distance_to(RECEIVING_CLUTCH)<1.1,"A real tap auto-walks to the deck and completes the unchanged sequence")
	var dust:=part("SaltDust") as MultiMeshInstance3D
	check(dust!=null and dust.visible,"Crystals move on the finished mill")
	y.reduced=true
	await frames(3)
	check(dust!=null and not dust.visible,"Reduced motion suppresses moving crystals")
	await expect_open_and_exit(S.SALT)
	check(saved.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and saved.station_open(S.SALT),"Completed salt mill survives reload")
	game.queue_free()
	await frames(2)
	print("Salinas façade and visit ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
