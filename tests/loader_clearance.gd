extends "res://tools/test_input.gd"

func legacy_foot() -> void:
	var old := Yard.new()
	old.zone = 2
	old.shovel.repaired = true
	old.position = old.shovel.at+Vector2(0,1.25)
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(old.snapshot()))),"Load an old save with the player inside the bucket")
	check(restored.near_loader(),"The old position still allows boarding")
	for i in 30:
		restored.walk(Vector2.DOWN,1./60.)
	check(restored.position.y>restored.shovel.at.y+2.2,"Walk out of a legacy overlap")
	for i in 30:
		restored.walk(Vector2.UP,1./60.)
	check(restored.position.y>restored.shovel.at.y+2.1,"No way back into the teeth")

func exercise() -> void:
	legacy_foot()
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://loader-trim-%d.json"%Time.get_ticks_usec()
	var y: Yard = game.state
	y.field.seed_value = 48732
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	var w = game.world
	var shovel := y.shovel
	y.zone = 2
	y.day = 8
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.day_clock = y.DAY_LIMIT*.32
	y.cash = 680
	y.tool = 3
	y.energy = 87
	y.arms_port_day = 2
	y.car_repaired = true
	shovel.repaired = true
	game.cash_visible = y.cash
	# A player approaching the real home berth used to be able to walk
	# right through the teeth (world z=5.735) and stop at the axle (4.8).
	y.position = shovel.at+Vector2.DOWN*3.3
	for i in 60:
		y.walk(Vector2.UP,1./60.)
	w.update_yard(y,1./60.,-1,Vector2.UP)
	var lip := -INF
	for child in w.bucket.get_children():
		if child is MeshInstance3D:
			var aabb: AABB = child.global_transform*child.get_aabb()
			lip = maxf(lip,aabb.end.z)
	print("PARK tip=",lip," foot=",y.position," gap=",y.position.y-lip)
	check(y.position.y-lip>.17 and y.near_loader(),"Stop clear of the bucket and still be able to board")
	check(y.use_loader(),"Board the loader from its nose")
	for angle in [PI*.5,PI,-PI*.5,0.,PI*.25]:
		shovel.heading = angle
		var before := shovel.at
		check(y.exit_car(),"Safe dismount alongside the loader")
		var forward := Vector2(sin(angle),cos(angle))
		var gap := y.position-shovel.at
		check(gap.dot(forward)<.8 or gap.dot(forward)>2.12 or absf(gap.cross(forward))>1.02,"Dismount never inside the bucket")
		check(y.near_loader() and y.use_loader() and shovel.at==before,"Re-board without moving the machine")
	shovel.heading = 0.
	shovel.charge = 68.
	y.reduced = true
	var before_kg := y.kg()
	var before_cash := y.cash
	for amount in [0,1,12,24,36,48,0]:
		shovel.cargo[0] = amount
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
		var load_lights: Array = w.bucket.find_children("LoadCell*","MeshInstance3D",true,false)
		var lit: int = load_lights.filter(func(n): return n.visible).size()
		print("KG ",amount," indicator=",lit," pieces=",w.bucket_load.get_child_count())
		check(load_lights.size()==4 and lit==ceili(4.*amount/shovel.capacity()),"Bucket scale reads real cargo")
		check(w.bucket_load.get_child_count()==amount and y._mass(shovel.cargo)==amount,"Only real pieces load the bucket")
		check(is_equal_approx(w.loader_gauge.scale.x,.68),"Roof battery is independent from cargo")
		for rod: MeshInstance3D in w.hydraulic:
			var box: AABB = (w.bucket.transform.affine_inverse()*rod.transform)*rod.get_aabb()
			check(box.end.z<-.295,"Lift arms terminate behind the bucket, not inside the scrap")
		if amount==1:
			var item: MeshInstance3D = w.bucket_load.get_child(0)
			check(absf(item.position.x)<.15,"First piece lands where the driver can see it")
	shovel.upgraded = true
	shovel.cargo[1] = 1
	shovel.cargo[10] = 2
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	var bars: Array = w.bucket.find_children("LoadCell*","MeshInstance3D",true,false)
	check(bars.filter(func(n): return n.visible).size()==2 and w.bucket_load.get_child_count()==3,"26 kg reads two quarters of the upgraded 60 kg, not three pieces or the old 48 kg scale")
	y.reduced = false
	for step in [0.,.2,.38,.5,.75,.92]:
		shovel.dump_left = shovel.DUMP_SECONDS*step
		shovel.pickup_wait = shovel.SCOOP_TIME*.5 if step==0. else 0.
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
		for rod: MeshInstance3D in w.hydraulic:
			var anchor: Vector3 = w.bucket.to_local(rod.to_global(Vector3(0,0,.5)))
			check(is_equal_approx(anchor.y,.25) and is_equal_approx(anchor.z,-.395),"Backplate pin follows scoop and tilt")
	check(before_kg==y.kg() and before_cash==y.cash,"Showing the load never creates a sale or transfers to the backpack")
	game.queue_free()
	await frames(2)
	print("V02 clearance + load ", "FAIL" if failed else "PASS")
	quit(int(failed))
