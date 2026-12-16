extends RefCounted

# Stable save indices. Only the first protects a charging bay; the other five keep their original placement.
const CENTERS := [Vector2(-38.27,-5.66),Vector2(-53,-12),Vector2(46,2),Vector2(56,-10),Vector2(-20,-40),Vector2(-34,-41)]
const LEVEL := [1,2,2,3,1,3]
const NAMES := ["","Palé roto","Reja oxidada","Bloque de motor"]
const COLORS := ["","#ffbf56","#5adacc","#bf9bff"]
const HALF := Vector2(1.69,.55)

const T01_LANE := Rect2(-44.6,-9.6,4,10.6)
# The settling channel already supplies the eastern side.
const BAY_RAILS := [Rect2(-40.57,-10.65,.60,5.63),Rect2(-40.57,-10.65,4.0,.72)]
const CHARGING_BAY := Rect2(-40.57,-10.65,4.0,5.63)
const CHARGER := Vector2(-38.27,-8.88)
const CHARGER_EXIT := Vector2(-38.27,-3.)
const BIKE_EXIT := Vector2(-35.92,-2.61)
const WALK_EXIT := Vector2(-40.44,-3.15)

static func bounds(i: int) -> Rect2:
	return Rect2(CENTERS[i]-HALF,HALF*2)

static func build(world,i: int) -> Node3D:
	if i==0:
		return _build_bay_gate(world)
	var root := Node3D.new()
	world.stage.add_child(root)
	var p: Vector2 = CENTERS[i]
	root.position = Vector3(p.x,.12,p.y)
	var level: int = LEVEL[i]
	var tint: String = COLORS[level]
	world._contact(root,Vector3.ZERO,Vector2(4.7,1.86))
	for side in [-1,1]:
		world._box(root,Vector3(side*1.52,.47,0),Vector3(.22,1.08,.88),"#343841")
		world._box(root,Vector3(side*1.52,1.04,0),Vector3(.24,.09,.91),tint)
		for j in 3:
			world._box(root,Vector3(side*1.52,.22+j*.28,.451),Vector3(.21,.105,.032),tint).rotation.z = .38
	match level:
		1:
			for z in [-.27,.28]:
				world._box(root,Vector3(0,.27,z),Vector3(3.0,.38,.15),"#663927")
			for j in 9:
				var x := (j-4)*.325
				var board = world._box(root,Vector3(x,.48,0),Vector3(.29,.12,1.07),"#bc6b39" if j%2 else "#df9654")
				board.rotation.x = sin(j*4.)*.23
				world._cyl(root,Vector3(x,.56,.27),.037,.04,"#252630",8)
			world._box(root,Vector3(-.25,.78,0),Vector3(2.42,.19,.3),"#8c4c28").rotation.z = .19
		2:
			for x in range(-5,6):
				world._cyl(root,Vector3(x*.25,.56,0),.066,1.15,"#92503a",8).rotation.z = sin(x*1.7)*.09
			for y in [.17,.95]:
				world._box(root,Vector3(0,y,.034),Vector3(2.98,.14,.26),"#516879")
			for side in [-1,1]:
				world._box(root,Vector3(side*.69,.58,.21),Vector3(1.62,.105,.09),"#be6539").rotation.z = side*.48
		3:
			world._box(root,Vector3(0,.46,0),Vector3(2.78,.91,1.02),"#434857")
			for j in range(-2,3):
				world._cyl(root,Vector3(j*.5,.94,0),.212,.21,"#a79681")
				world._cyl(root,Vector3(j*.5,1.05,0),.15,.023,"#182338")
				world._box(root,Vector3(j*.5,.47,.54),Vector3(.11,.73,.11),"#994531")
	world._box(root,Vector3(0,.61,.57),Vector3(.86,.43,.09),"#122135")
	for j in level:
		world._box(root,Vector3((j-(level-1)*.5)*.19,.61,.63),Vector3(.107,.24,.036),tint).material_override = world._mat(tint,true)
	return root

static func reserved(at: Vector2) -> bool:
	if CHARGING_BAY.grow(.40).has_point(at) or bounds(0).grow(.62).has_point(at) or T01_LANE.has_point(at):
		return true
	for rail: Rect2 in BAY_RAILS:
		if rail.grow(.36).has_point(at):
			return true
	return false

const Art := preload("res://scripts/workyard_art.gd")
const BAY_FRAME := [BAY_RAILS[0],BAY_RAILS[1],Rect2(Art.SILT_BANK-Art.BANK_SIZE*.5,Art.BANK_SIZE)]

static func _inside_edge(at: Vector2,wall: Rect2) -> bool:
	# Leave poses exactly on their legal stop, as recorded by the movement sweep.
	return at.x>wall.position.x and at.x<wall.end.x and at.y>wall.position.y and at.y<wall.end.y

static func needs_bay_repark(at: Vector2,mounted: bool) -> bool:
	if CHARGING_BAY.has_point(at) or _inside_edge(at,bounds(0).grow(.58 if mounted else .18)):
		return true
	for wall: Rect2 in BAY_FRAME:
		var padded := wall.grow(.18)
		if mounted:
			padded=padded.grow(.42)
		if _inside_edge(at,padded):
			return true
	return false

