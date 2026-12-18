extends "res://scripts/workshop.gd"

const FONT := preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
const Parts := preload("res://scripts/scrap_parts.gd")
const INK := "#293c3d"
const STEEL := "#526561"
const CLAY := "#cb5634"
const RUST := "#843d30"
const GOLD := "#ffae25"
const CYAN := "#65f5eb"
const SHELL := "#2e8090"
const ENAMEL := "#b7dacf"

# One moving casting per workshop. Idle stations never need a process callback.
class Station extends MeshInstance3D:
	var world
	var tool: MeshInstance3D
	var sparks: CPUParticles3D
	var stream: MeshInstance3D
	var elapsed := 0.

	func _ready() -> void:
		set_process(false)

	func reset_cycle() -> void:
		elapsed = 0.
		tool.rotation.z = 0.
		if stream:
			stream.hide()
		sparks.emitting = false
		sparks.hide()
		set_process(false)

	func _process(dt: float) -> void:
		# Construction returns to the recipe sheet. Wait for the player to see the work.
		if world.menu_open:
			return
		var yard = world.current_interaction_yard
		elapsed += dt
		if elapsed>=1.1 or not is_visible_in_tree() or yard.phase!="day" or yard.indoors or yard.reduced or yard.fast_render:
			reset_cycle()
			return
		var stroke := smoothstep(.02,.35,elapsed)-smoothstep(.59,.98,elapsed)
		tool.rotation.z = stroke*(-.90 if stream else -.31)
		if stream:
			stream.visible = stroke>.94
		if stroke>.94 and not sparks.visible:
			sparks.show()
			sparks.restart()

static func activate(additions: Dictionary, yard) -> void:
	var project: String = yard.Civic.IDS[yard.event_value]
	var station: Station
	match project:
		"foundry","tower","mortar","coil","flak": station = additions.get("foundry")
		"robotics","collector_1","collector_2": station = additions.get("robotics")
	if station:
		station.reset_cycle()
		station.set_process(not yard.reduced and not yard.fast_render)

static func mount(world,kind: String,at: Vector3,yaw: float = 0.) -> Node3D:
	var shop := Station.new()
	shop.name = "DefenseFoundry" if kind=="foundry" else "RobotGarage"
	shop.world = world
	world.stage.add_child(shop)
	shop.position = at
	shop.rotation.y = yaw
	var builder = new()
	builder.w = world
	builder.site = shop
	builder._build(shop,kind=="foundry")
	return shop

func _build(shop: Station,foundry: bool) -> void:
	# Yard owns the solids. Keep the 4.36 × 2.70 plinth and the clear apron.
	frame = Node3D.new()
	box(0,.09,-.02,4.36,.18,2.7,STEEL)
	if foundry:
		_foundry(shop)
	else:
		_garage(shop)
	shop.sparks.one_shot = true
	shop.sparks.explosiveness = .82
	shop.sparks.lifetime = .32
	shop.sparks.particle_flag_align_y = true

func _part(id: int,at: Vector3,size: float,tilt := 0.) -> void:
	var part := Parts.new(w).build(id)
	frame.add_child(part)
	part.position = at
	part.scale = Vector3.ONE*size
	part.rotation.x = tilt

func _plate(title: String,at: Vector3,color: String) -> void:
	box(at.x,at.y,at.z,2.30,.42,.13,DARK).rotation.x = -.24
	box(at.x,at.y-.19,at.z+.102,2.22,.04,.034,color).rotation.x = -.24
	for side in [-1,1]:
		drum(at.x+1.05*side,at.y,at.z+.077,.047,.05,ZINC,6).rotation.x = PI*.5
	var label := Label3D.new()
	label.name = "Fascia"
	label.text = title
	label.font = FONT
	label.font_size = 70
	label.pixel_size = .0046
	label.modulate = Color(color)
	label.outline_size = 0
	label.position = at+Vector3(0,.017,.075)
	label.rotation.x = -.24
	site.add_child(label)

