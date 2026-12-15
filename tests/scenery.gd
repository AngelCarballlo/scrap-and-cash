extends SceneTree

var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func shown(pile: Node3D) -> int:
	var total := 0
	for part: Node3D in pile.get_children():
		total += int(part.visible)
	for id in ["Parts","Contacts"]:
		check(pile.get_node(id).multimesh.visible_instance_count==total,"Instance count matches visible stock")
	return total

func _initialize() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://scrap-performance-test.json"
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	root.add_child.call_deferred(game)
	await process_frame
	await process_frame
	var y = game.state
	var world = game.world
	var cliffs := world.stage.get_node_or_null("TerrainRelief/Cliffs") as MeshInstance3D
	check(cliffs!=null and cliffs.get_aabb().size.y>7.,"Outcrops have real height in the scene, not only painted shadows")
	var slopes := world.stage.get_node_or_null("TerrainRelief/Watershed") as MeshInstance3D
	check(slopes!=null and slopes.get_aabb().size.y>2.,"The watershed is a continuous rising mesh, not a flat base")
	var verge := world.stage.get_node_or_null("LandscapeDetails/Verge") as MeshInstance3D
	check(verge!=null and verge.mesh.surface_get_array_len(0)>520,"Grass, flowers and stones are batched into one mesh")
	var near: Node3D = world.site_visuals[1]
	var far_index: int = y.sites.size()-1
	check(near!=null and shown(near)==y.stock[1],"Each remaining item has one visible mesh")
	check(world.site_visuals[far_index]==null,"A distant site does not load its render mesh at startup")
	y.stock[1] = 2
	await process_frame
	await process_frame
	check(shown(near)==2,"The rendered pile still follows stock on withdrawal")
	y.stock[1] = 0
	await process_frame
	await process_frame
	check(not near.visible,"An empty pile hides")
	y.stock[1] = 5
	await process_frame
	await process_frame
	check(near.visible and shown(near)==5,"Dawn restocking reveals every new piece")
	y.zone = 3
	y.position = y.sites[far_index]["at"]
	for i in range(50):
		await process_frame
	var distant: Node3D = world.site_visuals[far_index]
	check(distant!=null and not near.visible,"Moving to the last district brings its meshes in and retires the starter geometry")
	game.shop()
	var previous: float = world.ticker
	await process_frame
	await process_frame
	check(world.menu_open and is_equal_approx(previous,world.ticker),"Menu pauses object motion and reuses a single rendered 3D backdrop")
	game._close()
	await process_frame
	await process_frame
	check(not world.menu_open and world.ticker>previous and world.viewport.render_target_update_mode==SubViewport.UPDATE_WHEN_VISIBLE,"Closing the menu restores animated rendering")
	print("Scene stock: lazy construction, aging and camera release ", "PASS" if failures==0 else "FAIL")
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
