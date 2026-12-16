extends "res://tools/test_input.gd"

func head_clear(station: MeshInstance3D, at: Vector2) -> bool:
	var w = game.world
	game.state.position = at
	w.snap_camera_next = true
	w.update_yard(game.state,1./60.,-1,Vector2.ZERO)
	var start := station.to_local(w.worker.global_position+Vector3.UP*1.22)
	var end := station.to_local(w.cam.global_position)
	var faces := station.mesh.get_faces()
	for i in range(0,faces.size(),3):
		if Geometry3D.segment_intersects_triangle(start,end,faces[i],faces[i+1],faces[i+2])!=null:
			return false
	return true

func exercise():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(4)
	var world = game.world
	var fx = world.district_effects
	var cam: Camera3D = world.cam
	var station: MeshInstance3D = world.stage.get_node("PumpWharf")
	var mouth: Vector3 = fx.outlet.global_position
	var impact := Vector3(-63.,-.58,8.18) # Top of the sea box, at tide.gdshader's slick.
	var tunnel := Yard.Arch.OUTLET.grow(.01)
	var vertices: PackedVector3Array = station.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var inside := true
	for vertex in vertices:
		var p := station.to_global(vertex)
		if p.z>=5.75 and not tunnel.has_point(Vector2(p.x,p.z)):
			inside = false
	check(inside and tunnel.has_point(Vector2(mouth.x,mouth.z)),"The ruptured metal stays within the boat obstacle")
	check(Yard.Arch.navigable(Vector2(-64.5,10.45)),"The boat can pass between the outfall and the open bay")
	for at in [Vector2(-61.35,5.6),Vector2(-64.25,4.5),Vector2(-63,-1.3)]:
		for solid in game.state.solids:
			check(not solid.has_point(at),"Foot access around outlet at "+str(at))

	game.state.zone = 1
	game.state.intro_step = Yard.Intro.DONE
	for at in [Vector2(-65.5,-1.6),Vector2(-64.5,-1.6),Vector2(-60.5,-1.6),Vector2(-62,-6),Yard.Freight.STATIONS[0],Yard.Arch.PORTS[1][1]]:
		check(head_clear(station,at),"Roof clears the player at "+str(at))
	cam.global_position = mouth+Vector3.UP*8
	fx.sync(cam,.55,false)
	var plume := fx.outlet.get_child(0) as MeshInstance3D
	var bounds := plume.get_aabb()
	check(bounds.position.z<-.10,"Flow starts inside the ruptured pipe")
	check(bounds.size.x>1.1 and bounds.end.z>1.78,"Froth fans out from the impact, even without particles")
	check(fx.spray[1].global_position.is_equal_approx(impact),"Splash originates at the sea surface")
	for spray in fx.spray:
		check(spray.emitting and spray.visible,"Spray near outlet")
	fx.sync(cam,1.3,true)
	check(plume.visible and fx.stream_material.get_shader_parameter("flow_time")==0.,"Still water in reduced motion")
	for spray in fx.spray:
		check(not spray.emitting and not spray.visible,"No spray in reduced motion")
	cam.global_position = Vector3(0,8,0)
	fx.sync(cam,1.9,false)
	for spray in fx.spray:
		check(not spray.emitting and not spray.visible,"Outfall particles stop at distance")
	print("Pump wharf ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