func _lamps() -> void:
	# One unlit surface for the small night cues, no extra lights or shadow passes.
	var strip := bake("Lamps")
	var paint: StandardMaterial3D = w.batches.paint.duplicate()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.material_override = paint
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _foundry(shop: Station) -> void:
	_hearth()
	_gantry()
	_moulds()
	bake()
	# Keep the tall, narrow stack's tap bounds separate from the rest of the roof.
	frame = Node3D.new()
	taper(-1.26,2.70,-.18,.44,.32,1.42,CLAY)
	drum(-1.26,2.53,-.18,.434,.19,CREAM)
	drum(-1.26,2.98,-.18,.392,.11,IRON)
	taper(-1.26,3.31,-.18,.354,.32,.28,RUST)
	drum(-1.26,3.50,-.18,.426,.16,IRON)
	drum(-1.26,3.59,-.18,.317,.033,"#101a23")
	bake("Stack")
	frame = Node3D.new()
	drum(-1.26,.94,.90,.424,.04,"#ff6626").rotation.x = PI*.5
	drum(-1.26,.90,.925,.308,.038,"#ffbc34").rotation.x = PI*.5
	box(-1.26,.66,.95,.69,.19,.12,"#ffed86")
	drum(-1.26,3.612,-.18,.208,.016,"#f2692f")
	_lamps()
	# The ladle rolls on trunnions above the open mould, clear of the doorway.
	frame = Node3D.new()
	taper(0,0,0,.255,.388,.54,PLATE)
	drum(0,-.183,0,.32,.072,RUST)
	drum(0,.245,0,.424,.10,IRON)
	drum(0,0,0,.074,.942,DARK,8).rotation.x = PI*.5
	drum(0,0,.445,.13,.102,GOLD,8).rotation.x = PI*.5
	drum(0,0,.50,.069,.056,DARK,6).rotation.x = PI*.5
	shop.tool = bake("Ladle",Vector3(-.14,1.25,.78))
	w._cyl(shop.tool,Vector3(0,.303,0),.347,.029,GOLD,12).material_override = w._mat("#ffbd38",true)
	shop.stream = w._cyl(shop,Vector3(.34,.975,.78),.052,.32,GOLD,7)
	shop.stream.material_override = w._mat("#ffdd65",true)
	shop.stream.hide()
	shop.sparks = plume("Sparks",Vector3(.34,.85,.78),12,"#ffd359",Vector3(.037,.135,.037),2.6)

func _hearth() -> void:
	# A second, open charging cup. The bright recessed mouth and its dark
	# horseshoe lining are visible from the high playing camera, not just
	# from the front under the crane.
	taper(.58,1.30,-.60,.53,.90,1.92,RUST,12)
	drum(.58,2.19,-.60,.91,.21,IRON,12)
	taper(.58,2.43,-.60,.88,.79,.32,CLAY,12)
	drum(.58,2.60,-.60,.735,.035,"#3c2626",12)
	drum(.58,2.628,-.60,.59,.024,"#f77926",12)
	drum(.53,2.65,-.55,.37,.018,"#ffca4f",10)
	for i in 8:
		var a:=i*TAU/9.
		var lip:=box(.58+.72*cos(a),2.68,-.60+.72*sin(a),.40,.20,.24,CREAM if i%3 else "#b98757")
		lip.rotation.y=-a+PI*.5
	# Tap spout above the ladle and two visible feed straps.
	box(.39,1.31,.10,.53,.24,.63,IRON).rotation.x=-.30
	for x in [.12,1.11]:
		box(x,1.42,.02,.14,1.4,.15,PLATE)
	# Bell-shaped refractory, armoured throat and exhaust feeding the ridge vent.
	drum(-1.26,.40,.02,.804,.43,IRON)
	drum(-1.26,1.04,.02,.753,.93,CLAY)
	taper(-1.26,1.79,-.08,.82,.44,.60,RUST)
	for y in [.56,1.51]:
		drum(-1.26,y,.02,.81,.115,IRON)
	for i in 5:
		var a := i*PI*.25
		var radial := Vector3(cos(a),0,sin(a))
		drum(-1.26+.798*radial.x,1.512,.02+.798*radial.z,.052,.098,ZINC,6).quaternion = Quaternion(Vector3.UP,radial)
	drum(-1.26,.94,.746,.601,.257,IRON).rotation.x = PI*.5
	drum(-1.26,.94,.85,.50,.078,RUST).rotation.x = PI*.5
	for x in [-1.57,-1.37,-1.15,-.95]:
		box(x,.789,.981,.058,.367,.064,DARK)
	box(-1.26,.516,.969,1.32,.154,.53,PLATE)
	drum(-.13,2.36,-.68,.148,2.38,ZINC).rotation.z = PI*.5
	drum(1.09,2.21,-.68,.162,.443,PLATE)
	for x in [-.69,.736]:
		drum(x,2.36,-.68,.183,.107,IRON).rotation.z = PI*.5
	taper(1.09,1.94,-.68,.442,.196,.38,PLATE,8)

