extends "res://tests/siding_touch.gd"

# The winding lamp is baked into the annex's real mesh. Recover its
# compact fixture by paint, not by the old hoist's world coordinates.
func winding_fixture(room:Node3D,frame:Node3D) -> Vector3:
	var bay:=room.find_child("WindingBay",true,false) as MeshInstance3D
	if bay==null:
		return Vector3.INF
	var warm:=Color("#ffe2a3")
	var bounds:=AABB()
	var count:=0
	for i in bay.mesh.get_surface_count():
		var surface:=bay.mesh.surface_get_arrays(i)
		var points:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=surface[Mesh.ARRAY_COLOR]
		if points.size()!=colors.size():
			continue
		for v in points.size():
			var tint:=colors[v]
			if maxf(absf(tint.r-warm.r),maxf(absf(tint.g-warm.g),absf(tint.b-warm.b)))>.012:
				continue
			var at:=frame.to_local(bay.to_global(points[v]))
			bounds=AABB(at,Vector3.ZERO) if count==0 else bounds.expand(at)
			count+=1
	return bounds.get_center() if count>=8 and bounds.size.x<.30 and bounds.size.y<.15 and bounds.size.z<.55 else Vector3.INF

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
			var frame:=rack as Node3D
			var fixture:=winding_fixture(room,frame)
			var source_offset:=practical.position-fixture
			check(fixture.is_finite() and source_offset.length()<.85 and source_offset.x<0.
				and absf(source_offset.z)<.14,"Aparejos light comes from the visible winding-bay fixture on the work side")
			var reel:=room.find_child("DriveReel",true,false) as MeshInstance3D
			check(reel!=null,"Aparejos puts its work light in the new winding room")
			if reel!=null:
				var offset:=practical.position-frame.to_local(reel.global_position)
				check(absf(offset.x)<.30 and absf(offset.z)<.35 and offset.y>1.3 and offset.y<1.7,
					"Aparejos lights the winding reel from above, not the retired hoist location")
				check(practical.light_color.r>practical.light_color.b+.25 and practical.omni_range<=4.5,
					"Aparejos keeps the winding light warm and local")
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
