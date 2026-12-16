extends RefCounted

# Twin rooftop coils. The whole switch house faces north; its southern
# elevation and the sloped breaker plate are what the walking camera sees.
const AXIS := 2.69
const HEIGHT := 6.14
const RIM := 1.23
const TIP := AXIS-RIM-.16
const BUSHING := Vector3(.84,4.72,.66)
const CERAMIC := "#cfcaaf"
const BRASS := "#ffbb4c"
const COPPER := "#e77637"
const LACQUER := "#652e2a"
const ENAMEL := "#296078"
const ICE := "#7cf4ff"

static func build(r):
	r.ladder(1.69,2.15,1.32)
	for k in 7:
		r.box(3.21,.55+k*.18,1.25,1.46,.11,.21,r.STEEL).rotation.x=.32
	for x in [-3.65,-2.9,-2.15]:
		r.box(x,.74,1.29,.66,1.04,.27,r.STEEL)
		r.box(x,.76,1.44,.55,.88,.06,r.ZINC)
		r.box(x,1,1.49,.28,.14,.05,r.DARK)
		r.box(x,.55,1.49,.08,.23,.06,r.trim)
	for side in [-1,1]:
		_coil(r,side)
		# Two feeder pipes enter the bank at the same height as the windings.
		r.drum(1.46*side,3.33,0,.13,1.04,COPPER).rotation.z=PI/2
		for x in [1.23,1.58]:
			r.drum(x*side,3.33,0,.18,.09,r.DARK).rotation.z=PI/2
		# Cable risers and louvres on the exposed south wall.
		r.drum(1.76*side,1.08,-1.28,.115,1.86,COPPER)
		for y in [.42,1.56]:
			r.drum(1.76*side,y,-1.28,.14,.12,r.STEEL)
		r.box(3.14*side,.69,-1.21,1.80,.82,.1,r.DARK)
		for y in [.46,.67,.88]:
			r.box(3.14*side,y,-1.30,1.62,.06,.15,ENAMEL).rotation.x=-.3
	_breaker(r)
	_cooling_intake(r)

static func _coil(r, side:int):
	var x := AXIS*side
	var base: float = r.HEIGHTS[1][0 if side<0 else 2]
	r.drum(x,(base+3.24)*.5,0,1.02,3.24-base,ENAMEL)
	r.drum(x,base+.17,0,1.11,.15,r.DARK)
	for y in [3.17,3.49,5.38]:
		r.drum(x,y,0,1.08,.17,r.STEEL)
	r.drum(x,3.33,0,1.09,.16,BRASS)
	# Ribbed copper barrel framed by four steel stays. Leave generous
	# space between turns so that the silhouette survives a small screen.
	r.drum(x,4.47,0,.66,1.92,LACQUER)
	_winding(r,x)
	for j in 4:
		var theta := (j+.5)*PI/2
		var post := Vector2.from_angle(theta)*1.01
		r.drum(x+post.x,4.45,post.y,.084,1.84,r.STEEL)
		for y in [3.67,5.21]:
			r.drum(x+post.x,y,post.y,.116,.22,CERAMIC)
	r.drum(x,5.53,0,.98,.17,BRASS)
	r.drum(x,5.76,0,.50,.40,r.DARK)
	r.drum(x,5.69,0,.68,.12,ICE)
	# A hollow toroid with a porcelain centre, metal collector and inward tip.
	r.world._torus(r.row,Vector3(x,HEIGHT,0),.43,RIM,"#91b0b9")
	for i in 4:
		var theta := (i+.5)*PI/2
		r.box(x+.83*cos(theta),HEIGHT+.35,.83*sin(theta),.4,.05,.11,r.STEEL).rotation.y=-theta
	r.drum(x,HEIGHT,0,RIM+.016,.16,ENAMEL)
	r.drum(x,HEIGHT,0,RIM+.035,.083,ICE)
	r.drum(x,HEIGHT+.02,0,.38,.72,CERAMIC)
	r.drum(x,HEIGHT+.34,0,.41,.14,r.DARK)
	r.drum(x,HEIGHT+.47,0,.28,.13,BRASS)
	r.drum(x,HEIGHT+.6,0,.18,.16,ICE)
	r.drum((TIP+.13)*side,HEIGHT,0,.135,.26,BRASS).rotation.z=PI/2

