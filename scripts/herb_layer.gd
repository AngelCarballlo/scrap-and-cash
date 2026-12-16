extends RefCounted

# Each district has one opaque mesh. Collect supports with the old terrain
# pass, then reject footprints after the works and playfield are assembled.
const Road := preload("res://scripts/road.gd")
const CivicRoads := preload("res://scripts/civic_roads.gd")
const Rows := preload("res://scripts/industrial_rows.gd")
const Pump := preload("res://scripts/pump_station.gd")
const Coast := preload("res://scripts/coast.gd")
const Wrecks := preload("res://scripts/wrecks.gd")
const Workyard := preload("res://scripts/workyard_art.gd")
const Drift := preload("res://assets/parts/herb_wind.gdshader")
const ROOT := ["#394a2b","#2c4a2c","#354d41","#594f32","#544b30"]
const BLADE := ["#7d9c48","#79964b","#789284","#988b50","#92884f"]
const TIP := ["#afd078","#b8b969","#b6cbb1","#c7b67d","#c5aa73"]

var queued: Array[Array] = [[],[],[],[],[]]
var material := ShaderMaterial.new()
var bluffs: Array[PackedVector2Array] = []

func verge(at: Vector2,id: int,shade: float,leaves: PackedFloat32Array,tall: bool) -> void:
	queued[id].append([at,shade,leaves,tall])

func reeds(at: Vector2,height: float) -> void:
	queued[1].append([at,height])

func wind(t: float) -> void:
	material.set_shader_parameter("wind_clock",t)

# Broad, staggered seams of low growth in the yard, not a line of repeated props.
func _yard_seams() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 62431
	for at in [Vector2(-23.,9.9),Vector2(-22.45,11.6),Vector2(-21.22,12.41),
			Vector2(-16.18,11.83),Vector2(-17.45,11.73),Vector2(-19.17,11.28),
			Vector2(18.9,2.6),Vector2(20.42,3.65),Vector2(20.57,5.83),
			Vector2(-15.75,-8.03),Vector2(-16.46,-7.37),
			Vector2(-20.57,-5.04),Vector2(-19.98,-5.8)]:
		for i in rng.randi_range(3,5):
			var p: Vector2 = at+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.09,.66)
			verge(p,0,rng.randf_range(-.10,.13),sprigs(rng),i==1)

