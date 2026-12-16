extends "res://tools/test_input.gd"

const SHELF_CLEARANCE := 2.

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://offshore-wrecks-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var cargo := game.world.stage.get_node_or_null("SunkenFreighter") as MeshInstance3D
	var sunken := game.world.stage.get_node_or_null("DrownedSloop") as MeshInstance3D
	check(cargo!=null and sunken!=null,"Two distinct wrecks are visible in the actual game")
	for wreck: MeshInstance3D in [cargo,sunken]:
		if not wreck: continue
		var b: AABB = wreck.global_transform*wreck.get_aabb()
		var footprint := Rect2(Vector2(b.position.x,b.position.z),Vector2(b.size.x,b.size.z))
		var closer := shore_distance(footprint)
		print(wreck.name," nearest coast to model bounds: ",snappedf(closer,.01)," m")
		check(closer>=SHELF_CLEARANCE,"Hull and rigging clear the coastal rock skirt")
		var barrier: Rect2 = Yard.Arch.OBSTACLES[0 if wreck==cargo else 1]
		var waterline := deck_footprint(wreck)
		check(barrier.grow(.37).encloses(waterline),"Hull at sailing height stays inside its collision envelope")

	if cargo:
		check_freighter(cargo)
	if cargo and sunken:
		check(sunken.global_position.y<cargo.global_position.y-.25,"Second hull is more submerged")
		check(Vector2(cargo.position.x,cargo.position.z).distance_to(Vector2(sunken.position.x,sunken.position.z))>12.,"Both wrecks occupy separate spots on the same coast")
	check(Yard.Arch.OBSTACLES.size()==3,"Both wrecks and the existing outfall block boat navigation")
	if Yard.Arch.OBSTACLES.size()==3:
		for obstacle:Rect2 in Yard.Arch.OBSTACLES:
			var old := Yard.new()
			old.zone = 3
			old.boat.repaired = true
			old.boat.occupied = true
			old.driving = true
			old.boat.at = Vector2(-63,6.6) if obstacle==Yard.Arch.OUTLET else obstacle.get_center()
			old.position = old.boat.at
			check(not Yard.Arch.navigable(old.boat.at),"Boat cannot cut through a wreck or the outfall")
			var restored := Yard.new()
			check(restored.restore(old.snapshot()) and restored.position==restored.boat.at and Yard.Arch.navigable(restored.position),"Existing boat in the new scenery is relocated to clear water")
		for berth in Yard.Arch.PORTS:
			check(Yard.Arch.navigable(berth[2]),"Existing berths remain accessible")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func check_freighter(cargo: MeshInstance3D) -> void:
	var faces := cargo.mesh.get_faces()
	print("Freighter triangles: ",faces.size()/3)
	var paint := cargo.mesh.surface_get_material(0) as StandardMaterial3D
	check(cargo.mesh.get_surface_count()==1 and paint and paint.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED,"All fixed details use one opaque surface")
	check(faces.size()/3<10000,"Freighter geometry stays within the mobile budget")
	var seen := {}
	for i in range(0,faces.size(),3):
		var triangle := [faces[i],faces[i+1],faces[i+2]]
		triangle.sort()
		if seen.has(triangle):
			check(false,"Duplicate triangles on the hull cause depth flicker")
			break
		seen[triangle] = true
	# The bay itself must be visible in the gash, not a blue patch on an intact deck.
	for z in [-.8,0.,.8]:
		var start := Vector3(.62,1.2,z)
		for i in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(start,start-Vector3.UP*2.,faces[i],faces[i+1],faces[i+2])!=null:
				check(false,"Broken hold remains open to the sea at "+str(start))
				break

func deck_footprint(wreck: MeshInstance3D) -> Rect2:
	var waterline := Rect2(Vector2(wreck.position.x,wreck.position.z),Vector2.ZERO)
	for v in wreck.mesh.get_faces():
		var p := wreck.global_transform*v
		if p.y>=-.74 and p.y<=.70:
			waterline = waterline.expand(Vector2(p.x,p.z))
	return waterline

func shore_distance(bounds: Rect2) -> float:
	var nearest := INF
	var shore := Yard.Road.contour(3)
	for x in range(ceili(bounds.size.x*4.)+1):
		for z in range(ceili(bounds.size.y*4.)+1):
			var p := bounds.position+Vector2(minf(x*.25,bounds.size.x),minf(z*.25,bounds.size.y))
			if not Yard.Arch.water_at(p):
				return 0.
			for i in shore.size():
				nearest = minf(nearest,p.distance_to(Geometry2D.get_closest_point_to_segment(p,shore[i-1],shore[i])))
	return nearest
