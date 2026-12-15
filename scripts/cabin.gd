extends Node3D

const ORIGIN := Vector3(105,0,0)
const WOOD := "#714731"
const STEEL := "#283439"
const CREAM := "#dac59b"
const RUST := "#ac4828"
const GREEN := "#42716a"
const BED := Rect2(-3.1,-1.69,1.98,3.17)
const DESK := Rect2(1.61,-.58,1.55,2.14)
const STOVE := Rect2(-1.26,-3.3,4.36,1.64)
const ENTRY := Vector2(0,1.76)
var world
var rng := RandomNumberGenerator.new()

static func valid_position(at: Vector2) -> bool:
	return (absf(at.x)<=2.61 and at.y>=-2.36 and at.y<=2.75
		and not BED.has_point(at) and not DESK.has_point(at) and not STOVE.has_point(at))

static func walk(at: Vector2, delta: Vector2) -> Vector2:
	for axis in 2:
		var candidate := at
		candidate[axis] += delta[axis]
		candidate = candidate.clamp(Vector2(-2.61,-2.36),Vector2(2.61,2.75))
		if valid_position(candidate):
			at = candidate
	return at

static func beside_cot(at: Vector2) -> bool:
	return at.x<-.68 and at.y> -1.32 and at.y<1.38

func box(x,y,z,w,h,d,color) -> MeshInstance3D:
	return world._box(self,Vector3(x,y,z),Vector3(w,h,d),color)

func can(x,y,z,r,h,color) -> MeshInstance3D:
	return world._cyl(self,Vector3(x,y,z),r,h,color,16)

func bulb(x,y,z,r,color) -> void:
	can(x,y,z,r,r*1.7,color).material_override = world._mat(color,true)

