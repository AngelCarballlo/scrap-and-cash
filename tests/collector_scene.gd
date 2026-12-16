extends "res://tools/test_input.gd"

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://collector-scene-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var yard: Yard = game.state
	var world = game.world
	yard.zone = 1
	yard.day = 3
	yard.tool = 1
	yard.workers = 2
	yard.intro_step = Yard.Intro.DONE
	yard.position = Yard.SHOP
	for id: String in ["warehouse","expansion","robotics"]:
		yard.position = Yard.Civic.site(id)
		for part: int in yard.civic.recipe(id):
			yard.bag[part] = yard.civic.recipe(id)[part]
		check(yard.civic.build(yard,id),"Build "+id+" in the real world")
	yard.position = Yard.Civic.ROBOTICS
	for part: int in yard.worker_upgrade_recipe("shovel"):
		yard.warehouse[part] = yard.worker_upgrade_recipe("shovel")[part]
	world.update_yard(yard,.05,-1,Vector2.ZERO)
	var bot: Node3D = world.staff[0]
	var point: Vector2 = world.cam.unproject_position(bot.global_position+Vector3.UP*.38)
	var screen: Vector2 = world.global_position+point*world.size/Vector2(world.viewport.size)
	var action: String = game._object_at(screen)
	check(action=="collector_0","Tap the physical robot, not a generic world object")
	game._start_action(action)
	check(game.overlay_name=="crew","Collector tap opens the real menu")
	var card: Control = game.overlay.get_node("Card")
	check((card.get_node("CrewBiome2") as Button).disabled,"Locked biomes cannot be selected")
	(card.get_node("CrewBiome1") as Button).pressed.emit()
	check(yard.worker_zone()==1 and yard.worker_zone(true)==-1,"Set zone for robot 1 without changing robot 2")
	card = game.overlay.get_node("Card")
	(card.get_node("CrewMaterial") as Button).pressed.emit()
	card = game.overlay.get_node("Card")
	check(card.get_node_or_null("CrewPart3")!=null and card.get_node_or_null("CrewPart22")==null,"Show only the selected biome's materials")
	(card.get_node("CrewPart17") as Button).pressed.emit()
	card = game.overlay.get_node("Card")
	check(card.get_node("ModalKicker").text=="Necesitas palanca N2","The crew sheet explains why an assigned part cannot be collected")
	(card.get_node("CrewMaterial") as Button).pressed.emit()
	card = game.overlay.get_node("Card")
	(card.get_node("CrewPart3") as Button).pressed.emit()
	check(yard.worker_filter()==3 and game.overlay_name=="crew","Filtering by icon updates the field order")
	card = game.overlay.get_node("Card")
	var upgrade := card.find_child("CrewUpgrade_shovel",true,false) as Button
	check(upgrade!=null and not upgrade.disabled,"Available parts enable the shovel upgrade")
	if upgrade:
		upgrade.pressed.emit()
	check(yard.worker_upgrade_level("shovel")==1,"Upgrade consumes pieces on confirmation")
	game._close()
	for i in 200:
		yard.tick(.25)
		if yard.worker_load_count()>1:
			break
	world.update_yard(yard,.05,-1,Vector2.ZERO)
	check(bot.get_node("Scoop").visible,"Shovel is fitted to the physical robot")
	var rack: Node3D = world.staff_loads[0]
	check(rack.visible and rack.get_meta("part_kind")==3 and rack.get_child_count()>1,"The returning robot is visibly carrying real radiators")
	game.queue_free()
	await frames(3)
	print("Collector menu and visible cargo: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
