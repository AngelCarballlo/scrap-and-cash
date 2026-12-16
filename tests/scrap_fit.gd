extends "res://tools/test_input.gd"

# The lowest actual vertex, not a tilted AABB corner.
func foot(mesh: Mesh, pose: Transform3D) -> float:
	var minimum := INF
	for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		minimum = minf(minimum,(pose*v).y)
	return minimum

func exercise() -> void:
	var y := Yard.new()
	y.field.seed_value = 48732
	var w := preload("res://scripts/world.gd").new()
	root.add_child(w)
	w.setup(y)
	var field := hash([y.field.points,y.field.masks,y.stock])
	var total := 0
	var raised := 0
	var buried := 0
	var low := INF
	var high := -INF
	var shapes := {}
	for kind in Yard.PARTS.size():
		var mesh: Mesh = w.batches.part(w,kind)
		check(mesh.get_surface_count()==1,"Scrap is a single draw batch, even with trim")
		var shape := hash(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		check(not shapes.has(shape),"Distinct silhouette: "+Yard.PARTS[kind][0])
		shapes[shape] = kind
		print("MODEL ",kind," ",Yard.PARTS[kind][0]," bounds=",mesh.get_aabb()," tris=",mesh.surface_get_array_index_len(0)/3)
	for i in y.sites.size():
		var holder: Node3D = w.site_visuals[i]
		if not is_instance_valid(holder):
			holder = w._make_site(i,y)
		w.batches.sync(holder,y.field.masks[i])
		var parts: MultiMesh = holder.get_node("Parts").multimesh
		var contacts: MultiMesh = holder.get_node("Contacts").multimesh
		check(parts.visible_instance_count==y.stock[i] and contacts.visible_instance_count==y.stock[i],"One contact and mesh per stock item")
		for j in parts.visible_instance_count:
			var pose := (holder.get_child(j) as Node3D).global_transform
			check(Vector2(pose.origin.x,pose.origin.z).distance_to(y.field.points[i][j])<.0001,"Visual must not move the slot")
			# The dummy renderer does not retain MultiMesh instance transforms.
			if DisplayServer.get_name()!="headless":
				var shadow := holder.global_transform*contacts.get_instance_transform(j)
				check(Vector2(shadow.origin.x,shadow.origin.z).distance_to(y.field.points[i][j])<.0001,"Contact follows the same slot")
				check(pose.is_equal_approx(holder.global_transform*parts.get_instance_transform(j)),"A slot pose also drives the rendered instance")
			var bottom := foot(parts.mesh,pose)
			raised += int(bottom>.018)
			buried += int(bottom<-.01)
			low = minf(low,bottom)
			high = maxf(high,bottom)
			total += 1
	print("GROUND ",total," float=",raised," buried=",buried," min=",low," max=",high," field=",field)
	check(raised==0 and buried==0,"Scrap must touch the walkable surface after scale and rotation")
	check(field==hash([y.field.points,y.field.masks,y.stock]),"Rendering must not modify the field")
	y.bag[0] = 1
	check(y.drop_piece(0),"Drop one item through the actual inventory")
	w._sync_ground_drops(y)
	var drop: MeshInstance3D = w.drop_nodes[0].get_child(0)
	var bottom := foot(drop.mesh,drop.global_transform)
	check(bottom>-.01 and bottom<.025,"A manual drop must also land on the ground: %f" % bottom)
	await frames(2)
	w.queue_free()
	await frames(2)
	quit(int(failed))
