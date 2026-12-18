extends "res://tools/test_input.gd"

const Tracks := preload("res://scripts/civic_roads.gd")

func at(mask: Image,p: Vector2) -> float:
	var uv := ((p+Tracks.OFFSET)*Tracks.PIXELS_PER_UNIT).round()
	return mask.get_pixelv(Vector2i(uv)).r

func follow(y: Yard,route: Array,bike: bool) -> bool:
	y.position = route.front()
	y.driving = false
	y.car_position = Yard.CAR_HOME
	if bike:
		y.car_position = y.position
		y.car_repaired = true
		if not y.board_car():
			return false
	for p: Vector2 in route.slice(1):
		for step in 320:
			if p.distance_to(y.position)<.09:
				break
			y.walk(((p-y.position)/(y.speed()/60.)).limit_length(),1./60.)
		if p.distance_to(y.position)>.09:
			printerr("Track blocked at ",y.position," toward ",p," bike=",bike," salvage=",y.salvage)
			return false
	return true

func exercise():
	root.size=Vector2i(640,360)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://yard-tracks-%s.json"%Time.get_ticks_usec()
	game.state.field.seed_value=161226
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y: Yard = game.state
	var w = game.world
	var native: Image = w.island.road_mask.get_image()
	var before := hash(native.get_data())
	check(at(native,Vector2(15.7,9))<.08,"The unexpanded game keeps its road to the merchant")
	y.day=3
	y.zone=1
	y.intro_step=Yard.Intro.DONE
	y.central_awake=true
	y.arms_port_day=2
	y.civic._built=31
	y._register_civic_solids()
	y.field.clear_civic_paths(y)
	var field := hash(y.field.points)
	w.update_yard(y,.05,-1,Vector2.ZERO)
	var expanded: Image = w.civic_view.expanded_mask.get_image()
	var grounds: Dictionary = w.civic_view.ground_meshes
	check(grounds.size()==1,"Only the Desguace terrain changes after expanding")
	for ground: MeshInstance3D in grounds:
		var material := ground.material_override as ShaderMaterial
		check(material.get_shader_parameter("shore_rock")==w.island.shallows,
			"The expanded Desguace keeps its original rocky shoreline")
		check(material.get_shader_parameter("roads")==w.civic_view.expanded_mask,
			"The expanded Desguace shows its new tracks, not the old ones")
	for point in [Vector2(15.,-.15),Vector2(18.1,15.1),Vector2(-12.,-.15)]:
		check(at(expanded,point)>.46,"No path through a closed fence at "+str(point))
	for point in [Vector2(0,-.15),Vector2(-18.3,6.35),Vector2(9.2,15.25),Vector2(14.5,16.75),Yard.ARMS_PORT,Vector2(22,19)]:
		check(at(expanded,point)<.2,"A visible route to "+str(point))
	for entry: Array in Tracks.ROUTES:
		var forward: Array = entry[1]
		var back := forward.duplicate()
		back.reverse()
		for p: Vector2 in forward:
			check(at(expanded,p)<.12,"Marked route "+str(p))
		for salvage in [0,17]:
			y.salvage=salvage
			for bike in [false,true]:
				check(follow(y,forward,bike),"Track into the district")
				check(follow(y,back,bike),"Track from the district")
	check(hash(y.field.points)==field,"Changing the mask must not move any slot")
	check(hash(w.island.road_mask.get_image().get_data())==before,"Native road texture remains untouched")
	print("Yard tracks: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(2)
	quit(int(failed))
