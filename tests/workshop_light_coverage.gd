extends "res://tests/workshop_lighting.gd"

func exercise():
	await start()
	var settings:Dictionary={}
	for id in S.DOORS.size():
		y.position=S.DOORS[id]+Vector2.DOWN*.48
		w.snap_camera_next=true
		await frames(4)
		tap(target("workshop_%d"%id))
		await frames(5)
		check(y.in_siding and y.station==id,"Enter the original doorway")
		var room:Node3D=w.siding_room
		var rack:=room.get_node_or_null("WorkshopLighting")
		check(rack!=null and rack.get_child_count()==3,"Exactly three lights in every workshop")
		if rack==null:
			game.queue_free()
			await frames(2)
			quit(1)
			return
		var fill:=rack.get_node("EntryFill") as OmniLight3D
		var practical:=rack.get_node("Practical") as OmniLight3D
		var bounce:=rack.get_node("SideBounce") as OmniLight3D
		var profile:=[practical.position,bounce.position,practical.light_color,bounce.light_color]
		check(not settings.has(profile),"Lighting profile unique to "+S.NAMES[id])
		settings[profile]=id
		var power:=0.
		for child in rack.get_children():
			var lamp:=child as OmniLight3D
			power+=lamp.light_energy
			check(not lamp.shadow_enabled and lamp.omni_range<=6.861,"Fixed range and no shadows")
		check(power<=4.901,"No higher whole-room light budget")
		check(is_equal_approx(w.env.ambient_light_energy,.54 if id==S.STEAM else .49),"No change to the current ambient energy")
		var expected_tint:=Color("#c1d5ce" if id==S.REED else ("#f4e7d6" if id==S.STEAM else "#adc7e6"))
		check(w.env.ambient_light_color.is_equal_approx(expected_tint),"Only Calderas and Acequia receive their authored ambient tints")
		var expected_fill:=Vector3(.34,3.10,3.08) if id==S.REED else Vector3(0,3.6,2.4)
		check(fill.position.is_equal_approx(expected_fill),"Acequia lights its actual dock without shifting the other rooms")
		y.reduced=true
		if id!=S.LIGHT:
			var slot:int=0 if S.ORDERS[id].is_empty() else S.ORDERS[id][0]
			var point:=screen(room.knobs[slot].global_position)
			check(game._object_at(point)=="siding_%d"%slot,"Tappable mechanism "+S.NAMES[id])
			tap(point)
			await settle()
			check(y.circuits[id]!=0 or id==S.STEAM,"Original station still updates its state")
		else:
			tap(screen(S.ORIGIN+Vector3(S.OPTICS_MARK.x,0.,S.OPTICS_MARK.y)))
			await settle()
			check(y.station_open(S.LIGHT),"Original walking puzzle remains functional")
		check(profile==[practical.position,bounce.position,practical.light_color,bounce.light_color],"No flashes or movement on interaction")
		tap(target("siding_exit"))
		await settle()
		check(not y.indoors and not rack.is_visible_in_tree() and w.sun.visible,"No interior light leaks to the exterior")
		y.reduced=false
		await frames(140)
	y.position=S.DOORS[S.GRID]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.GRID))
	await frames(5)
	var next_fill:=w.siding_room.lighting.fill as OmniLight3D
	check(y.station==S.GRID and next_fill.position.is_equal_approx(Vector3(0,3.6,2.4))
		and w.env.ambient_light_color.is_equal_approx(Color("#adc7e6")),"Leaving Acequia restores the original ambient tint and fill on the next visit")
	game.queue_free()
	await frames(2)
	print("Workshop light coverage ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
