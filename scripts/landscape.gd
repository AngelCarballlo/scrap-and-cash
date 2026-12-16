extends RefCounted

const Yard := preload("res://scripts/yard.gd")
const Road := Yard.Road
const Workyard := preload("res://scripts/workyard_art.gd")
const Herbs := preload("res://scripts/herb_layer.gd")
const ROCK := ["#a28770","#7c7b5c","#829391","#a09075","#a88764"]

static func _color_mesh() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .95
	return material

static func _triangle(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,base: Color,top: Color) -> void:
	mesh.set_color(base)
	mesh.add_vertex(a)
	mesh.set_color(top)
	mesh.add_vertex(b)
	mesh.set_color(base)
	mesh.add_vertex(c)

static func _margin(p: Vector2,ward: int,yard: Yard) -> bool:
	if preload("res://scripts/industrial_rows.gd").on_apron(p) or Road.region(p)!=ward or Road.reserved(p) or Yard.starter_paving_contains(p):
		return false
	for zone in [Yard.HOME,Yard.SHOP,Yard.ARMS_PORT,Yard.SCALE]:
		if p.distance_squared_to(zone)<7.:
			return false
	for station: Vector2 in Yard.Freight.STATIONS:
		if p.distance_squared_to(station)<9.:
			return false
	for site in yard.sites:
		if p.distance_squared_to(site.at)<3.15:
			return false
	return true

# Keep the existing RNG stream across all biomes; the grass that would
# grow through the machine-shop bend belongs on its eastern bank.
static func _bank(p: Vector2) -> Vector2:
	if Rect2(7.5,2.5,4.7,10.).has_point(p):
		return Vector2(12.38+.27*(p.x-7.5),p.y+.8)
	return p

static func _tuft(herbs: Herbs,p: Vector2,id: int,rng: RandomNumberGenerator,tall: bool) -> void:
	var shade := rng.randf_range(-.10,.14)
	var leaves := Herbs.sprigs(rng)
	if tall:
		# The former flower-height sample keeps subsequent rocks on the same seed stream.
		rng.randf_range(.30,.46)
	herbs.verge(_bank(p),id,shade,leaves,tall)

static func _stone(mesh: SurfaceTool,p: Vector2,id: int,rng: RandomNumberGenerator) -> void:
	p = _bank(p)
	var center := Vector3(p.x,.014,p.y)
	var radius := rng.randf_range(.095,.24)
	var skew := rng.randf_range(0.,TAU)
	var ridge := center+Vector3.UP*radius*.36
	var tone := Color(ROCK[id]).darkened(rng.randf_range(.0,.17))
	for i in 5:
		var a := Vector2.from_angle(skew+TAU*i/5.)
		var b := Vector2.from_angle(skew+TAU*(i+1)/5.)
		_triangle(mesh,center+Vector3(a.x,0,a.y*.65)*radius,ridge,center+Vector3(b.x,0,b.y*.65)*radius,tone,tone.lightened(.12))

static func verge(parent: Node3D,yard: Yard,herbs: Herbs) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	# Stones suppressed by the drainage casting still use their RNG sample.
	var occluded := SurfaceTool.new()
	occluded.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 726191
	for route in Road.ROUTES:
		for i in range(1,route.size()):
			var start: Vector2 = route[i-1]
			var span: Vector2 = route[i]-start
			var outward := span.orthogonal().normalized()
			var groups := maxi(1,ceili(span.length()/2.15))
			for j in groups:
				var station := start+span*(j+rng.randf_range(.18,.86))/groups
				for sign_ in [-1,1]:
					if rng.randf()<.24:
						continue
					var anchor: Vector2 = station+outward*sign_*rng.randf_range(4.0,5.55)
					var district := Road.region(anchor)
					if district<0 or not _margin(anchor,district,yard):
						continue
					for q in rng.randi_range(3,6):
						var point := anchor+Vector2(rng.randf_range(-1.,1.),rng.randf_range(-.70,.70))
						if not _margin(point,district,yard):
							continue
						var draw := occluded if Workyard.bank_floor(point) or Yard.Wrecks.reserved(point) else mesh
						if (district in [2,3,4] and rng.randf()<.51) or q==0:
							_stone(draw,point,district,rng)
						else:
							_tuft(herbs,point,district,rng,q in [1,4] and rng.randf()<.57 and district!=2)
	mesh.generate_normals()
	var group := Node3D.new()
	group.name = "LandscapeDetails"
	parent.add_child(group)
	var verge_mesh := MeshInstance3D.new()
	verge_mesh.name = "Verge"
	verge_mesh.mesh = mesh.commit()
	verge_mesh.material_override = _color_mesh()
	verge_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(verge_mesh)
