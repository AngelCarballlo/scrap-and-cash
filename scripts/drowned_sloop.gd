extends RefCounted

const OXIDE := "#884635"
const RUST := "#b76c46"
const DARK := "#31464a"
const COPPER := "#527365"
const PAINT := "#c9ab7f"
const WOOD := "#685345"
const GLASS := "#19383e"

var w
var shape: Node3D

func _plate(at: Vector3,dims: Vector3,tint: String) -> MeshInstance3D:
	return w._box(shape,at,dims,tint)

func _span(a: Vector3,b: Vector3,r: float,tint: String) -> void:
	var spar: MeshInstance3D = w._cyl(shape,(a+b)*.5,r,a.distance_to(b),tint,8)
	spar.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _strake(a: Vector3,b: Vector3,h: float,t: float,tint: String) -> void:
	var delta := b-a
	var plate := _plate((a+b)*.5,Vector3(delta.length()+.017,h,t),tint)
	plate.rotation.y = -atan2(delta.z,delta.x)

func build(world,at: Vector2) -> MeshInstance3D:
	w = world
	shape = Node3D.new()
	# Port stays higher; the fractured starboard sheer is almost all gone.
	var stations := [-3.28,-2.61,-1.62,-.69,.36,1.31,2.18,2.77,3.32]
	var beam := [.74,1.15,1.27,1.30,1.25,1.10,.77,.42,.055]
	for i in range(stations.size()-1):
		for side in [-1,1]:
			var a := Vector3(stations[i],.67+maxf(0.,stations[i]-1.7)*.15,beam[i]*side)
			var b := Vector3(stations[i+1],.67+maxf(0.,stations[i+1]-1.7)*.15,beam[i+1]*side)
			_strake(a-Vector3.UP*.43,b-Vector3.UP*.43,.71,.13,COPPER if i%3==0 else OXIDE)
			if not (side==1 and i in [3,4,5,6,7]) and not (side==-1 and i in [4,5]):
				_strake(a-Vector3.UP*.056,b-Vector3.UP*.056,.22,.115,RUST if i%2 else OXIDE)
				if i not in [2,6]:
					_strake(a+Vector3.UP*.082,b+Vector3.UP*.082,.075,.106,PAINT if i<4 else WOOD)
	_plate(Vector3(-3.28,.27,0),Vector3(.105,.74,1.46),OXIDE)
	_plate(Vector3(-3.26,.66,0),Vector3(.14,.062,1.50),RUST)
	_span(Vector3(3.21,.06,0),Vector3(3.31,.91,0),.074,DARK)
	# Rib tips remain above water across the missing planks; the well stays open.
	for i in range(2,8):
		var x: float = stations[i]
		var width: float = beam[i]
		var low := Vector3(x,.13,0)
		for side in [-1,1]:
			var bend := Vector3(x,.27,side*width*.61)
			var tip := Vector3(x+.09*(i%2),(.85 if side==-1 else .55)+(i%3)*.10,side*width*.96)
			_span(low,bend,.046,DARK)
			_span(bend,tip,.042,OXIDE if i%2 else RUST)
	# Torn boards only at the stern; no intact deck at the waterline.
	for i in 5:
		var z := -.80+.39*i
		var length: float = [.82,1.,.51,.63,.36][i]
		_plate(Vector3(-3.15+length*.5,.63+.027*(i%2),z),Vector3(length,.08,.28),WOOD).rotation.y=(i%3-1)*.07
	# Half a wheelhouse: one glazed upright and a jagged, sagging slab, never a closed cabin.
	_plate(Vector3(-1.85,.81,-.56),Vector3(1.46,.13,.98),DARK)
	_plate(Vector3(-1.86,1.02,-1.018),Vector3(1.43,.30,.094),PAINT)
	_plate(Vector3(-1.14,1.04,-.73),Vector3(.092,.34,.61),RUST)
	for index in 2:
		var x := -2.31+.52*index
		_plate(Vector3(x,1.29,-1.021),Vector3(.47,.284,.071),GLASS)
		_plate(Vector3(x-.246,1.30,-1.054),Vector3(.055,.327,.105),PAINT)
	_plate(Vector3(-1.51,1.33,-1.034),Vector3(.065,.319,.103),PAINT)
	_plate(Vector3(-1.84,1.464,-.83),Vector3(1.19,.079,.60),COPPER).rotation.z = -.065
	_plate(Vector3(-2.20,1.412,-.42),Vector3(.49,.079,.245),OXIDE).rotation = Vector3(.35,.29,-.13)
	_span(Vector3(-1.19,.86,-.35),Vector3(-1.32,1.38,-.46),.037,RUST)
	# Snapped aerial, a cable ending inside the flooded hold, and a half-drowned lifering.
	_span(Vector3(-1.92,1.478,-.85),Vector3(-2.11,1.98,-.65),.027,DARK)
	_span(Vector3(-2.11,1.98,-.65),Vector3(-2.50,1.87,-.57),.019,RUST)
	_span(Vector3(-2.11,1.98,-.65),Vector3(-1.46,.74,.54),.012,DARK)
	for i in 10:
		var angle := TAU*float(i)/10.
		var part := _plate(Vector3(-2.53+.16*cos(angle),.87+.16*sin(angle),-1.11),Vector3(.073,.112,.061),PAINT if i%3==0 else RUST)
		part.rotation.z=angle
	_plate(Vector3(.23,.82,-1.38),Vector3(.55,.073,.15),WOOD).rotation = Vector3(.11,.23,-.33)
	_plate(Vector3(.62,.67,-1.37),Vector3(.38,.063,.17),RUST).rotation = Vector3(.20,-.26,.44)
	_span(Vector3(.83,.51,-1.12),Vector3(1.34,.83,-1.03),.045,DARK)

	var wreck := MeshInstance3D.new()
	wreck.name = "DrownedSloop"
	wreck.mesh = w.batches.bake(shape)
	shape.free()
	wreck.position = Vector3(at.x,-1.58,at.y)
	wreck.rotation = Vector3(.29,0,-.045)
	wreck.scale.z = .94
	w.stage.add_child(wreck)
	return wreck