func glow(at: Vector3,tint: String,power: float,radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(tint)
	lamp.light_energy = power
	lamp.omni_range = radius
	add_child(lamp)

func build(scene) -> void:
	world = scene
	position = ORIGIN
	rng.seed = 1981
	box(0,-.23,0,6.36,.34,6.46,STEEL)
	for j in 19:
		var z := -3.0+j*.333
		var seam := rng.randf_range(-2.35,2.35)
		for side in [-1,1]:
			var edge: float = side*3.1
			box((seam+edge)*.5,-.05,z,absf(edge-seam)-.016,.1,.322,[WOOD,"#875a40","#654438","#936449"][rng.randi_range(0,3)])
			can(seam+side*.085,.005,z,.017,.012,STEEL)
	box(0,1.67,-3.12,6.34,3.42,.16,"#465952")
	for i in 23:
		var x := -2.97+i*.27
		box(x,1.65,-3.025,.043,3.3,.064,"#34443e")
		box(x,rng.randf_range(.28,.92),-2.984,.21,rng.randf_range(.34,1.8),.025,"#604538" if i%3 else "#78614b")
	for y in [.16,3.31]:
		box(0,y,-2.97,6.31,.15,.22,WOOD)
	for side in [-1,1]:
		for i in 12:
			var h := 3.21-i*.22
			box(side*3.09,h*.5,-2.77+i*.51,.17,h,.505,"#514737" if i%3 else WOOD)
		box(side*3.06,1.73,-3,.18,3.52,.23,STEEL)
		box(side*1.97,.16,3.14,2.32,.37,.15,WOOD)
		box(side*.85,.45,3.14,.16,.94,.18,STEEL)
	box(0,.034,3.12,1.54,.06,.36,"#ba8856")
	for side in [-1,1]:
		box(side*.15,.076,2.93,.36,.016,.075,CREAM).rotation.y = side*.61
	# Stained linoleum scraps, oil marks and metal offcuts.
	for i in 74:
		var x := rng.randf_range(-2.91,2.91)
		var z := rng.randf_range(-2.82,2.9)
		var stain := can(x,.009,z,rng.randf_range(.024,.23),.007,"#483629" if i%3 else "#573e2b")
		stain.scale.z = rng.randf_range(.22,.86)
		stain.rotation.y = rng.randf()*TAU
	for i in 16:
		var x := rng.randf_range(1.45,2.86)
		var z := rng.randf_range(1.7,2.85)
		box(x,.037,z,rng.randf_range(.05,.4),.032,.087,STEEL if i%2 else RUST).rotation.y = rng.randf()*TAU
	box(0,.024,.22,2.3,.032,2.82,"#852f25")
	for s in [-1,1]:
		for off in [.0,.13]:
			box(0,.044,.22+s*(1.29-off),2.26,.008,.066,"#e3a757")
			box(s*(1.04-off),.044,.22,.047,.009,2.52,"#d99454")
		for i in 18:
			box(-1.06+i*.125,.023,.22+s*1.46,.045,.02,rng.randf_range(.08,.2),CREAM)
	for i in range(-2,3):
		box(0,.05,.22+i*.4,.26,.014,.26,"#c5723c").rotation.y = PI*.25
	_window_and_cot()
	_kitchen()
	_workbench()
	# Sagging string lights fed from the workshop fuse box.
	for i in 15:
		var x := -2.8+.4*i
		var y := 2.92+.049*x*x
		box(x,y,-2.55,.42,.029,.03,STEEL).rotation.z = .098*x
		if i%2==0:
			can(x,y-.07,-2.55,.044,.14,STEEL)
			bulb(x,y-.19,-2.55,.078,"#ffdf84" if i%4 else "#ff9d51")
	glow(Vector3(-1.42,1.57,-1.82),"#ff9b48",3.1,3.9)
	glow(Vector3(1.3,2.39,-1.17),"#ffd589",2.4,4.6)
	glow(Vector3(.5,2.3,2.85),"#82c4ff",1.24,4.35)

func _window_and_cot() -> void:
	box(-1.89,2.09,-2.88,1.93,1.48,.15,WOOD)
	for x in [-2.32,-1.46]:
		for y in [1.79,2.41]:
			box(x,y,-2.79,.77,.53,.04,GREEN).material_override = world._mat("#8cbcc0" if y>2 else "#507d82",true)
	box(-1.89,1.36,-2.71,2.04,.12,.43,WOOD)
	box(-2.18,1.98,-2.68,1.35,.17,.08,WOOD).rotation.z = .32
	for x in [-2.77,-1.04]:
		for j in 3:
			box(x+j*.068,2.09,-2.67,.09,1.59-j*.094,.14,"#7f3527" if j%2 else RUST)
	# Narrow iron cot with doubled patchwork blanket.
	world._contact(self,Vector3(-2.18,.019,0),Vector2(2.5,3.95))
	for x in [-2.83,-1.54]:
		for z in [-1.32,1.06]:
			can(x,.42,z,.054,.84,STEEL)
			can(x,.86,z,.072,.076,"#b68148")
	for z in [-1.32,1.06]:
		box(-2.18,.76,z,1.31,.066,.08,STEEL)
	box(-2.18,.32,-.13,1.41,.2,2.49,WOOD)
	box(-2.18,.51,-.13,1.37,.24,2.4,"#beaa7e")
	var pillow := box(-2.19,.71,-.95,1.04,.22,.56,CREAM)
	pillow.rotation.y = -.1
	world.register_interaction_mesh("cot",pillow)
	world.register_interaction_mesh("cot",box(-2.18,.67,.23,1.47,.16,1.59,GREEN))
	box(-2.18,.78,-.46,1.51,.115,.26,"#6e9a80")
	for x in [-2.72,-2.55,-1.86,-1.69]:
		box(x,.757,.34,.055,.014,1.27,CREAM)
	box(-2.19,.765,.49,.42,.018,.39,"#875437").rotation.y = .22
	box(-1.9,.45,-2.07,1.12,.87,.82,WOOD)
	can(-1.7,.93,-2.02,.16,.09,STEEL)
	can(-1.7,1.11,-2.02,.04,.32,STEEL)
	bulb(-1.7,1.32,-2.02,.146,"#ffdc84")
	can(-1.7,1.51,-2.02,.26,.17,RUST)
	for i in 3:
		box(-2.21,.93+i*.079,-2.05,.34,.071,.48,CREAM if i==1 else GREEN).rotation.y = i*.13

func _kitchen() -> void:
	for i in range(10):
		for j in range(3):
			box(-.71+i*.29,1.21+j*.29,-2.92,.277,.28,.05,CREAM if (i+j)%4 else "#97a598")
	for i in range(3):
		var x := -.39+i*.92
		box(x,.54,-2.49,.91,1.05,.95,GREEN)
		box(x,.51,-2,.81,.82,.055,STEEL if i==2 else "#66928a")
		box(x,.84,-1.952,.35,.049,.058,CREAM)
	box(.53,1.088,-2.47,2.83,.106,1.02,"#baa082")
	box(-.36,1.15,-2.5,.82,.05,.71,"#a4a8a0")
	box(-.36,1.18,-2.49,.69,.018,.56,STEEL)
	can(-.36,1.37,-2.84,.041,.46,"#adb3a7")
	box(-.36,1.58,-2.69,.087,.08,.36,"#adb3a7")
	box(1.44,1.16,-2.46,.92,.07,.87,STEEL)
	for x in [1.24,1.68]:
		for z in [-2.68,-2.25]:
			world._torus(self,Vector3(x,1.21,z),.106,.155,"#9d9681")
		can(x,.97,-1.95,.069,.076,STEEL).rotation.x = PI*.5
	can(1.26,1.39,-2.32,.218,.36,RUST)
	can(1.26,1.59,-2.32,.248,.055,STEEL)
	can(1.26,1.65,-2.32,.065,.09,WOOD)
	box(1.26,1.44,-2.32,.67,.06,.09,STEEL)
	box(2.46,1.13,-2.46,.93,2.23,1.01,"#c2bb95")
	for y in [.79,1.89]:
		box(2.46,y,-1.932,.92,1.44 if y<1 else .67,.095,"#ddd4a7")
		box(2.13,y,-1.85,.057,.36,.078,STEEL)
	for j in 6:
		box(2.35+rng.randf()*.32,.24+j*.31,-1.87,.19,.21,.025,[RUST,CREAM,GREEN][j%3]).rotation.z = rng.randf_range(-.4,.4)
	box(.46,2.27,-2.73,2.73,.11,.44,WOOD)
	for j in range(6):
		var x := -.6+j*.35
		can(x,2.47,-2.71,.102,.3,[RUST,GREEN,CREAM][j%3])
		can(x,2.63,-2.71,.105,.043,STEEL)
	can(.53,1.24,-2.19,.11,.216,CREAM)
	can(.53,1.35,-2.19,.085,.014,WOOD)

func _workbench() -> void:
	world._contact(self,Vector3(2.35,.018,.46),Vector2(2.24,2.85))
	for z in [-.11,1.12]:
		for x in [2.03,2.81]:
			box(x,.48,z,.104,.98,.12,STEEL)
	box(2.42,.98,.51,1.05,.15,1.66,WOOD)
	box(2.5,1.32,.06,.63,.54,.42,RUST)
	box(2.5,1.33,.291,.54,.39,.032,STEEL)
	for j in 5:
		box(2.39,1.22+j*.053,.32,.25,.016,.026,CREAM)
	can(2.65,1.32,.335,.072,.061,CREAM).rotation.x = PI*.5
	box(2.67,1.87,.04,.021,.72,.025,STEEL).rotation.z = -.25
	for j in 4:
		box(2.42,1.067+j*.015,.87,.54,.014,.42,CREAM).rotation.y = .18*j
	for i in range(4):
		world._torus(self,Vector3(-2.35,.11+.21*i,2.11),.28,.49,STEEL)
	can(-1.61,.27,2.18,.224,.52,RUST)
	can(-1.61,.54,2.18,.226,.03,STEEL)
