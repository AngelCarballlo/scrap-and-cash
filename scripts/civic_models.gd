extends RefCounted

const MODELS := {
	"tower": preload("res://assets/perimeter/wall-gun.glb"),
	"mortar": preload("res://assets/perimeter/corner-mortar.glb"),
	"flak": preload("res://assets/perimeter/wall-gun.glb"),
	"coil": preload("res://assets/perimeter/dock-tesla.glb"),
}
const NAMES := {"tower":"WallGunTower","mortar":"CornerMortar","coil":"DockTeslaCoil","flak":"EastFlakTower"}

func mount(world,kind: String,at: Vector3,yaw: float = 0.) -> Node3D:
	if not MODELS.has(kind):
		push_error("Unknown perimeter prop: "+kind)
		return null
	var root := Node3D.new()
	root.name = NAMES[kind]
	var source: PackedScene = MODELS[kind]
	var imported := source.instantiate() as Node3D
	imported.name = "QuaterniusModel"
	root.add_child(imported)
	if kind=="tower":
		# Wall post, not a ground pedestal. Backside remains within 0.25 m of wall.
		world._box(root,Vector3(0,.63,.03),Vector3(.32,1.26,.32),"#293644")
		for height in [.35,.96]:
			world._box(root,Vector3(0,height,.04),Vector3(.54,.18,.57),"#49647d")
			for side in [-1,1]:
				world._cyl(root,Vector3(side*.195,height+.086,.23),.049,.054,"#95a6ad",8)
		world._box(root,Vector3(0,1.06,.37),Vector3(.64,.16,.79),"#293644")
		_status(world,root,Vector3(0,1.013,.746))
	elif kind=="mortar":
		_status(world,root,Vector3(0,.22,.85))
	elif kind=="flak":
		imported.position = Vector3(0,.35,.06)
		imported.scale = Vector3.ONE*.77
		imported.rotation.x = -.52
		world._box(root,Vector3(0,1.05,0),Vector3(.58,.23,.69),"#253a46")
		world._box(root,Vector3(0,.53,0),Vector3(.31,1.06,.36),"#3b5860")
		for side in [-1,1]:
			var antenna: MeshInstance3D = world._cyl(root,Vector3(side*.43,1.58,-.16),.024,.77,"#9868aa",8)
			antenna.rotation.z = side*.16
			world._cyl(root,Vector3(side*.37,1.97,-.16),.054,.08,"#d4a3ff",8).material_override = world._mat("#d4a3ff",true)
	else:
		_status(world,root,Vector3(0,2.025,.07))
		# Exterior shoe sits under the imported generator, clear of the boardwalk.
		world._box(root,Vector3(0,.079,.26),Vector3(.66,.158,.73),"#293644")
	_beacon(world,root,kind)
	var point := Node3D.new()
	point.name = "Muzzle"
	point.position = {"tower":Vector3(0,1.83,1.89),"mortar":Vector3(0,1.66,.47),"coil":Vector3(0,2.075,.07),"flak":Vector3(0,2.26,1.39)}[kind]
	root.add_child(point)
	world.stage.add_child(root,true)
	root.position = at
	root.rotation.y = yaw
	return root

func _status(world,root: Node3D,at: Vector3) -> void:
	var dash: MeshInstance3D = world._box(root,at,Vector3(.112,.051,.056),"#61f7ff")
	dash.material_override = world._mat("#61f7ff",true)

# An amber fork, orange collar, cyan coil and lilac wings read from overhead.
func _beacon(w,root: Node3D,kind: String) -> void:
	var beacon := Node3D.new()
	beacon.name = "Beacon"
	root.add_child(beacon)
	var tint: String = {"tower":"#ffda82","mortar":"#ffa660","coil":"#65eff7","flak":"#d4a3ff"}[kind]
	var height: float = {"tower":2.09,"mortar":1.86,"coil":2.16,"flak":2.30}[kind]
	beacon.position.y = height
	if kind=="coil" or kind=="mortar":
		w._torus(beacon,Vector3.ZERO,.49,.65,tint)
		beacon.get_child(-1).material_override = w._mat(tint,true)
		if kind=="coil":
			w._cyl(beacon,Vector3.ZERO,.18,.13,tint,8).material_override = w._mat(tint,true)
	else:
		for side in [-1,1]:
			var fin: MeshInstance3D = w._box(beacon,Vector3(side*.45,0,.26),Vector3(.16,.11,1.03),tint)
			fin.material_override = w._mat(tint,true)
			fin.rotation.y = side*.67 if kind=="flak" else 0.
	if kind=="coil":
		return
	# Seat each unit in the rail, including the overhanging corner platform.
	var seat := Node3D.new()
	var offset := -.39 if kind=="mortar" else 0.
	var h := .37 if kind=="mortar" else .87
	w._box(seat,Vector3(0,h,offset),Vector3(1.18,.27,1.38),"#354755")
	for side in [-1,1]:
		w._box(seat,Vector3(side*.52,h,offset),Vector3(.17,.37,1.44),"#bb854d")
		w._box(seat,Vector3(side*.46,h*.56,offset+.38),Vector3(.15,h,.17),"#455867").rotation.x = .42
	var shell := MeshInstance3D.new()
	shell.mesh = w.batches.bake(seat)
	seat.free()
	root.add_child(shell)
