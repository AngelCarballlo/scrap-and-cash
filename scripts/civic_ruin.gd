extends "res://scripts/workshop.gd"

# A fixed shell plus one removable pile per site. Both are baked in the
# finished building's local coordinates, including its non-uniform X scale.
const RUST := "#904a33"
const BRICK := "#af5940"
const DUST := "#958476"
const FADED := "#467376"
const BUILD_TIME := .76

var debris: MeshInstance3D
var sparks: CPUParticles3D
var elapsed := BUILD_TIME
var slip := false

func mount(world,parent: Node3D,id: String,at: Vector3) -> void:
	w = world
	site = MeshInstance3D.new()
	site.name = id.capitalize()+"Ruin"
	parent.add_child(site)
	site.position = at
	frame = Node3D.new()
	slip = id=="ramp"
	if slip:
		_slip()
	else:
		var narrow := id=="dynamo"
		site.scale.x = .64 if narrow else .84
		var width := 3.40 if narrow else 4.36
		box(0,.085,0,width,.17,2.50 if narrow else 2.67,"#575d59")
		box(0,.18,0,width-.18,.05,2.28,"#494d4a")
		w._contact(parent,at,Vector2(width*site.scale.x*1.28,3.38))
		match id:
			"foundry": _foundry()
			"robotics": _robotics()
			"dynamo": _dynamo()
	bake()
	frame = Node3D.new()
	_rubble(id)
	debris = bake("Debris")
	debris.reparent(parent,false)
	debris.transform = site.transform

func _foundry() -> void:
	# The cold charging cup keeps the same silhouette and fractured lining.
	taper(.56,.78,-.43,.46,.77,1.22,RUST,10)
	drum(.56,1.43,-.43,.76,.14,IRON,10)
	drum(.56,1.509,-.43,.61,.025,DARK,10)
	for i in [0,1,2,5,6,7]:
		var a: float=i*TAU/9.
		box(.56+.66*cos(a),1.58,-.43+.66*sin(a),.34,.16,.21,DUST).rotation.y=-a+PI*.5
	# A broken brick flue with a black bore, the cold oven and a buckled hoist.
	box(-.6,.72,-1.,2.85,1.12,.33,RUST)
	taper(-1.26,1.31,-.51,.64,.41,2.26,BRICK,10)
	for ring: Vector2 in [Vector2(1.63,.54),Vector2(2.18,.48)]:
		drum(-1.26,ring.x,-.51,ring.y,.12,IRON,10)
	drum(-1.26,2.45,-.51,.34,.03,DARK,10)
	for i in [0,1,3,4,5,6,9]:
		var a: float = i*TAU/10.
		var h := .33 if i in [4,5] else .15
		box(-1.26+.35*sin(a),2.43+h*.5,-.51,.22,h,.15,RUST if i%2 else BRICK).rotation.y=a
	box(-1.03,.82,.39,1.58,1.29,1.20,RUST)
	drum(-1.03,.82,1.,.55,.18,IRON).rotation.x=PI*.5
	drum(-1.03,.82,1.11,.42,.07,DARK).rotation.x=PI*.5
	for i in 5:
		box(-1.33+i*.15,.62,1.16,.06,.36,.06,PLATE).rotation.z=i*.13
	box(1.84,.99,-.77,.27,1.66,.35,IRON).rotation.z=.12
	beam(Vector3(1.76,1.74,-.77),Vector3(-.2,.96,-.77),.19,PINE)
	beam(Vector3(1.74,1.15,-.77),Vector3(.89,1.40,-.77),.13,IRON)
	for i in 4:
		box(.08+i*.42,.95-.07*i,-.05,.41,.13,1.87,"#a35c3a" if i%2 else "#b5774e").rotation.x=.46+i*.06
	beam(Vector3(1.04,.22,1.03),Vector3(1.75,1.61,-.58),.16,RUST)

func _robotics() -> void:
	# Two snapped rails leave the cradle and its salvaged eye exposed.
	for z in [-1.04,-.48]:
		beam(Vector3(-1.79,1.07,z),Vector3(-1.47,2.23,z),.19,FADED)
		beam(Vector3(-1.47,2.23,z),Vector3(-.62,2.52,z),.19,DUST)
	drum(.77,.85,.58,.41,.42,FADED,10).rotation.x=.82
	drum(.77,1.05,.78,.26,.12,DARK,10).rotation.x=.82
	# The chamfered door has lost one jamb. The arm is folded onto the bench.
	box(.15,.83,-1.,3.75,1.28,.25,FADED)
	box(1.89,.85,-.03,.31,1.43,2.04,FADED)
	box(1.76,.95,1.,.30,1.53,.28,IRON).rotation.z=.10
	beam(Vector3(1.66,1.64,1.),Vector3(1.14,2.,1.),.24,FADED)
	beam(Vector3(1.2,1.96,1.),Vector3(.09,1.43,1.),.25,FADED)
	beam(Vector3(1.13,1.83,1.12),Vector3(.25,1.41,1.12),.05,ZINC)
	for i in 3:
		box(1.64-i*.49,1.65+.08*i,-.13,.48,.12,1.95,"#598e8a").rotation.z=.12+.21*i
	box(-1.84,.56,.94,.33,.79,.24,IRON).rotation.z=.39
	box(.43,.48,.06,1.80,.48,1.20,PLATE)
	box(.43,.77,.06,1.93,.11,1.29,"#6e8580").rotation.z=-.12
	drum(-1.23,.44,-.25,.57,.45,IRON)
	var shoulder := Vector3(-1.27,1.01,-.23)
	var elbow := Vector3(-.59,1.65,.04)
	var wrist := Vector3(.02,.98,.46)
	beam(shoulder,elbow,.37,"#c07c37")
	beam(elbow,wrist,.26,"#b06a39")
	for p: Vector3 in [shoulder,elbow,wrist]:
		drum(p.x,p.y,p.z,.28,.48,IRON,10).rotation.x=PI*.5
		drum(p.x,p.y,p.z+.25,.15,.06,DUST,8).rotation.x=PI*.5
	for side: int in [-1,1]:
		beam(wrist,Vector3(.1+side*.27,.66,1.),.10,IRON)

