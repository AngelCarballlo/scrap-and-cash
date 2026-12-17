extends "res://tools/test_input.gd"

const Route := preload("res://scripts/route.gd")
const Arch := Yard.Arch
const Coast := Yard.COAST

func travel(y: Yard, goal: Vector2, radius: float) -> bool:
	var route := Route.new()
	route.plan(y,goal)
	for frame in 1750:
		if y.position.distance_to(goal)<radius or route.path.is_empty():
			break
		y.walk(route.steer(y,.055),.055)
	if y.position.distance_to(goal)>=radius:
		printerr("Stopped at ",y.position," toward ",goal)
		return false
	return true

func reload_at(y: Yard) -> bool:
	var saved := JSON.parse_string(JSON.stringify(y.snapshot())) as Dictionary
	var point := y.position
	return y.restore(saved) and point.is_equal_approx(y.position)

func tap(y: Yard, key: String, point: Vector3) -> void:
	var world = game.world
	world.snap_camera_next = true
	world.update_yard(y,.05,-1,Vector2.ZERO)
	var pixel: Vector2 = world.cam.unproject_position(point)
	var hit: String = world.interaction_at(pixel,game._available_objects())
	# On the tiny islet the hull can overlap the last board. Both targets moor.
	check(hit==key or (key=="dock_5" and hit=="V03"),"Tap on "+key+" hit "+hit)
	game._start_action(hit)

func exercise():
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://atlas-test-%d.json"%Time.get_ticks_usec()
	game.play_cutscenes = false
	root.add_child(game)
	await frames(3)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var y: Yard = game.state
	y.zone=3
	y.tool=3
	y.intro_step=Yard.Intro.DONE
	y.boat.repaired=true
	y.position=Arch.PORTS[Arch.BASE][1]
	var start_energy := y.energy
	check(Arch.CENTERS.size()>=6 and Arch.PORTS.size()==Arch.OLD_ISLAND+Arch.CENTERS.size(),"Two real coasts with dedicated berths")
	check(Coast.CACHES.size()>=19,"Every former empty outpost has a permanent discovery")
	check(y.boat.sources().size()>=8,"Outposts offer new marine salvage, not quarry ore")
	var anchor: Vector2 = Arch.PORTS[Arch.OLD_ISLAND][1]
	check(not Rect2(Coast.CACHES[9][0]-Vector2(.54,.385),Vector2(1.08,.77)).grow(.18).has_point(anchor),"Ancla: arrive outside the unopened chest")
	# The old A* grid stopped at z=24, before even reaching either southern dock.
	for i in [1,2]:
		var probe := Yard.new()
		probe.zone=3
		probe.boat.repaired=true
		probe.position=Arch.PORTS[Arch.OLD_ISLAND+i][1]
		check(travel(probe,Arch.CENTERS[i],.19),"Tap-to-walk south of the old map edge")
	if failed:
		quit(1)
		return
	for i in Arch.PORTS.size():
		check(game.world.interact_meshes["dock_%d"%i].size()==1,"Pier should be one baked interaction, not a row of individual targets")
	check(y.boat.use(y),"Board the repaired boat in the cemetery")
	for i in Arch.CENTERS.size():
		var port: Array = Arch.PORTS[Arch.OLD_ISLAND+i]
		var cache := 9 if i==0 else 13+i
		var goal: Vector2 = Coast.CACHES[cache][0]
		var dock: Vector2 = port[2]
		check(Geometry2D.is_point_in_polygon(goal,Arch.island_polygon(i)),"Cache rests on "+port[0])
		check(travel(y,dock,.8),"Sail to "+port[0])
		var plank := dock.lerp(port[1],.75)
		tap(y,"dock_%d"%(Arch.OLD_ISLAND+i),Vector3(plank.x,.02,plank.y))
		check(y.position==port[1],"Moor at "+port[0])
		check(reload_at(y) and y.on_island(),"Reload on "+port[0])
		for j in y.solids.size():
			check(not y.solid_active(j) or not y.solids[j].has_point(y.position),"Unobstructed landing at "+port[0])
		if i>0:
			check(not y.land(goal),"Cache bay closed on arrival")
			y.circuits[i+2] = Yard.Siding.COMPLETE
		check(travel(y,goal,1.05) and y.nearby_cache()==cache,"Walk to "+port[0]+" cache")
		tap(y,"cache",Vector3(goal.x,.35,goal.y))
		check(y.has_cache(cache) and reload_at(y) and y.recover()==-1,"One permanent reward for "+port[0])
		check(travel(y,port[1],.3) and y.boat.use(y) and y.boat.occupied,"Reboard at "+port[0])
		print("Sailed, explored, collected once and reboarded: ",port[0])
	check(y.energy==start_energy,"No invisible battery cost on these routes")
	for i in range(3,y.boat.sources().size()):
		var point: Vector2 = y.boat.sources()[i]
		check(Arch.navigable(point) and travel(y,point,1.25),"Reach new marine source "+str(i))
		game._start_action("V03"+str(i))
		check(y.boat.target==i and reload_at(y),"Keep the magnetic lift in progress")
		for j in 9:
			y.walk(Vector2.ZERO,.25)
		check(y.boat.cargo==1 and reload_at(y) and not y.boat.begin(y,i),"Cargo and spent source survive reload")
		check(travel(y,Arch.PORTS[Arch.BASE][2],.80) and y.boat.use(y) and y.mass_pending>0,"Return to home port and sell once")
		y.tick(30.)
		y.tick(30.)
		check(y.mass_pending==0 and y.boat.cargo==0,"Paid cargo is removed")
	for i in [4,5]:
		var saved := y.snapshot()
		saved.V03.x=Arch.CENTERS[i].x
		saved.V03.z=Arch.CENTERS[i].y
		saved.x=saved.V03.x
		saved.z=saved.V03.z
		var old := Yard.new()
		saved.V03.chart = 2
		check(not old.restore(saved),"Do not accept forged current saves sailing through new terrain")
		saved.V03.erase("chart")
		check(old.restore(saved) and old.has_cache(9) and old.boat.occupied and old.position==old.boat.at and Arch.navigable(old.position),"Relocate an old boat clear of new terrain, retaining Ancla")
	game.queue_free()
	await frames(3)
	quit(int(failed))
