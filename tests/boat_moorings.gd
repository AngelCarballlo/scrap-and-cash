extends "res://tools/test_input.gd"

const Route := preload("res://scripts/route.gd")
const Arch := Yard.Arch
const BARGE := Rect2(-4.3,-45.26,2.4,3.98)
var y: Yard

func ship(p: Vector2, d: Vector2) -> void:
	y.position = p
	y.boat.at = p
	y.boat.heading = atan2(d.x,d.y)
	y.boat.velocity = Vector2.ZERO
	y.boat.turret = 0.
	y.boat.occupied = true
	y.driving = true

func reload_boat() -> void:
	var point := y.position
	check(y.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and y.position.is_equal_approx(point)
		and y.boat.at==y.position and y.boat.occupied and y.boat.cargo==1 and y.boat.extracted==1,"Reload aboard "+str(point))

func walk_to(goal: Vector2,hz: int) -> void:
	var start := y.position
	var route := Route.new()
	route.plan(y,goal)
	for i in 5*hz:
		if route.path.is_empty():
			break
		y.walk(route.steer(y,1./hz),1./hz)
	check(y.position.distance_to(goal)<.13,"Deck walk %d Hz boots %d: %s to %s stopped at %s"%[hz,y.boots,start,goal,y.position])

func walk_deck() -> void:
	y.crane = true
	y.salvage = 15
	y.tool = 3
	y.pack = 3
	y.barge_state = 1
	y.position = Yard.COAST.BARGE_LOCKER
	check(y.recover_barge_spares(),"Take the locker spares once")
	check(y.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and y.barge_state==2 and y.kg()==15,"Reload on deck")
	var pier: Vector2 = Arch.PORTS[3][1]
	for boots in 4:
		y.boots = boots
		for hz in [30,60,120]:
			for from: Vector2 in [Yard.COAST.BARGE_LOCKER,Vector2(-3.128772,-44.12821),Vector2(-3.108027,-44.16269)]:
				y.position = from
				walk_to(pier,hz)
				walk_to(from,hz)
			y.car_position = Yard.COAST.BARGE_MOOR
			walk_to(pier,hz)
			y.car_position = Yard.CAR_HOME
	y.bag[8] = 0
	y.bag[9] = 0
	y.boots = 0

func blocked_deck_entry() -> void:
	y.position = Vector2(-9.028277,-41.03028)
	y.boots = 3
	y.bag[8] = 1
	y.bag[9] = 1
	var route := Route.new()
	route.plan(y,Yard.COAST.BARGE_LOCKER)
	var parked := false
	var returned_to_edge := false
	var first_edge := Vector2.INF
	var nudges := 0
	for i in 210:
		if not parked and y.position.x> -4.78 and y.position.x< -4.73:
			y.car_position = Vector2(y.position.x+1.12001,-42.)
			parked = true
		var before := y.position
		var step := route.steer(y,1./120.)
		y.walk(step,1./120.)
		if parked and step==Vector2.DOWN:
			nudges += 1
			if nudges==1:
				first_edge = before
		elif first_edge.is_finite() and not returned_to_edge:
			# Adversarial return to the same legal shoreline point after
			# the first real inset, while the bike still blocks the route.
			y.position = first_edge
			returned_to_edge = true
		if route.path.is_empty():
			break
	check(returned_to_edge and nudges==1 and route.path.is_empty() and y.position.x< -4.7,
		"A blocked barge entry retries once, then cancels on the same shoreline point")
	y.car_position = Yard.CAR_HOME
	y.bag[8] = 0
	y.bag[9] = 0
	y.boots = 0

func barge() -> void:
	y.boat.cargo = 1
	y.boat.extracted = 1
	y.crane = true
	y.salvage = 15
	y.tool = 3
	var center := BARGE.get_center()
	for state in [0,1,2]:
		y.barge_state = state
		ship(Vector2(-9.,center.y),Vector2.RIGHT)
		var route := Route.new()
		route.plan(y,center)
		check(not route.path.is_empty() and BARGE.has_point(route.path[-1])==(state==0),"Route respects mooring %d"%state)
		for j in 80:
			y.walk(Vector2.RIGHT,1./60.)
		check(BARGE.has_point(y.position)==(state==0),"No sailing through a moored barge")
		if state>0:
			ship(center,Vector2.LEFT)
			reload_boat()
			for j in 60:
				y.walk(Vector2.LEFT,1./60.)
			check(not BARGE.has_point(y.position) and y.barge_state==state,"Leave overlapping legacy save")
			check(y.land(center),"The barge remains walkable")