static func _cuts_wall(from: Vector2,to: Vector2,wall: Rect2) -> bool:
	var edge := wall.grow(.18)
	if _inside_edge(from,edge):
		return false # An old pose inside a solid is allowed to leave it.
	var slab := AABB(Vector3(edge.position.x,-1.,edge.position.y),Vector3(edge.size.x,2.,edge.size.y))
	return slab.intersects_segment(Vector3(from.x,0,from.y),Vector3(to.x,0,to.y))!=null

# Climbing into or out of a vehicle otherwise jumps straight to the
# chosen pose. Apply the bay's real barriers to that short movement too.
static func crosses_bay(from: Vector2,to: Vector2,closed: bool) -> bool:
	if not CHARGING_BAY.grow(2.18).intersects(Rect2(from,to-from).abs().grow(.01)):
		return false
	if closed and (CHARGING_BAY.has_point(to) and not CHARGING_BAY.has_point(from) or _cuts_wall(from,to,bounds(0))):
		return true
	for wall: Rect2 in BAY_FRAME:
		if _cuts_wall(from,to,wall):
			return true
	return false

const IRON := "#394951"
const BLACK := "#223231"
const WOOD := "#7c5636"
const OCHRE := "#b99764"

static func _bay_half(w,root: Node3D,side: int) -> void:
	var h := Node3D.new()
	var foot: MeshInstance3D = w._box(h,Vector3(side*.63,.26,.04),Vector3(.32,.54,.90),WOOD)
	foot.rotation.z=side*.09
	for j in 3:
		var z := (j-1)*.34
		var x := -.1*side+.09*sin(j*4.+side)
		var y := .3+j*.151
		w._box(h,Vector3(x,y,z),Vector3(1.45,.17,.19),"#996438" if j==1 else WOOD).rotation.z=side*(-.15+.09*j)
		for k in [-1,1]:
			w._cyl(h,Vector3(.53*k,y+.092,z),.032,.035,IRON,6)
	w._box(h,Vector3(-side*.09,.36,0),Vector3(.20,.64,1.02),OCHRE).rotation.x=.59*side
	Art.batch(w,root,h,"Left" if side<0 else "Right",Vector3(side*.83,0,0))

static func _build_bay_gate(w) -> Node3D:
	var p: Vector2 = CENTERS[0]
	Art.charging_bay(w,p,CHARGER,BAY_RAILS)
	var root := Node3D.new()
	root.name = "Obstruction0"
	w.stage.add_child(root)
	root.position = Vector3(p.x,.032,p.y)
	w._contact(root,Vector3.ZERO,Vector2(3.9,1.66))
	for side in [-1,1]:
		_bay_half(w,root,side)
	# A small enamel tool tag riveted to the facing, without a new HUD widget.
	var plate := Node3D.new()
	w._box(plate,Vector3.ZERO,Vector3(1.03,.47,.050),BLACK)
	for x in [-.45,.45]:
		w._cyl(plate,Vector3(x,.161,.032),.028,.018,"#938776",8).rotation.x=PI*.5
	var tool := Node3D.new()
	plate.add_child(tool)
	tool.position = Vector3(-.211,.016,.028)
	tool.rotation.z = -.59
	w._box(tool,Vector3(0,-.077,0),Vector3(.071,.28,.022),"#f2dfb6")
	w._box(tool,Vector3(0,.098,0),Vector3(.31,.14,.026),"#f2dfb6")
	w._box(plate,Vector3(.22,0,.03),Vector3(.066,.24,.024),OCHRE)
	var lock := Art.batch(w,root,plate,"Lock",Vector3(0,.54,.51))
	lock.rotation.x = -.64
	return root

# Called at the 170 ms impact in the existing "smash" cue. No physics bodies,
# permanent emitters, or extra update loops in the world.
static func break_bay(w,root: Node3D,light: bool) -> void:
	var impact := root.global_position+Vector3.UP*.75
	var count := 4 if light else 8
	for j in count:
		var v := Vector3(cos(j*2.39),0,sin(j*2.39))
		var shard = w._box(w.economy_fx,impact,Vector3(.37,.065,.09),"#db934e")
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lift := .46+.14*(j%4)
		var scatter = shard.create_tween()
		scatter.tween_method(func(t: float):
			shard.position = impact+v*(.18+t*1.55)+Vector3.UP*(4.*t*(1.-t)*lift-.69*t)
			shard.rotation = Vector3(t*4.,t*j,t*7.)
			shard.scale = Vector3.ONE*(1.-smoothstep(.64,1.,t))
		,0.,1.,.34+.035*(j%3))
		scatter.tween_callback(shard.queue_free)
	root.get_node("Lock").hide()
	var fall := root.create_tween().set_parallel(true)
	for mesh in [root.get_node("Left"),root.get_node("Right")]:
		var side := signf(mesh.position.x)
		fall.tween_property(mesh,"position:x",side*1.31,.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall.tween_property(mesh,"rotation",Vector3(-.37,.21*side,-.74*side),.31)
		fall.tween_property(mesh,"position:y",-.86,.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(mesh,"scale",Vector3.ONE*.15,.20).set_delay(.14)
	fall.chain().tween_interval(.11)
	fall.chain().tween_callback(root.hide)
