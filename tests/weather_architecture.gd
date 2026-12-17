extends "res://tests/weather_siding.gd"

func photo(label:String) -> void:
	if "signal-only" in OS.get_cmdline_user_args() and label not in ["azotea","senal"]:
		return
	await super.photo(label)
	if not output.is_empty():
		print("Render ",label,": ",w.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," draws, ",w.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," primitives")
		w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func drag_stair(from:Vector2) -> void:
	touch(from,8,true)
	await frames(1)
	var swipe:=InputEventScreenDrag.new()
	swipe.index=8
	swipe.position=from+Vector2(0.,-73.)
	swipe.relative=Vector2(0.,-73.)
	root.push_input(swipe,true)
	await frames(24)
	touch(swipe.position,8,false)
	await frames(3)

func clear_view(point:Vector3,shapes:Array,subject:MeshInstance3D=null) -> bool:
	if not Rect2(w.global_position,w.size).grow(-3.).has_point(screen(point)):
		return false
	var eye:Vector3=w.cam.project_ray_origin(w.cam.unproject_position(point))
	for node in shapes:
		var shape:=node as MeshInstance3D
		if shape==subject or not shape.is_visible_in_tree() or shape.mesh==null:
			continue
		var inv:=shape.global_transform.affine_inverse()
		var src:=inv*eye
		var dst:=inv*point
		if shape.get_aabb().intersects_segment(src,dst)==null:
			continue
		var faces:=shape.mesh.get_faces()
		for i in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(src,dst,faces[i],faces[i+1],faces[i+2])!=null:
				return false
	return true

func player_readable(tag:String) -> void:
	var head:Vector3=w.worker.global_position+Vector3.UP*.68
	var chest:=head-Vector3.UP*.22
	var clear:=0
	var shapes:Array=w.siding_room.assembly.find_children("*","MeshInstance3D",true,false)
	for point in [head,head+Vector3.LEFT*.14,head+Vector3.RIGHT*.14,chest,chest+Vector3.LEFT*.18,chest+Vector3.RIGHT*.18]:
		clear+=int(clear_view(point,shapes))
	check(clear>=4,tag+" shows at least 4/6 unobstructed avatar rays, got %d"%clear)

func exercise():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("photo="):
			output=arg.trim_prefix("photo=")
	var before := "before" in OS.get_cmdline_user_args()
	await start()
	y.energy=100
	y.reduced="reduced" in OS.get_cmdline_user_args()
	var id:=S.WEATHER
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(5)
	await photo("fachada")
	tap(target("workshop_%d"%id))
	await frames(5)
	check(y.in_siding and y.station==id,"Enter the existing orange cabin")
	await photo("cabina")
	if before:
		quit(int(failed))
		return
	var room=w.siding_room
	player_readable("Entry")
	check(room.assembly.find_child("WeatherRoofHatch",true,false)!=null,"Right-hand physical hatch and platform")
	var floor_point:=Vector2(2.22,3.21)
	var foot:=screen(S.ORIGIN+Vector3(floor_point.x,.03,floor_point.y))
	check(game._object_at(foot).is_empty(),"Stair foot selects floor, not another action")
	tap(foot)
	await settle()
	check(y.room_position.distance_to(floor_point)<.27,"Walk to the right-hand hatch foot")
	await drag_stair(w.global_position+w.size*Vector2(.33,.64))
	check(y.room_position.y<3.05 and w.worker.position.y>.07 and w.worker.position.y<1.53,"Held touch physically starts ascending the hatch steps")
	var half_point:=Vector2(2.24,1.58)
	var halfway:=screen(S.ORIGIN+Vector3(half_point.x,.84,half_point.y))
	check(game._object_at(halfway).is_empty(),"Tap the physical stair tread")
	tap(halfway)
	await settle()
	check(y.room_position.distance_to(half_point)<.33 and w.worker.position.y>.40 and w.worker.position.y<1.38,"Actual robot takes the ramp without teleport")
	check(w.boot_shadow.position.y>.38 and absf(w.boot_shadow.position.y-w.worker.position.y)<.13,"Contact shadow follows the actual stair tread")
	player_readable("Stair")
	await photo("escalera")
	var top_point:=Vector2(2.17,-.76)
	var roof:=screen(S.ORIGIN+Vector3(top_point.x,1.70,top_point.y))
	check(game._object_at(roof).is_empty(),"Roof landing is a floor touch separate from the receiver")
	tap(roof)
	await settle()
	check(y.room_position.distance_to(top_point)<.30 and w.worker.position.y>1.68,"Tap right roof landing and climb to antenna level")
	check(S.walk(id,y.room_position,Vector2(-1.0,0.)).x>=1.68,"Large lateral step stays behind roof rail")
	check(w.boot_shadow.position.y>1.68 and absf(w.boot_shadow.position.y-w.worker.position.y)<.08,"Contact shadow stays on the roof")
	player_readable("Roof")
	var sock:Node3D=room.assembly.find_child("WeatherSock",true,false)
	var dish:Node3D=room.knobs[2]
	var sock_center:=screen(sock.to_global(Vector3(0.,-.12,.50)))
	var dish_center:=screen(dish.global_position+Vector3(0.,.26,-.04))
	check(sock_center.y<dish_center.y-12.,"Windsock stays visibly above the receiver rather than covering it")
	check(y.circuits[id]==0,"Exploration has no side effects on the circuit")
	await photo("azotea")
	tap(foot)
	await settle()
	check(w.worker.position.y<.13,"Return by same hatch staircase")
	await photo("retorno")
	await hit(0)
	await hit(0)
	await hit(1)
	check(y.circuits[id]==210,"Ground instrumentation can be aligned and calibrated")
	await hit(2)
	check(y.circuits[id]==211 and w.worker.position.y>1.5,"Receiver is operated upstairs")
	player_readable("Receiver")
	var restored=Yard.new()
	check(restored.restore(y.snapshot()) and not restored.indoors and restored.circuits[id]==211,"Restore partial calibration safely outside")
	await hit(2)
	check(y.station_open(id),"Second signal completes original puzzle")
	var lamp_shapes:Array=room.assembly.find_children("*","MeshInstance3D",true,false)
	lamp_shapes.append_array(w.worker.find_children("*","MeshInstance3D",true,false))
	var lamp_centers:Array[Vector2]=[]
	for i in 2:
		var lens:MeshInstance3D=room.assembly.find_child("WeatherSignal%d"%(i+1),true,false)
		var center:=lens.to_global(Vector3(0.,.022,.019))
		lamp_centers.append(screen(center))
		check(lens.visible and clear_view(center,lamp_shapes,lens),"Signal %d remains visible past rail and player"%i)
	check(absf(lamp_centers[0].y-lamp_centers[1].y)>12.,"Both signal lamps are visually separated")
	check(room.notice==null and room.action_labels.is_empty(),"Architecture adds no instructions to the puzzle")
	await photo("senal")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe descent and exit through original exterior door")
	game.queue_free()
	await frames(2)
	print("Weather actual architecture ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
