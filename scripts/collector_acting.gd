extends Node3D

# Presentation only. The order and the route belong to Yard.
var wheels: Array[Node3D] = []
var lenses: Array[Node3D] = []
var previous_count := -1
var deployment := 0.
var impact := 0.
@onready var scoop: Node3D = $Scoop
@onready var tray: Node3D = $carry_socket

func roll_to(at: Vector3,old_yaw: float,reduced: bool) -> void:
	var travel := at-position
	if not reduced and previous_count>=0 and travel.length_squared()<9.:
		# Local wheel +Y points to world -X at zero yaw. The inside wheel
		# rolls less in a bend; both reverse if still facing the old target.
		var turn := angle_difference(old_yaw,rotation.y)
		var mid := old_yaw+.5*turn
		var distance := travel.dot(Vector3(sin(mid),0,cos(mid)))
		for wheel in wheels:
			wheel.rotate_object_local(Vector3.UP,(turn*wheel.position.x-distance)/.19)
	position = at

func act(working: bool,progress: float,pickup_left: float,count: int,dt: float,reduced: bool) -> void:
	var active := 1. if working else 0.
	if previous_count<0 or reduced:
		deployment = active
		impact = 0.
	elif count>previous_count:
		impact = .26
	else:
		impact = maxf(0.,impact-dt)
	previous_count = count
	deployment = move_toward(deployment,active,dt*3.6)
	# Shutters open first. The empty tray locks flat, then the arm extends.
	for lens in lenses:
		lens.scale.y = 1. if reduced else lerpf(.15,1.,smoothstep(0.,.39,deployment))
	var ready := smoothstep(.16,1.,deployment)
	var strike := sin(PI*impact/.26)
	var approach := smoothstep(.40,.49,progress) if working and (progress<.5 or pickup_left>0.) else 0.
	var fold := lerpf(.87,.26,ready)*(1.-approach)+.54*strike
	scoop.rotation.x = 0. if reduced else move_toward(scoop.rotation.x,-fold,dt*6.)
	# Hinge at the front lip, not the centre: tips for the existing unload
	# and absorbs a hit only when real cargo reaches the rack.
	var tip := .29*(1.-ready)
	if count>0:
		tip = .7*smoothstep(.91,1.,progress) if working else 0.
	tray.rotation.x = 0. if reduced else move_toward(tray.rotation.x,tip+.21*strike,dt*5.)
	tray.position = Vector3(0,.48,.31)-tray.basis.z*.31
