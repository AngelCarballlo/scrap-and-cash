extends "res://scripts/workshop.gd"

# A rolling mill straddles the quarry's delivery gantry. The open hot bay
# faces the valley; the north face has the doors and a loading platform.
const SCALE := "#693b30"
const CLAY := "#bf5332"
const HOT := "#ff6d25"
const WHEEL := Vector3(-2.87,2.18,1.47)
const PINION := Vector3(-1.39,2.50,1.47)
const PRESS := Vector3(-.12,.96,.96)
var flywheel: MeshInstance3D
var pinion: MeshInstance3D
var hammer: MeshInstance3D
var sparks: CPUParticles3D
var draft: CPUParticles3D
var heat := OmniLight3D.new()

func build(world,at: Vector2,id: String):
	place(world,at,id,Vector2(8.7,2.9))
	_apron()
	_drive_house()
	_hot_bay()
	_furnace()
	_gantry()
	bake()
	flywheel = _gear("Flywheel",WHEEL,1.,14)
	pinion = _gear("Pinion",PINION,.50,7)
	frame = Node3D.new()
	drum(0,.83,0,.24,1.43,ZINC)
	box(0,.26,0,1.19,.31,.52,BRASS)
	box(0,.045,0,.95,.16,.42,DARK)
	for x in [-.44,0,.44]:
		box(x,.253,.27,.15,.28,.044,IRON).rotation.z = -.37
	hammer = bake("Hammer",PRESS)
	draft = vapor(Vector3(2.45,5.43,.04),"#ad8e7d",.36,1.52)
	sparks = plume("Scale",PRESS+Vector3(0,0,.21),22,"#ffd966",Vector3(.048,.19,.048),3.7)
	sparks.particle_flag_align_y = true
	sparks.direction = Vector3(0,.64,.59)
	sparks.spread = 69
	sparks.gravity = Vector3.DOWN*10.
	sparks.lifetime = .39
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(.49,.04,.05)
	heat.position = PRESS+Vector3(0,.14,.27)
	heat.light_color = Color("#ff7331")
	heat.omni_range = 2.4
	heat.shadow_enabled = false
	heat.hide()
	site.add_child(heat)
	pose(0.,false)

func _apron():
	box(0,.1,0,8.7,.2,2.9,IRON)
	for i in 9:
		box(i-4,.016,-2.53,.988,.05,2.21,"#817866")
		if i%2==0:
			box(i-4,.046,-3.46,.65,.012,.09,BRASS)
	# Cool steel threshold and twin outfeed rails, flush with the ground.
	for i in 3:
		box(-1.94+i*1.78,.013,1.92,1.77,.045,.94,"#665448")
	for x in [-.91,.65]:
		box(x,.035,1.95,.104,.033,1.,ZINC)
	for i in 6:
		drum(-.12,.044,1.56+i*.14,.05,1.47,PLATE,8).rotation.z=PI*.5

func _drive_house():
	box(-2.82,1.29,-.08,2.97,2.23,2.41,TEAL)
	box(-2.82,2.46,-.19,3.04,.2,2.33,IRON)
	for x in [-4.06,-1.69]:
		box(x,1.28,.97,.18,2.52,.23,IRON)
	# Sloping northlight and the flywheel's open bearings.
	for i in 5:
		box(-3.98+i*.58,2.73,-.19,.548,.123,2.21,"#7da7a9" if i%2 else PLATE).rotation.x=.24
	box(-2.82,3.,-1.28,3.04,.18,.16,IRON)
	box(-2.82,2.68,-1.19,2.98,.44,.12,ZINC)
	for i in 4:
		box(-3.87+i*.69,1.49,-1.31,.61,.90,.086,IRON)
		box(-3.87+i*.69,1.49,-1.36,.51,.72,.052,"#c0dfce")
	for x in [-3.48,-2.85,-2.22]:
		box(x,.60,1.145,.53,.46,.115,DARK)
		for y in [.49,.61,.73]:
			box(x,y,1.23,.46,.043,.09,PLATE).rotation.x=-.28
	for p in [WHEEL,PINION]:
		drum(p.x,p.y,.87,.132,1.39,ZINC).rotation.x=PI*.5

