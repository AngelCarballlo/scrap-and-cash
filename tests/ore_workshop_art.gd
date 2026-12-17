extends "res://tests/siding_touch.gd"

func press_ore(slot:int):
	var at:=screen(w.siding_room.knobs[slot].global_position)
	check(game._object_at(at)=="siding_%d"%slot,"Visible ore control %d"%slot)
	tap(at)
	await settle()

func exercise():
	await start()
	y.position=S.DOORS[S.ORE]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.ORE))
	await frames(5)
	check(y.in_siding and y.station==S.ORE,"Enter quarry mill")
	if y.station!=S.ORE:
		quit(1)
		return

	var room=w.siding_room
	var drive:=room.device.get_node_or_null("OreDriveGear") as Node3D
	var idler:=room.device.get_node_or_null("OreIdlerGear") as Node3D
	var kick:=room.device.get_node_or_null("OreDebris") as Node3D
	check(drive!=null and idler!=null and kick!=null,"The mill has a linked motor and a bounded dust burst, separate from the controls")
	if drive==null or idler==null or kick==null:
		quit(1)
		return
	check(kick.get_child_count()<=8 and not kick.visible,"No early dust and small particle budget")
	var before:=drive.rotation.z
	var before_idler:=idler.rotation.z
	await frames(6)
	check(is_equal_approx(drive.rotation.z,before) and is_equal_approx(idler.rotation.z,before_idler),"Transmission stays still until the clutch starts")
	await press_ore(1)
	check(not y.station_open(S.ORE) and not kick.visible,"Blocked clutch cannot produce dust")
	await press_ore(0)
	await press_ore(0)
	await press_ore(2)
	await press_ore(2)
	check(not y.station_open(S.ORE) and not kick.visible,"Alignment releases the clutch without starting the transmission")
	await press_ore(1)
	check(y.station_open(S.ORE) and kick.visible,"Successful engagement kicks grit at the discharge")
	var first:=drive.rotation.z
	var first_idler:=idler.rotation.z
	var mote:Node3D=kick.get_child(0)
	var first_mote:=mote.position
	await frames(8)
	var motion:=wrapf(drive.rotation.z-first,-PI,PI)
	var idler_motion:=wrapf(idler.rotation.z-first_idler,-PI,PI)
	check(absf(motion)>.02 and motion*idler_motion<0.,"Meshed gears visibly turn in opposite directions")
	check(not mote.position.is_equal_approx(first_mote),"Grit leaves the chute, not a static dust prop")
	await frames(110)
	check(not kick.visible,"Dust settles after a short burst")
	y.reduced=true
	await frames(4)
	check(not kick.visible and is_zero_approx(drive.rotation.z) and is_zero_approx(idler.rotation.z),"Reduced motion leaves a readable still transmission without dust")
	y.reduced=false
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[S.ORE])<.6,"Still leaves through the original exit")
	var saved:=y.snapshot()
	game.queue_free()
	await frames(2)

	await start()
	check(y.restore(saved),"Reload the completed mill from a real game snapshot")
	y.position=S.DOORS[S.ORE]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.ORE))
	await frames(5)
	var rebuilt:=w.siding_room.device.get_node("OreDebris") as Node3D
	check(y.station_open(S.ORE) and not rebuilt.visible,"Reloading the repaired machine does not replay the burst")
	game.queue_free()
	await frames(2)
	print("Text-free quarry mill art ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
