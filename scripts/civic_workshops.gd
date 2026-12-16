extends RefCounted

const FONT := preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
const INK := "#293c3d"
const STEEL := "#526561"
const HARDWARE := "#99a58d"
const AMBER := "#e6af58"
const CYAN := "#74e8e1"

static func mount(world,kind: String,at: Vector3,yaw: float = 0.) -> Node3D:
	var shop := Node3D.new()
	shop.name = "DefenseFoundry" if kind=="foundry" else "RobotGarage"
	world.stage.add_child(shop)
	shop.position = at
	shop.rotation.y = yaw
	var defense := kind=="foundry"
	var wall := "#84614a" if defense else "#4b7174"
	world._box(shop,Vector3(0,.09,-.02),Vector3(4.36,.18,2.7),STEEL)
	world._box(shop,Vector3(0,1.04,-1.13),Vector3(4.12,1.82,.29),wall)
	for side: int in [-1,1]:
		world._box(shop,Vector3(1.94*side,1.04,-.05),Vector3(.32,1.82,2.16),wall)
		world._box(shop,Vector3(1.95*side,1.08,1.07),Vector3(.36,1.98,.24),INK)
		world._box(shop,Vector3(1.95*side,.23,1.17),Vector3(.43,.34,.22),HARDWARE)
		for y: float in [.52,1.68]:
			world._cyl(shop,Vector3(1.95*side,y,1.197),.045,.04,HARDWARE,6).rotation.x=PI*.5
	world._box(shop,Vector3(0,2.04,-.02),Vector3(4.24,.22,2.52),INK)
	if defense:
		_foundry(world,shop)
		_sign(world,shop,"DEFENSAS",AMBER)
	else:
		_garage(world,shop)
		_sign(world,shop,"ROBÓTICA",CYAN)
	return shop

static func _sign(w,root: Node3D,title: String,ink: String) -> void:
	w._box(root,Vector3(0,2.03,1.28),Vector3(2.4,.33,.15),INK)
	w._box(root,Vector3(0,1.875,1.32),Vector3(2.34,.04,.05),ink)
	var label := Label3D.new()
	label.text = title
	label.font = FONT
	label.font_size = 52
	label.pixel_size = .004
	label.modulate = Color(ink)
	label.outline_size = 0
	label.position = Vector3(0,2.026,1.36)
	root.add_child(label)

static func _foundry(w,root: Node3D) -> void:
	# Zinc fascia, welding bench, pull-out rack of replacement shield plates.
	for x: float in [-1.52,-.96,-.40,.16,.72,1.28]:
		w._box(root,Vector3(x,2.17,-.02),Vector3(.49,.08,2.38),"#9a7350")
	w._box(root,Vector3(.78,.76,.31),Vector3(1.66,.14,1.18),"#ad8963")
	for x: float in [.18,1.39]:
		w._box(root,Vector3(x,.45,.31),Vector3(.17,.61,.85),STEEL)
	w._box(root,Vector3(1.08,.91,.45),Vector3(.54,.18,.38),INK)
	w._cyl(root,Vector3(1.1,1.026,.49),.145,.052,AMBER,8)
	w._box(root,Vector3(-1.06,1.08,.09),Vector3(1.33,1.64,.15),INK)
	for i in 3:
		var x := -.69-i*.37
		var rack: MeshInstance3D = w._box(root,Vector3(x,.90+i*.20,.52+i*.15),Vector3(.30,.87,.10),"#ad8869" if i%2==0 else "#a96647")
		rack.rotation.z = (.14 if i!=1 else -.09)
		w._box(root,Vector3(x,.90+i*.20,.585+i*.15),Vector3(.16,.06,.05),INK)
		w._box(root,Vector3(x,.44+i*.20,.545+i*.15),Vector3(.37,.06,.32),STEEL)
	w._box(root,Vector3(0,.19,1.22),Vector3(3.43,.045,.22),AMBER)
	for x: float in [-1.40,-1.,-.6,-.2,.2,.6,1.,1.4]:
		w._box(root,Vector3(x,.218,1.22),Vector3(.16,.023,.20),INK).rotation.y=.42

static func _garage(w,root: Node3D) -> void:
	w._box(root,Vector3(0,2.19,-.32),Vector3(2.47,.10,1.54),"#71a1a0")
	for x: float in [-1.2,1.2]:
		w._box(root,Vector3(x,1.14,.91),Vector3(.16,1.63,.18),"#84aab1")
		w._box(root,Vector3(x,1.32,1.011),Vector3(.065,.57,.035),CYAN)
	w._box(root,Vector3(0,1.723,1.0),Vector3(2.22,.065,.09),CYAN)
	w._box(root,Vector3(0,.24,.13),Vector3(1.91,.13,1.54),STEEL)
	for x: float in [-.67,.67]:
		w._box(root,Vector3(x,.315,.16),Vector3(.24,.053,1.35),INK)
		w._box(root,Vector3(x,.346,.63),Vector3(.088,.032,.28),CYAN)
		w._box(root,Vector3(x,.91,-.76),Vector3(.63,1.29,.29),"#365552")
		w._cyl(root,Vector3(x,1.12,-.578),.17,.085,INK,10).rotation.x=PI*.5
		w._cyl(root,Vector3(x,1.12,-.527),.098,.023,CYAN,10).rotation.x=PI*.5
		w._box(root,Vector3(x,.67,-.59),Vector3(.29,.089,.056),"#96b9ab")
	# Low repair trolley stays on the shop side of the threshold.
	w._box(root,Vector3(1.51,.53,.31),Vector3(.62,.85,.66),"#3e5e58")
	w._box(root,Vector3(1.51,.97,.31),Vector3(.70,.10,.72),HARDWARE)
	w._box(root,Vector3(1.51,.66,.654),Vector3(.32,.048,.045),CYAN)