func gangway() -> void:
	var land: Vector2 = Arch.PORTS[6][1]
	var berth: Vector2 = Arch.PORTS[6][2]
	ship(Vector2(-40.,24.43),Vector2.LEFT)
	var plank: MeshInstance3D = game.world.interact_meshes.dock_6[0]
	var edge := Vector3(0,0,Arch.pier_length(6))
	var height := plank.to_global(edge).y
	for i in 72:
		y.walk(Vector2.LEFT,1./60.)
		game.world._sync_recovery(y)
	check(y.position.x>land.x and not Arch.pier_blocks(6,y.position),"Boat cannot cross the fixed dock")
	check(height>0. and is_equal_approx(plank.to_global(edge).y,height),"Dock stays above the water during approach")
	ship(Vector2(-43.10,24.43),Vector2.LEFT)
	var old_save: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	check(y.restore(old_save) and y.position.distance_to(berth)<.05 and
		y.boat.at==y.position and y.boat.occupied and y.boat.cargo==1,
		"Move a legacy boat from the old hinged gangway to the berth")
	ship(Arch.PORTS[6][2],Vector2.UP)
	check(y.boat.use(y) and not y.driving and y.position==Arch.PORTS[6][1],"Land only via the berth")
	check(y.boat.use(y) and y.boat.occupied,"Reboard with cargo")
	reload_boat()

func look() -> void:
	game.world.snap_camera_next = true
	game.world.update_yard(y,0.,-1,Vector2.ZERO)
	game._hud()

func lifts() -> void:
	var w = game.world
	y.boat.cargo = 0
	y.boat.extracted = 0
	for i in y.boat.sources().size():
		var key := "V03%d"%i
		for d in [Vector2.UP,Vector2.RIGHT]:
			ship(y.boat.sources()[i]+Vector2.DOWN*1.6,d)
			look()
			var eye: Vector3 = w.interact_meshes[key][0].to_global(Vector3(0,.463,0))
			var px: Vector2 = w.cam.unproject_position(eye)*w.size/Vector2(w.viewport.size)+w.global_position
			check(game._object_at(px)==key,"Reach lifting eye %s %s at %s"%[key,d,px])
			var tap: Vector2 = w.hoist_eye.handle+w.global_position if d==Vector2.UP else px
			check(w.get_global_rect().has_point(tap) and game._object_at(tap)==key,"Reach extension %s"%key)
			touch(tap,6,true)
			touch(tap,6,false)
			check(y.boat.target==i,"Touch starts lift %s"%key)
			look()
			check("Izando" in game.status_label.text and key not in game._available_objects(),"No repeated lift")
			y.boat.target = -1
			y.boat.remaining = 0.
			game.route.cancel()
	ship(y.boat.sources()[3]+Vector2.DOWN*1.6,Vector2.UP)
	for upgraded in [false,true]:
		y.boat.upgraded = upgraded
		y.boat.cargo = y.boat.capacity()
		y.boat.extracted = (1<<y.boat.cargo)-1
		look()
		check("Bodega llena" in game.status_label.text and "Cementerio" in game.status_label.text and
			w.interact_meshes.V033[0] not in w.highlighted_meshes,"Full hold: direct to the only unloading dock")

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://moorings-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y = game.state
	y.zone = 3
	y.day = 5
	y.arms_port_day = 2
	y.intro_step = Yard.Intro.DONE
	y.boat.repaired = true
	walk_deck()
	blocked_deck_entry()
	barge()
	gangway()
	for size_ in [Vector2i(1056,594),Vector2i(390,844)]:
		root.size = size_
		await frames(2)
		lifts()
	game.queue_free()
	await frames(2)
	quit(int(failed))
