extends "res://tests/siding_touch.gd"

const ShiftLight := preload("res://scripts/shift_atmosphere.gd")

func clear_sight(camera:Camera3D, shell:MeshInstance3D, faces:PackedVector3Array, at:Vector3) -> bool:
	var view:=camera.unproject_position(at)
	if not Rect2(Vector2.ZERO,Vector2(w.viewport.size)).has_point(view):
		return false
	var a:=shell.to_local(camera.project_ray_origin(view))
	var b:=shell.to_local(at)
	for i in range(0,faces.size(),3):
		if Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])!=null:
			return false
	return true

func exercise():
	await start()
	var id:=S.STEAM
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%id))
	await frames(5)
	var room:Node3D=w.siding_room
	check(y.in_siding and y.station==id,"Enter the actual thermal room")
	var shell:=room.find_child("Machinery",true,false) as MeshInstance3D
	var faces:=shell.mesh.get_faces()
	var head:=w.worker.find_child("Head",true,false) as Node3D
	var height:float=head.global_position.y+.21
	var hidden := PackedStringArray()
	for row in [[Vector2(-2.70,-3.39),Vector2(2.70,-3.39)], [Vector2(-.40,-3.39),Vector2(-.40,.56)]]:
		var span:float=row[0].distance_to(row[1])
		for step in range(ceili(span/.10)+1):
			var at:Vector2=row[0].lerp(row[1],minf(1.,step*.10/span))
			var actual:=S.ORIGIN+Vector3(at.x,height,at.y)
			if not clear_sight(w.cam,shell,faces,actual):
				hidden.append(str(at))
	check(hidden.is_empty(),"Camera keeps the helmet in sight on rear crossing and central lane z -3.39→.56; hidden: "+", ".join(hidden))
	var cast:=room.find_child("SteamContactShadows",true,false) as Node3D
	check(cast!=null,"Furnace, separator and pipes rest in grounded contact shadows")
	if cast!=null:
		check(cast.get_child_count(true)==6,"Exactly six static contact shadows, confined to the plant")
	var lighting:=room.get_node("WorkshopLighting")
	check(lighting.get_child_count()==3,"No extra lights for the compatibility renderer")
	for lamp in lighting.get_children():
		check(not lamp.shadow_enabled,"Contact shadows do not add real-time shadow maps")
	var color:Color=w.env.ambient_light_color
	check(color.is_equal_approx(Color("#f4e7d6")) and is_equal_approx(w.env.ambient_light_energy,.54),"Neutralize the fill without raising ambient energy")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and w.sun.visible and (cast==null or not cast.is_visible_in_tree()),"Steam contacts and lights are inactive outside")
	# Compare the live return against a fresh environment at the current
	# time and weather, not a stale pre-entry value still settling to day 6.
	var reference:=ShiftLight.new()
	var outside_sun:=DirectionalLight3D.new()
	var expected:=Environment.new()
	reference.bind(expected,outside_sun)
	reference.cloud_cover=w.shift_atmosphere.cloud_cover
	reference.front=w.shift_atmosphere.front
	reference._light(0.,y.day_progress(),false,0.)
	var restored:Color=w.env.ambient_light_color
	var fill:=expected.ambient_light_color
	check(Vector3(restored.r,restored.g,restored.b).distance_to(Vector3(fill.r,fill.g,fill.b))<.003
		and absf(w.env.ambient_light_energy-expected.ambient_light_energy)<.002,"Exterior time-of-day lighting is restored after leaving")
	reference.free()
	outside_sun.free()
	y.position=Yard.Pump.RETURN
	w.snap_camera_next=true
	await frames(4)
	tap(target("pump_door"))
	await frames(5)
	check(y.in_pump and w.env.ambient_light_color.is_equal_approx(Color("#abd2e3"))
		and is_equal_approx(w.env.ambient_light_energy,.54),"The separate pumping interior keeps its exact original lighting")
	game.queue_free()
	await frames(2)
	print("Steam camera and contact shade ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
