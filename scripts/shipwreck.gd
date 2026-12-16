extends RefCounted

const Arch := preload("res://scripts/archipelago.gd")
const Freighter := preload("res://assets/parts/freighter.tscn")

func build(world) -> void:
	var wreck := Freighter.instantiate() as MeshInstance3D
	var p := Arch.WRECK.get_center()
	wreck.position = Vector3(p.x,-1.24,p.y)
	world.stage.add_child(wreck)

# Visible only during crests, at close range. The existing district clock
# also drives the wash in tide.gdshader and stops both in reduced motion.
static func add_breakers(surf: Node3D,breakers: Array[CPUParticles3D]) -> void:
	var foam := StandardMaterial3D.new()
	foam.vertex_color_use_as_albedo = true
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var drop := SphereMesh.new()
	drop.radius = .076
	drop.height = .24
	drop.radial_segments = 5
	drop.rings = 2
	drop.material = foam
	var tint := Gradient.new()
	tint.offsets = PackedFloat32Array([0.,.26,.61,1.])
	tint.colors = PackedColorArray([Color("#52bab9"),Color("#e2fff7"),Color("#dffff3"),Color("#6acbc5")])
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.,1.))
	shrink.add_point(Vector2(.30,.81))
	shrink.add_point(Vector2(1.,.04))
	# Flooded stern, fracture, exposed ribs and anchor. The second fan
	# points across the breach instead of bursting through the deck.
	for point: Vector3 in [Vector3(-3.85,0,1.64),Vector3(-.36,0,.91),Vector3(2.16,0,-1.30),Vector3(4.04,0,1.44)]:
		var fracture := absf(point.x)<1.
		var jet := CPUParticles3D.new()
		jet.mesh = drop
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jet.emitting = false
		jet.amount = 30
		jet.direction = Vector3(.43,1.,.04) if fracture else Vector3(.14,1.,signf(point.z)*.46)
		jet.initial_velocity_min = 2.3
		jet.initial_velocity_max = 5.7 if fracture else 4.9
		jet.spread = 32
		jet.gravity = Vector3.DOWN*13
		jet.lifetime = .79
		jet.explosiveness = .55
		jet.scale_amount_min = .54
		jet.scale_amount_curve = shrink
		jet.color_ramp = tint
		jet.particle_flag_align_y = true
		jet.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		jet.emission_box_extents = Vector3(.09,.01,.52) if fracture else Vector3(.52,.01,.09)
		jet.position = point
		surf.add_child(jet)
		breakers.append(jet)
