extends RefCounted

# A fixed shell plus one baked mesh per rotating/translating assembly.
# Cut the same line of sight through both; far sites never simulate particles.
const CUT := preload("res://assets/parts/switch_house.gdshader")
const IRON := "#263c47"
const PLATE := "#476272"
const ZINC := "#92a9ac"
const DARK := "#1b2b35"
const CREAM := "#efd7af"
const BRASS := "#eba747"
const TEAL := "#367b7c"
const OAK := "#855333"
const PINE := "#bf8651"

var w
var site: MeshInstance3D
var frame: Node3D
var meshes: Array[MeshInstance3D] = []
var cutaway: ShaderMaterial
var near := false

func place(world,at: Vector2,id: String,span: Vector2):
	w = world
	site = MeshInstance3D.new()
	site.name = id
	site.position = Vector3(at.x,0,at.y)
	w.stage.add_child(site)
	w._solid(site.position,Vector3(span.x,0,span.y))
	w._contact(w.stage,site.position,span*1.36)
	frame = Node3D.new()

func box(x,y,z,width,height,depth,color) -> MeshInstance3D:
	return w._box(frame,Vector3(x,y,z),Vector3(width,height,depth),color)

func drum(x,y,z,r,h,color,n := 12) -> MeshInstance3D:
	return w._cyl(frame,Vector3(x,y,z),r,h,color,n)

func taper(x,y,z,base,top,h,color,n := 12) -> MeshInstance3D:
	var tube := drum(x,y,z,base,h,color,n)
	tube.mesh = tube.mesh.duplicate()
	tube.mesh.top_radius = top
	return tube

func beam(a:Vector3,b:Vector3,width:float,color:String):
	var p := (a+b)*.5
	box(p.x,p.y,p.z,width,a.distance_to(b),width,color).quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func hoop(at: Vector3,r: float,width: float,tint: String) -> MeshInstance3D:
	var loop := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = r-width*.5
	shape.outer_radius = r+width*.5
	shape.ring_segments = 6
	shape.rings = 16
	loop.mesh = shape
	loop.material_override = w._mat(tint)
	frame.add_child(loop)
	loop.position = at
	return loop

func bake(part := "",at := Vector3.ZERO) -> MeshInstance3D:
	var mesh := site
	if not part.is_empty():
		mesh = MeshInstance3D.new()
		mesh.name = part
		mesh.position = at
		site.add_child(mesh)
	mesh.mesh = w.batches.bake(frame)
	frame.free()
	meshes.append(mesh)
	return mesh

func plume(id: String,at: Vector3,count:int,tint: String,volume: Vector3,speed: float) -> CPUParticles3D:
	var effect := CPUParticles3D.new()
	effect.name = id
	var shape := BoxMesh.new()
	shape.size = volume
	shape.material = w._mat(tint,true)
	effect.mesh = shape
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.position = at
	effect.amount = count
	effect.lifetime = .55
	effect.direction = Vector3.UP
	effect.spread = 36
	effect.initial_velocity_min = speed*.64
	effect.initial_velocity_max = speed
	effect.gravity = Vector3.DOWN*7.
	effect.scale_amount_min = .48
	effect.emitting = false
	effect.hide()
	site.add_child(effect)
	return effect

func vapor(at:Vector3,tint:String,diameter:float,speed:float) -> CPUParticles3D:
	var mist := plume("Steam",at,9,tint,Vector3.ONE,speed)
	var puff := SphereMesh.new()
	puff.radius = diameter*.5
	puff.height = diameter*.89
	puff.rings = 2
	puff.radial_segments = 6
	var cloud := StandardMaterial3D.new()
	cloud.vertex_color_use_as_albedo = true
	cloud.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = cloud
	mist.mesh = puff
	mist.lifetime = 1.48
	mist.scale_amount_min = 1.
	mist.scale_amount_curve = Curve.new()
	mist.scale_amount_curve.max_value = 2.4
	mist.scale_amount_curve.add_point(Vector2(0,.62))
	mist.scale_amount_curve.add_point(Vector2(1,2.4))
	mist.color_ramp = Gradient.new()
	mist.color_ramp.colors = PackedColorArray([Color(tint,.60),Color(tint,0.)])
	mist.spread = 12.
	mist.gravity = Vector3(.82,.08,0)
	return mist

func sync(camera: Camera3D,time: float,yard):
	var close: bool = not yard.indoors and yard.phase=="day" and camera.global_position.distance_squared_to(site.position)<31.*31.
	if not (close or near):
		return
	near = close
	var run: bool = close and not yard.reduced and not yard.fast_render and powered(yard)
	pose(time if run else 0.,run)
	var actor := Vector3(yard.position.x,.94,yard.position.y)
	var rel := actor-site.position
	var bounds := site.mesh.get_aabb()
	var covered := close and rel.z<.25 and rel.z> -7. and rel.x>bounds.position.x-1.6 and rel.x<bounds.end.x+1.
	if covered:
		if cutaway==null:
			cutaway = ShaderMaterial.new()
			cutaway.shader = CUT
		actor.y += .16 if yard.driving else yard.jump_height()
		cutaway.set_shader_parameter("actor",actor)
		cutaway.set_shader_parameter("radius",Vector2(1.22,1.24) if yard.driving else Vector2(.76,.98))
	if covered!=(site.material_override!=null):
		for mesh in meshes:
			mesh.material_override = cutaway if covered else null

func powered(_yard) -> bool:
	return true

func pose(_time: float,_active: bool):
	pass