func _dynamo() -> void:
	# Missing rotor and the warped frame of the generator.
	box(0,.78,-1.,3.16,1.19,.25,FADED)
	box(-1.46,.92,-.03,.29,1.50,2.15,FADED)
	box(1.47,.53,-.03,.27,.87,2.15,IRON)
	box(-.42,.43,.38,1.83,.47,1.11,PLATE)
	drum(-.42,.99,.47,.71,.67,DARK).rotation.x=PI*.5
	hoop(Vector3(-.42,.99,.89),.63,.16,"#b77542").rotation.x=PI*.5
	for i in [1,2,3,5,6,9,10]:
		var a: float = i*TAU/12.
		box(-.42+.63*cos(a),.99+.63*sin(a),.95,.28,.12,.17,RUST).rotation.z=a
	# Exposed offset laminations, cracked insulators and one cut copper lead.
	for i in 3:
		var ring:=hoop(Vector3(-.44,1.12,-.66+.43*i),.74,.18,"#b57b49")
		ring.rotation=Vector3(PI*.40,.12,.08)
	for j in 2:
		var x:=.82+.41*j
		drum(x,.54,-.22,.248,.72,FADED,8)
		drum(x,.99,-.22,.19,.16,DUST,8)
	beam(Vector3(.83,.97,-.22),Vector3(.42,.55,.49),.091,"#b97f58")

func _slip() -> void:
	# Low, walkable threshold. Both interrupted rails fall below the water.
	box(0,-.07,-.32,2.77,.16,.76,IRON)
	for side: int in [-1,1]:
		var z := .86 if side<0 else .19
		box(side*1.26,-.25,z,.27,1.11,.31,RUST).rotation.z=.31*side
		drum(side*1.11,.31,z,.17,.13,DUST,8).rotation.z=.31*side
		box(side*1.03,.02,z*.5,.23,.17,z+.14,RUST)
		box(side*1.07,-.27,z+.29,.20,.14,.95,PINE).rotation.x=.89
		drum(side*.68,-.08,z+.23,.12,.57,PLATE,8).rotation.z=1.36
	hoop(Vector3(-1.10,.09,.75),.26,.105,DARK).rotation.x=.36

func _rubble(id: String) -> void:
	var narrow := id=="dynamo"
	var y := .02 if slip else .21
	var z := -.04 if slip else 1.03
	var width := 1.04 if slip else (1.34 if narrow else 1.82)
	for i in 11:
		var s := .14+.04*(i%4)
		var x := width*(i*.2-1.)
		var chip := box(x,y+s*.31,z+.1*sin(i*3.4),s*1.53,s*.71,s,[DUST,RUST,PLATE][i%3])
		chip.rotation = Vector3(.28*i,.66*i,.35*i)
	for i in 2:
		var plank := box((i-.5)*width*.61,y+.20,z-.23,width*1.19,.14,.31,OAK if i else PINE)
		plank.rotation = Vector3(.13,-.41 if i else .21,.21 if i else -.17)

# Only a live state change starts the short repair. A restored save and
# reduced motion always resolve to the final mesh, including mid-repair.
func show_state(model: Node3D,built: bool,animate: bool,dt: float) -> void:
	if not built or not animate:
		elapsed = BUILD_TIME
	elif site.visible:
		elapsed = 0.
		if not sparks:
			sparks = plume("Assembly",Vector3.ZERO,18,"#ffc46a",Vector3(.056,.16,.05),3.7)
			sparks.reparent(site.get_parent(),false)
			sparks.position = site.position+Vector3(0,.22,-.06 if slip else 1.)
			sparks.one_shot = true
			sparks.explosiveness = .76
			sparks.spread = 58.
		sparks.show()
		sparks.restart()
	site.visible = not built
	if model:
		model.visible = built
	elapsed = minf(BUILD_TIME,elapsed+dt)
	if elapsed==BUILD_TIME:
		debris.visible = not built
		debris.scale = site.scale
		if model:
			model.scale.y = 1.
		if sparks:
			sparks.emitting = false
			sparks.hide()
		return
	var t := elapsed/BUILD_TIME
	debris.visible = t<.44
	debris.scale = site.scale*maxf(.01,1.-smoothstep(0.,.44,t))
	if not slip:
		model.scale.y = .16+.84*smoothstep(.04,.96,t)