# A single continuous raised winding, not a stack of flat disks. Only
# the outer half of the wire is exposed; the rest sits inside the barrel.
static func _winding(r,x:float):
	var wire := SurfaceTool.new()
	wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 73:
		var a := i*TAU/12.+PI/2
		var axis := Vector3(cos(a),0,sin(a))
		var center := Vector3(x,3.54+i*.025,0)+axis*.65
		for j in 5:
			var p := (j-2)*PI/4
			wire.set_normal(axis*cos(p)+Vector3.UP*sin(p))
			wire.add_vertex(center+axis*(.18*cos(p))+Vector3.UP*(.108*sin(p)))
			if i and j:
				var k := i*5+j
				for v in [k-6,k-1,k,k-6,k,k-5]:
					wire.add_index(v)
	_cast(r.world,r.row,wire,COPPER)

static func _cooling_intake(r):
	# A fan with an offset access cover breaks up the south wall.
	r.box(0,1.1,-1.41,2.38,1.43,.14,r.STEEL)
	r.box(-.65,1.1,-1.5,.87,1.23,.09,ENAMEL)
	for y in [.8,1.04,1.28]:
		r.box(-.65,y,-1.56,.57,.085,.045,r.DARK)
	r.drum(.48,1.1,-1.50,.62,.18,r.ZINC).rotation.x=PI/2
	r.drum(.48,1.1,-1.61,.51,.06,r.DARK).rotation.x=PI/2
	for j in 5:
		var a := j*TAU/5.
		r.box(.48+.27*cos(a),1.1+.27*sin(a),-1.655,.41,.145,.05,r.ZINC).rotation.z=a+.30
	r.drum(.48,1.1,-1.7,.15,.06,BRASS).rotation.x=PI/2

static func _cast(world,parent:Node3D,surface:SurfaceTool,paint_color:String):
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.material_override = world._mat(paint_color)
	parent.add_child(part)

static func _breaker(r):
	r.box(0,3.61,0,2.38,.73,1.95,ENAMEL)
	for j in 11:
		r.box((j-5)*.212,3.68,0,.085,.79,2.07,r.STEEL)
	for side in [-1,1]:
		var pin := Vector3(BUSHING.x*side,BUSHING.y,-BUSHING.z)
		r.drum(pin.x,4.32,pin.z,.107,.72,COPPER)
		for k in 3:
			r.drum(pin.x,4.16+k*.18,pin.z,.205,.1,CERAMIC)
		r.drum(pin.x,pin.y-.065,pin.z,.15,.13,BRASS)
	# Tilt a single high-voltage plaque towards the camera. Its lightning
	# silhouette is part of the one opaque bake, not text or a billboard.
	var plate: Node3D = r.world.art.pivot(r.row,"Breaker",Vector3(0,3.91,-1.14))
	plate.rotation.x = .68
	r.world._box(plate,Vector3.ZERO,Vector3(1.53,1.46,.13),BRASS)
	r.world._box(plate,Vector3(0,0,-.076),Vector3(1.37,1.30,.055),r.DARK)
	var shape := PackedVector2Array([Vector2(-.36,.54),Vector2(.11,.54),Vector2(.31,-.08),
		Vector2(.03,-.08),Vector2(.27,-.55),Vector2(-.40,.10),Vector2(-.09,.10)])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(shape):
		surface.set_normal(Vector3.FORWARD)
		surface.add_vertex(Vector3(shape[i].x,shape[i].y,-.11))
	_cast(r.world,plate,surface,"#ffdc61")

# The two towers and the switch room share a single opaque draw. Only a
# passer-by on the north apron needs a local opening through that draw.
var house: MeshInstance3D
var cutaway: ShaderMaterial

func reveal(yard):
	var at := Vector3(yard.position.x,.94,yard.position.y)
	var rel := at-house.position
	if yard.indoors or yard.phase!="day" or absf(rel.x)>5.1 or rel.z>=-1.45 or rel.z< -5.35:
		if cutaway and house.material_override==cutaway:
			house.material_override = null
		return
	if cutaway==null:
		cutaway = ShaderMaterial.new()
		cutaway.shader = preload("res://assets/parts/switch_house.gdshader")
	at.y += .16 if yard.driving else yard.jump_height()
	cutaway.set_shader_parameter("actor",at)
	cutaway.set_shader_parameter("radius",Vector2(1.22,1.24) if yard.driving else Vector2(.76,.98))
	if house.material_override!=cutaway:
		house.material_override = cutaway

