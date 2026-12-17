extends "res://tests/siding_touch.gd"

func exercise():
	await start()
	var ore_light := Vector3.ZERO
	for id in [S.ORE,S.LIGHT,S.LOFT]:
		y.position=S.DOORS[id]+Vector2.DOWN*.48
		w.snap_camera_next=true
		await frames(4)
		tap(target("workshop_%d"%id))
		await frames(5)
		check(y.in_siding and y.station==id,"Enter the original doorway")
		var room:Node3D=w.siding_room
		var rack:=room.get_node_or_null("WorkshopLighting")
		check(rack!=null,"Workshop has a fixed, room-specific lighting rig")
		if rack==null:
			game.queue_free()
			await frames(2)
			quit(1)
			return
		check(rack.get_child_count()==3,"No extra lights in the web renderer")
		for one in rack.get_children():
			var lamp:=one as OmniLight3D
			check(lamp!=null and not lamp.shadow_enabled and lamp.omni_range<=6.861,"No shadows or enlarged light reach")
		var fill:=rack.get_node("EntryFill") as OmniLight3D
		var practical:=rack.get_node("Practical") as OmniLight3D
		var spill:=rack.get_node("SideBounce") as OmniLight3D
		check(is_equal_approx(w.env.ambient_light_energy,.49),"The lighting pass does not raise global brightness")
		check(fill.position==Vector3(0,3.6,2.4) and is_equal_approx(fill.light_energy,1.66),"Player, exit and controls keep their light")
		var before:=Vector4(practical.position.x,practical.position.y,practical.position.z,practical.light_energy)
		if id==S.ORE:
			ore_light=practical.position
			check(absf(ore_light.x)<.12 and ore_light.z< -2.40 and ore_light.y<2.10,"The warm light comes from the crusher chute lamp")
			check(practical.light_color.r>practical.light_color.b+.25 and practical.omni_range<3.6,"Warm light is local to the chute")
			var tap_point:=screen(room.knobs[0].global_position)
			check(game._object_at(tap_point)=="siding_0","Ore control still accepts touch")
			tap(tap_point)
			await settle()
			check(y.circuits[id]!=0 and not y.station_open(id),"Lighting does not change crusher state")
		elif id==S.LIGHT:
			check(spill.position.x< -1.5 and spill.light_color.b>spill.light_color.r+.25 and spill.omni_range<5.7,"Cold light comes from the side wall, not the lens")
			check(not room.find_child("LensLive",true,false).visible,"Light treatment never signals completion early")
			check(practical.position.distance_to(ore_light)>.45,"Optics does not copy the ore key")
			var marker:=S.OPTICS_MARK
			tap(screen(S.ORIGIN+Vector3(marker.x,0.,marker.y)))
			await settle()
			check(y.station_open(id) and room.find_child("LensLive",true,false).visible,"Alignment still switches the separate lens on")
		else:
			check(practical.position.distance_to(Vector3(2.35,2.66,-1.756))<.2,"Aparejos adds light from its existing work fixture")
		y.reduced=true
		await frames(8)
		check(before==Vector4(practical.position.x,practical.position.y,practical.position.z,practical.light_energy),"No switching, flashing or pulse with reduced motion")
		y.reduced=false
		tap(target("siding_exit"))
		await settle()
		check(not y.indoors and not practical.is_visible_in_tree() and w.sun.visible,"Leaving releases all interior light")
		await frames(140)
	game.queue_free()
	await frames(2)
	print("Workshop lighting ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
