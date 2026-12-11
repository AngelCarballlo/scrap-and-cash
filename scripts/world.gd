extends SubViewportContainer

const Yard := preload("res://scripts/yard.gd")
const ASSETS := "res://assets/parts/"
const WORKER := preload("res://assets/worker/worker.glb")
const CRUSHER := preload("res://assets/parts/yard-crusher.glb")
const ZONE_COLORS := ["#b6a075","#af776b","#6b9b9e","#596569"]
const PART_COLORS := ["#b9d4c8","#c47755","#d99b58","#749eaa","#dd784f","#414747","#b18b5d","#907ab4","#74ad91","#508e8c","#aab4ae"]
const PART_MODELS := ["","coil","","fan","battery","","motor","shell","relay","",""]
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
var mats: Dictionary = {}
var loaded: Dictionary = {}
var aim: Node3D
var last_cargo := -1
var last_position := Yard.HOME
var lock_anim := 0.0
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
	var background := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#a59e7c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ddd9bf")
	env.ambient_light_energy = .40
	env.ambient_light_sky_contribution = 0.0
	background.environment = env
	stage.add_child(background)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54,-36,-8)
	sun.light_energy = .84
	sun.light_color = Color("#fff0d7")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 31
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
	cam.size = 18.5
	stage.add_child(cam)
	cam.current = true
	_build(yard)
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
	_box(stage,Vector3(0,-.52,-8),Vector3(26,.7,41),"#9a9677")
	for area in range(4):
		var mid := 6.85-9.5*area
		_box(stage,Vector3(0,-.20,mid),Vector3(11.9,.4,9.65),ZONE_COLORS[area])
		for side in [-1,1]:
			var x := 5.85*float(side)
			_box(stage,Vector3(x,.025,mid),Vector3(.24,.07,9.5),"#d8bc85" if area<2 else "#aabcb1")
			for i in range(7):
				_box(stage,Vector3(x+.23*side,.02,mid-3.8+i*1.15),Vector3(.24,.04,.57),"#e5c573")
		for lane in range(5):
			_box(stage,Vector3(.35,.007,mid-3.8+1.75*lane),Vector3(.09,.022,.79),"#dad5ad")
		_build_area(area,mid)
	for i in range(3):
		var height := 3.04-9.5*i
		_box(stage,Vector3(0,.012,height),Vector3(11.7,.025,.22),"#ddd174")
		var barrier := Node3D.new()
		stage.add_child(barrier)
		gate_zones.append(barrier)
		barrier.position = Vector3(0,0,height-.15)
		for n in range(10):
			_box(barrier,Vector3(-5.4+n*1.14,0.65,0),Vector3(.86,.30,.14),"#f9b852" if n%2==0 else "#334546")
		for n in [-1,1]:
			_box(barrier,Vector3(n*5.30,.42,0),Vector3(.23,.94,.25),"#395357")
	machine = CRUSHER.instantiate() as Node3D
	stage.add_child(machine)
	machine.position = Vector3(-2.82,0,6.96)
	machine.scale = Vector3.ONE*1.10
	machine.rotation.y = 0.12
	piston = machine.find_child("compression_piston",true,false) as Node3D
	drum = machine.find_child("feed_drum",true,false) as Node3D
	ready_light = machine.find_child("status_good",true,false) as Node3D
	alarm_light = machine.find_child("status_alarm",true,false) as Node3D
	if piston:
		piston_origin = piston.position
	_pad(Yard.SCALE, "#e1a34e", "press")
	_pad(Yard.SHOP, "#6f9c88", "shop")
	_pad(Yard.STASH, "#96b0b2", "jobs")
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
		_box(base,Vector3(0,.02,0),Vector3(1.09,.06,.96),"#846f52" if int(d["zone"]) == 0 else "#7e7468")
		for j in range(3):
			var part := _part(kind)
			holder.add_child(part)
			part.position = Vector3([-.28,.25,.06][j],.05+(0.10 if j==2 else 0.0),[-.16,-.18,.27][j])
			part.rotation.y = float(i*2+j)*1.71
			var factor: float = .60+(0.14 if kind>=5 else .0)
			part.scale = Vector3.ONE*factor

