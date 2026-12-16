extends "res://tools/test_input.gd"

func exercise():
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://tesla-test-%d.json"%Time.get_ticks_usec()
	game.play_cutscenes = false
	root.add_child(game)
	await frames(3)
	var fx = game.world.district_effects
	var cam: Camera3D = game.world.cam
	cam.global_position = fx.coil.global_position+Vector3(2,6,9)
	var previous := PackedVector3Array()
	for i in 13:
		var t := (i+.25)/12.
		fx.sync(cam,t,false)
		check(fx.coil.visible and fx.bolt.get_surface_count()==1,"A single pulse mesh for both crowns")
		var points: PackedVector3Array = fx.bolt.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(points!=previous and points.size()<1200,"The pulse changes shape within a bounded vertex budget")
		for emitter in fx.sparks:
			var closest := INF
			for p in points:
				closest = minf(closest,p.distance_to(emitter.position))
			check(emitter.emitting and closest<.06,"Both spark origins touch the discharge on every frame")
		fx.sync(cam,t+.02,false)
		check(points==fx.bolt.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"No extra redraw between 12 Hz ticks")
		previous = points
	fx.sync(cam,1.15,false)
	check(not fx.coil.visible and not fx.sparks[1].emitting,"The pulse rests between strikes")
	fx.sync(cam,2.45,false)
	check(fx.coil.visible,"The next pulse starts in time with the 29-tick cycle")
	cam.global_position += Vector3.RIGHT*50
	fx.sync(cam,2.55,false)
	check(not fx.coil.visible and not fx.sparks[0].emitting,"Distant arcs and sparks sleep")

	# Visibility on the north apron must not affect controls, travel or paint outside it.
	game.set_process(false)
	var w = game.world
	var y = game.state
	var house := w.stage.get_node("SwitchHouse") as MeshInstance3D
	y.zone = 2
	y.intro_step = y.Intro.DONE
	y.position = Vector2(63.2,-5.7)
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(house.material_override!=null,"Standing behind the transformer reveals only the player's line of sight")
	y.car_repaired = true
	y.car_position = y.position
	check(y.board_car(),"Mounting on the apron is unchanged")
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(house.material_override!=null and w.worker.visible,"The mounted rider remains visible")
	for at in [Vector2(63,-9.6),Vector2(64,0),Vector2(56,-5.7)]:
		y.position = at
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
		check(house.material_override==null,"No cutaway on the road, forecourt or distant scenery")
	print("Tesla station ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
