extends RefCounted

# A continuous bank, rock skirt, footpaths and vegetation in a single draw
# surface per island. Wind and shallow glints share the ocean's reduced clock.
const Arch := preload("res://scripts/archipelago.gd")
const SOIL := ["#d9b685","#925837","#647d43","#768a96","#b99877","#506837"]
const BANK := ["#ae8264","#604445","#886b50","#434965","#ae6454","#65543e"]
const CAP := ["#f1cc8b","#da9242","#caac76","#d8e6e9","#fae6cd","#97b644"]
const BASALT := "#494552"
const CHALK := "#fff1df"
const BEAM := "#735543"
const RUSH := "#9da847"
var surface := ShaderMaterial.new()
var mesh: SurfaceTool
var rng := RandomNumberGenerator.new()

func sync(clock: float) -> void:
	surface.set_shader_parameter("tide",clock)

func build(w,islands: Node3D) -> void:
	surface.shader = preload("res://assets/parts/foreshore.gdshader")
	for id in Arch.CENTERS.size():
		rng.seed = 76846+id
		mesh = SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		mesh.set_smooth_group(-1)
		_coast(id)
		match id:
			0: _anchor()
			1: _calderas(w)
			2: _lighthouse()
			3: _north()
			Arch.SALT: _salinas(w)
			Arch.MARSH: _marisma(w)
		mesh.generate_normals()
		var tile := MeshInstance3D.new()
		tile.name = "Shore%d"%id
		tile.mesh = mesh.commit()
		tile.material_override = surface
		islands.add_child(tile)

func _at(p: Vector2,h := 0.) -> Vector3:
	return Vector3(p.x,h,p.y)

func _face(a: Vector3,b: Vector3,c: Vector3,tone: Color,water := false,wind := 0.) -> void:
	mesh.set_color(tone)
	mesh.set_uv(Vector2(0.,float(water)))
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	if wind>0.:
		mesh.set_uv(Vector2(wind,0.))
	mesh.add_vertex(c)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color) -> void:
	_face(a,b,c,tone)
	_face(a,c,d,tone)

func _flat(poly: PackedVector2Array,y: float,tone: Color,water := false) -> void:
	var order := Geometry2D.triangulate_polygon(poly)
	for i in range(0,order.size(),3):
		_face(_at(poly[order[i]],y),_at(poly[order[i+1]],y),_at(poly[order[i+2]],y),tone,water)

func _coast(id: int) -> void:
	var poly := Arch.island_polygon(id)
	var bank := Color(BANK[id])
	var cap := Color(CAP[id])
	_flat(poly,0.,Color(SOIL[id]))
	# Three strata descend below the waterline; the wave shader uses this
	# same polyline and the edges never float above the sea.
	var lip := PackedVector3Array()
	var foot := PackedVector3Array()
	var origin: Vector2 = Arch.CENTERS[id]
	for p in poly:
		var out := _at(origin.direction_to(p))
		lip.append(_at(p,rng.randf_range(-.20,-.11))+out*.045)
		foot.append(_at(p,-.82)+out*rng.randf_range(.15,.55))
	for i in poly.size():
		var a := poly[i-1]
		var b := poly[i]
		var shade := rng.randf_range(.0,.13)
		_quad(_at(a),lip[i-1],lip[i],_at(b),cap.darkened(shade))
		_quad(lip[i-1],foot[i-1],foot[i],lip[i],bank.darkened(shade))
		var count := ceili(a.distance_to(b)/1.23)
		for j in count:
			var p := a.lerp(b,(j+rng.randf_range(.15,.82))/count)
			var port: Array = Arch.PORTS[Arch.OLD_ISLAND+id]
			if p.distance_to(port[1])<1.23 or rng.randf()<.28:
				continue
			var r := rng.randf_range(.35,.76) if id!=0 else .19
			_rock(p,r,rng.randf_range(.13,.41),bank.lerp(cap,rng.randf_range(.05,.46)),-.5)