func _gear(id:String,at:Vector3,r:float,count:int) -> MeshInstance3D:
	frame = Node3D.new()
	var steel := BRASS if count>7 else ZINC
	for i in count:
		var a := i*TAU/count
		var p := Vector2.from_angle(a)*r
		box(p.x*.888,p.y*.888,0,.179,.41 if count>7 else .39,.23,steel).rotation.z=a
		box(p.x,p.y,0,.154,.203,.20,steel).rotation.z=a
		if i%2==0 or count==7:
			box(p.x*.48,p.y*.48,0,.78*r,.091 if count>7 else .068,.115,CLAY if count>7 else IRON).rotation.z=a
	drum(0,0,0,.215,.34,IRON).rotation.x=PI*.5
	drum(0,0,.184,.128,.09,steel,8).rotation.x=PI*.5
	return bake(id,at)

func _hot_bay():
	box(0,1.65,-1.03,2.84,3.13,.53,SCALE)
	box(0,1.1,-1.32,2.08,1.88,.12,IRON)
	for j in 8:
		box(0,.34+j*.212,-1.392,1.97,.172,.07,PLATE)
	box(0,2.22,-1.64,2.43,.123,.85,BRASS).rotation.x=-.14
	for x in [-1.12,.91]:
		box(x,1.61,.62,.27,2.87,.63,IRON)
		box(x,.48,.62,.55,.69,.84,PLATE)
		box(x,1.68,.96,.14,1.63,.081,ZINC)
		box(x,2.64,.73,.46,.34,.64,BRASS)
	# The top of the hot work is level with the hammer shoe at impact.
	box(-.12,.46,.59,1.71,.56,1.47,IRON)
	box(-.12,.76,.75,1.54,.12,1.2,DARK)
	box(-.12,.861,.74,1.41,.138,1.16,HOT)
	box(-.12,.929,.74,1.28,.019,1.03,"#fff08c")
	for i in 5:
		box(-.85+i*.36,1.55,-.71,.25,1.25,.18,"#ec6b2a" if i%2 else CLAY)
	box(-.12,2.94,.76,2.62,.50,.96,PLATE)
	drum(-.12,2.72,.96,.47,.56,IRON)
	drum(-.12,2.46,.96,.44,.127,BRASS)
	box(-.12,3.24,-.05,2.63,.17,2.81,IRON)
	# Split vent and reinforced crest sit above the press cylinder.
	for i in 5:
		box(-.98+i*.425,3.395,-.32,.314,.2,1.42,ZINC).rotation.z=.22
	drum(-.12,3.56,.86,.46,.59,CLAY)
	drum(-.12,3.89,.86,.52,.14,DARK)
	drum(-.12,3.99,.86,.28,.086,BRASS)

func _furnace():
	# Bellied cupola with bands over a firebrick hearth and offset stack.
	box(2.79,1.11,0,3.05,1.89,2.54,SCALE)
	box(2.79,2.09,0,3.15,.22,2.71,IRON)
	for i in 3:
		var x := 1.94+.78*i
		for side in [-1,1]:
			box(x,1.04,side*1.29,.73,1.37,.11,IRON)
			box(x,1.04,side*1.358,.52,.94,.06,CLAY)
			for k in 4:
				box(x,.75+.2*k,side*1.406,.46,.084,.04,"#ffab3a" if k<3 else HOT)
	taper(2.45,2.67,.04,.76,1.10,1.04,CLAY)
	taper(2.45,3.63,.04,1.1,.68,.94,"#934631")
	for y in [2.28,3.14,4.1]:
		drum(2.45,y,.04,1.15 if y==3.14 else .87,.16,IRON)
	for i in 10:
		var a := i*TAU/10.
		var v := Vector2.from_angle(a)
		beam(Vector3(2.45+v.x*.79,2.25,.04+v.y*.79),Vector3(2.45+v.x*1.1,3.14,.04+v.y*1.1),.072,BRASS)
	taper(2.45,4.69,.04,.63,.45,1.12,"#623f39")
	for y in [4.26,4.74,5.21]:
		drum(2.45,y,.04,.67-(y-4.26)*.179,.18,CREAM if y==4.74 else IRON)
	drum(2.45,5.33,.04,.54,.11,CLAY)
	drum(2.45,5.389,.04,.41,.018,DARK)
	# Return duct above the press and a bolted access stair on the east wall.
	drum(1.34,3.86,-.47,.178,2.08,ZINC).rotation.z=PI*.5
	drum(.33,3.54,-.47,.18,.71,ZINC)
	for x in [.52,1.34,1.81]:
		drum(x,3.86,-.47,.237,.101,IRON).rotation.z=PI*.5
	for z in [.53,1.02]:
		drum(4.41,1.42,z,.046,2.51,BRASS,8)
		for y in [.42,1.86]:
			box(4.34,y,z,.22,.07,.07,IRON)
	for i in 9:
		box(4.41,.33+i*.266,.77,.086,.052,.56,ZINC)

