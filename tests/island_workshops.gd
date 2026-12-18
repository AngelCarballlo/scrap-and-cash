extends "res://tools/test_input.gd"

const NAMES := ["SteamBank","WatchLight","WeatherHut","SaltWindmill","ReedMill"]
const PARTS := ["Handwheel","Lantern","Anemometer","Sails","Paddles"]

func _walk_faces(y:Yard,rect:Rect2,id:int):
	# A player walking in from a free side stops at the wall. A legacy
	# save at a now-occupied position must still be able to walk out.
	var approaches := 0
	for axis:Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		var edge := rect.get_center()+axis*rect.size*.5
		var outer := edge+axis*.31
		if Yard.Arch.island_at(outer)!=id:
			continue
		if y.solids.any(func(wall:Rect2): return wall.has_point(outer)):
			continue
		y.position=outer
		y.walk(-axis,.20)
		check(y.position.distance_to(edge)<.01,"Solid stops the player at "+str(edge))
		y.position=edge-axis*.19
		y.walk(axis,.11)
		check(not rect.grow(-.01).has_point(y.position),"Escape a saved overlap at "+str(edge))
		approaches+=1
	check(approaches>=2,"Approach works from more than one side of island "+str(id))

func exercise():
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://works-isles-%d.json"%Time.get_ticks_usec()
	game.play_cutscenes = false
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y:Yard=game.state
	var w=game.world
	y.zone=3
	y.boat.repaired=true
	y.intro_step=Yard.Intro.DONE
	for i in NAMES.size():
		var site := w.stage.get_node_or_null(NAMES[i]) as MeshInstance3D
		check(site!=null,"Missing "+NAMES[i])
		if site==null:
			continue
		var point := Vector2(site.position.x,site.position.z)
		check(site.mesh.get_surface_count()==1 and Yard.Arch.island_at(point)==i+1,"One baked shell on "+NAMES[i])
		var hits := 0
		for rect:Rect2 in y.solids:
			if rect.has_point(point):
				hits+=1
				_walk_faces(y,rect,i+1)
				var feet := rect.grow(-.18)
				for x in [feet.position.x,feet.end.x]:
					for z in [feet.position.y,feet.end.y]:
						check(Yard.Arch.island_at(Vector2(x,z))==i+1,"Footings remain on land "+NAMES[i])
				check(not rect.has_point(Yard.Arch.PORTS[6+i][1]) and not rect.has_point(Yard.COAST.CACHES[14+i][0]),"Clear berth and chest")
		check(hits==1,"Single collision envelope for "+NAMES[i])
		var part := site.get_node(PARTS[i]) as MeshInstance3D
		check(part.mesh.get_surface_count()==1,"Contiguous animated part "+PARTS[i])
		w.cam.position=site.position+Vector3(1,11,12)
		y.position=point+Vector2.DOWN*2.
		w.rows.sync(w.cam,.24,y)
		if NAMES[i]=="ReedMill":
			var wake:=site.get_node("Wake") as CPUParticles3D
			var rest:=part.transform
			w.rows.sync(w.cam,.51,y)
			check(part.transform.is_equal_approx(rest) and not wake.emitting and not wake.visible,
				"Clogged ReedMill is quiet even when the robot is close")
			y.circuits[Yard.Siding.REED]=Yard.Siding.COMPLETE
			w.rows.sync(w.cam,.57,y)
		var prev := part.transform
		w.rows.sync(w.cam,.8,y)
		check(not prev.is_equal_approx(part.transform),"Motion "+PARTS[i])
		y.fast_render=true
		w.rows.sync(w.cam,.9,y)
		prev=part.transform
		w.rows.sync(w.cam,1.3,y)
		check(prev.is_equal_approx(part.transform),"Fluency: stop "+PARTS[i])
		y.fast_render=false
		w.rows.sync(w.cam,.8,y)
		if i in [0,4]:
			var effect := site.get_node("Steam" if i==0 else "Wake") as CPUParticles3D
			check(effect.emitting and effect.amount<=24,"Local effect budget "+NAMES[i])
			w.cam.position=Vector3.ZERO
			w.rows.sync(w.cam,.85,y)
			check(not effect.emitting and not effect.visible,"Distant emitters stop")
		y.reduced=true
		w.rows.sync(w.cam,.9,y)
		prev=part.transform
		w.rows.sync(w.cam,2.,y)
		check(prev.is_equal_approx(part.transform),"Reduced motion: stop "+PARTS[i])
		y.reduced=false
	print("Island workshops ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
