extends "res://tools/test_input.gd"

const Display = preload("res://scripts/night_loot_display.gd")
const CLUSTER := Vector2(-9.75,10.)

func exercise() -> void:
	root.size = Vector2i(320,568)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://night-reward-pool-probe.json"
	root.add_child(game)
	game.set_process(false)
	await frames(2)
	var y: Yard = game.state
	var world = game.world
	if not is_instance_valid(world) or not world.is_setup:
		check(false,"Pinned real World and Main instance must initialize, not a stand-in")
		quit(1)
		return

	for i in 1601:
		var at := CLUSTER if i<401 else Vector2(-12.5+float((i-401)%90)*.25,4.25+floorf(float(i-401)/90.)*.5)
		y.night_loot.append({"kind":1 if i==400 else 3,"cash":500 if i==400 else 75,"x":at.x,"z":at.y})
	y.day = 901
	y.intro_step = Yard.Intro.DONE
	y.boots = 1
	y.position = CLUSTER
	y.phase = "night"
	y.watch.begin(y)
	var first_night_us := 0
	var first_day_us := 0
	var pickup_us := 0
	var start := Time.get_ticks_usec()
	world.update_yard(y,1./60.,-1,Vector2.ZERO)
	first_night_us = Time.get_ticks_usec()-start
	check(world.loot_root==null and world.loot_nodes.is_empty() and world.stage.get_node_or_null("NightLoot")==null,"First night does not allocate the pool or any crate")

	y.phase = "day"
	start = Time.get_ticks_usec()
	world.update_yard(y,1./60.,-1,Vector2.ZERO)
	first_day_us = Time.get_ticks_usec()-start
	check(world.loot_root!=null and world.loot_root.visible,"First day makes actual crate models visible")
	if world.loot_root==null:
		quit(1)
		return
	check(world.loot_root.get_child_count()==Display.VISIBLE_LIMIT and world.loot_nodes.size()==Display.VISIBLE_LIMIT,"Exactly 64 actual crate nodes for 1,601 drops")
	verify_marker_projection(world)
	var members: Array[int] = []
	var visuals := 0
	for node: Node3D in world.loot_nodes:
		members.append(node.get_instance_id())
		for mesh in node.find_children("*","MeshInstance3D",true,false):
			if mesh.mesh!=null:
				visuals += 1
	check(visuals>=3*Display.VISIBLE_LIMIT,"Actual crate meshes exist in the World pool")

	y.phase = "night"
	for i in 10:
		world.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(not world.loot_root.visible and world.loot_nodes.size()==members.size(),"Later night hides a fixed pool")
	y.phase = "day"
	y.reduced = true
	for origin: Vector2 in [Vector2(-12.5,4.25),Vector2(-9.5,6.25),Vector2(-6.,8.75),Vector2(4.,8.75),Vector2(25.,22.),CLUSTER]:
		y.position = origin
		world.update_yard(y,1./60.,-1,Vector2.ZERO)
		verify_marker_projection(world)
		var stable: bool = world.loot_nodes.size()==members.size()
		for i in mini(world.loot_nodes.size(),members.size()):
			stable = stable and world.loot_nodes[i].get_instance_id()==members[i]
		check(stable,"Moving or toggling reduced motion does not reallocate the pool")
	check(world.loot_root.get_child_count()==members.size() and world.stage.find_children("NightLoot","Node3D",false,false).size()==1,"One stable root; no leaked extra crates after day/night and route")

	y.position = CLUSTER
	var before := y.cash+y.cash_claim
	start = Time.get_ticks_usec()
	y.collect_night_loot()
	pickup_us = Time.get_ticks_usec()-start
	check(y.watch_modules[1]==1 and y.night_loot.size()==1163 and y.cash+y.cash_claim-before==33275,"438 nearby rewards (one boss) settle once; 1163 remain at original locations")
	var paid := y.cash+y.cash_claim
	y.collect_night_loot()
	check(y.cash+y.cash_claim==paid and y.watch_modules[1]==1,"Repeating the same position does not duplicate payment")
	world.update_yard(y,1./60.,-1,Vector2.ZERO)
	verify_marker_projection(world)
	await frames(2)
	var remaining := y.night_loot.size()
	var nodes: int = world.loot_nodes.size()
	game.queue_free()
	await frames(2)
	check(not is_instance_valid(world) and not FileAccess.file_exists("user://night-reward-pool-probe.json"),"World freed; smoke did not write a save")
	if not failed:
		print("LOOT_WORLD_OBS queued=1601 pool=%d remaining=%d night_world_cpu_us=%d day_world_cpu_us=%d pickup_cpu_us=%d" % [nodes,remaining,first_night_us,first_day_us,pickup_us])
		print("LOOT_WORLD_OK")
	quit(int(failed))

func verify_marker_projection(world) -> void:
	var visible := 0
	for node: Node3D in world.loot_nodes:
		if node.visible:
			var at := Vector2(node.position.x,node.position.z)
			check(world.night_loot_display.points.has(at),"Actual World crate is placed at an original projected point")
			visible += 1
	check(visible==world.night_loot_display.points.size() and visible<=Display.VISIBLE_LIMIT,"Visible actual crate count matches the capped selection")