# Irregular ledges with a slanted crown. Also used for rock salt and scree.
func _rock(p: Vector2,r: float,h: float,tone: Color,base := -.04,lean := Vector2.ZERO) -> void:
	var n := 6
	var ring := PackedVector2Array()
	var tilt := rng.randf_range(.0,TAU)
	var shrink := rng.randf_range(.54,.86)
	for i in n:
		ring.append(Vector2.from_angle(tilt+TAU*i/n)*Vector2(r,r*.81)*rng.randf_range(.82,1.13))
	var top := _at(p+lean,base+h)
	for i in n:
		var a := ring[i-1]
		var b := ring[i]
		var rim_a := top+_at(a*shrink,-.13*h+.12*a.y)
		var rim_b := top+_at(b*shrink,-.13*h+.12*b.y)
		_quad(_at(p+a,base),_at(p+b,base),rim_b,rim_a,tone.darkened(rng.randf_range(.11,.29)))
		_face(rim_a,rim_b,top,tone.lightened(rng.randf_range(.0,.10)))

func _rim(shape: Array,reed_bank: bool) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in shape.size():
		var a := Vector2(shape[i-1][0],shape[i-1][1])
		var b := Vector2(shape[i][0],shape[i][1])
		if reed_bank:
			var perp := a.direction_to(b).orthogonal()
			poly.append(a.lerp(b,.13))
			poly.append(a.lerp(b,.37)+perp*rng.randf_range(-.16,.16))
			poly.append(a.lerp(b,.66)+perp*rng.randf_range(-.16,.16))
			poly.append(a.lerp(b,.85))
		else:
			poly.append(b)
	return poly

func _pool(shape: Array,tint: String,rim: String,reed_bank := false) -> void:
	var poly := _rim(shape,reed_bank)
	# Wide, shallow mineral margin and two narrow banks, without intersecting tiles.
	var color := Color(tint)
	var outside := Geometry2D.offset_polygon(poly,.14,Geometry2D.JOIN_MITER)
	if not outside.is_empty():
		_flat(outside[0],.014,Color(rim))
	if not reed_bank:
		for i in poly.size():
			var a := poly[i-1]
			var b := poly[i]
			var dir := (b-a).orthogonal().normalized()*.055
			_quad(_at(a,.024),_at(a+dir,.11),_at(b+dir,.11),_at(b,.024),Color(rim).darkened(.23))
			_quad(_at(a+dir,.11),_at(a+dir*2.7,.015),_at(b+dir*2.7,.015),_at(b+dir,.11),Color(rim).darkened(.12))
	_flat(poly,.024,color.lightened(.18),true)
	var inner := Geometry2D.offset_polygon(poly,-.17,Geometry2D.JOIN_MITER)
	if not inner.is_empty():
		_flat(inner[0],.034,color,true)

# Continuous mitered ribbon, even on bends. The timber deck uses the same
# edge samples on both sides of a joint, with a small gap between boards.
func _path(line: Array,width: float,tint: String,wood := false) -> void:
	var edges: Array[Vector3] = []
	for i in line.size():
		var p := Vector2(line[i][0],line[i][1])
		var prev := line[maxi(0,i-1)] as Array
		var next := line[mini(line.size()-1,i+1)] as Array
		var a := Vector2(prev[0],prev[1]).direction_to(p)
		var b := p.direction_to(Vector2(next[0],next[1]))
		var across := (a+b).normalized().orthogonal()
		var span := width*.5/maxf(.72,across.dot((a if i>0 else b).orthogonal()))
		edges.append(_at(p-across*span,.042))
		edges.append(_at(p+across*span,.042))
	for i in range(2,edges.size(),2):
		var a := edges[i-2]
		var b := edges[i-1]
		var c := edges[i]
		var d := edges[i+1]
		if not wood:
			_quad(a,b,d,c,Color(tint))
			continue
		var n := ceili((a+b).distance_to(c+d)/.63)
		for j in n:
			var first := (j+.04)/n
			var last := (j+.96)/n
			var board := Color(tint).darkened(rng.randf_range(.0,.19))
			_quad(a.lerp(c,first),b.lerp(d,first),b.lerp(d,last),a.lerp(c,last),board)
			if j%4==0:
				for side in [0.,1.]:
					var post := a.lerp(b,side).lerp(c.lerp(d,side),(first+last)*.5)
					_rock(Vector2(post.x,post.z),.105,.25,Color(BEAM))

func _anchor() -> void:
	for i in 6:
		var p := Vector2(-11,-54)+Vector2.from_angle(2.9+.38*i)*1.02
		_rock(p,.16,.18,Color("#a26d45"))