func _gantry():
	# Reuse the old freestanding ore winch at (37,-51), with a genuine
	# walk-through undercroft between it and the casting floor.
	const X := 7.
	const Z := -.9
	box(X,.15,Z,2.1,.29,1.80,IRON)
	# Feed room below the elevated bin; side frames remain open above.
	box(X,.86,Z,1.49,1.17,1.08,TEAL)
	box(X,1.51,Z,1.67,.14,1.31,IRON)
	for i in 3:
		box(X+(i-1)*.43,1.,Z+.55,.39,.62,.053,DARK)
		box(X+(i-1)*.43,1.,Z+.593,.31,.48,.054,CREAM if i==0 else ZINC)
	box(X,.47,Z+.573,1.34,.075,.101,BRASS)
	for x in [X-.81,X+.81]:
		for z in [Z-.57,Z+.57]:
			box(x,1.79,z,.17,3.32,.17,PLATE)
			box(x,.44,z,.32,.6,.35,BRASS)
		for s in [-1,1]:
			beam(Vector3(x,.41,Z-s*.51),Vector3(x,2.99,Z+s*.51),.096,ZINC)
	box(X,3.47,Z,2.11,.22,1.68,IRON)
	taper(X,3.94,Z,.52,.92,.89,CLAY,8)
	drum(X,4.4,Z,.946,.12,BRASS,8)
	drum(X,4.464,Z,.85,.042,DARK,8)
	for i in 7:
		var a := i*TAU/7.
		drum(X+.51*cos(a),4.47,Z+.53*sin(a),.26,.24,PLATE if i%3 else SCALE,6).rotation.x=sin(a)*.52
	taper(X,3.07,Z,.27,.51,.68,"#754539",8)
	for z in [Z-.42,Z+.42]:
		box(5.1,2.72,z,4.49,.18,.16,BRASS)
		box(5.1,3.29,z,4.49,.12,.16,PLATE)
		for i in 8:
			box(3.18+i*.541,3.02,z,.1,.76,.096,IRON).rotation.z=.77 if i%2 else -.77
	box(5.02,2.79,Z,4.45,.29,.74,DARK)
	for i in 8:
		drum(3.41+i*.45,2.97,Z,.143,.71,ZINC,8).rotation.x=PI*.5
	for i in 4:
		drum(3.86+i*.75,3.16,Z,.22,.29,IRON if i%2 else SCALE,6).rotation.z=i*.6

func pose(time: float,active: bool):
	var t := fposmod(time,2.)
	var drop := smoothstep(.34,.60,t)-smoothstep(.72,1.58,t)
	hammer.position.y = PRESS.y+.67*(1.-drop)
	flywheel.rotation.z = time*.5*PI
	pinion.rotation.z = PI/7.-2.*flywheel.rotation.z
	draft.visible = active
	draft.emitting = active
	sparks.visible = active
	sparks.emitting = active and t>=.60 and t<.79
	heat.visible = active
	heat.light_energy = .83+1.9*drop
