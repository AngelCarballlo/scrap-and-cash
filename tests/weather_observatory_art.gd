extends "res://tests/weather_siding.gd"

func exercise():
	await start()
	y.energy=100
	var id:=S.WEATHER
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%id))
	await frames(4)
	var room=w.siding_room
	var roof:=room.assembly.find_child("ObservatoryStructure",true,false) as MeshInstance3D
	var sock:=room.assembly.find_child("WeatherSock",true,false) as Node3D
	var pulse:=room.assembly.find_child("WeatherRelayPulse",true,false) as Node3D
	var input_lamp:=room.assembly.find_child("WeatherInstrument",true,false) as MeshInstance3D
	var first:=room.assembly.find_child("WeatherSignal1",true,false) as MeshInstance3D
	var second:=room.assembly.find_child("WeatherSignal2",true,false) as MeshInstance3D
	check(y.in_siding and roof!=null and sock!=null and pulse!=null and input_lamp!=null and first!=null and second!=null,
		"Weather has its own raised observatory, windsock and instrument bank")
	if roof==null or sock==null or pulse==null or input_lamp==null or first==null or second==null:
		quit(1)
		return
	check(room.notice==null and room.action_labels.is_empty(),"Observatory stays wordless")
	check(not pulse.visible and not first.visible and not second.visible,"Cold receiver has no signal")
	var sock_angle:=sock.rotation
	await frames(20)
	check(not sock.rotation.is_equal_approx(sock_angle),"Wind animates the outdoor sock")
	var cold:=input_lamp.material_override
	await hit(0)
	await hit(0)
	check(not pulse.visible,"Aligned vane alone does not calibrate")
	await hit(1)
	check(y.circuits[id]==210 and pulse.visible and input_lamp.material_override!=cold,"Calibration energizes the relay and meter")
	await hit(2)
	check(first.visible and not second.visible,"First reception opens one receiver lens")
	y.reduced=true
	await frames(3)
	var frozen:=sock.rotation
	await frames(14)
	check(sock.rotation.is_equal_approx(frozen) and not pulse.visible and first.visible and not second.visible,
		"Reduced motion preserves signal states without stream animation")
	await hit(2)
	check(y.station_open(id) and first.visible and second.visible and not pulse.visible,"Solved receiver remains visible without flashes")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe exit to unchanged outside")
	await frames(140)
	y.zone=3
	y.ridge_open=true
	y.position=S.DOORS[S.ORE]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(5)
	tap(target("workshop_%d"%S.ORE))
	await frames(5)
	check(y.in_siding and y.station==S.ORE and room.assembly.find_child("WeatherSock",true,false)==null,
		"Weather set stays out of ore")
	game.queue_free()
	await frames(2)
	print("Weather observatory ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