func _calderas(w) -> void:
	w.collision_yard.add_solid(Rect2(-45.51,31.12,2.52,1.08))
	_path([[-43,25.7],[-42.55,27.28],[-41.7,28.2],[-41.45,29.65],[-40.5,31.0]],.95,"#dd9c55")
	_pool([[-45.7,31.0],[-44.2,30.75],[-42.82,31.25],[-42.3,32.31],[-43.58,32.74],[-45.65,32.15]],"#db6723","#e6a543")
	for p: Vector2 in [Vector2(-46.3,31.05),Vector2(-40.6,27.1),Vector2(-39.3,28.3),Vector2(-38.75,29.65),Vector2(-45.4,26.8)]:
		for i in 5:
			_rock(p+Vector2.from_angle(2.4*i)*.47,.36,rng.randf_range(.22,.64),Color(BASALT) if i!=1 else Color("#bc7033"))

func _lighthouse() -> void:
	_path([[60,26.65],[60,28.3],[59.55,29.68],[59.31,31.25],[58.05,31.89]],1.15,"#d4b36e")
	for p: Vector2 in [Vector2(56.45,28.95),Vector2(62.67,28.38),Vector2(61.72,33.02),Vector2(56.1,31.44)]:
		_rock(p,.66,.42,Color("#af9b77"))
		for i in 5:
			var point := p+Vector2.from_angle(2.4*i)*.72
			_tuft(point,.39,Color("#517337"))
			_rock(point,.166,.18,Color("#e7a435"),.0)
	for i in 10:
		var p := Vector2(59.3,33.42)+Vector2(rng.randf_range(-1.,1.),rng.randf_range(-.45,.42))
		_tuft(p,.46,Color("#587e38"))

func _north() -> void:
	_path([[-10,-69.15],[-10.15,-70.48],[-9.55,-71.91],[-9.1,-73.8]],.96,"#cadadc")
	for point: Vector2 in [Vector2(-13.88,-71.44),Vector2(-10.68,-75.1),Vector2(-7.93,-72.6)]:
		for j in 5:
			var p := point+Vector2.from_angle(j*2.4)*.43
			var h := rng.randf_range(.35,.95)
			_rock(p,.42,h,Color("#585877"))
			_rock(p,.33,.13,Color("#d2ebef"),h*.78)
	for i in 31:
		var p := Vector2(-11,-72.2)+Vector2.from_angle(i*2.4)*rng.randf_range(2.4,3.54)
		_rock(p,.17,.13,Color("#d6edec"))

# Pale salt cracks and wider silt runnels are matte. The raised wall and
# water UV are reserved for the six basins with a solid centre.
func _vein(line: Array,half_width: float,tone: Color,edge: Color):
	for i in range(1,line.size()):
		var a: Vector2 = line[i-1]
		var b: Vector2 = line[i]
		var n := a.direction_to(b).orthogonal()*half_width
		var tail := .04 if i==line.size()-1 else .78
		_quad(_at(a-n,.024),_at(a+n,.024),_at(b+n*tail,.024),_at(b-n*tail,.024),tone)
		if i%2:
			_face(_at(a+n,.025),_at(a.lerp(b,.34)+n*2.25,.025),_at(b+n*tail,.025),edge)

func _crust(shape: Array,core: Vector2,tint: String,faults: Array):
	var pan := _rim(shape,false)
	var inside := PackedVector2Array()
	var sand := Color(SOIL[Arch.SALT])
	var salt := Color(tint)
	for i in pan.size():
		inside.append(pan[i].lerp(core,.23+.13*cos(i*2.3)))
	_flat(inside,.008,salt)
	# Feather back into the same soil as the island. The raised lip and
	# continuous pale outline belong to the inaccessible wet basins.
	mesh.set_uv(Vector2.ZERO)
	for i in pan.size():
		var a := pan[i-1]
		var b := pan[i]
		for p in [a,b,inside[i],inside[i],inside[i-1],a]:
			mesh.set_color(sand if p==a or p==b else salt)
			mesh.add_vertex(_at(p,.008))
		if i%2==0:
			continue
		var drift := a.lerp(b,.48).lerp(core,.22)
		_face(_at(a.lerp(b,.18),.014),_at(a.lerp(b,.81),.014),_at(drift,.014),Color("#ebc7a8"))
		for j in 3:
			var p := a.lerp(b,.19+.17*j)
			var q := p.lerp(drift,.61 if j==0 else .35)
			_face(_at(p,.019),_at(p.lerp(b,.15),.019),_at(q,.019),Color(CHALK))
	for line in faults:
		_vein(line,.029,Color("#b37d6d"),Color("#fce2c3"))