func _build_area(area: int, mid: float) -> void:
	match area:
		0:
			_box(stage,Vector3(5.41,.7,8.65),Vector3(1.37,1.40,2.52),"#538a78")
			_box(stage,Vector3(5.33,1.50,8.64),Vector3(1.73,.18,2.8),"#e5ba69")
			_box(stage,Vector3(4.68,1.03,8.61),Vector3(.14,.43,1.2),"#283f44")
			_box(stage,Vector3(-4.79,.30,4.35),Vector3(1.26,.60,1.22),"#408782")
			_box(stage,Vector3(-4.77,.62,4.35),Vector3(1.33,.10,1.24),"#80b7a5")
			for j in range(8):
				_boulder(Vector3(-7.3-j%2*.94,.1,mid-3.0+j*.91),.22+j%3*.13,"#687158")
				_boulder(Vector3(6.6+j%2*.99,.1,mid-3.1+j*.97),.17+j%3*.13,"#7f7852")
		1:
			for side in [-1,1]:
				for j in range(4):
					var x: float = float(side)*(6.35+j%2*.53)
					var z := mid-3.4+j*1.86
					_box(stage,Vector3(x,.48,z),Vector3(.95,.96,1.1),"#794d50")
					_box(stage,Vector3(x,1.06,z),Vector3(1.03,.22,1.23),"#c98768")
		2:
			_box(stage,Vector3(-8.1,-.28,mid),Vector3(4.3,.28,9.6),"#3b7584")
			for j in range(9):
				_box(stage,Vector3(-6.54,.02,mid-3.6+j*.90),Vector3(1.11,.12,.65),"#85695c")
			for j in range(5):
				_cyl(stage,Vector3(-6.12,.31,mid-3.9+j*1.85),.17,.69,"#eab963")
			for j in range(3):
				_box(stage,Vector3(6.2,.62,mid-3+j*2.7),Vector3(1.13,1.24,2.51),"#3d6970")
				_box(stage,Vector3(6.2,1.28,mid-3+j*2.7),Vector3(1.14,.11,2.54),"#7eafaa")
		3:
			for side in [-1,1]:
				for j in range(3):
					var x: float = float(side)*6.70
					var z := mid-3.38+j*2.7
					_cyl(stage,Vector3(x,.80,z),.58,1.67,"#44494b")
					_cyl(stage,Vector3(x,1.63,z),.62,.12,"#f18f5d")
					_cyl(stage,Vector3(x,1.78,z),.33,.24,"#a4a89a")

func _pad(pos: Vector2,col: String,kind: String) -> void:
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

func _asset(id: String) -> Node3D:
	if not loaded.has(id):
		loaded[id] = load(ASSETS+id+".glb")
	var res: PackedScene = loaded[id]
	if res:
		return res.instantiate() as Node3D
	return Node3D.new()

