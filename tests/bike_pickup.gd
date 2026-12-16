extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func exercise() -> void:
	root.size = Vector2i(390,844)
	var game := preload("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://bike-pickup-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var y = game.state
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y.intro_step = y.Intro.DONE
	y.zone = 1
	y.car_repaired = true
	var start := Vector2(1.0,9.5)
	y.position = start
	y.car_position = start
	y.stock.fill(0)
	w.snap_camera_next = true
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	var input := Vector2.RIGHT
	var desired: Vector2 = w.ground_direction(input)
	game.movement = input
	game._process(1./60.)
	var foot_delta: Vector2 = y.position-start
	check(foot_delta.length()>.02 and foot_delta.normalized().dot(desired)>.998,"Foot moves in the direction of the same screen input")
	y.position = start
	y.car_heading = atan2(-desired.x,-desired.y)
	check(y.board_car(),"Mount the actual repaired motorcycle")
	game._process(1./60.)
	var bike_delta: Vector2 = y.position-start
	check(bike_delta.length()>foot_delta.length()*1.8 and bike_delta.normalized().dot(desired)>.998,"Bike responds immediately in the walking direction and moves much faster, even facing backwards")
	var before_stop: Vector2 = y.position
	game.movement = Vector2.ZERO
	game._process(1./60.)
	check(y.position.is_equal_approx(before_stop),"Releasing input stops the bike like walking")

	var site := 0
	var part: int = y.sites[site].part
	var weight: int = y.PARTS[part][1]
	y.stock[site] = 2
	y.bag[part] = (y.capacity()-weight)/weight
	var before_load: int = y.kg()
	# Two physical entries at the rider's reach. Room for exactly one.
	var points: PackedVector2Array = y.field.points[site]
	points[0] = y.position+desired*.35
	points[1] = y.position+desired*.42
	y.field.points[site] = points
	y.field.masks[site] = 3
	if is_instance_valid(w.site_visuals[site]):
		w.site_visuals[site].get_parent().free()
		w.site_visuals[site] = null
		w.sprite_counts[site] = -1
	w._make_site(site,y)
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	var mesh: MultiMesh = w.site_visuals[site].get_node("Parts").multimesh
	check(mesh.visible_instance_count==2,"Both pieces start visible on the real terrain")
	game.movement = input
	game._process(1./60.)
	check(y.kg()==before_load+weight and y.kg()==y.capacity(),"A motorcycle pickup fills the ordinary backpack")
	check(y.stock[site]==1 and y.field.masks[site]==2 and mesh.visible_instance_count==1,"Exactly the picked piece disappears from stock, mask and rendered terrain")
	game.movement = Vector2.ZERO
	for i in 12:
		game._process(1./60.)
	check(y.stock[site]==1 and y.field.masks[site]==2,"A full backpack leaves the second piece on the ground")
	y.bag[part] -= 1
	game._process(1./60.)
	check(y.stock[site]==0 and y.field.masks[site]==0 and mesh.visible_instance_count==0 and not w.site_visuals[site].visible,"The last pickup removes the whole visible pile")

	y.bag[part] -= 1
	y.ground_drops.append({"part":part,"count":1,"at":y.position+desired*.8})
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check("drop_0" in game._available_objects(),"Loose dropped scrap can be tapped from the motorcycle as on foot")
	game._start_action("drop_0")
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(y.ground_drops.is_empty() and y.kg()==y.capacity(),"A tapped loose part uses the same backpack and leaves the floor")

	var restored = y.get_script().new()
	check(restored.restore(y.snapshot()) and restored.stock[site]==0 and restored.kg()==y.kg(),"Loading does not resurrect collected scrap")
	game.queue_free()
	await process_frame
	print("Bike control and physical pickup: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
