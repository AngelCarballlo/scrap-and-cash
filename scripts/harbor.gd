extends RefCounted

# Subdivide each face into a flat center and two narrow edge bands.
# Project the outer ring onto a rounded cuboid, sharing normals at seams.
static func casting(size: Vector3) -> Mesh:
	var box := BoxMesh.new()
	box.size = size
	var radius := minf(.065, size[size.min_axis_index()]*.24)
	if radius < .019 or size[size.max_axis_index()] > 7.0:
		return box
	box.subdivide_width = 2
	box.subdivide_depth = 2
	box.subdivide_height = 2
	var arrays := box.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var inner := size*.5 - Vector3.ONE*radius
	for i in points.size():
		var corner := points[i].sign()*inner
		var normal := normals[i]
		for axis in 3:
			if absf(points[i][axis]) > size[axis]*.4:
				normal[axis] = signf(points[i][axis])
		normals[i] = normal.normalized()
		points[i] = corner+normals[i]*radius
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func contact_material() -> StandardMaterial3D:
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0,.52,1])
	falloff.colors = PackedColorArray([Color("#0c1525bd"),Color("#0c152575"),Color("#0c152500")])
	var texture := GradientTexture2D.new()
	texture.gradient = falloff
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1,.5)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_texture = texture
	return ink

static func pin_texture() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1,.5)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0,.81,.85,.92,.99])
	texture.gradient.colors = PackedColorArray([Color("#20374b"),Color("#122336"),Color("#e2b363"),Color("#f3cc86"),Color("#11243900")])
	return texture
