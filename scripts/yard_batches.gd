extends RefCounted

# Bake only opaque, fixed paint. Animated pivots, interaction targets and
# surfaces with custom shaders stay independent.
var vertex_count := 0
var paint := StandardMaterial3D.new()
var parts := {}
var contact := PlaneMesh.new()

func _init():
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .78
	contact.size = Vector2.ONE

func _append(builder: SurfaceTool, node: MeshInstance3D, pose: Transform3D):
	var normal_matrix := pose.basis.inverse().transposed()
	for surface in node.mesh.get_surface_count():
		var material := node.get_active_material(surface) as StandardMaterial3D
		var tint := material.albedo_color if material else Color.WHITE
		var arrays := node.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		var start := vertex_count
		vertex_count += points.size()
		for i in points.size():
			builder.set_color(tint)
			builder.set_normal((normal_matrix*normals[i]).normalized())
			builder.add_vertex(pose*points[i])
		if indices.is_empty():
			for i in points.size():
				builder.add_index(start+i)
		else:
			for i in indices:
				builder.add_index(start+i)

func _finish(builder: SurfaceTool) -> ArrayMesh:
	vertex_count = 0
	builder.set_material(paint)
	return builder.commit()

func _collect(builder: SurfaceTool, node: Node, pose: Transform3D):
	if node is Node3D:
		pose = pose*node.transform
	if node is MeshInstance3D:
		_append(builder,node,pose)
	for child in node.get_children():
		_collect(builder,child,pose)

func bake(root: Node3D) -> Mesh:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collect(builder,root,Transform3D.IDENTITY)
	return _finish(builder)

func part(w, kind: int) -> Mesh:
	if not parts.has(kind):
		var template := preload("res://scripts/scrap_parts.gd").new(w).build(kind)
		parts[kind] = bake(template)
		template.free()
	return parts[kind]

func instances(holder: Node3D, id: String, mesh: Mesh) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = id
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = holder.get_child_count()
	holder.add_child(node,false,Node.INTERNAL_MODE_BACK)
	return node

func sync(holder: Node3D, mask: int):
	var models: MultiMesh = holder.get_node("Parts").multimesh
	var shadows: MultiMesh = holder.get_node("Contacts").multimesh
	var size := models.mesh.get_aabb().size
	var count := 0
	for i in holder.get_child_count():
		var pivot := holder.get_child(i) as Node3D
		pivot.visible = bool(mask & (1<<i))
		if pivot.visible:
			models.set_instance_transform(count,pivot.transform)
			var width := size.y if absf(pivot.rotation.z)>1. else size.x
			var span := Vector3(width,1.,size.z)*pivot.scale.x*1.53
			var basis := Basis(Vector3.UP,pivot.rotation.y).scaled_local(span)
			shadows.set_instance_transform(count,Transform3D(basis,Vector3(pivot.position.x,.013,pivot.position.z)))
			count += 1
	models.visible_instance_count = count
	shadows.visible_instance_count = count

# Per-cell bounds allow frustum culling along the rail line.
func scenery(parent: Node3D, first: int):
	var cells := {}
	for i in range(first,parent.get_child_count()):
		var item := parent.get_child(i) as MeshInstance3D
		if not item or item.get_child_count()>0 or not item.material_override is StandardMaterial3D:
			continue
		var key := Vector3i(floori(item.position.x/10.),int(item.cast_shadow),floori(item.position.z/10.))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(item)
	for key in cells:
		var pieces: Array = cells[key]
		if pieces.size()<3:
			continue
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for item in pieces:
			_append(builder,item,item.transform)
			item.free()
		var merged := MeshInstance3D.new()
		merged.mesh = _finish(builder)
		merged.cast_shadow = key.y
		parent.add_child(merged)
