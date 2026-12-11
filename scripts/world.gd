extends SubViewportContainer

const Yard := preload("res://scripts/yard.gd")
const ASSETS := "res://assets/parts/"
const WORKER := preload("res://assets/worker/worker.glb")
const CRUSHER := preload("res://assets/parts/yard-crusher.glb")
const Shore := preload("res://scripts/coast.gd")
const STONE := preload("res://assets/parts/stone.gdshader")
const TIDE := preload("res://assets/parts/tide.gdshader")
const PART_COLORS := ["#b9d4c8","#c47755","#d99b58","#749eaa","#dd784f","#414747","#b18b5d","#907ab4","#74ad91","#508e8c","#aab4ae"]
const PART_MODELS := ["","coil","","fan","battery","","motor","shell","relay","",""]
const RUST := "#986149"
const IRON := "#343d3c"
const OYSTER := "#b6ae93"
const SAGE := "#6b8276"
const ORANGE := "#be723e"
var viewport: SubViewport
var stage: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var lamp: OmniLight3D
var worker: Node3D
var thief: Node3D
var mover: AnimationPlayer
var suspect: AnimationPlayer
var socket: Node3D
var cargo: Node3D
var machine: Node3D
var piston: Node3D
var drum: Node3D
var ready_light: Node3D
var alarm_light: Node3D
var gate_zones: Array[Node3D] = []
var spotlight: Node3D
var fence: Node3D
var braces: Node3D
var alarm: Node3D
var site_visuals: Array[Node3D] = []
var stations: Dictionary = {}
var crates: Array[Node3D] = []
var lids: Array[MeshInstance3D] = []
var sockets: Array[MeshInstance3D] = []
var magnet: Node3D
var relay_signal: MeshInstance3D
var relay_hatch: MeshInstance3D
var crate_glow: Array[MeshInstance3D] = []
var mats: Dictionary = {}
var loaded: Dictionary = {}
var aim: Node3D
var last_cargo := -1
var last_position := Yard.HOME
var economy_fx: Node3D
var indicators: Dictionary = {}
var withdraw_fx := 0.0
var sale_marker := 0.0
var sale_port := Yard.Port.NONE
var processing_beat := 0.0
var next_compaction := .46
var last_known_piece := 0
var anim := ""
var ticker := 0.0
var is_setup := false
var piston_origin := Vector3.ZERO
var flash := 0.0
var fx: Node3D
var generation := -1
var capture_anchor := false
var dog: Node3D
var dog_motion: AnimationPlayer
var dog_alert := 0.0
var staff: Array[Node3D] = []
var vera: Node3D
var last_wave := -1