func _silt(shape: Array,low: Vector2,clay: String,cuts: Array):
	var bank := _rim(shape,true)
	var damp := PackedVector2Array()
	var sheen := PackedVector2Array()
	for i in bank.size():
		var p := bank[i]
		damp.append(p.lerp(low,.23+.105*sin(i*1.4)+.09*cos(i*.56)))
		# Only the shallow centre around the lilies stays green. On the
		# walkable flats the silt tongues extend all the way to the reeds.
		sheen.append(p.lerp(low,.53+.12*sin(i*.9)))
	_flat(bank,.008,Color("#6a783d"))
	_flat(damp,.013,Color(clay))
	_flat(sheen,.018,Color("#537460"))
	for line in cuts:
		_vein(line,.092,Color("#405d51"),Color("#88905b"))

func _salinas(w) -> void:
	# Two evaporation terraces flank the spine, from intake blue to mature
	# coral. The north-west shelf is reserved for the salt mill and its sails.
	_path([[-30,-67.85],[-30.45,-70.2],[-31.4,-72.2],[-33.35,-73.6],[-35.35,-74.68],[-38.88,-74.84],[-40.4,-73.53]],1.32,"#f7d8af")
	_crust([[-41.8,-73.2],[-40.2,-72.43],[-38.6,-72.65],[-37.8,-71.46],[-40.24,-70.66],[-42.27,-71.8]],Vector2(-40.31,-71.65),"#daa68d",[
		[Vector2(-41.98,-71.88),Vector2(-41.48,-72.14),Vector2(-41.16,-71.91),Vector2(-40.56,-72.11),Vector2(-40.2,-72.43)],
		[Vector2(-41.16,-71.91),Vector2(-41.12,-71.50),Vector2(-40.67,-71.10),Vector2(-40.22,-71.29)],
		[Vector2(-40.56,-72.11),Vector2(-40.32,-71.58),Vector2(-39.68,-71.44),Vector2(-39.09,-71.75),Vector2(-38.23,-71.61)],
		[Vector2(-39.09,-71.75),Vector2(-39.19,-72.31),Vector2(-39.61,-72.45)]
	])
	_pool([[-37.06,-72.76],[-34.34,-72.85],[-32.61,-71.74],[-33.7,-69.12],[-36.5,-70.68]],"#eb9983",CHALK)
	_pool([[-36.21,-76.94],[-33.53,-78.18],[-31.84,-77.45],[-32.78,-74.54],[-34.8,-75.66],[-36.34,-75.57]],"#bf5770",CHALK)
	_pool([[-31.11,-77.41],[-28.05,-76.54],[-28.47,-74.46],[-30.67,-73.12],[-31.96,-74.55]],"#e77978",CHALK)
	_pool([[-31.37,-80.63],[-28.88,-80.36],[-26.18,-78.34],[-27.75,-77.28],[-31.18,-78.25]],"#c8516b",CHALK)
	_crust([[-27.25,-76.62],[-25.71,-78.24],[-23.69,-77.48],[-24.4,-75.56],[-27.47,-74.56]],Vector2(-25.65,-76.75),"#dcae92",[
		[Vector2(-27.27,-75.68),Vector2(-26.59,-75.92),Vector2(-26.22,-76.56),Vector2(-26.66,-77.13)],
		[Vector2(-26.59,-75.92),Vector2(-26.27,-75.42),Vector2(-25.76,-75.27)],
		[Vector2(-26.22,-76.56),Vector2(-25.52,-76.63),Vector2(-25.18,-77.19),Vector2(-25.46,-77.90)],
		[Vector2(-25.18,-77.19),Vector2(-24.69,-77.07),Vector2(-24.16,-77.28)],
		[Vector2(-25.52,-76.63),Vector2(-25.04,-76.05),Vector2(-24.53,-76.12)]
	])
	_pool([[-29.47,-72.84],[-26.49,-73.57],[-26.96,-70.91],[-28.91,-69.96],[-29.85,-71.3]],"#75bcbb",CHALK)
	for bed: Rect2 in [Rect2(-36.65,-72.52,2.38,1.62),Rect2(-35.6,-77.1,2.94,1.15),Rect2(-31.23,-76.42,2.57,2.21),Rect2(-29.35,-72.73,2.33,1.55),Rect2(-30.8,-80.25,2.3,1.87)]:
		w.collision_yard.add_solid(bed)
	for point: Vector2 in [Vector2(-43,-75.5),Vector2(-41.22,-79.82),Vector2(-36.49,-79.65),Vector2(-33.81,-79.79),Vector2(-25.08,-70.45),Vector2(-27.76,-68.86),Vector2(-36.65,-73.4),Vector2(-31.76,-69.59)]:
		var big := point.y< -77. or point.x< -42.
		var r := rng.randf_range(.83,1.34) if big else rng.randf_range(.52,.87)
		_rock(point,r,.44*r,Color("#e7a394"))
		_rock(point,r*.79,.39*r,Color("#f9dcc5"),.21*r)
		var heading := rng.randf_range(.0,TAU)
		for j in rng.randi_range(3,6):
			var ray := Vector2.from_angle(heading+2.4*j)
			var h := r*rng.randf_range(.58,1.68)
			var crown := _at(point+ray*r*.77,h+r*.68)
			var base := point+ray*r*.36
			var width := rng.randf_range(.17,.33)*r
			var color := Color("#bacfd1") if j%3==0 else Color("#e9bfb5")
			for k in 5:
				var a := _at(Vector2.from_angle(TAU*(k-1)/5.)*width)
				var b := _at(Vector2.from_angle(TAU*k/5.)*width)
				var tip := _at(base+ray*r*.34,h+r*.33)
				var tone := color.lightened(rng.randf_range(.0,.42))
				_quad(_at(base,.15)+a,_at(base,.15)+b,tip+b,tip+a,tone)
				_face(tip+a,tip+b,crown,tone.lightened(.46))
		w.collision_yard.add_solid(Rect2(point-Vector2.ONE*.53,Vector2.ONE*1.06))
	for p: Vector2 in [Vector2(-37.45,-73.7),Vector2(-30.33,-77.85),Vector2(-34.55,-74.5),Vector2(-32.8,-69.49),Vector2(-42.82,-73.55),Vector2(-28.5,-69.36)]:
		for j in 10:
			var r := rng.randf_range(.06,.17)
			_rock(p+Vector2.from_angle(j*2.4)*rng.randf_range(.1,.77),r,r*1.17,Color(CHALK))

