extends "res://tests/steam_signals.gd"

func exercise():
	await start()
	var id:=S.STEAM
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%id))
	await frames(5)
	var room:Node3D=w.siding_room
	check(y.in_siding and y.station==id,"Enter the thermal workshop by touch")
	check(w.cam.position.is_equal_approx(S.ORIGIN+Vector3(0,14.38,10.78)),"Keep the original interior camera position")
	var glow := room.find_child("SteamFurnaceGlow",true,false) as MeshInstance3D
	var return_flow := room.find_child("SteamCondensateLevel",true,false) as MeshInstance3D
	var limit_steam := room.find_child("SteamWarningHaze",true,false) as Node3D
	check(glow!=null and return_flow!=null and limit_steam!=null,"Furnace, condensate gauge and safety haze are scene geometry")
	if failed:
		game.queue_free()
		await frames(2)
		quit(1)
		return
	var initial := (glow.material_override as StandardMaterial3D).albedo_color.r
	var initial_level := return_flow.scale.y
	await press_control(0)
	await press_control(0)
	check((glow.material_override as StandardMaterial3D).albedo_color.r>initial and not limit_steam.visible,"Furnace warms with pressure without presenting a false warning")
	await press_control(0)
	check(limit_steam.visible and not y.station_open(id),"The upper limit has a distinct safety haze and does not open the gate")
	y.reduced=true
	await frames(3)
	var haze_puff := limit_steam.get_child(0) as Node3D
	var still := haze_puff.position
	await frames(5)
	check(haze_puff.position.is_equal_approx(still),"Reduced motion keeps the warning haze still")
	await press_control(1)
	check(not limit_steam.visible and not y.station_open(id),"The safety haze clears after purging")
	await press_control(2)
	check(return_flow.scale.y>initial_level and y.station_open(id),"Condensate collects only when the outlet is diverted")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors,"Exit stays clear after the thermal upgrade")
	game.queue_free()
	await frames(2)
	print("Thermal workshop ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