func _gantry() -> void:
	box(.65,1.08,-1.14,2.86,1.9,.20,RUST)
	# The broken-back canopy shelters only the rear rack; leave the melt open.
	for i in 2:
		box(1.60+.21*i,2.07,-.69,.23,.10,.80,RUST).rotation.x=.20
	box(1.946,1.30,.16,.224,2.25,.26,IRON)
	box(1.946,.43,.16,.36,.50,.37,PLATE)
	beam(Vector3(1.94,1.73,.16),Vector3(1.34,2.30,.16),.122,GOLD)
	box(.631,2.40,.16,2.97,.264,.14,GOLD)
	for y in [2.26,2.55]:
		box(.631,y,.16,3.00,.072,.355,IRON)
	_plate("FUNDICIÓN",Vector3(.85,2.374,.407),"#ffcc6c")
	# The two suspension straps pass outside the rim and meet the pivot axle.
	box(-.14,2.112,.557,.435,.169,1.115,CLAY)
	drum(-.14,2.02,.78,.143,.968,PLATE,10).rotation.x = PI*.5
	drum(-.14,2.02,1.238,.119,.086,GOLD,8).rotation.x = PI*.5
	drum(-.14,2.02,1.289,.062,.047,DARK,6).rotation.x = PI*.5
	for z in [.337,1.224]:
		drum(-.14,1.65,z,.033,.792,DARK,6)

func _moulds() -> void:
	for y in [.64,1.17,1.675]:
		box(1.29,y,-.378,1.25,.088,.716,PLATE)
	_part(11,Vector3(1.28,1.225,-.36),1.)
	_part(12,Vector3(1.26,.70,-.29),1.10)
	# A matching socket and barrel recess beside a finished turret on the jig.
	box(1.06,.431,.702,1.74,.50,.65,CLAY)
	box(.423,.312,1.032,.37,.075,.026,RUST).rotation.z = -.087
	box(.319,.37,1.036,.15,.043,.035,ZINC).rotation.z = -.19
	box(1.031,.733,.72,1.81,.131,.81,IRON)
	drum(.392,.803,.76,.213,.026,DARK)
	box(.657,.801,.76,.389,.022,.126,DARK)
	drum(1.196,.87,.724,.326,.143,PLATE)
	taper(1.196,1.028,.724,.28,.181,.206,ZINC,8)
	drum(1.196,1.037,1.011,.095,.46,IRON,8).rotation.x = PI*.5
	drum(1.196,1.037,1.224,.117,.092,GOLD,8).rotation.x = PI*.5
	drum(1.196,1.037,1.275,.076,.026,DARK,8).rotation.x = PI*.5
	# Bench hammer, slung flat for a readable silhouette.
	box(1.581,.463,1.054,.529,.072,.079,CREAM).rotation.z = .12
	box(1.37,.432,1.054,.126,.284,.133,PLATE).rotation.z = .12
	box(0,.192,1.216,3.78,.036,.168,GOLD)
	for i in 10:
		box(-1.678+i*.369,.216,1.216,.164,.018,.203,DARK).rotation.y = .46

