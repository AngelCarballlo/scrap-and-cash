extends RefCounted

const SLATE := "#293644"
const STEEL := "#49647d"
const TRIM := "#95a6ad"
const GOLD := "#ffc052"
const ORANGE := "#cc642e"
const COPPER := "#a66849"
const CYAN := "#61f7ff"

func mount(world,kind: String,at: Vector3,yaw: float = 0.) -> Node3D:
	var castings := Node3D.new()
	var anchor: Vector3
	match kind:
		"tower": anchor = _tower(world,castings)
		"mortar": anchor = _mortar(world,castings)
		"coil": anchor = _coil(world,castings)
		_:
			castings.free()
			push_error("Unknown perimeter prop: "+kind)
			return null
	var root := Node3D.new()
	root.name = {"tower":"WallGunTower","mortar":"CornerMortar","coil":"DockTeslaCoil"}[kind]
	var shell := MeshInstance3D.new()
	shell.name = "Castings"
	# The one status light retains its unshaded material after baking.
	for child in castings.get_children():
		if child.has_meta("pilot_lamp"):
			castings.remove_child(child)
			root.add_child(child)
	shell.mesh = world.batches.bake(castings)
	castings.free()
	root.add_child(shell)
	var muzzle := Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = anchor
	root.add_child(muzzle)
	world.stage.add_child(root,true)
	root.position = at
	root.rotation.y = yaw
	return root

func _box(w,p,at: Vector3,dims: Vector3,tint: String) -> void:
	w._box(p,at,dims,tint)

func _ring(w,p,at: Vector3,r: float,h: float,tint: String) -> void:
	w._cyl(p,at,r,h,tint,10)

func _strut(w,p,a: Vector3,b: Vector3,r: float,tint: String) -> void:
	var link: MeshInstance3D = w._cyl(p,(a+b)*.5,r,a.distance_to(b),tint,8)
	link.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _light(w,p,at: Vector3,dims: Vector3) -> void:
	var lamp: MeshInstance3D = w._box(p,at,dims,CYAN)
	lamp.material_override = w._mat(CYAN,true)
	lamp.set_meta("pilot_lamp",true)

# Local +Z points away from the yard. Bolted clevis, cantilever and stubby toy head.
func _tower(w,p) -> Vector3:
	_box(w,p,Vector3(0,.71,.025),Vector3(.32,1.42,.34),SLATE)
	for y in [.34,1.03]:
		_box(w,p,Vector3(0,y,.048),Vector3(.54,.158,.58),STEEL)
		_box(w,p,Vector3(0,y,.335),Vector3(.42,.046,.09),GOLD)
		for s in [-1,1]:
			_ring(w,p,Vector3(s*.183,y+.09,.245),.047,.063,TRIM)
	_box(w,p,Vector3(0,1.39,.31),Vector3(.63,.17,.80),STEEL)
	for s in [-1,1]:
		_strut(w,p,Vector3(s*.18,.94,.18),Vector3(s*.24,1.34,.62),.062,SLATE)
		_box(w,p,Vector3(s*.225,1.73,.41),Vector3(.14,.28,.49),ORANGE)
	_ring(w,p,Vector3(0,1.505,.38),.285,.12,SLATE)
	_box(w,p,Vector3(0,1.76,.43),Vector3(.48,.33,.53),GOLD)
	_box(w,p,Vector3(0,1.936,.42),Vector3(.35,.069,.39),STEEL)
	_box(w,p,Vector3(0,1.75,.734),Vector3(.27,.20,.16),SLATE)
	for s in [-1,1]:
		_strut(w,p,Vector3(s*.091,1.78,.74),Vector3(s*.091,1.78,.956),.048,TRIM)
	_light(w,p,Vector3(0,1.79,.823),Vector3(.048,.045,.02))
	return Vector3(0,1.78,.961)

# Low orange drum nested in a three-foot cradle. The black recess is stylized detail only.
func _mortar(w,p) -> Vector3:
	_ring(w,p,Vector3(0,.075,.32),.58,.15,SLATE)
	_ring(w,p,Vector3(0,.158,.32),.49,.075,STEEL)
	for i in 3:
		var angle := TAU*float(i)/3.
		var radial := Vector3(sin(angle),0,cos(angle))
		_ring(w,p,Vector3(0,.19,.32)+radial*.43,.065,.14,TRIM)
		_strut(w,p,Vector3(0,.24,.32)+radial*.46,Vector3(0,.55,.44)+radial*.26,.088,SLATE)
	_ring(w,p,Vector3(0,.39,.39),.325,.31,ORANGE)
	var from := Vector3(0,.49,.39)
	var top := Vector3(0,1.05,.68)
	_strut(w,p,from,top,.253,ORANGE)
	_strut(w,p,from.lerp(top,.76),top,.287,GOLD)
	var direction := from.direction_to(top)
	_strut(w,p,top-direction*.027,top+direction*.004,.195,SLATE)
	for s in [-1,1]:
		_box(w,p,Vector3(s*.309,.43,.43),Vector3(.14,.21,.23),STEEL)
		_strut(w,p,Vector3(s*.325,.40,.48),Vector3(s*.319,.31,.69),.035,COPPER)
	_light(w,p,Vector3(0,.302,.707),Vector3(.09,.058,.020))
	return top+direction*.012

# A little dockside insulator on a slim pile shoe; no separate broad foundation.
func _coil(w,p) -> Vector3:
	_box(w,p,Vector3(0,.12,.17),Vector3(.55,.24,.46),SLATE)
	_ring(w,p,Vector3(0,.34,.17),.20,.36,STEEL)
	_ring(w,p,Vector3(0,.72,.19),.118,.60,SLATE)
	for y in [.51,.63,.75,.87]:
		_ring(w,p,Vector3(0,y,.19),.208,.062,COPPER if y<.8 else GOLD)
		_ring(w,p,Vector3(0,y-.036,.19),.156,.027,TRIM)
	for s in [-1,1]:
		_strut(w,p,Vector3(s*.21,.19,.25),Vector3(s*.139,.53,.27),.035,ORANGE)
		_strut(w,p,Vector3(s*.117,.83,.18),Vector3(s*.26,1.048,.25),.049,STEEL)
		_ring(w,p,Vector3(s*.258,1.052,.253),.090,.092,TRIM)
	_ring(w,p,Vector3(0,1.015,.19),.132,.105,SLATE)
	_light(w,p,Vector3(0,1.104,.219),Vector3(.132,.095,.134))
	_box(w,p,Vector3(0,1.17,.20),Vector3(.11,.038,.12),GOLD)
	return Vector3(0,1.112,.31)
