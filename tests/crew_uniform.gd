extends "res://tests/workshop_order_touch.gd"

func cloth(node: Node, name: String) -> BaseMaterial3D:
	if node is MeshInstance3D:
		for i in range(node.mesh.get_surface_count()):
			var mat := node.mesh.surface_get_material(i) as BaseMaterial3D
			if mat and mat.resource_name==name:
				return node.get_active_material(i) as BaseMaterial3D
	for child in node.get_children():
		var found := cloth(child,name)
		if found:
			return found
	return null

func exercise() -> void:
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://crew-uniform-test.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var yard=game.state
	yard.workers=1
	game.world.update_yard(yard,.05,-1,Vector2.ZERO)
	var foreman: Node3D=game.world.staff[0]
	var crew_cap := cloth(foreman,"hat")
	var player_cap := cloth(game.world.worker,"hat")
	check(crew_cap!=null and player_cap!=null and crew_cap.albedo_color!=player_cap.albedo_color,"The helper's cap differentiates it from the playable character")
	var crew_cloth := cloth(foreman,"uniform")
	var player_cloth := cloth(game.world.worker,"uniform")
	check(crew_cloth!=null and player_cloth!=null and crew_cloth.albedo_color!=player_cloth.albedo_color,"The worker has its own cloth colors")
	var crew_skin := cloth(foreman,"skin")
	var player_skin := cloth(game.world.worker,"skin")
	check(crew_skin!=null and crew_skin==player_skin,"Skin and other shared character materials remain untouched")
	game.queue_free()
	await frames(3)
	print("Distinct crew colors without mutating the player: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