func _tuft(p: Vector2,size: float,green: Color) -> void:
	for i in 8:
		var direction := Vector2.from_angle(2.4*i)
		var foot := p+direction*size*.14
		var tip := foot+direction*size*rng.randf_range(.10,.62)
		var side := direction.orthogonal()*size*.063
		var color := green.lightened(rng.randf_range(0.,.26))
		_face(_at(foot-side),_at(foot+side),_at(tip,size*rng.randf_range(.54,1.16)),color,false,size)

func _marisma(w) -> void:
	# The wheel on the west bank dips into the first pool at z=30.7.
	_pool([[-23.2,30.75],[-20.8,30.39],[-18.28,30.64],[-17.42,31.96],[-18.32,32.77],[-20.73,32.39],[-22.3,32.75],[-23.31,31.48]],"#397c70","#b9a557",true)
	_silt([[-17.87,29.17],[-16.29,27.77],[-14.05,28.55],[-12.6,28.13],[-11.47,29.36],[-12.15,31.04],[-13.73,31.72],[-15.17,31.08],[-16.32,31.15]],Vector2(-13.22,29.79),"#826746",[
		[Vector2(-13.83,29.82),Vector2(-14.63,29.75),Vector2(-15.11,29.19),Vector2(-16.28,28.74)],
		[Vector2(-14.63,29.75),Vector2(-14.93,30.22),Vector2(-15.56,30.36)],
		[Vector2(-12.74,29.54),Vector2(-12.51,29.02),Vector2(-12.10,28.86)]
	])
	_silt([[-16.65,32.41],[-15.68,31.68],[-13.55,32.27],[-12.83,33.81],[-14.45,34.9],[-16.94,35.18],[-18.04,33.56]],Vector2(-15.53,34.29),"#766041",[
		[Vector2(-16.12,34.19),Vector2(-16.65,34.01),Vector2(-17.07,33.31),Vector2(-17.38,33.32)],
		[Vector2(-15.13,33.94),Vector2(-14.76,33.54),Vector2(-14.01,33.5),Vector2(-13.56,33.09)]
	])
	_silt([[-10.71,29.3],[-9.22,29.65],[-7.6,28.98],[-6.84,30.29],[-8.37,31.95],[-10.49,31.35]],Vector2(-8.67,30.25),"#826d49",[
		[Vector2(-8.39,30.52),Vector2(-8.02,30.86),Vector2(-8.31,31.37)],
		[Vector2(-8.02,30.86),Vector2(-7.84,30.43),Vector2(-7.38,30.22)]
	])
	_path([[-15,25.79],[-15.24,28.45],[-16.27,30.14],[-16,31.52],[-14.38,33.08],[-12.4,33.28],[-10.58,32.5]],1.35,"#c09365",true)
	w.collision_yard.add_solid(Rect2(-22.15,30.87,3.29,1.26))
	for tree in [Vector3(-23.72,1.06,29.51),Vector3(-18.91,.73,26.87),Vector3(-11.35,.98,27.63),Vector3(-8.09,.61,28.14),Vector3(-23.19,.74,33.44)]:
		var center := Vector2(tree.x,tree.z)
		_tree(center,tree.y)
		w.collision_yard.add_solid(Rect2(center-Vector2.ONE*.44,Vector2.ONE*.88))
	for center: Vector2 in [Vector2(-16.9,26.81),Vector2(-13.21,26.55),Vector2(-22.58,31.64),Vector2(-18.43,31.36),Vector2(-16.77,33.36),Vector2(-13.68,30.85),Vector2(-12.15,29.47),Vector2(-9.46,30.6),Vector2(-10.86,34.37),Vector2(-20.4,33.34),Vector2(-23.2,27.95),Vector2(-14.88,35.63)]:
		for i in 9:
			var p := center+Vector2.from_angle(i*2.4)*rng.randf_range(.11,.8)
			_tuft(p,rng.randf_range(.52,.94),Color(RUSH) if i%2 else Color("#447b46"))
			if i%2:
				var h := rng.randf_range(.56,.97)
				_rock(p,.025,h,Color("#5f7632"))
				_rock(p,.057,.27,Color("#aa6636"),h*.91)
	for center: Vector2 in [Vector2(-19.8,31.81),Vector2(-13.22,29.79),Vector2(-15.53,34.29),Vector2(-8.67,30.25)]:
		for i in 5:
			var p := center+Vector2.from_angle(i*2.4)*.38
			_rock(p,.23,.03,Color("#95b744"),.027)
			if i==2:
				_rock(p,.12,.1,Color("#f6cfc2"),.05)

