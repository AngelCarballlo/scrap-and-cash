extends "res://tools/test_input.gd"

func exercise():
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://loft-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	var y: Yard = game.state
	y.zone = 3
	y.car_repaired = true
	y.intro_step = Yard.Intro.DONE
	var w = game.world
	var roof: MeshInstance3D = w.stage.get_node("SailLoft")
	var store := w.stage.get_node_or_null("CanvasRack") as MeshInstance3D
	check(store!=null and store.mesh.get_surface_count()==1,"Canvas rack is a single draw")
	for i in 3:
		var center := Vector2(-24,-50.+2.93*i)
		var footprint := Rect2(center-Vector2(.69,1.30),Vector2(1.38,2.6)).grow(.18)
		check(y.solids.any(func(r:Rect2): return r.is_equal_approx(footprint)),"Keep active obstacle at "+str(center))
		if store:
			check(store.get_aabb().has_point(Vector3(center.x,.3,center.y)-store.position),"Cover each active footprint")
	w.cam.position = roof.position+Vector3(1,12,9)
	for mounted in [false,true]:
		y.driving = mounted
		y.position = Vector2(-36.8,-49.4)
		y.car_position = y.position if mounted else Yard.CAR_HOME
		var checked := 0
		for i in 210:
			y.walk(Vector2.RIGHT,1./60.)
			w.rows.sync(w.cam,1.,y)
			if absf(y.position.x+31.)<4.30:
				checked += 1
				if not roof.material_override is ShaderMaterial:
					check(false,"Roof hides actor behind loft")
					break
				var actor:Vector3 = roof.material_override.get_shader_parameter("actor")
				check(Vector2(actor.x,actor.z).is_equal_approx(y.position),"Window follows feet")
			if y.position.x>-25.7: break
		check(checked>22 and y.position.x>-25.7,"Cross back of all three bays")
		y.position = Vector2(-31,-44.5)
		w.rows.sync(w.cam,2.,y)
		check(roof.material_override==null,"Leave the front intact")
	print("Sail loft: ", "FAIL" if failed else "PASS")
	game.queue_free()
	await frames(2)
	quit(int(failed))