# The bolt is a single unshaded ribbon, rebuilt only once per active tick.
# Wire terminals, sparks and path endpoints share exactly the same anchors.
var bolt := ImmediateMesh.new()
var paint := StandardMaterial3D.new()
var rng := RandomNumberGenerator.new()
var eye := Vector3.BACK

func _init():
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	rng.seed = 6301

func redraw(view: Vector3):
	eye = view.normalized() if not view.is_zero_approx() else Vector3.BACK
	bolt.clear_surfaces()
	bolt.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	# Each strike has a bridge between the crowns and a smaller return
	# jumping onto one of the two porcelain bushings on the switchboard.
	var bridge := _path(Vector3.LEFT*TIP,Vector3.RIGHT*TIP,Vector3(0,.66,-.16),10)
	_ribbon(bridge,.09)
	for i in [3,7]:
		var start := bridge[i]
		var end := start+Vector3((i-5)*.24,-.56,.27)
		_ribbon(_path(start,end,Vector3.ZERO,4),.036,true)
	var side := 1. if rng.randf()>.5 else -1.
	var from := Vector3(side*(AXIS-.83),0,.89)
	var to := Vector3(side*BUSHING.x,BUSHING.y-HEIGHT,BUSHING.z)
	_ribbon(_path(from,to,Vector3(0,-.05,.41),7),.056)
	for pole in [-1,1]:
		_glint(Vector3(TIP*pole,0,0))
	bolt.surface_end()

func _path(a:Vector3,b:Vector3,bend:Vector3,count:int) -> PackedVector3Array:
	var points := PackedVector3Array([a])
	var zig := (b-a).cross(eye).normalized()
	var sign_ := -1. if rng.randf()>.5 else 1.
	for j in range(1,count):
		var t := j/float(count)
		var offset := sign_*rng.randf_range(.15,.80)
		if j%3!=2:
			sign_ = -sign_
		points.append(a.lerp(b,t)+bend*sin(t*PI)+zig*offset*a.distance_to(b)/count)
	points.append(b)
	return points

func _ribbon(points:PackedVector3Array,radius:float,taper:=false):
	var last := Vector3.ZERO
	for j in points.size():
		var a := points[maxi(0,j-1)]
		var b := points[j]
		var c := points[mini(points.size()-1,j+1)]
		var wing := (c-a).cross(eye).normalized()*radius
		if taper:
			wing *= 1.-.94*j/(points.size()-1)
		if j:
			# Shared edges avoid pinholes and z fighting around tight turns.
			_quad(a-last,a-last*.32,b-wing*.32,b-wing,Color("#2967ff"),Color("#7affff"))
			_quad(a-last*.32,a+last*.32,b+wing*.32,b-wing*.32,Color.WHITE,Color.WHITE)
			_quad(a+last*.32,a+last,b+wing,b+wing*.32,Color("#7affff"),Color("#2967ff"))
		last = wing

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,left:Color,right:Color):
	bolt.surface_set_color(left)
	bolt.surface_add_vertex(d)
	bolt.surface_add_vertex(a)
	bolt.surface_set_color(right)
	bolt.surface_add_vertex(b)
	bolt.surface_add_vertex(c)
	bolt.surface_add_vertex(b)
	bolt.surface_set_color(left)
	bolt.surface_add_vertex(d)

func _glint(center:Vector3):
	var across := eye.cross(Vector3.UP).normalized()
	if across.is_zero_approx():
		across = Vector3.RIGHT
	var up := eye.cross(across)
	var at := center+eye*.055
	bolt.surface_set_color(Color("#dcffff"))
	for i in 4:
		var arm := (across if i%2 else up)*(1 if i<2 else -1)
		var edge := eye.cross(arm)*.07
		bolt.surface_add_vertex(at-edge)
		bolt.surface_add_vertex(at+edge)
		bolt.surface_add_vertex(at+arm*rng.randf_range(.15,.29))