func _tree(at: Vector2,size: float) -> void:
	var bark := Color("#614334")
	var angle := rng.randf_range(.0,TAU)
	var lean := Vector2.from_angle(angle)*.34
	for k in 7:
		var ray := Vector2.from_angle(k*TAU/7.+angle)
		var root := ray*size*rng.randf_range(.52,.98)
		_rock(at+root,.15*size,.88*size,bark,-.02,-root*.93+lean*.42)
	_rock(at,.24*size,2.1*size,bark,-.02,lean)
	for k in 6:
		var ray := Vector2.from_angle(angle+k*2.4)
		var offset := ray*size*rng.randf_range(.47,.86)
		var base := size*rng.randf_range(1.33,1.82)
		_rock(at+lean*.47,.12*size,1.18*size,bark,.87*size,offset)
		_rock(at+offset+lean,.93*size,size*rng.randf_range(.76,1.28),Color("#347051") if k%2 else Color("#58833e"),base,ray*.19)
		if k%2:
			_rock(at+lean+offset*1.63,.43*size,.57*size,Color("#358068"),base*.96,ray*.19)
	_rock(at+lean,.88*size,1.04*size,Color("#719e42"),2.07*size)

var gangways: Array[MeshInstance3D] = []

# Hinge the outboard leaf down into the water: raising it toward the camera
# would hide the boat at the southern islands. Position-based so a saved boat
# underneath the boards also has clearance on its first frame.
func clear_gangways(boat,instant: bool) -> void:
	for i in gangways.size():
		var jetty := gangways[i]
		var land: Vector2 = Arch.PORTS[i][1]
		var berth: Vector2 = Arch.PORTS[i][2]
		if not boat.occupied or boat.at.distance_squared_to(land)>49.:
			if jetty.rotation.x!=0.:
				jetty.rotation.x = 0.
			continue
		var span := land.distance_to(berth)-.76
		if span<1.6:
			continue # Ancla and the cemetery have fixed, shore-only steps.
		var dir := land.direction_to(berth)
		var offset: Vector2 = boat.at-land
		var across := absf(offset.cross(dir))
		var along := offset.dot(dir)
		var fold := (1.-smoothstep(1.5,2.25,across))*(1.-smoothstep(span-.66,span+.56,along))
		jetty.rotation.x = 1.48*(float(fold>.10) if instant else fold)

