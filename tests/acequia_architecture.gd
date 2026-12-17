extends "res://tests/southern_workshop_cues.gd"

func stand(at:Vector2):
	tap(screen(S.ORIGIN+Vector3(at.x,0.,at.y)))
	await settle()

func exercise():
	await start()
	await enter(S.REED)
	quiet(S.REED)
	check(y.room_position.x>1.0 and y.room_position.y>3., "The real right-hand service deck is the entry")
	var rack:Node3D=w.siding_room.get_node("WorkshopLighting")
	check(rack.get_child_count()==3,"Three static lamps stay within the mobile light budget")
	for lamp:OmniLight3D in rack.get_children():
		check(not lamp.shadow_enabled,"Contact shade does not allocate shadow maps")
	var props:=["ReedServiceBridge", "ReedLantern", "ReedPaddlewheel"]
	for key in props:
		check(part(key)!=null,"Visible footprint detail "+key)
	var blocked_rear:=S.walk(S.REED,Vector2(.35,-1.33),Vector2(-3.1,0.))
	var blocked_front:=S.walk(S.REED,Vector2(.35,2.1),Vector2(-3.1,0.))
	var crosses:=S.walk(S.REED,Vector2(.35,.68),Vector2(-3.1,0.))
	check(blocked_rear.x>-.72 and blocked_front.x>-.72,"Both reaches of the actual water channel block walking")
	check(crosses.x< -2.5,"The inspection bridge is a real crossing")
	if not failed:
		await stand(Vector2(-2.70,.68))
		check(y.room_position.distance_to(Vector2(-2.70,.68))<.32,"Finger tap reaches west bank via bridge")
		await stand(Vector2(1.58,-.8))
		check(y.room_position.distance_to(Vector2(1.58,-.8))<.32,"Finger tap returns to east mill floor")
	await push(1)
	check(y.circuits[S.REED]==0,"Sluice cannot bypass the outlet and rake")
	await push(2)
	check(y.circuits[S.REED]==1,"Outlet works on east end")
	var restored:=Yard.new()
	check(restored.restore(y.snapshot()) and restored.circuits[S.REED]==1 and not restored.indoors,"Partial installation and safe exterior saved")
	await push(0)
	check(y.circuits[S.REED]==101,"West bank grate can be reached by real touch")
	await push(1)
	check(y.station_open(S.REED) and restored.restore(y.snapshot()) and restored.station_open(S.REED),"Completed sluice survives reload")
	await expect_open_and_exit(S.REED)
	check(not rack.is_visible_in_tree() and w.sun.visible,"Interior light does not leak to the outside")
	restored=null
	game.queue_free()
	await frames(2)
	print("Acequia architecture ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