func _garage(shop: Station) -> void:
	_portal()
	_assembly()
	_diagnostics()
	bake()
	frame = Node3D.new()
	for side in [-1,1]:
		box(side*1.94,1.29,.984,.092,.936,.034,CYAN)
		box(.09+side*.152,1.234,1.089,.078,.152,.036,CYAN)
		box(side*.67,.215,1.091,.118,.053,.382,CYAN)
		box(side*.54,3.324,-.49,.33,.041,.19,CYAN)
	for i in 5:
		var length: float = [.12,.21,.091,.266,.185][i]
		box(1.155+i*.105,1.204+length*.5,.962,.063,length,.051,CYAN if i<4 else GOLD)
	for x in [1.192,1.554]:
		drum(x,1.878,.109,.143,.221,CYAN,10)
	_lamps()
	frame = Node3D.new()
	box(.542,.074,0,1.11,.224,.24,GOLD).rotation.z = .136
	box(.412,.053,.126,.217,.061,.018,"#be642e").rotation.z = .136
	box(.452,.225,0,.846,.067,.117,DARK).rotation.z = .136
	drum(0,0,0,.205,.384,DARK).rotation.x = PI*.5
	drum(0,0,.216,.121,.059,ENAMEL,8).rotation.x = PI*.5
	drum(1.036,.141,0,.169,.261,IRON).rotation.x = PI*.5
	drum(1.036,.141,.15,.082,.062,GOLD,8).rotation.x = PI*.5
	drum(1.036,-.075,0,.107,.253,ZINC,8)
	taper(1.036,-.246,0,.038,.086,.128,IRON,8)
	shop.tool = bake("AssemblyArm",Vector3(-.96,2.063,.697))
	shop.sparks = plume("Arc",Vector3(-.069,1.42,.697),8,"#9dfff9",Vector3(.032,.118,.032),2.2)

func _portal() -> void:
	box(0,1.21,-1.143,4.038,2.075,.193,IRON)
	# An open maintenance cradle instead of a solid garage roof.
	# Two sweeping rear ribs and the off-centre hoist frame the robot head.
	for z in [-1.04,-.48]:
		var rib:=[Vector3(-1.83,1.89,z),Vector3(-1.51,2.73,z),
			Vector3(-.74,3.21,z),Vector3(.74,3.21,z),Vector3(1.58,2.68,z),Vector3(1.91,1.89,z)]
		for i in rib.size()-1:
			beam(rib[i],rib[i+1],.21,ENAMEL if z>-.5 else SHELL)
	for x in [-.74,.74]:
		box(x,3.21,-.76,.20,.20,.73,IRON)
	box(.26,3.02,-.31,.56,.27,1.35,GOLD)
	drum(.26,2.91,.23,.21,.65,IRON,12).rotation.z=PI*.5
	for x in [.04,.48]:
		beam(Vector3(x,2.83,.23),Vector3(x-.02,2.09,.36),.065,IRON)
	# A suspended round collector shell with one deep-set optical port.
	taper(.24,1.79,.29,.45,.65,.49,ENAMEL,10)
	taper(.24,2.12,.29,.65,.37,.19,SHELL,10)
	drum(.24,1.58,.29,.46,.13,IRON,10)
	drum(.24,1.83,.80,.36,.16,DARK,12).rotation.x=PI*.43
	drum(.24,1.88,.89,.23,.105,CYAN,12).rotation.x=PI*.43
	for x in [-.39,.87]:
		drum(x,1.86,.27,.25,.24,GOLD,10).rotation.z=PI*.5
	for side in [-1,1]:
		var x: float = 1.94*side
		box(x,1.062,-.116,.225,1.769,2.21,SHELL)
		box(side*1.591,2.32,-.73,1.103,.193,.47,SHELL).rotation.z = -side*PI*.25
		box(side*1.592,2.321,.089,1.18,.204,.21,ENAMEL).rotation.z = -side*PI*.25
		box(x,1.095,.84,.285,1.86,.267,ENAMEL)
		box(x,.454,.84,.361,.535,.364,IRON)
		box(x,1.291,.969,.191,1.028,.042,IRON)
		box(x,1.984,.376,.323,.168,1.261,SHELL)
		drum(x,.598,1.038,.063,.065,GOLD,6).rotation.x = PI*.5
	box(-.74,2.504,-.80,1.19,.28,.18,ENAMEL)
	drum(0,2.36,-.211,.181,2.85,PLATE).rotation.z = PI*.5
	_plate("ROBÓTICA",Vector3(.12,.38,1.24),CYAN)