# Keep the same original call order so decoration RNG never moves a stone.
static func sprigs(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in rng.randi_range(4,7):
		result.append_array(PackedFloat32Array([rng.randf_range(0.,TAU),rng.randf_range(.018,.19),
			rng.randf_range(.10,.24),rng.randf_range(.17,.43),rng.randf_range(.027,.073)]))
	return result

func bake(parent: Node3D,y,service_tracks: Array) -> void:
	_yard_seams()
	# More height follows two wet seams, without planting on either landing.
	for p in [Vector2(-68.85,1.25),Vector2(-68.14,1.62),Vector2(-67.85,2.48),
			Vector2(-60.33,6.18),Vector2(-59.75,6.53),Vector2(-58.6,7.48),
			Vector2(-50.27,14.72),Vector2(-49.6,14.93),Vector2(-49.43,15.6)]:
		reeds(p,1.52+.20*cos(p.y*2.13))
	for i in Road.BLUFFS.size():
		bluffs.append(Road.bluff(i))
	material.shader = Drift
	var layer := Node3D.new()
	layer.name = "HerbLayer"
	parent.add_child(layer)
	for id in queued.size():
		var mesh := SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		mesh.set_smooth_group(-1)
		var present := false
		for cluster: Array in queued[id]:
			var at: Vector2 = cluster[0]
			var wet := cluster.size()==2
			if not _clear(at,id,.58 if wet else .52,y,service_tracks):
				continue
			if wet:
				_rush(mesh,at,cluster[1])
			else:
				_tuft(mesh,at,id,cluster[1],cluster[2],cluster[3])
			present = true
		if present:
			mesh.generate_normals()
			var batch := MeshInstance3D.new()
			batch.name = "District%d"%id
			batch.mesh = mesh.commit()
			batch.material_override = material
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.extra_cull_margin = .12
			layer.add_child(batch)
		queued[id].clear()
	bluffs.clear()

func _clear(at: Vector2,id: int,radius: float,y,service_tracks: Array) -> bool:
	if Road.reserved(at) or Rows.on_apron(at) or y.starter_paving_contains(at):
		return false
	var poly := Road.contour(id)
	for axis in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var p: Vector2 = at+axis*radius
		if not Geometry2D.is_point_in_polygon(p,poly):
			return false
		for ring in bluffs:
			if Geometry2D.is_point_in_polygon(p,ring):
				return false
		if id==1 and (Wrecks.reserved(p) or Workyard.bank_floor(p)):
			return false
	if id==1:
		if Pump.reserved(at) or Pump.CROSS.grow(radius).has_point(at) or Pump.SPUR.grow(radius).has_point(at) or Pump.THRESHOLD.grow(radius).has_point(at):
			return false
		for lane: Array in service_tracks:
			for i in range(1,lane.size()):
				var a: Vector3 = lane[i-1]
				var b: Vector3 = lane[i]
				if _near_segment(at,Vector2(a.x,a.y),Vector2(b.x,b.y),maxf(a.z,b.z)+radius):
					return false
	if id==0:
		if Coast.CORRAL.grow(.65).has_point(at) or Rect2(7.7,16.65,3.1,3.45).grow(radius).has_point(at):
			return false
		# The tow rope, rollers and pad of the north depot are not another planter.
		if _near_segment(at,Vector2(-14.36,-3.62),Vector2(-8.47,-6.70),.66+radius):
			return false
		for road: Array in CivicRoads.ROUTES:
			var width: float = CivicRoads.DISTANCE_RANGE/road[0]+radius
			for i in range(1,road[1].size()):
				if _near_segment(at,road[1][i-1],road[1][i],width):
					return false
	for rect: Rect2 in y.solids:
		if rect.grow(radius).has_point(at):
			return false
	for i in Wrecks.CENTERS.size():
		if Wrecks.bounds(i).grow(radius).has_point(at):
			return false
	for site: Dictionary in y.sites:
		if at.distance_squared_to(site.at)<3.7:
			return false
	for cache: Array in Coast.CACHES:
		if at.distance_squared_to(cache[0])<1.7:
			return false
	return true

static func _near_segment(p: Vector2,a: Vector2,b: Vector2,radius: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)<radius*radius

static func _point(mesh: SurfaceTool,p: Vector3,tint: Color,bend: float,stiffness: float) -> void:
	mesh.set_color(tint)
	mesh.set_uv(Vector2(bend,stiffness))
	mesh.add_vertex(p)

# A two-segment blade with optional folded middle. Long leaves have a
# shallow crease and tip, not a straight bar or a camera-facing card.
static func _leaf(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,across: Vector3,colors: Array,weights: Vector3,breeze: float,folded: bool) -> void:
	var start := across*.56
	var center := across*.67
	var al := a-start
	var ar := a+start
	var bl := b-center
	var br := b+center
	var ridge := b+Vector3.UP*across.length()*.53
	var root: Color = colors[0]
	var leaf: Color = colors[1]
	var edge: Color = colors[2]
	_point(mesh,al,root,weights.x,breeze)
	_point(mesh,br,leaf,weights.y,breeze)
	_point(mesh,ar,root,weights.x,breeze)
	_point(mesh,al,root,weights.x,breeze)
	if folded:
		_point(mesh,bl,leaf.darkened(.14),weights.y,breeze)
		_point(mesh,ridge,leaf.lightened(.09),weights.y,breeze)
		_point(mesh,al,root,weights.x,breeze)
		_point(mesh,ridge,leaf.lightened(.09),weights.y,breeze)
		_point(mesh,br,leaf,weights.y,breeze)
		_point(mesh,bl,leaf.darkened(.14),weights.y,breeze)
		_point(mesh,c,edge,weights.z,breeze)
		_point(mesh,ridge,leaf.lightened(.09),weights.y,breeze)
		_point(mesh,ridge,leaf.lightened(.09),weights.y,breeze)
	else:
		_point(mesh,bl,leaf,weights.y,breeze)
		_point(mesh,br,leaf,weights.y,breeze)
		_point(mesh,bl,leaf,weights.y,breeze)
	_point(mesh,c,edge,weights.z,breeze)
	_point(mesh,br,leaf,weights.y,breeze)

static func _basis(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

static func _side(d: Vector3) -> Vector3:
	return Vector3(-d.z,0,d.x)

static func _tuft(mesh: SurfaceTool,at: Vector2,id: int,shade: float,leaves: PackedFloat32Array,tall: bool) -> void:
	var root := Vector3(at.x,.014,at.y)
	var stalk := Color(ROOT[id])
	var blade := Color(BLADE[id]).lightened(shade)
	var tip := Color(TIP[id]).lightened(shade*.64)
	for i in range(0,leaves.size(),5):
		var d := _basis(leaves[i])
		var base := root+d*leaves[i+1]*.59
		var large := tall and i%15!=10
		var reach := leaves[i+2]*(1.40 if large else 1.16)
		var height := leaves[i+3]*(1.59 if large else (.96 if id in [0,1] else .79))
		var middle := base+Vector3.UP*(height*.82)+d*reach*.42
		var point := base+Vector3.UP*height*(.60 if large and i%10==0 else .96)+d*reach+Vector3(.02,0,.014)
		var width := leaves[i+4]*(1.62 if large else 1.44)
		_leaf(mesh,base,middle,point,_side(d)*width,[stalk,blade,tip],Vector3(0,.40,1),.57 if large else .34,large)

static func _rush(mesh: SurfaceTool,at: Vector2,raw_height: float) -> void:
	var root := Vector3(at.x,.016,at.y)
	var angle := fposmod(at.x*2.16-at.y*.73,TAU)
	var green := Color("#849850")
	var straw := Color("#c4b771")
	var mud := Color("#314927")
	for i in 4 if raw_height>1.30 else 3:
		var d := _basis(angle+i*2.39)
		var side := _side(d)
		var base := root+d*(.05+.062*i)
		var h := clampf(raw_height*(.68-.089*i)+.12*sin(angle+i),.40,1.10)
		var hinge := base+Vector3.UP*h*.58+d*.072
		var head := base+Vector3.UP*h+d*(.127+.026*i)
		_leaf(mesh,base,hinge,head,side*.046,[mud,green,straw],Vector3(0,.37,.88),.83,false)
		# One long lateral leaf runs down the stem; the other catches the wind.
		for sign_ in [-1,1]:
			var leaf := base+Vector3.UP*(h*(.21 if sign_==1 else .36))
			var bow: Vector3 = leaf+side*sign_*.151+Vector3.UP*.253
			_leaf(mesh,leaf,bow,leaf+side*sign_*.292+Vector3.UP*(.18 if sign_==1 else .045),
				d*.089,[mud,green,straw],Vector3(.12,.48,.89),.83,false)
		if i>=2 and (i==3 or sin(angle)<.06):
			continue
		var chestnut := Color("#81572f").lerp(Color("#a7864c"),.5+.5*sin(angle+i))
		var point := head+.184*Vector3.UP+d*.038
		var belly := head+.069*Vector3.UP+d*.012
		for across in [side,d]:
			_leaf(mesh,head,belly,point,across*.070,[chestnut.darkened(.23),chestnut,chestnut.lightened(.20)],
				Vector3(.88,.91,.96),.83,false)