func _part(i: int) -> Node3D:
	var root := Node3D.new()
	var name_: String = PART_MODELS[i]
	if name_ != "":
		var model := _asset(name_)
		root.add_child(model)
		model.position.y = -.63
	else:
		match i:
			0:
				_cyl(root,Vector3(0,.17,0),.21,.33,"#d38766")
				_cyl(root,Vector3(0,.30,0),.214,.073,"#ead1a2")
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
	return root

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
	lock_anim = maxf(0,lock_anim-dt)
	flash = maxf(0,flash-dt)
	worker.position = Vector3(yard.position.x,.03,yard.position.y)
	if movement.length_squared() > .001:
		worker.rotation.y = lerp_angle(worker.rotation.y,atan2(movement.x,movement.y),minf(1,dt*19))
	var shifted := last_position.distance_squared_to(yard.position) > .000009
	last_position = yard.position
	if mover and lock_anim <= 0:
		var action := ("carry" if shifted else "carry_idle") if yard.kg() != 0 else ("walk" if shifted else "idle")
		if action != anim and mover.has_animation(action):
			anim = action
			mover.play(action,.09)
	var cargo_hash := hash(yard.bag)
	if last_cargo != cargo_hash:
		last_cargo = cargo_hash
		_sync_cargo(yard)
	var focus := Vector3(yard.position.x*.37-1.42,0,yard.position.y-2.05)
	var offset := Vector3(4.85,13.3,10.4)
	cam.position = cam.position.lerp(focus+offset,minf(1,dt*12)) if cam.position.length()>.1 else focus+offset
	cam.look_at(cam.position-offset,Vector3.UP)
	for i in range(gate_zones.size()):
		gate_zones[i].visible = yard.zone <= i
	for i in range(site_visuals.size()):
		var registered := yard.stock[i]
		for k in range(3):
			site_visuals[i].get_child(k).visible = registered > k
	for key: String in stations:
		var badge: Sprite3D = stations[key]
		badge.visible = yard.phase == "day"
		badge.modulate.a = 1.0 if yard.position.distance_to(Vector2(badge.position.x,badge.position.z-.42)) < 2.4 else .68
	spotlight.visible = yard.lights
	fence.visible = yard.fence
	braces.visible = yard.get("fortified") == true
	alarm.visible = yard.alarm
	aim.visible = selection >= 0
	if selection >= 0:
		var at: Vector2 = yard.sites[selection]["at"]
		aim.position = Vector3(at.x,.09,at.y)
	if piston:
		piston.position = piston_origin+Vector3(0,-(.12+.12*sin(ticker*18)) if yard.mass_pending > 0 else 0,0)
	if drum and yard.mass_pending > 0:
		drum.rotation.x += dt*4.3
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
			cargo.add_child(part)
			part.position = Vector3((slot%3)*.10-.10,(slot/3.0)*.13,0)
			part.rotation.y = slot*.51
			slot += 1

func _night(yard: Yard,dt: float) -> void:
	var active: bool = yard.phase == "night"
	sun.light_energy = lerpf(sun.light_energy,.29 if active else .84,minf(1,dt*5.0))
	sun.light_color = sun.light_color.lerp(Color("#759bd0") if active else Color("#fff0d7"),minf(1,dt*5.0))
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

func event(yard: Yard) -> void:
	if yard.state_event == "picked" and not yard.reduced:
		var part := _part(yard.event_part)
		part.scale *= .48
		part.position = Vector3(yard.pickup_origin.x,.19,yard.pickup_origin.y)
		fx.add_child(part)
		var arc := create_tween().set_parallel(true)
		arc.tween_property(part,"position",worker.position+Vector3(0,1.0,.08),.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		arc.tween_property(part,"scale",Vector3.ONE*.15,.18)
		arc.chain().tween_callback(part.queue_free)
	if yard.state_event == "fed" and mover and not yard.reduced and mover.has_animation("drop"):
		mover.play("drop",.06)
		lock_anim = .42
		anim = ""
	if yard.state_event == "fed" and not yard.reduced:
		for i in range(mini(6,yard.event_value)):
			var part := _part((i*3+1)%11)
			part.scale = Vector3.ONE*.32
			fx.add_child(part)
			part.position = worker.position+Vector3(0,.8+i*.10,0)
			var tween := create_tween()
			tween.tween_interval(i*.04)
			tween.tween_property(part,"position",machine.position+Vector3(.56,1.0,.22),.29).set_trans(Tween.TRANS_CUBIC)
			tween.tween_callback(part.queue_free)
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
	if yard.state_event == "sold" and not yard.reduced:
		for i in range(4):
			var coin := _cyl(fx,machine.position+Vector3(.47,.95,.31),.105,.06,"#ffd368")
			var tween := create_tween().set_parallel(true)
			tween.tween_property(coin,"position",coin.position+Vector3(.15+i*.13,.68+i*.09,.3-i*.09),.31)
			tween.tween_property(coin,"scale",Vector3.ZERO,.40)
			tween.chain().tween_callback(coin.queue_free)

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
