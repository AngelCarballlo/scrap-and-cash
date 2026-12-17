extends RefCounted

# Coastal derelict workboats, distinct from the offshore freighter and
# the broken sloop. The historic site pivot/roll/collision is unchanged.
const Z := [-3.88,-3.35,-2.35,-1.15,.10,1.30,2.38,3.30,3.95]
const WIDTH := [1.12,1.46,1.55,1.57,1.54,1.41,1.12,.62,.045]
const KEEL := [-.55,-.95,-1.13,-1.18,-1.18,-1.08,-.88,-.43,.60]
const RUST := "#a74934"
const OXIDE := "#743d31"
const STEEL := "#49647d"
const TRIM := "#95a6ad"
const IRON := "#293644"
const CREAM := "#cab498"
const GLASS := "#19383e"
var w
var shape: Node3D

func build(world, parent: Node3D, side: int) -> void:
	w = world
	shape = Node3D.new()
	for band in 3:
		_hull_band(band,side)
	_deck()
	# Narrow pilothouse, separate glazing, roof overhang and bridge wings.
	box(Vector3(0,1.40,-1.97),Vector3(2.40,.30,3.18),OXIDE)
	box(Vector3(0,1.81,-2.02),Vector3(2.15,.66,2.90),CREAM)
	box(Vector3(0,2.33,-2.15),Vector3(2.08,.46,2.56),IRON)
	for s in [-1,1]:
		for i in 3:
			box(Vector3(s*1.065,2.34,-3.01+i*.79),Vector3(.065,.31,.64),GLASS)
		for z in [-3.43,-.70]:
			box(Vector3(s*.97,1.9,z),Vector3(.20,.64,.08),TRIM)
		box(Vector3(s*1.22,1.38,-1.53),Vector3(.32,.08,1.32),STEEL)
	for i in 3:
		box(Vector3((i-1)*.66,2.34,-.844),Vector3(.53,.32,.065),GLASS)
	box(Vector3(0,2.63,-2.13),Vector3(2.31,.17,2.85),STEEL)
	box(Vector3(0,2.76,-2.13),Vector3(1.87,.095,2.45),TRIM)
	var funnel := w._cyl(shape,Vector3(.38,3.24,-2.82),.36,1.05,RUST,12) as MeshInstance3D
	funnel.rotation.z = .12*side
	w._cyl(shape,Vector3(.32,3.79,-2.82),.39,.14,IRON,12)
	w._cyl(shape,Vector3(.41,2.92,-2.82),.42,.14,CREAM,12)
	span(Vector3(-.70,2.72,-2.42),Vector3(-.88,4.12,-2.42),.052,IRON)
	span(Vector3(-1.22,3.76,-2.42),Vector3(-.48,3.76,-2.42),.035,TRIM)
	span(Vector3(-.88,4.12,-2.42),Vector3(-1.12,2.79,-.96),.018,IRON)
	# Two hatch coamings and exposed ribs, with one cracked cover missing.
	for i in 2:
		var z := .30+i*1.63
		box(Vector3(0,1.29,z),Vector3(1.56,.14,1.25),IRON)
		for s in [-1,1]:
			box(Vector3(s*.76,1.42,z),Vector3(.10,.24,1.29),RUST)
			box(Vector3(0,1.42,z+s*.59),Vector3(1.55,.24,.10),RUST)
		for j in (5 if i==0 else 2):
			box(Vector3(-.61+j*.28,1.55,z),Vector3(.25,.06,1.10),STEEL).rotation.y = .035*(j%3-1)
	# Broken rail follows the hull's actual sheer; no floating perimeter.
	for s in [-1,1]:
		for i in range(1,8):
			if (i+side)%5==0:
				continue
			var a := Vector3(s*WIDTH[i]*.94,1.42,Z[i])
			var b := Vector3(s*WIDTH[i+1]*.94,1.42,Z[i+1])
			span(a-Vector3.UP*.29,a,.035,IRON)
			if i<7:
				span(a,b,.027,TRIM)
		for i in range(1,7):
			var z: float = Z[i]
			var x: float = s*WIDTH[i]*.95
			box(Vector3(x,.66,z),Vector3(.045,.10,.53),OXIDE)
	# Bow windlass and mooring bollards.
	w._cyl(shape,Vector3(0,1.43,3.0),.18,.78,IRON,10).rotation.z = PI/2.
	for s in [-1,1]:
		w._cyl(shape,Vector3(s*.43,1.43,3.0),.25,.12,STEEL,10).rotation.z = PI/2.
		w._cyl(shape,Vector3(s*.59,1.36,-3.45),.10,.33,IRON,10)
		w._cyl(shape,Vector3(s*.59,1.52,-3.45),.15,.07,TRIM,10)
	var model := MeshInstance3D.new()
	model.name = "BakedWorkboat"
	model.mesh = w.batches.bake(shape)
	shape.free()
	parent.add_child(model)

func box(at: Vector3,dims: Vector3,tint: String) -> MeshInstance3D:
	return w._box(shape,at,dims,tint)

func span(a: Vector3,b: Vector3,r: float,tint: String) -> void:
	var spar := w._cyl(shape,(a+b)*.5,r,a.distance_to(b),tint,8) as MeshInstance3D
	spar.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _point(i: int, level: int, side: int) -> Vector3:
	var z: float = Z[i]
	var width: float = WIDTH[i]
	var keel: float = KEEL[i]
	match level:
		0: return Vector3(side*width*.08,keel,z)
		1: return Vector3(side*width*.70,lerpf(keel,1.10,.43),z)
		2: return Vector3(side*width*.96,.58,z)
		_: return Vector3(side*width,1.10,z)

func _hull_band(band: int, variant: int) -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(-1)
	for side in [-1,1]:
		for i in range(Z.size()-1):
			var p := _point(i,band,side)
			var q := _point(i,band+1,side)
			var r := _point(i+1,band,side)
			var s := _point(i+1,band+1,side)
			for vertex in ([p,r,q,r,s,q] if side>0 else [p,q,r,r,q,s]):
				builder.add_vertex(vertex)
	# Stern closes the transom; the pointed bow is closed by the last strip.
	for end in [0,Z.size()-1]:
		var a := _point(end,band,-1)
		var b := _point(end,band,1)
		var c := _point(end,band+1,-1)
		var d := _point(end,band+1,1)
		for vertex in ([a,b,c,b,d,c] if end==0 else [a,c,b,b,c,d]):
			builder.add_vertex(vertex)
	builder.generate_normals()
	_surface(builder,OXIDE if band==0 else (RUST if band==1 or variant<0 else "#95674e"))

func _deck() -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(Z.size()-1):
		var a := _point(i,3,-1)
		var b := _point(i,3,1)
		var c := _point(i+1,3,-1)
		var d := _point(i+1,3,1)
		for vertex in [a,b,c,b,d,c]:
			builder.add_vertex(vertex)
	builder.generate_normals()
	_surface(builder,STEEL)

func _surface(builder: SurfaceTool,tint: String) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = builder.commit()
	mesh.material_override = w._mat(tint)
	shape.add_child(mesh)
