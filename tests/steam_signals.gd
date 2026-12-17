extends "res://tests/siding_touch.gd"

func press_control(index:int):
	var at := screen(w.siding_room.knobs[index].global_position)
	check(game._object_at(at)=="siding_%d"%index,"Control %d has a touch target"%index)
	tap(at)
	await settle()

func exercise():
	await start()
	var id:=S.STEAM
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%id))
	await frames(5)
	var room:Node3D=w.siding_room
	check(y.in_siding and y.station==id,"Enter the boiler room by touch")
	check(not room.notice.visible,"No written instructions in Calderas")
	for label:Label3D in room.action_labels:
		check(not label.visible,"Each control explains itself visually, not by a caption")
	var needle := room.find_child("SteamNeedle",true,false) as Node3D
	var relief := room.find_child("SteamReliefVapor",true,false) as Node3D
	var output := room.find_child("SteamOutputVapor",true,false) as Node3D
	check(needle!=null and relief!=null and output!=null,"The gauge and both steam outlets are physical scene nodes")
	if failed:
		game.queue_free()
		await frames(2)
		quit(1)
		return
	var initial := needle.rotation.z
	check(initial>.8 and not output.visible,"A cold boiler visibly cannot supply steam")
	await press_control(2)
	check(not y.station_open(id),"Outlet interlock rejects low pressure")
	await press_control(0)
	check(needle.rotation.z<initial and needle.rotation.z>.3,"Inlet moves needle through the low band")
	await press_control(0)
	check(absf(needle.rotation.z)<.02,"Needle aligns with the green target")
	await press_control(0)
	check(needle.rotation.z<-.4,"Needle passes target into overpressure")
	var save:=y.snapshot()
	var loaded:=Yard.new()
	check(loaded.restore(save) and loaded.circuits[id]==y.circuits[id] and not loaded.station_open(id),"Restoring overpressure does not grant the reward")
	await press_control(2)
	check(not y.station_open(id),"Outlet interlock rejects overpressure")
	y.reduced=true
	await press_control(1)
	check(absf(needle.rotation.z)<.02 and relief.visible,"Purging restores target pressure and shows steam even with motion reduced")
	var cloud:Node3D=relief.get_child(0)
	var still := cloud.position
	await frames(4)
	check(cloud.position.is_equal_approx(still),"Reduced motion keeps the relief plume still")
	await press_control(2)
	check(y.station_open(id) and output.visible,"At target pressure, the diverter sends visible steam to the outlet")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe exit after diverting")
	game.queue_free()
	await frames(2)
	print("Steam feedback ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