# One draw call and one touch target each. Board spacing follows the real
# distance between each landing and its mooring, even on the tiny Ancla.
func pier(w,i: int) -> MeshInstance3D:
	var land: Vector2 = Arch.PORTS[i][1]
	var berth: Vector2 = Arch.PORTS[i][2]
	var line := land.direction_to(berth)
	var span := land.distance_to(berth)-.76
	var shape := Node3D.new()
	if span>1.6:
		w._cyl(shape,Vector3(0,-.077,0),.135,1.98,"#23464d",10).rotation.z = PI*.5
		for side in [-1,1]:
			w._cyl(shape,Vector3(.96*side,-.077,0),.17,.145,"#f1bc54",10).rotation.z = PI*.5
	var count := maxi(2,ceili(span/.34))
	var pitch := span/count
	for j in count:
		var z := pitch*(j+.5)
		var plank: String = ["#ae8255","#b49065","#966c4a","#b88656"][(i+j)%4]
		w._box(shape,Vector3(0,-.045,z),Vector3(1.7,.157,pitch-.025),plank)
	for side in [-1,1]:
		var x: float = .755*side
		w._box(shape,Vector3(x,-.155,span*.5),Vector3(.142,.15,span+.036),"#425058")
		var posts := 1 if span<.75 else 2
		for j in posts:
			var z := span-.135 if j==0 else .19
			w._cyl(shape,Vector3(x,.06,z),.117,.60,"#5a4034",9)
			w._cyl(shape,Vector3(x,.23,z),.124,.172,"#266169",9)
			w._cyl(shape,Vector3(x,.37,z),.145,.066,"#f1bc54",9)
		if posts==2:
			var a := Vector3(x,.28,.19)
			var b := Vector3(x,.28,span-.135)
			var mid := a.lerp(b,.5)-Vector3.UP*.13
			for tip in [a,b]:
				var rope: MeshInstance3D = w._cyl(shape,mid.lerp(tip,.5),.026,mid.distance_to(tip),"#e0c58f",6)
				rope.quaternion = Quaternion(Vector3.UP,mid.direction_to(tip))
			w._torus(shape,Vector3(x*1.14,-.24,span*.48),.17,.292,"#293743")
			shape.get_child(-1).rotation.z = PI*.45
	var jetty := MeshInstance3D.new()
	jetty.name = "PlayerBerth%d"%i
	jetty.mesh = w.batches.bake(shape)
	shape.free()
	jetty.position = _at(land)
	jetty.rotation.y = atan2(line.x,line.y)
	gangways.append(jetty)
	return jetty

# A rusted capstan marked by a yellow lifting eye. All sites share the mesh;
# the existing recovery machine owns pickup, visibility and persistence.
func capstan(w) -> Mesh:
	var shape := Node3D.new()
	w._cyl(shape,Vector3(0,-.13,0),.52,.38,"#455863",10)
	w._cyl(shape,Vector3(0,.066,0),.48,.088,"#a95831",10)
	w._cyl(shape,Vector3(0,.185,0),.25,.25,"#795042",10)
	for j in 3:
		w._torus(shape,Vector3(0,.135+.063*j,0),.22,.32,"#b58f6e")
	w._cyl(shape,Vector3(0,.328,0),.32,.08,"#3e726f",10)
	w._torus(shape,Vector3(0,.463,0),.098,.177,"#ffc24e")
	shape.get_child(-1).rotation.x = PI*.5
	for i in 6:
		var p := Vector2.from_angle(i*TAU/6.)*.396
		w._cyl(shape,_at(p,.115),.048,.053,"#f9c462",6)
	var model: Mesh = w.batches.bake(shape)
	shape.free()
	return model