func _assembly() -> void:
	# Telescopic jig and the open wheel frame of a collector.
	box(.062,.277,.583,1.625,.175,1.15,IRON)
	drum(.07,.472,.626,.448,.256,ZINC,10)
	box(.068,.666,.643,1.39,.16,.913,SHELL)
	box(.078,.674,1.10,.878,.078,.052,ENAMEL)
	for side in [-1,1]:
		var x: float = .09+.477*side
		drum(x,.948,.705,.239,.173,DARK,10).rotation.z = PI*.5
		drum(x+.083*side,.948,.705,.141,.049,GOLD,8).rotation.z = PI*.5
		box(x,.85,.94,.153,.206,.108,ZINC).rotation.x = -.21
		box(.09+.267*side,1.009,.676,.089,.37,.449,ENAMEL)
	box(.09,1.066,.651,.726,.103,.525,PLATE)
	box(.09,1.243,.693,.821,.367,.625,GOLD)
	box(.09,1.233,1.012,.702,.272,.124,DARK)
	box(.09,1.432,.725,.457,.053,.304,IRON)
	drum(-1.332,.49,.617,.353,.585,PLATE)
	drum(-1.332,.82,.617,.413,.18,GOLD)
	beam(Vector3(-1.331,.831,.697),Vector3(-.96,2.063,.697),.32,GOLD)
	beam(Vector3(-1.54,.851,.697),Vector3(-1.242,1.842,.697),.122,ZINC)
	drum(-1.27,1.072,.708,.241,.394,IRON).rotation.x = PI*.5
	drum(-1.27,1.072,.921,.135,.062,GOLD,8).rotation.x = PI*.5
	_part(5,Vector3(-.564,1.334,-.922),.801,PI*.5)

func _diagnostics() -> void:
	box(1.353,.622,.596,.737,.877,.624,PLATE)
	for y in [.465,.791]:
		box(1.353,y,.926,.64,.271,.063,SHELL)
		box(1.353,y+.057,.968,.298,.05,.058,ENAMEL)
	box(1.353,1.335,.808,.815,.564,.224,ENAMEL)
	box(1.353,1.335,.923,.694,.445,.062,DARK)
	box(1.365,1.652,.03,.858,.092,.633,ZINC)
	for x in [1.192,1.554]:
		drum(x,1.884,.109,.137,.396,IRON,10)
		drum(x,2.099,.109,.104,.057,GOLD,8)
	# Flexible feed from the terminal to the lift, below the bench top.
	var path := [Vector3(1.14,1.076,.923),Vector3(.925,.808,1.035),Vector3(.827,.449,1.122),Vector3(.562,.432,1.143),Vector3(.402,.63,1.054)]
	for i in path.size()-1:
		beam(path[i],path[i+1],.066,"#e77337")
	_part(8,Vector3(.527,1.252,-.759),.81,PI*.5)