func setup(yard: Yard) -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.size = Vector2i(maxi(1,int(size.x)),maxi(1,int(size.y)))
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	stage = Node3D.new()
	viewport.add_child(stage)
	fx = Node3D.new()
	stage.add_child(fx)
	economy_fx = Node3D.new()
	economy_fx.name = "EconomyMotion"
	stage.add_child(economy_fx)
	var background := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#526967")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b7c8cf")
	env.ambient_light_energy = .6
	env.ambient_light_sky_contribution = 0.0
	background.environment = env
	stage.add_child(background)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,-8)
	sun.light_energy = .96
	sun.light_color = Color("#ffe6c3")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 28
	stage.add_child(sun)
	lamp = OmniLight3D.new()
	lamp.position = Vector3(-2.2,3.8,6.8)
	lamp.omni_range = 10.1
	lamp.light_color = Color("#ffcf85")
	lamp.light_energy = 2.0
	lamp.hide()
	stage.add_child(lamp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 17.4
	stage.add_child(cam)
	cam.current = true
	_build(yard)
	for port in [Yard.Port.MAIN,Yard.Port.RELAY,Yard.Port.CRANE]:
		var indicator := _cyl(stage,_intake(port)+Vector3(0,.075,.08),.076,.065,"#6c8271",12)
		indicator.name = "IntakeStatus%d" % port
		indicator.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		indicator.hide()
		indicators[port] = indicator
	worker = WORKER.instantiate() as Node3D
	stage.add_child(worker)
	worker.scale = Vector3.ONE*1.14
	mover = worker.find_child("AnimationPlayer",true,false) as AnimationPlayer
	_setup_anim(mover)
	socket = worker.find_child("carry_socket",true,false) as Node3D
	if not socket:
		socket = worker
	cargo = Node3D.new()
	cargo.name = "VisibleScrap"
	socket.add_child(cargo)
	if socket==worker:
		cargo.position = Vector3(0,1.08,.46)
	thief = WORKER.instantiate() as Node3D
	stage.add_child(thief)
	thief.scale = Vector3.ONE*.99
	_dark(thief)
	suspect = thief.find_child("AnimationPlayer",true,false) as AnimationPlayer
	_setup_anim(suspect)
	thief.hide()
	aim = Node3D.new()
	stage.add_child(aim)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = .45
	torus.outer_radius = .55
	torus.rings = 20
	torus.ring_segments = 8
	ring.mesh = torus
	ring.scale.y = .06
	ring.material_override = _mat("#ffe17c",true)
	aim.add_child(ring)
	aim.hide()
	last_position = yard.position
	is_setup = true
	update_yard(yard,.05,-1,Vector2.ZERO)

func _build(yard: Yard) -> void:
	_terrain()
	_landmarks()
	_build_crane()
	_build_relay()
	for i in range(3):
		var z := 3.04-9.5*i
		_box(stage,Vector3(0,-.018,z),Vector3(28.6,.035,.29),"#a69b76")
		var barrier := Node3D.new()
		stage.add_child(barrier)
		gate_zones.append(barrier)
		barrier.position.z = z-.11
		for x: float in [-13.7,-9.6,-5.5,-1.4,2.7,6.8,10.9,14.4]:
			_box(barrier,Vector3(x,.49,0),Vector3(.17,1.08,.24),IRON)
			_box(barrier,Vector3(x,1.03,0),Vector3(.17,.13,.24),ORANGE)
		for y: float in [.29,.74]:
			_box(barrier,Vector3(0,y,0),Vector3(28.4,.11,.14),IRON)
		for i_ in range(18):
			_box(barrier,Vector3(-13.7+1.6*i_,.77,.079),Vector3(.24,.12,.021),ORANGE)
		# Painted frames remain after opening; a gate reads as a place, not a lane.
		for x: float in [-2.3,2.3]:
			_box(stage,Vector3(x,.69,z),Vector3(.28,1.39,.35),SAGE)
			_box(stage,Vector3(x,1.43,z),Vector3(.31,.1,.38),ORANGE)
	machine = CRUSHER.instantiate() as Node3D
	stage.add_child(machine)
	machine.position = Vector3(-2.82,0,6.96)
	machine.scale = Vector3.ONE*1.10
	machine.rotation.y = 0.12
	_repaint_press(machine)
	piston = machine.find_child("compression_piston",true,false) as Node3D
	drum = machine.find_child("feed_drum",true,false) as Node3D
	ready_light = machine.find_child("status_good",true,false) as Node3D
	alarm_light = machine.find_child("status_alarm",true,false) as Node3D
	if piston:
		piston_origin = piston.position
	_pad(Yard.SCALE, "#87694b", "press")
	_pad(Yard.SHOP, "#556e63", "shop")
	_pad(Yard.STASH, "#687e7d", "jobs")
	spotlight = _asset("yard-floodlight")
	stage.add_child(spotlight)
	spotlight.position = Vector3(-5.15,0,7.15)
	spotlight.hide()
	fence = Node3D.new()
	stage.add_child(fence)
	for i in range(3):
		var rail := _asset("yard-fence")
		fence.add_child(rail)
		rail.position = Vector3(-5.55+i*1.72,0,10.38)
	fence.hide()
	braces = Node3D.new()
	stage.add_child(braces)
	for i in range(3):
		_box(braces,Vector3(-5.55+i*1.72,.47,10.26),Vector3(1.63,.37,.11),"#788f7b")
	_box(braces,Vector3(-4.52,.36,7.23),Vector3(.32,.68,.44),"#967153")
	braces.hide()
	alarm = _asset("yard-alarm")
	stage.add_child(alarm)
	alarm.position = Vector3(-4.75,0,8.75)
	alarm.hide()
	for i in range(yard.sites.size()):
		var d: Dictionary = yard.sites[i]
		var at: Vector2 = d["at"]
		var kind: int = d["part"]
		var base := Node3D.new()
		base.position = Vector3(at.x,0,at.y)
		stage.add_child(base)
		var holder := Node3D.new()
		base.add_child(holder)
		site_visuals.append(holder)
		if i % 4 == 0:
			_box(base,Vector3(0,.039,0),Vector3(1.05,.076,.75),"#494942").rotation_degrees.y = (i%7)*7.0-20.0
		for j in range(4):
			var part := _part(kind)
			holder.add_child(part)
			part.position = Vector3([-.32,.23,.09,-.25][j],.05+(0.10 if j>=2 else 0.0),[-.19,-.18,.27,.25][j])
			part.rotation.y = float(i*2+j)*1.71
			var factor: float = .69+(0.16 if kind>=5 else .0)
			part.scale = Vector3.ONE*factor
	for entry: Array in Shore.CACHES:
		var at: Vector2 = entry[0]
		var crate := Node3D.new()
		stage.add_child(crate)
		crate.position = Vector3(at.x,.025,at.y)
		crates.append(crate)
		_box(crate,Vector3(0,.19,0),Vector3(.95,.39,.69),"#253733")
		lids.append(_box(crate,Vector3(0,.40,0),Vector3(.97,.08,.72),"#837953"))
		for x: float in [-.29,.29]:
			_box(crate,Vector3(x,.25,.34),Vector3(.08,.51,.04),OYSTER)
		var pulse := _box(crate,Vector3(0,.41,.35),Vector3(.20,.08,.065),"#e2af6a")
		pulse.material_override = _mat("#e2af6a",true)
		crate_glow.append(pulse)

func _terrain() -> void:
	var sea := _box(stage,Vector3(0,-.65,-14),Vector3(86,.14,90),IRON)
	var water := ShaderMaterial.new()
	water.shader = TIDE
	sea.material_override = water
	_box(stage,Vector3(0,-.33,-15.0),Vector3(29,.62,55),IRON)
	for i in range(5):
		var z := 7.7-10.6*i
		if i==4:
			z = -37.5
		var deep := 11.0
		var pave := _box(stage,Vector3(0,-.12,z),Vector3(29.1,.24,deep),IRON)
		var concrete := ShaderMaterial.new()
		concrete.shader = STONE
		concrete.set_shader_parameter("base",[Color("#77756b"),Color("#625f55"),Color("#687878"),Color("#626965"),Color("#6b736e")][i])
		concrete.set_shader_parameter("wetness",[.42,.34,.62,.56,.64][i])
		pave.material_override = concrete
	for z in range(-41,13):
		# Ballast and worn sleepers, with steel rails continuous across the map.
		_box(stage,Vector3(.07,.013,z+.2),Vector3(1.76,.045,.18),"#514a3f" if z%3==0 else "#696356")
		if z%4==0:
			for side in [-1,1]:
				_box(stage,Vector3(side*14.48,.10,z),Vector3(.24,.37,4.0),"#4c5853")
	for x: float in [-.55,.65]:
		_box(stage,Vector3(x,.051,-14.5),Vector3(.076,.097,54.0),"#3b3d39")
		_box(stage,Vector3(x,.104,-14.5),Vector3(.066,.015,54.0),"#a29882")
	for z: float in [7.6,-1.2,-11.2,-22.0,-32.0]:
		for i in range(7):
			var x := 2.4+1.72*i
			_box(stage,Vector3(x,.014,z),Vector3(.90,.024,.044),"#b9aa7d")
			_box(stage,Vector3(-x,.014,z),Vector3(.90,.024,.044),"#b9aa7d")
	for i in range(28):
		var z := -43.0+i*2.04
		var side := -1 if i%3!=1 else 1
		var x := 15.18*side+(sin(float(i))*1.12)
		_boulder(Vector3(x,-.37,z),.38+(i%6)*.31,["#3c4947","#515c56","#6f6f5f"][i%3])
		if i%2==0:
			_cyl(stage,Vector3(-14.11,.22,z),.13,.53,"#384947",9)
			_cyl(stage,Vector3(-14.11,.52,z),.14,.11,"#aaa083",9)
	for i in range(24):
		var x := (5.3+fmod(i*1.39,8.4))*(-1 if i%2==0 else 1)
		var z := 11.4-fmod(i*11.83,52.4)
		_puddle(Vector3(x,.011,z),.38+(i%6)*.15)
		if i%2==0:
			_tuft(Vector3(x+.35,.014,z+.2),i)
	quay_line(Vector3(0,-.35,13.07),28.3)

func quay_line(at: Vector3,width: float) -> void:
	_box(stage,at,Vector3(width,.58,.32),"#59645c")
	for i in range(20):
		_box(stage,at+Vector3(-13.2+i*1.4,.03,.19),Vector3(.91,.34,.09),"#464c46")

func _puddle(at: Vector3,r: float) -> void:
	var wet := _cyl(stage,at,r,.017,"#596660",9)
	wet.scale.z = .58
	wet.rotation.y = at.x*.73

func _tuft(at: Vector3,j: int) -> void:
	for i in range(3):
		var reed := _box(stage,at+Vector3((i-1)*.08,.15,i*.075),Vector3(.035,.29+i*.043,.025),"#88916c" if (j+i)%2==0 else "#536a56")
		reed.rotation.z = .31*(i-1)

func _landmarks() -> void:
	# Service hut and hand-letter-free marks, dense near the player and low in front.
	_shed(Vector3(5.15,0,9.23),Vector3(1.9,1.44,2.25),SAGE)
	_shed(Vector3(-5.4,0,4.8),Vector3(1.45,1.16,1.67),RUST)
	_van(Vector3(-8.9,0,7.15))
	_van(Vector3(9.28,0,3.98))
	for x: float in [-12.1,10.25]:
		for i in range(3):
			_barrel(Vector3(x+i*.46,0,11.38),i%2==0)
	for p: Vector3 in [Vector3(-12.2,0,-.82),Vector3(11.1,0,-5.25),Vector3(6.7,0,-.70)]:
		_container(p,2.82,RUST)
	_shed(Vector3(-7.3,0,-1.7),Vector3(3.2,2.15,2.9),"#74786a")
	_box(stage,Vector3(-8.3,1.8,-1.55),Vector3(.22,3.42,.24),IRON)
	_box(stage,Vector3(-8.3,3.50,-1.55),Vector3(.37,.16,.37),RUST)
	for i in range(3):
		_container(Vector3(11.7,0,-19.2+i*2.93),2.6,SAGE if i==0 else RUST)
	_deck(Vector3(-12.2,0,-16.3),7.2)
	# Drydock hull: ribs are repeated structural pieces, not set dressing pellets.
	for i in range(9):
		var z := -34.5+.96*i
		var span := 3.1-absf(i-4)*.26
		for side in [-1,1]:
			var plate := _box(stage,Vector3(7.5+side*span*.44,.65,z),Vector3(.27,1.26,.99),RUST if i%3==0 else "#4c5c58")
			plate.rotation.z = -side*.29
			_box(stage,Vector3(7.5+side*span*.51,1.27,z),Vector3(.13,.11,.98),OYSTER)
		_box(stage,Vector3(7.5,.15,z),Vector3(span,.30,.96),"#343e38")
	for i in range(4):
		_barrel(Vector3(-10.2+i*.57,0,-30.7),i%2==0)

func _shed(at: Vector3,dims: Vector3,col: String) -> void:
	_box(stage,at+Vector3(0,dims.y*.5,0),dims,col)
	for i in range(9):
		_box(stage,at+Vector3(-dims.x*.45+i*dims.x*.11,dims.y*.49,dims.z*.51),Vector3(.034,dims.y*.91,.06),"#3e4a42")
	_box(stage,at+Vector3(0,dims.y+.10,0),Vector3(dims.x+.36,.16,dims.z+.37),IRON)
	_box(stage,at+Vector3(-dims.x*.54,dims.y*.66,0),Vector3(.10,.47,dims.z*.49),"#273c3c")
	_box(stage,at+Vector3(-dims.x*.60,dims.y*.49,0),Vector3(.21,.08,dims.z*.57),OYSTER)

func _barrel(at: Vector3,orange: bool) -> void:
	_cyl(stage,at+Vector3(0,.31,0),.23,.61,ORANGE if orange else SAGE,12)
	for y: float in [.12,.42,.60]:
		_cyl(stage,at+Vector3(0,y,0),.238,.044,IRON,12)

func _van(at: Vector3) -> void:
	var van := Node3D.new()
	stage.add_child(van)
	van.position = at
	van.rotation.y = -.28 if at.x<0 else .44
	_box(van,Vector3(0,.48,0),Vector3(1.37,.64,2.7),OYSTER)
	_box(van,Vector3(0,.96,-.42),Vector3(1.37,.64,1.8),"#747e68")
	_box(van,Vector3(0,1.28,-.38),Vector3(1.44,.09,1.94),OYSTER)
	_box(van,Vector3(0,1.01,.50),Vector3(1.14,.36,.045),"#303e3a")
	_box(van,Vector3(0,.43,1.35),Vector3(1.24,.15,.06),IRON)
	for side in [-1,1]:
		for z: float in [-.91,.89]:
			_cyl(van,Vector3(side*.72,.28,z),.28,.19,"#242b2b").rotation_degrees.z = 90
		_box(van,Vector3(side*.69,.92,-.10),Vector3(.04,.31,.52),"#303e3a")

func _container(at: Vector3,length: float,col: String) -> void:
	_box(stage,at+Vector3(0,.66,0),Vector3(1.38,1.32,length),col)
	for i in range(10):
		for side in [-1,1]:
			_box(stage,at+Vector3(side*.71,.67,-length*.46+i*length*.102),Vector3(.072,1.21,.06),col)
	_box(stage,at+Vector3(0,1.33,0),Vector3(1.45,.12,length+.12),IRON)
	for x: float in [-.47,.47]:
		_box(stage,at+Vector3(x,.64,length*.50),Vector3(.043,1.10,.052),OYSTER)

func _deck(at: Vector3,length: float) -> void:
	for i in range(13):
		_box(stage,at+Vector3(0,.055,i*length/13.0),Vector3(2.6,.16,.43),"#605548" if i%2==0 else "#756b59")
	for i in range(4):
		_cyl(stage,at+Vector3(-1.35,.27,i*1.7),.12,.62,IRON)

func _build_crane() -> void:
	var p := Vector3(Shore.CRANE.x,0,Shore.CRANE.y)
	for sign_: float in [-1,1]:
		var x := sign_*2.86
		_box(stage,p+Vector3(x,.22,-.62),Vector3(1.28,.44,1.36),IRON)
		_box(stage,p+Vector3(x,2.20,-.62),Vector3(.38,4.18,.48),ORANGE)
		_box(stage,p+Vector3(x-.32*sign_,1.0,-.62),Vector3(.22,2.0,.38),RUST).rotation.z = sign_*.35
	_box(stage,p+Vector3(0,4.29,-.62),Vector3(6.55,.51,.72),ORANGE)
	_box(stage,p+Vector3(0,4.58,-.62),Vector3(6.84,.12,.81),IRON)
	_box(stage,p+Vector3(-2.01,3.7,-.64),Vector3(.99,.88,.92),SAGE)
	_box(stage,p+Vector3(-2.01,3.77,-.13),Vector3(.72,.49,.08),"#2b4240")
	var floor_ := _box(stage,p+Vector3(0,.08,0),Vector3(3.2,.19,1.65),"#394940")
	for i in range(4):
		var socket_mesh := _box(stage,p+Vector3(-.69+i*.46,.43,-.68),Vector3(.29,.25,.18),"#605e53")
		sockets.append(socket_mesh)
	magnet = Node3D.new()
	stage.add_child(magnet)
	magnet.position = p+Vector3(.62,2.85,-.56)
	_cyl(magnet,Vector3(0,.91,0),.045,1.87,IRON)
	_cyl(magnet,Vector3.ZERO,.40,.22,ORANGE)
	_cyl(magnet,Vector3(0,-.14,0),.32,.08,IRON)
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _repaint_press(root: Node) -> void:
	if root is MeshInstance3D:
		var model := root as MeshInstance3D
		for i in range(model.mesh.get_surface_count()):
			var mat := model.get_active_material(i) as StandardMaterial3D
			if mat == null or mat.emission_enabled:
				continue
			var c := mat.albedo_color
			var replacement := mat.duplicate() as StandardMaterial3D
			if c.g > c.r*1.13 and c.g > c.b*1.04:
				replacement.albedo_color = Color("#6a7767") if c.g>.35 else Color("#404b46")
			elif c.r > c.b*1.7 and c.g > c.b*1.3:
				replacement.albedo_color = Color(ORANGE)
			replacement.roughness = .84
			model.set_surface_override_material(i,replacement)
	for child in root.get_children():
		_repaint_press(child)

func _build_relay() -> void:
	var p := Vector3(Shore.RELAY.x,0,Shore.RELAY.y)
	var badge := _pad(Shore.RELAY,"#5d7164","feed")
	stations.erase("feed")
	stations["relay"] = badge
	var by_track := p+Vector3(-1.07,0,.01)
	_box(stage,by_track+Vector3(0,.15,0),Vector3(.80,.30,1.43),IRON)
	_box(stage,by_track+Vector3(0,.41,0),Vector3(.68,.24,1.19),SAGE)
	for z: float in [-.45,-.03,.41]:
		_box(stage,by_track+Vector3(0,.57,z),Vector3(.71,.068,.075),ORANGE)
	relay_hatch = _box(stage,by_track+Vector3(0,.61,0),Vector3(.61,.07,.87),"#485e54")
	var narrow := p+Vector3(.85,0,-.52)
	_box(stage,narrow+Vector3(0,.41,0),Vector3(.17,.82,.22),IRON)
	relay_signal = _box(stage,narrow+Vector3(0,.84,0),Vector3(.27,.19,.24),ORANGE)

func _pad(pos: Vector2,col: String,kind: String) -> Sprite3D:
	_box(stage,Vector3(pos.x,.014,pos.y),Vector3(1.92,.025,1.29),col)
	for x in [-.84,.84]:
		_box(stage,Vector3(pos.x+x,.03,pos.y),Vector3(.05,.024,1.39),"#ffda82")
	var badge := Sprite3D.new()
	badge.texture = load("res://assets/ui/"+kind+".svg")
	badge.pixel_size = .012
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.position = Vector3(pos.x,.65,pos.y+.42)
	stage.add_child(badge)
	stations[kind] = badge
	return badge

func _asset(id: String) -> Node3D:
	if not loaded.has(id):
		loaded[id] = load(ASSETS+id+".glb")
	var res: PackedScene = loaded[id]
	if res:
		return res.instantiate() as Node3D
	return Node3D.new()

func _part(i: int) -> Node3D:
	var root := Node3D.new()
	var name_: String = PART_MODELS[i] if i < PART_MODELS.size() else ""
	if name_ != "":
		var model := _asset(name_)
		root.add_child(model)
		model.position.y = -.63
		_tone_scrap(model)
	else:
		match i:
			0:
				_cyl(root,Vector3(0,.17,0),.21,.33,"#9d705c")
				_cyl(root,Vector3(0,.30,0),.214,.073,"#9da99c")
				_cyl(root,Vector3(0,.055,0),.208,.10,"#6b867a")
			2:
				var pipe := _cyl(root,Vector3(0,.18,0),.12,.74,"#ba8250")
				pipe.rotation_degrees.z = 82
				_cyl(root,Vector3(.26,.20,0),.13,.13,"#734e3d").rotation_degrees.z = 90
			5:
				_cyl(root,Vector3(0,.135,0),.51,.27,"#354349",20)
				_cyl(root,Vector3(0,.273,0),.35,.04,"#9fafa9",16)
				_cyl(root,Vector3(0,.307,0),.11,.055,"#4f5c5b",12)
				for k in range(5):
					var t := TAU*k/5.0
					_cyl(root,Vector3(cos(t)*.24,.311,sin(t)*.24),.036,.025,"#596760",8)
			9:
				_box(root,Vector3(0,.09,0),Vector3(.77,.14,.56),PART_COLORS[i])
				_cyl(root,Vector3(0,.32,0),.24,.79,"#508e8c",18).rotation_degrees.z = 90
				_cyl(root,Vector3(-.40,.32,0),.19,.10,"#e3bc76").rotation_degrees.z = 90
				_box(root,Vector3(.21,.57,0),Vector3(.18,.23,.22),"#c88955")
			10:
				_box(root,Vector3(0,.24,0),Vector3(.89,.40,.65),PART_COLORS[i])
				for x: float in [-.27,0.0,.27]:
					_cyl(root,Vector3(x,.46,0),.115,.10,"#283e42")
				for z: float in [-.35,.35]:
					_box(root,Vector3(0,.22,z),Vector3(.78,.08,.15),"#87745c")
			11:
				for j in range(3):
					_box(root,Vector3((j-1)*.11,.085+j*.065,0),Vector3(.65,.039,.41),"#9b9e8d").rotation.y = j*.33
			12:
				for j in range(3):
					_cyl(root,Vector3((j-1)*.13,.14+j*.04,0),.055,.56,"#c18656").rotation.z = 1.24+j*.10
			13:
				_cyl(root,Vector3(0,.24,0),.09,.45,"#516759")
				for j in range(4):
					_cyl(root,Vector3(0,.10+j*.077,0),.18-j*.016,.045,"#d1c5a4")
			14:
				_cyl(root,Vector3(0,.19,0),.17,.54,SAGE).rotation.z = PI*.5
				_cyl(root,Vector3(0,.36,0),.048,.30,IRON)
				_torus(root,Vector3(0,.51,0),.10,.15,RUST)
			15:
				for j in range(5):
					_torus(root,Vector3(0,.05+j*.07,0),.115,.15,"#66675a")
			16:
				_cyl(root,Vector3(0,.13,0),.24,.15,"#797a6b")
				for j in range(10):
					var rad := j*TAU/10
					_box(root,Vector3(cos(rad)*.25,.13,sin(rad)*.25),Vector3(.105,.14,.10),"#797a6b").rotation.y = -rad
				_cyl(root,Vector3(0,.23,0),.10,.067,IRON)
			17:
				_cyl(root,Vector3(0,.19,0),.115,.26,"#b79b66")
				for j in range(3):
					var rad := j*TAU/3
					_box(root,Vector3(cos(rad)*.21,.12,sin(rad)*.21),Vector3(.35,.07,.17),"#b79b66").rotation.y = -rad-.26
			18:
				_torus(root,Vector3(0,.13,0),.14,.233,"#9caaa8")
				for j in range(7):
					var rad := j*TAU/7
					_cyl(root,Vector3(cos(rad)*.149,.16,sin(rad)*.149),.033,.067,IRON,8)
			19:
				_cyl(root,Vector3(0,.22,0),.22,.39,"#875f47")
				for j in range(5):
					_torus(root,Vector3(0,.095+j*.055,0),.20,.235,"#c28353")
				_cyl(root,Vector3(0,.44,0),.25,.065,IRON)
			20:
				_cyl(root,Vector3(0,.24,0),.28,.78,"#777c70").rotation.z = PI*.5
				for j in range(4):
					_cyl(root,Vector3(-.23+j*.15,.25,0),.303,.042,IRON).rotation.z = PI*.5
				_cyl(root,Vector3(.405,.24,0),.20,.06,"#c3a87c").rotation.z = PI*.5
			21:
				_box(root,Vector3(0,.13,.11),Vector3(.10,.17,.77),IRON)
				for side in [-1,1]:
					_box(root,Vector3(side*.22,.14,-.24),Vector3(.35,.13,.13),RUST).rotation.y = side*.34
				_torus(root,Vector3(0,.19,.52),.06,.105,IRON)
			22:
				_torus(root,Vector3(0,.12,0),.26,.34,"#53665d")
				for j in range(3):
					_box(root,Vector3(0,.12,0),Vector3(.54,.075,.075),"#53665d").rotation.y = TAU*j/6
				_cyl(root,Vector3(0,.16,0),.095,.13,ORANGE)
	return root

func _tone_scrap(root: Node) -> void:
	if root is MeshInstance3D:
		var model := root as MeshInstance3D
		for i in range(model.mesh.get_surface_count()):
			var mat := model.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			var key := str(mat.get_instance_id())
			if not mats.has(key):
				var replacement := mat.duplicate() as StandardMaterial3D
				var c := mat.albedo_color
				var v := c.get_luminance()
				var muted := c.lerp(Color(v,v,v,c.a),.54)
				replacement.albedo_color = muted.darkened(.19)
				replacement.emission_enabled = false
				replacement.roughness = .86
				mats[key] = replacement
			model.set_surface_override_material(i,mats[key])
	for child in root.get_children():
		_tone_scrap(child)

func _torus(parent: Node3D, at: Vector3, inner: float, outer: float, tint: String) -> void:
	var m := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 12
	shape.ring_segments = 6
	m.mesh = shape
	m.position = at
	m.material_override = _mat(tint)
	parent.add_child(m)

func _mat(hex: String,emissive := false) -> StandardMaterial3D:
	var key := hex+("!" if emissive else "")
	if mats.has(key):
		return mats[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(hex)
	material.roughness = .73
	if emissive:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats[key] = material
	return material

func _box(parent: Node3D,at: Vector3,dims: Vector3,hex: String) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	b.mesh = mesh
	b.material_override = _mat(hex)
	parent.add_child(b)
	b.position = at
	return b

func _cyl(parent: Node3D,at: Vector3,r: float,h: float,hex: String,n := 16) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mesh.radial_segments = n
	b.mesh = mesh
	b.material_override = _mat(hex)
	parent.add_child(b)
	b.position = at
	return b

func _boulder(at: Vector3,factor: float,hex: String) -> void:
	var b := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1
	mesh.height = 1.7
	mesh.radial_segments = 7
	mesh.rings = 4
	b.mesh = mesh
	b.material_override = _mat(hex)
	stage.add_child(b)
	b.position = at
	b.scale = Vector3(factor*1.8,factor*.8,factor)

func _setup_anim(player: AnimationPlayer) -> void:
	if not player:
		return
	for clip in ["idle","walk","carry","carry_idle"]:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if player.has_animation("idle"):
		player.play("idle")

func _dark(n: Node) -> void:
	if n is MeshInstance3D:
		n.material_override = _mat("#414253" if "Head" not in str(n.name) else "#967057")
	for child in n.get_children():
		_dark(child)

func _tint_thief(n: Node,shade: String) -> void:
	if n is MeshInstance3D:
		n.material_override = _mat(shade if "Head" not in str(n.name) else "#967057")
	for child in n.get_children():
		_tint_thief(child,shade)

func update_yard(yard: Yard,dt: float,selection: int,movement: Vector2) -> void:
	if not is_setup:
		return
	ticker += dt
	withdraw_fx = maxf(0,withdraw_fx-dt)
	flash = maxf(0,flash-dt)
	worker.position = Vector3(yard.position.x,.03,yard.position.y)
	if movement.length_squared() > .001:
		worker.rotation.y = lerp_angle(worker.rotation.y,atan2(movement.x,movement.y),minf(1,dt*19))
	var shifted := last_position.distance_squared_to(yard.position) > .000009
	last_position = yard.position
	if mover:
		var action := ("carry" if shifted else "carry_idle") if yard.kg() != 0 else ("walk" if shifted else "idle")
		if action != anim and mover.has_animation(action):
			anim = action
			mover.play(action,.09)
	var cargo_hash := hash(yard.bag)
	if last_cargo != cargo_hash:
		last_cargo = cargo_hash
		_sync_cargo(yard)
	var focus := Vector3(yard.position.x*.88-.66,0,yard.position.y-3.68)
	var offset := Vector3(3.7,11.25,12.7)
	cam.position = cam.position.lerp(focus+offset,1.0-exp(-dt*12.0)) if cam.position.length()>.1 else focus+offset
	cam.look_at(cam.position-offset,Vector3.UP)
	for i in range(gate_zones.size()):
		gate_zones[i].visible = yard.zone <= i
	for i in range(site_visuals.size()):
		var registered := yard.stock[i]
		var in_range := yard.position.distance_squared_to(yard.sites[i]["at"]) < 320
		site_visuals[i].visible = in_range
		if in_range:
			for k in range(4):
				site_visuals[i].get_child(k).visible = registered > k
	for key: String in stations:
		var badge: Sprite3D = stations[key]
		badge.visible = yard.phase == "day" and (key != "relay" or yard.relay_open())
		if key == "relay":
			badge.modulate = Color("#d0b686") if yard.mass_pending > 0 else Color("#bcf1d0")
		if key == "press":
			badge.texture = preload("res://assets/ui/feed.svg") if yard.kg() > 0 and not yard.mass_pending else preload("res://assets/ui/press.svg")
		badge.modulate.a = 1.0 if yard.position.distance_to(Vector2(badge.position.x,badge.position.z-.42)) < 2.4 else .68
	for i in range(crates.size()):
		var done := bool(yard.salvage & (1 << i))
		crate_glow[i].visible = not done
		lids[i].rotation.x = -.99 if done else 0.0
		lids[i].position = Vector3(0,.62,-.13) if done else Vector3(0,.40,0)
		crate_glow[i].scale.x = 1.0 if yard.reduced else 1.0+.26*sin(ticker*3.2+i)
	for i in range(sockets.size()):
		sockets[i].material_override = _mat("#87cfac",true) if yard.salvage & (1 << i) else _mat("#605e53")
	if yard.crane and not yard.reduced:
		magnet.position.y = 2.83+sin(ticker*1.9)*.26
	var relay_busy := yard.mass_pending > 0 and yard.batch_port == Yard.Port.RELAY
	relay_hatch.rotation.x = -.50 if relay_busy and not yard.reduced else 0.0
	relay_signal.material_override = _mat("#99ddb1",true) if yard.relay_open() and not relay_busy else _mat("#ad7545")
	spotlight.visible = yard.lights
	fence.visible = yard.fence
	braces.visible = yard.get("fortified") == true
	alarm.visible = yard.alarm
	aim.visible = selection >= 0
	if selection >= 0:
		var at: Vector2 = yard.sites[selection]["at"]
		aim.position = Vector3(at.x,.09,at.y)
	_update_machinery(yard,dt)
	if ready_light:
		ready_light.visible = yard.integrity >= 65 and flash <= 0
	if alarm_light:
		alarm_light.visible = yard.integrity < 65 or flash > 0
	_night(yard,dt)
	_yard_people(yard,dt,shifted)

func _sync_cargo(yard: Yard) -> void:
	for child in cargo.get_children():
		cargo.remove_child(child)
		child.queue_free()
	var slot := 0
	for kind in range(yard.bag.size()):
		for i in range(yard.bag[kind]):
			if slot == 9:
				return
			var part := _part(kind)
			part.scale = Vector3.ONE*.35
			part.set_meta("part_kind",kind)
			cargo.add_child(part)
			part.position = Vector3((slot%3)*.10-.10,(slot/3.0)*.13,0)
			part.rotation.y = slot*.51
			slot += 1

func _night(yard: Yard,dt: float) -> void:
	var active: bool = yard.phase == "night"
	sun.light_energy = lerpf(sun.light_energy,.29 if active else .84,minf(1,dt*5.0))
	sun.light_color = sun.light_color.lerp(Color("#759bd0") if active else Color("#ffe6c3"),minf(1,dt*5.0))
	env.ambient_light_energy = lerpf(env.ambient_light_energy,.37 if active else .40,minf(1,dt*5.0))
	lamp.visible = active and yard.lights
	thief.visible = active and not yard.deterred and not yard.raid_current().is_empty()
	if not thief.visible:
		return
	var current_close := yard.night_clock
	var anchor: Vector2 = yard.call("raid_anchor") if yard.has_method("raid_anchor") else Yard.INTRUDER
	var side: int = int(yard.call("raid_side")) if yard.has_method("raid_side") else 1
	var visible_after := maxf(0,yard.warn_after()-.9)
	if current_close<visible_after:
		thief.hide()
		return
	var current_wave: int = int(yard.get("wave_cursor")) if yard.get("wave_cursor")!=null else 0
	if last_wave != current_wave:
		last_wave = current_wave
		var kind := yard.raid_kind()
		thief.scale = Vector3.ONE*(.90 if kind == "runner" else (1.14 if kind == "sapper" else .99))
		_tint_thief(thief,"#605d83" if kind=="runner" else ("#903e57" if kind=="sapper" else "#414253"))
	var at := Vector2(6.75*side,anchor.y).lerp(anchor,clampf((current_close-visible_after)/maxf(.3,yard.warn_after()-visible_after),0,1))
	if current_close > yard.threat_at()-.68:
		at = at.lerp(Vector2(-2.05,6.97),clampf((current_close-yard.threat_at()+.68)/.68,0,1))
	thief.position = Vector3(at.x,.04,at.y)
	thief.rotation.y = -PI*.5*side
	if suspect:
		var pose := "pickup" if yard.attacked else "walk"
		if suspect.current_animation != pose and suspect.has_animation(pose):
			suspect.play(pose,.09)

func _intake(port: int) -> Vector3:
	match port:
		Yard.Port.RELAY: return Vector3(Shore.RELAY.x-1.07,.69,Shore.RELAY.y)
		Yard.Port.CRANE: return Vector3(Shore.CRANE.x+.55,.35,Shore.CRANE.y)
		_: return machine.to_global(Vector3(0,.39,1.30))

func _throat(port: int) -> Vector3:
	match port:
		Yard.Port.RELAY: return _intake(port)+Vector3(-.03,-.33,0)
		Yard.Port.CRANE: return _intake(port)+Vector3(0,1.68,-.46)
		_: return machine.to_global(Vector3(0,.55,.13))

func _update_machinery(yard: Yard,dt: float) -> void:
	var busy := int(yard.batch_port) if yard.mass_pending > 0 else Yard.Port.NONE
	var moving_press := busy == Yard.Port.MAIN and not yard.reduced
	var sale_live := sale_marker > 0.0
	# Keep a static acknowledgement in reduced motion; only regular motion breathes.
	for key: int in indicators:
		var light: MeshInstance3D = indicators[key]
		light.visible = busy == key or (sale_port == key and sale_live)
		if light.visible:
			var paid := sale_port == key and sale_live
			light.material_override = _mat("#a8e7ae" if paid else "#eac389",true)
			var pulse := 1.0+.45*sin(ticker*5.0) if not yard.reduced and not paid else 1.0
			light.scale = Vector3.ONE * (1.42 if paid else pulse)
	sale_marker = maxf(0,sale_marker-dt)
	if yard.reduced and economy_fx.get_child_count() > 0:
		for piece in economy_fx.get_children():
			economy_fx.remove_child(piece)
			piece.queue_free()
	cargo.scale = Vector3.ONE * (1.0 if yard.reduced else 1.0+.11*sin(withdraw_fx*PI/.20))
	if moving_press:
		processing_beat += dt
		var cycle := fposmod(processing_beat,.66)/.66
		# Approach rapidly, hold under pressure, then make a slower return stroke.
		var compression := smoothstep(.16,.47,cycle)*(1.0-smoothstep(.57,.98,cycle))
		if piston:
			piston.position = piston_origin+Vector3(0,-.23*compression,0)
		if drum:
			drum.rotation.x += (4.6-.9*compression)*dt
		if processing_beat >= next_compaction:
			next_compaction += .66
			_chips(_throat(Yard.Port.MAIN)+Vector3(0,-.04,.22),2,true)
	else:
		processing_beat = 0.0
		next_compaction = .32
		if piston:
			piston.position = piston_origin if yard.reduced else piston.position.lerp(piston_origin,1.0-exp(-dt*12.0))

func _chips(origin: Vector3,count: int,hot := false) -> void:
	for i in range(count):
		var direction := Vector3(cos(i*2.39+.6),0,sin(i*2.39+.6))
		var chip := _box(economy_fx,origin,Vector3(.080,.038,.045) if hot else Vector3(.075,.040,.066),"#f4cb82" if hot else "#abba9d")
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lift := .12+.045*i
		var tween := create_tween().bind_node(chip)
		tween.tween_method(func(t: float):
			chip.position = origin+direction*(.19+.23*t)*t+Vector3.UP*(sin(t*PI)*lift)
			chip.rotation.z = t * (2.1+i*.7)
			chip.scale = Vector3.ONE*(1.0-smoothstep(.52,1.0,t))
		,0.0,1.0,.22)
		tween.tween_callback(chip.queue_free)

func _take_scrap(yard: Yard) -> void:
	last_known_piece = yard.event_part
	if yard.reduced:
		return
	var unit: int = Yard.PARTS[last_known_piece][1]
	@warning_ignore("integer_division")
	var count := clampi(yard.event_value/unit,1,3)
	var source := Vector3(yard.pickup_origin.x,.18,yard.pickup_origin.y)
	_chips(source,mini(4,count+1))
	for i in range(count):
		var pickup := _part(last_known_piece)
		pickup.name = "PickupFlight"
		economy_fx.add_child(pickup)
		var launch := source+Vector3(.11*(i-1),.05*i,-.05*i)
		pickup.global_position = launch
		pickup.scale = Vector3.ONE*.49
		var tween := create_tween().bind_node(pickup)
		tween.tween_interval(.022*i)
		tween.tween_method(func(t: float):
			var dock := cargo.global_position+Vector3.UP*(.16+.065*i)
			pickup.global_position = launch.lerp(dock, smoothstep(0.0,1.0,t))+Vector3.UP*(sin(t*PI)*(.30+.09*i))
			pickup.rotation = Vector3(t*.76,t*(2.5+.32*i),-t*(.55+.24*i))
			pickup.scale = Vector3.ONE*lerpf(.49,.29,t)
		,0.0,1.0,.17+.021*i)
		tween.tween_callback(func():
			withdraw_fx = .15
			pickup.queue_free())

func _send_batch(port: int,yard: Yard) -> void:
	sale_marker = 0.0
	if yard.reduced:
		return
	var rendered_load := cargo.get_children()
	var count := mini(6,rendered_load.size())
	var mouth := _intake(port)
	var throat := _throat(port)
	var start := cargo.global_position
	for i in range(maxi(count,1)):
		var kind: int = rendered_load[i].get_meta("part_kind",last_known_piece) if i<count else last_known_piece
		var chunk := _part(kind)
		chunk.name = "IntakeFlight"
		economy_fx.add_child(chunk)
		var launch := start+Vector3(.07*(i-2),.052*i,0)
		chunk.global_position = launch
		chunk.scale = Vector3.ONE*.35
		var lip := mouth+Vector3(.10*(i%3-1),.013*i,0)
		var tween := create_tween().bind_node(chunk)
		tween.tween_interval(.031*i)
		tween.tween_method(func(t: float):
			chunk.global_position = launch.lerp(lip,t)+Vector3.UP*(sin(t*PI)*.22)
			chunk.rotation = Vector3(-t*1.1,t*1.2,t*.38)
		,0.0,1.0,.18)
		tween.tween_property(chunk,"global_position",throat,.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(chunk,"scale",Vector3.ONE*.09,.20)
		tween.tween_callback(chunk.queue_free)

func _sell_batch(port: int,yard: Yard) -> void:
	sale_port = port
	sale_marker = .81
	if yard.reduced:
		return
	var origin := _intake(port)+Vector3(0,.22,.02)
	var count := clampi(3+floori(sqrt(float(yard.event_value))*.37),3,7)
	for i in range(count):
		var coin := Node3D.new()
		coin.name = "PayoutToken"
		economy_fx.add_child(coin)
		coin.global_position = origin
		_cyl(coin,Vector3.ZERO,.121,.046,"#cfa64f",12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cyl(coin,Vector3(0,.023,0),.089,.012,"#fbd687",12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cyl(coin,Vector3(0,.032,0),.042,.009,"#e2af55",8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var outward := Vector3(.19*(i-2),0,.14+.085*(i%3))
		var tween := create_tween().bind_node(coin)
		tween.tween_interval(i*.029)
		tween.tween_method(func(t: float):
			coin.global_position = origin+outward*t+Vector3.UP*(.42*t+(sin(t*PI)*(.54+(i%3)*.10)))
			coin.rotation = Vector3(.73+t*(4.1+i*.24),t*.7,.12*i)
			coin.scale = Vector3.ONE*(1.0-smoothstep(.74,1.0,t))
		,0.0,1.0,.48)
		tween.tween_callback(coin.queue_free)

func event(yard: Yard) -> void:
	match yard.state_event:
		"picked": _take_scrap(yard)
		"fed": _send_batch(yard.event_part,yard)
		"sold": _sell_batch(yard.event_part,yard)
	if yard.state_event in ["attack","warning"]:
		flash = .72
		if yard.state_event == "warning":
			dog_alert = .89
			if dog_motion and dog_motion.has_animation("alert"):
				dog_motion.play("alert",.08)
	if yard.state_event == "attack" and yard.event_value > 0 and not yard.reduced:
		for i in range(5):
			var bit := _box(fx,machine.position+Vector3(.6,1.08,-.05),Vector3.ONE*.11,"#ef8765")
			var hue := create_tween().set_parallel(true)
			hue.tween_property(bit,"position",bit.position+Vector3(-.25+i*.12,.5+(i%2)*.24,-.12),.28)
			hue.tween_property(bit,"scale",Vector3.ZERO,.40)
			hue.chain().tween_callback(bit.queue_free)
	if yard.state_event == "salvage" and not yard.reduced:
		for i in range(3):
			var chip := _box(fx,worker.position+Vector3(.13*(i-1),.43,0),Vector3(.16,.10,.10),"#e5af62")
			var up := create_tween().set_parallel(true)
			up.tween_property(chip,"position",chip.position+Vector3(.23*(i-1),.93+i*.16,0),.34)
			up.tween_property(chip,"scale",Vector3.ZERO,.42)
			up.chain().tween_callback(chip.queue_free)

func _yard_people(yard: Yard,dt: float,shifted: bool) -> void:
	if yard.get("dog") == true and not is_instance_valid(dog):
		var model := load("res://assets/worker/yard-dog.glb") as PackedScene
		if model:
			dog = model.instantiate() as Node3D
			stage.add_child(dog)
			dog.position = worker.position + Vector3(.8,0,.65)
			dog_motion = dog.find_child("AnimationPlayer",true,false) as AnimationPlayer
			if dog_motion:
				for clip in ["idle","trot"]:
					if dog_motion.has_animation(clip):
						dog_motion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if is_instance_valid(dog):
		dog_alert = maxf(0,dog_alert-dt)
		var behind := worker.position-Vector3(sin(worker.rotation.y),0,cos(worker.rotation.y))*.75+Vector3(.32,0,.15)
		var drift := behind - dog.position
		dog.position += drift.limit_length(dt*5.7)
		if drift.length()> .05:
			dog.rotation.y = lerp_angle(dog.rotation.y,atan2(drift.x,drift.z),minf(1,dt*12))
		var clip := "trot" if shifted or drift.length()>.24 else "idle"
		if dog_alert<=0 and dog_motion and dog_motion.current_animation!=clip and dog_motion.has_animation(clip):
			dog_motion.play(clip,.10)
	var count: int = int(yard.get("workers")) if yard.get("workers") != null else 0
	while staff.size() < mini(3,count):
		var hand := WORKER.instantiate() as Node3D
		stage.add_child(hand)
		hand.scale = Vector3.ONE*.92
		_setup_anim(hand.find_child("AnimationPlayer",true,false) as AnimationPlayer)
		staff.append(hand)
	for i in range(staff.size()):
		var loader := staff[i]
		var phase_: float = fposmod(ticker+i*2.0,7.0)/7.0
		var start := Vector3(Yard.STASH.x,0,Yard.STASH.y)
		var stop := Vector3(-3.9+i*.6,0,6.1+i*.36)
		var amount := 1.0-absf(2.0*phase_-1.0) if yard.phase == "day" else 0.0
		loader.position = start.lerp(stop,amount)
		loader.rotation.y = atan2(stop.x-start.x,stop.z-start.z)+(PI if phase_>.5 else 0)
		var motor_ := loader.find_child("AnimationPlayer",true,false) as AnimationPlayer
		var clip_ := ("carry" if phase_>.5 else "walk") if yard.phase=="day" else "idle"
		if motor_ and motor_.current_animation!=clip_ and motor_.has_animation(clip_):
			motor_.play(clip_,.13)
	var offer: bool = yard.has_method("visitor_available") and yard.call("visitor_available")
	if offer and vera == null:
		vera = WORKER.instantiate() as Node3D
		stage.add_child(vera)
		var at: Vector2 = yard.get_script().get_script_constant_map().get("VISITOR",Vector2(3.1,-.4))
		vera.position = Vector3(at.x,.04,at.y)
		vera.rotation.y = .65
		vera.scale = Vector3.ONE*.91
		_setup_anim(vera.find_child("AnimationPlayer",true,false) as AnimationPlayer)
		var bubble := Sprite3D.new()
		bubble.texture = load("res://assets/ui/visitor.svg")
		bubble.pixel_size = .012
		bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bubble.position = Vector3(0,1.8,0)
		vera.add_child(bubble)
	if vera:
		vera.visible = offer

func ground_direction(screen_direction: Vector2) -> Vector2:
	var right := Vector2(cam.global_transform.basis.x.x,cam.global_transform.basis.x.z).normalized()
	var down := Vector2(cam.global_transform.basis.z.x,cam.global_transform.basis.z.z).normalized()
	return (right*screen_direction.x+down*screen_direction.y).limit_length()
