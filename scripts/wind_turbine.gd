extends "res://scripts/workshop.gd"

# Vertical rotor, on a yaw bearing. Static paint, service detail, nacelle
# and each rotor LOD are baked independently; no per-blade draw calls.
const WHITE := "#d9ded0"
const RED := "#b7543d"
const TOWER_HEIGHT := 5.25
const RADIUS := 2.12
var yaw: Node3D
var rotor: Node3D
var detail: MeshInstance3D
var high: MeshInstance3D
var low: MeshInstance3D
var clock := -1.0
var speed := 0.0
var heading := 0.0
var phase := 0.0
var angle := 0.0

func build(world, at: Vector2) -> void:
	var west := at.x < 46.0
	heading = .38 if west else .57
	phase = .2 if west else 1.15
	angle = phase
	place(world, at, "WindTurbineWest" if west else "WindTurbineEast", Vector2(3.2,3.2))
	# Existing collision envelope remains intact. The swept area is above
	# vehicles and the service apron; no cables cross the road.
	box(0,.12,0,3.08,.24,3.08,PLATE)
	box(0,.255,0,2.42,.09,2.42,ZINC)
	taper(0,.40,0,.96,.78,.28,IRON,12)
	taper(0,2.81,0,.68,.33,4.62,WHITE,20)
	drum(0,.57,0,.73,.11,PLATE,16)
	drum(0,4.98,0,.36,.19,PLATE,16)
	drum(0,5.13,0,.36,.14,IRON,16)
	box(0,.92,.635,.48,.74,.12,IRON)
	box(0,.94,.71,.36,.58,.055,TEAL)
	box(.13,.96,.751,.05,.17,.035,BRASS)
	# Buried feeder terminates in an outdoor junction cabinet.
	box(.98,.48,-.77,.47,.59,.56,PLATE)
	box(.98,.49,-.47,.38,.44,.055,TEAL)
	beam(Vector3(.50,.37,-.40),Vector3(.98,.37,-.77),.10,IRON)
	beam(Vector3(.98,.30,-.77),Vector3(1.38,.30,-1.34),.10,IRON)
	bake()
	frame = Node3D.new()
	for i in 8:
		var a := i*TAU/8.
		drum(.84*cos(a),.56,.84*sin(a),.076,.12,BRASS,6)
	# Short external access ladder, not a climbable route.
	for x in [-.24,.24]:
		box(x,.73,.82,.055,.88,.055,ZINC)
	for i in 5:
		box(0,.36+i*.17,.82,.51,.05,.055,ZINC)
	for i in 3:
		box(.98,.35+i*.10,-.432,.30,.034,.025,IRON)
	for s in [-1,1]:
		box(s*1.35,.312,1.30,.12,.034,.36,BRASS)
	detail = bake("ServiceDetail")
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yaw = Node3D.new()
	yaw.name = "YawBearing"
	site.add_child(yaw)
	yaw.position = Vector3(0,TOWER_HEIGHT,0)
	yaw.rotation.y = heading
	frame = Node3D.new()
	box(0,.05,-.13,.91,.72,1.39,WHITE)
	box(0,.34,-.20,.76,.19,1.08,ZINC)
	box(0,-.24,-.14,.75,.17,1.11,PLATE)
	box(0,.05,-.87,.70,.53,.18,PLATE)
	for s in [-1,1]:
		for i in 4:
			box(s*.465,.04,-.22-i*.13,.035,.28,.075,IRON)
	box(0,.47,-.54,.18,.13,.19,RED)
	drum(0,0,.60,.28,.38,IRON,16).rotation.x = PI/2.
	var nacelle := bake("Nacelle")
	nacelle.reparent(yaw,false)
	rotor = Node3D.new()
	rotor.name = "VerticalRotor"
	yaw.add_child(rotor)
	rotor.position = Vector3(0,0,.88)
	rotor.rotation.z = angle
	high = _rotor_mesh("RotorNear",8,8)
	low = _rotor_mesh("RotorFar",3,6)
	high.hide()
	detail.hide()

func _rotor_mesh(id: String, segments: int, sides: int) -> MeshInstance3D:
	frame = Node3D.new()
	drum(0,0,.035,.34,.36,ZINC,16).rotation.x = PI/2.
	taper(0,0,.25,.32,.115,.25,WHITE,16).rotation.x = PI/2.
	for i in 3:
		var a := i*TAU/3.
		var collar := drum(-sin(a)*.34,cos(a)*.34,0,.125,.31,PLATE,10)
		collar.rotation.z = a
		_blade(a,segments,sides)
	var mesh := bake(id)
	mesh.reparent(rotor,false)
	return mesh

# Closed elliptical airfoil sections with taper, twist and swept tip.
# Root extends into the collar; the tip has real thickness, not a plane.
func _section(u: float, a: float, index: int, sides: int) -> Vector3:
	var t := index*TAU/float(sides)
	var chord := lerpf(.29,.055,u)
	var thickness := lerpf(.086,.018,u)
	var twist := lerpf(.52,.13,u)
	var p := Vector3(cos(t)*chord,0,sin(t)*thickness).rotated(Vector3.UP,twist)
	p.x += .26*u*u
	p.y = lerpf(.38,RADIUS,u)
	return p.rotated(Vector3.BACK,a)

func _blade(a: float, segments: int, sides: int) -> void:
	for band in 2:
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_smooth_group(-1)
		var start := 0.0 if band==0 else .79
		var finish := .79 if band==0 else 1.0
		var count := segments if band==0 else 2
		for i in count:
			var u := lerpf(start,finish,float(i)/count)
			var v := lerpf(start,finish,float(i+1)/count)
			for j in sides:
				var p := _section(u,a,j,sides)
				var q := _section(u,a,j+1,sides)
				var r := _section(v,a,j,sides)
				var s := _section(v,a,j+1,sides)
				for point in [p,q,r,r,q,s]:
					builder.add_vertex(point)
		var cap_u := 0.0 if band==0 else 1.0
		var center := Vector3(.26*cap_u*cap_u,lerpf(.38,RADIUS,cap_u),0).rotated(Vector3.BACK,a)
		for j in sides:
			var p := _section(cap_u,a,j,sides)
			var q := _section(cap_u,a,j+1,sides)
			for point in ([center,q,p] if band==0 else [center,p,q]):
				builder.add_vertex(point)
		builder.generate_normals()
		var blade := MeshInstance3D.new()
		blade.mesh = builder.commit()
		blade.material_override = w._mat(WHITE if band==0 else RED)
		frame.add_child(blade)

func tick(y, time: float) -> void:
	var dt := 0.0 if clock<0.0 else clampf(time-clock,0.0,.1)
	clock = time
	var distance: float = y.position.distance_squared_to(Vector2(site.position.x,site.position.z))
	var show_detail: bool = distance < 18.0*18.0 and not y.fast_render and not y.indoors
	detail.visible = show_detail
	high.visible = show_detail
	low.visible = not show_detail
	if y.reduced or y.fast_render or y.indoors or distance > 36.0*36.0:
		speed = 0.0
		return
	var target := (1.10+.16*sin(time*.27+phase)) if y.phase=="day" else 0.0
	speed = move_toward(speed,target,dt*.65)
	angle = fposmod(angle+speed*dt,TAU)
	rotor.rotation.z = angle
	yaw.rotation.y = move_toward(yaw.rotation.y,heading+.12*sin(time*.19+phase),dt*.12)
