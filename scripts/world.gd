extends SubViewportContainer

signal scrap_landed(weight: int)
signal scoop_landed(weight: int)

const Harbor := preload("res://scripts/harbor.gd")
var contact_ink := Harbor.contact_material()
var porch := OmniLight3D.new()
var pin := Harbor.pin_texture()
var water := ShaderMaterial.new()
var boot_shadow: MeshInstance3D

func _contact(parent: Node3D, at: Vector3, span: Vector2) -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = span
	patch.mesh = plane
	patch.material_override = contact_ink
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch,false,Node.INTERNAL_MODE_BACK)
	patch.position = at+Vector3.UP*.021
	return patch


const Yard := preload("res://scripts/yard.gd")
const ASSETS := "res://assets/parts/"
const WORKER := preload("res://assets/worker/worker.glb")
const Press := preload("res://scripts/production_press.gd")
const FreightView := preload("res://scripts/freight_view.gd")
const Shore := preload("res://scripts/coast.gd")
const STONE := preload("res://assets/parts/stone.gdshader")
const TIDE := preload("res://assets/parts/tide.gdshader")
const PART_COLORS := ["#b9d4c8","#c47755","#d99b58","#749eaa","#dd784f","#414747","#b18b5d","#907ab4","#74ad91","#508e8c","#aab4ae"]
const PART_MODELS := ["","coil","","fan","","","motor","shell","relay","",""]
const RUST := "#ce573b"
const IRON := "#22354a"
const OYSTER := "#ffe0a4"
const SAGE := "#338e91"
const ORANGE := "#ff851f"
var viewport: SubViewport
var stage: Node3D
var pump_apron := preload("res://scripts/pump_apron.gd").new()
var rows := preload("res://scripts/industrial_rows.gd").new()
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var shift_atmosphere := preload("res://scripts/shift_atmosphere.gd").new()
var lamp: OmniLight3D
var worker: Node3D
var mover: AnimationPlayer
var gait := preload("res://scripts/salvager_gait.gd").new()
var socket: Node3D
var cargo: Node3D
var machine: Press
var freight_view: FreightView
var service_jig: Node3D
var gate_zones: Array[Node3D] = []
var power_panel: MeshInstance3D
var power_switch: MeshInstance3D
var belt_piece: MeshInstance3D
var recovery_models := {}
var salvage_boat := preload("res://scripts/salvage_boat.gd").new()
var loader_cells: Array[Node3D] = []
var loader_gauge: MeshInstance3D
var loader_hubs: Array[Node3D] = []
var hydraulic: Array[Node3D] = []
var last_loader := Vector2.INF
var seat_time := 0.
var loader_root := Node3D.new()
var loader_front := Node3D.new()
var bucket := Node3D.new()
var bucket_load := Node3D.new()
var bucket_pieces := {}
var bucket_cargo: Array[int] = []
var drive_van: Node3D
var van_body: MeshInstance3D
var van_broken: Node3D
var van_lights: Node3D
var arms_dock: Node3D
var arms_broken: Node3D
var arms_merchant: Node3D
var loot_nodes: Array[Node3D] = []
var van_chassis: Node3D
var van_wheels: Array[Node3D] = []
var van_steering: Array[Node3D] = []
var van_seat: Node3D
var bike_seated := false
var handlebars: Node3D
var bike_grips: Array[Node3D] = []
var riding_arms: Array[Node3D] = []
var riding_elbows: Array[Node3D] = []
var riding_hands: Array[Node3D] = []
var van_travel := 0.0
var van_velocity := 0.0
var van_last := Vector2.INF
var dispatch_siding: Node3D
var maritime := preload("res://scripts/offshore_view.gd").new()
var hoist_eye := preload("res://scripts/hoist_eye.gd").new()
var mooring: Node3D
var moored_barge: Node3D
var barge_spares: Node3D
var snap_camera_next := false
var night_view := preload("res://scripts/watch_view.gd").new()
var field_layout_revision := 0
var civic_view := preload("res://scripts/civic_view.gd").new()
var old_quay: Node3D
var site_visuals: Array[Node3D] = []
var sprite_counts := PackedInt32Array()
var menu_open := false
var stations: Dictionary = {}
var interact_meshes: Dictionary = {}
var drop_nodes: Array[Node3D] = []
var last_drops := -1
var highlighted_meshes: Array[MeshInstance3D] = []
var interaction_material: ShaderMaterial

var vault_body: Node3D
var vault_leds: Array[MeshInstance3D] = []
var vault_dial: Node3D
var vault_signal: MeshInstance3D
var vault_latch := Node3D.new()
var vault_pulse: MeshInstance3D
var collision_yard: Yard
var rest_light: MeshInstance3D
var vendor_body: Node3D
var vera_bubble: Sprite3D
var crates: Array[Node3D] = []
var lids: Array[MeshInstance3D] = []
var sockets: Array[MeshInstance3D] = []
var magnet: Node3D
var relay_signal: MeshInstance3D
var relay_hatch: MeshInstance3D
var crate_glow: Array[MeshInstance3D] = []
var crate_open: Array[float] = []
var crate_contents: Array[Node3D] = []
var west_cache_approach: Node3D
var batches := preload("res://scripts/yard_batches.gd").new()
var district_effects := preload("res://scripts/district_effects.gd").new()
var island := preload("res://scripts/island_view.gd").new()
var art := preload("res://scripts/scrappyard.gd").new()
var mats: Dictionary = {}
var box_shapes: Dictionary = {}
var cylinder_shapes: Dictionary = {}
var loaded: Dictionary = {}
var aim: Node3D
var prybar_hint: Sprite3D
var last_cargo := -1
var last_position := Yard.HOME
var economy_fx: Node3D
var indicators: Dictionary = {}
var withdraw_fx := 0.0
var sale_marker := 0.0
var sale_port := Yard.Port.NONE
var last_known_piece := 0
var anim := ""
var ticker := 0.0
var is_setup := false
var flash := 0.0
var fx: Node3D
var landing_cloud: GradientTexture2D
var generation := -1
var capture_anchor := false
var dog: Node3D
const DogRoam := preload("res://scripts/dog_roam.gd")
var dog_roam := DogRoam.new()
var dog_motion: AnimationPlayer
var dog_pose := ""
var dog_pose_age := 0.
var dog_idle_nodes: Dictionary = {}
var dog_bark: AudioStreamPlayer3D
var merchant_scene := false
var merchant_scare_time := -1.
var merchant_spanner: Node3D
var merchant_throw_from := Vector3.ZERO
var merchant_blend := 0.
const CollectorActing := preload("res://scripts/collector_acting.gd")
var staff: Array[CollectorActing] = []
var staff_loads: Array[Node3D] = []
var vera: Node3D

func setup(yard: Yard) -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.size = Vector2i(maxi(1,int(size.x)),maxi(1,int(size.y)))
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	add_child(hoist_eye)
	set_fluency(yard.fast_render)
	resized.connect(sync_resolution)
	get_window().size_changed.connect(sync_resolution)
	sync_resolution()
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
	var coast_sky := ProceduralSkyMaterial.new()
	coast_sky.sky_top_color = Color("#5794bf")
	coast_sky.sky_horizon_color = Color("#c1d9d4")
	coast_sky.ground_horizon_color = coast_sky.sky_horizon_color
	coast_sky.ground_bottom_color = Color("#607982")
	env.sky = Sky.new()
	env.sky.sky_material = coast_sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a4caff")
	env.ambient_light_energy = .6
	env.ambient_light_sky_contribution = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.11
	env.adjustment_contrast = 1.04
	background.environment = env
	stage.add_child(background)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,-8)
	sun.light_energy = .96
	sun.light_color = Color("#ffe2b4")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 26
	stage.add_child(sun)
	stage.add_child(shift_atmosphere)
	shift_atmosphere.bind(env,sun)
	lamp = OmniLight3D.new()
	lamp.position = Vector3(-2.2,3.8,6.8)
	lamp.omni_range = 10.1
	lamp.light_color = Color("#ffcf85")
	lamp.light_energy = 2.0
	lamp.hide()
	stage.add_child(lamp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.size = 17.4
	stage.add_child(cam)
	cam.current = true
	_build(yard)
	yard.field.build(yard)
	stage.add_child(destination)
	_torus(destination,Vector3.ZERO,.21,.26,"#fbd16b")
	destination.get_child(0).material_override = _mat("#ffe177",true)
	destination.hide()
	for i in Yard.Wrecks.CENTERS.size():
		var wreck := Yard.Wrecks.build(self,i)
		wreck.visible = yard.blocked(i)
		wrecks.append(wreck)
		_register_meshes("wreck_%d" % i,wreck)
	for port in [Yard.Port.MAIN,Yard.Port.RELAY,Yard.Port.CRANE]:
		var indicator := _cyl(stage,_intake(port)+Vector3(0,.075,.08),.076,.065,"#6c8271",12)
		indicator.name = "IntakeStatus%d" % port
		indicator.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		indicator.hide()
		indicators[port] = indicator
	worker = WORKER.instantiate() as Node3D
	stage.add_child(worker)
	boot_shadow = _contact(stage,Vector3.ZERO,Vector2(1.04,.74))
	worker.scale = Vector3.ONE*1.08
	_salvager()
	_register_meshes("bike_rider",worker)
	mover = worker.find_child("AnimationPlayer",true,false) as AnimationPlayer
	_setup_anim(mover)
	gait.bind(worker,mover)
	socket = worker.find_child("carry_socket",true,false) as Node3D
	if not socket:
		socket = worker
	cargo = Node3D.new()
	cargo.name = "VisibleScrap"
	socket.add_child(cargo)
	if socket==worker:
		cargo.position = Vector3(0,1.08,.46)
	night_view.build(self)
	civic_view.setup(self,yard)
	island.herbs.bake(stage,yard,island.SERVICE_WEAR)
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
	prybar_hint = Sprite3D.new()
	prybar_hint.name = "PrybarPileHint"
	prybar_hint.texture = preload("res://assets/ui/prybar.svg")
	prybar_hint.pixel_size = .024
	prybar_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stage.add_child(prybar_hint)
	last_position = yard.position
	is_setup = true
	update_yard(yard,.05,-1,Vector2.ZERO)

func set_menu_open(active: bool) -> void:
	menu_open = active
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if active else SubViewport.UPDATE_WHEN_VISIBLE

func set_fluency(enabled: bool) -> void:
	stretch_shrink = 2 if enabled else 1
	viewport.msaa_3d = Viewport.MSAA_DISABLED if enabled else Viewport.MSAA_2X
	if menu_open:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func sync_resolution() -> void:
	if not is_instance_valid(viewport) or size.x<=0 or size.y<=0:
		return
	# UI stays at native Canvas resolution. Aim the world at the physical backing
	# pixels rather than point-sized targets or giant letterbox-free logical widths.
	var px := Vector2(get_window().size)
	var ratio := minf(px.x/size.x,px.y/size.y)
	viewport.scaling_3d_scale = clampf(ratio,0.70,1.30)
	if menu_open:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _solid(at: Vector3,dims: Vector3,unlock: StringName = &"") -> void:
	var size_ := Vector2(dims.x,dims.z)
	collision_yard.add_solid(Rect2(Vector2(at.x,at.z)-size_*.5,size_),unlock)

func _build(yard: Yard) -> void:
	collision_yard = yard
	for rail: Rect2 in Yard.Wrecks.BAY_RAILS:
		yard.add_solid(rail)
	var first_static := stage.get_child_count()
	_terrain()
	batches.scenery(stage,first_static)
	rows.build(self)
	pump_apron.build(self)
	preload("res://scripts/shipwreck.gd").new().build(self)
	preload("res://scripts/drowned_sloop.gd").new().build(self,Yard.Arch.DROWNED.get_center())
	district_effects.build(self)
	first_static = stage.get_child_count()
	art.districts(self)
	batches.scenery(stage,first_static)
	art.atmosphere(self)
	_build_starter_precincts()
	_landmarks()
	var crane_begin := stage.get_child_count()
	_build_crane()
	_register_stage("crane",crane_begin)
	_build_barge()
	_build_relay()
	_build_dispatch()
	_register_meshes("dispatch",dispatch_siding)
	_build_shelter()
	_build_vendor()
	_register_meshes("drink",vendor_body)
	_build_vault()
	_register_meshes("safe",vault_body)
	island.works(self)
	machine = Press.new()
	north_yard.add_child(machine)
	machine.position = Vector3(Yard.PRESS_BODY.x,0,Yard.PRESS_BODY.y)
	machine.rotation.y = 0.
	machine.build()
	_contact(stage,machine.position+Vector3(0,.011,0),Vector2(4.3,3.6))
	# Keep the approach clear for both the robot and a loaded shovel.
	_solid(machine.position+Vector3(0,0,-.37),Vector3(2.40,0,1.04))
	# Gold intake and teal service mat are distinct, with a walkable seam between them.
	_register_meshes("press",machine)
	_pad(Yard.SCALE, "#87694b", "press",Yard.INTAKE_HALF*2.0)
	_pad(Yard.SHOP, "#556e63", "shop")
	_build_stockroom()
	freight_view = FreightView.new()
	stage.add_child(freight_view)
	freight_view.setup(self)
	# The roster keeps its original indexes; a site's meshes are made when it can enter frame.
	site_visuals.resize(yard.sites.size())
	sprite_counts.resize(yard.sites.size())
	sprite_counts.fill(-1)
	for i in Shore.CACHES.size():
		var entry: Array = Shore.CACHES[i]
		var at: Vector2 = entry[0]
		var crate := Node3D.new()
		stage.add_child(crate)
		crate.position = Vector3(at.x,.025+yard.raised_level(at),at.y)
		if i==Shore.FIRST_JUMP_CACHE:
			preload("res://scripts/salvage_pen.gd").new().build(self,Shore.CORRAL)
			for panel: Rect2 in Shore.CORRAL_PANELS:
				var p := panel.get_center()
				var center := Vector3(p.x,Shore.PLATFORM_HEIGHT*.5,p.y)
				var dims := Vector3(panel.size.x,Shore.PLATFORM_HEIGHT,panel.size.y)
				_solid(center,dims,&"jump_platform")
		elif i==Shore.FIRST_JUMP_CACHE+1:
			var deck: Rect2 = Shore.JUMP_PLATFORM
			var center := deck.get_center()
			var shape := Vector3(deck.size.x,Shore.PLATFORM_HEIGHT,deck.size.y)
			var pos := Vector3(center.x,shape.y*.5,center.y)
			preload("res://scripts/line_grate.gd").new().build(self,center,shape)
			_solid(pos,shape,&"jump_platform")
		crate.set_meta("family",Shore.CACHE_FAMILY[i])
		crates.append(crate)
		crate_open.append(1. if yard.has_cache(i) else 0.)
		var family: String = Shore.CACHE_FAMILY[i]
		var tint: String = {"basic":"#967966","industrial":"#277bbc","tech":"#9237d2","rare":"#ff9b23"}[family]
		_box(crate,Vector3(0,.22,0),Vector3(1.08,.44,.77),"#263844")
		_box(crate,Vector3(0,.07,0),Vector3(1.13,.14,.82),"#52636a")
		for side in [-1,1]:
			_box(crate,Vector3(side*.48,.24,0),Vector3(.13,.41,.81),"#728289")
			_box(crate,Vector3(side*.35,.27,.39),Vector3(.09,.32,.045),tint)
			_box(crate,Vector3(side*.35,.27,-.39),Vector3(.09,.32,.045),tint)
			_box(crate,Vector3(side*.44,.19,.41),Vector3(.075,.075,.05),"#c4b8a0")
		_box(crate,Vector3(0,.27,.40),Vector3(.25,.22,.07),"#172b37")
		lids.append(_box(crate,Vector3(0,.47,0),Vector3(1.13,.15,.82),tint))
		var lid := lids.back() as MeshInstance3D
		for side in [-1,1]:
			_box(lid,Vector3(side*.421,.062,0),Vector3(.105,.113,.84),art.IRON)
		match family:
			"industrial":
				_box(lid,Vector3(0,.093,0),Vector3(.52,.095,.13),art.STEEL)
			"tech":
				_box(crate,Vector3(0,.29,.45),Vector3(.26,.26,.06),tint).rotation.z = PI/4
			"rare":
				_cyl(crate,Vector3(0,.28,.45),.175,.07,tint,8).rotation.x=PI/2
				_box(lid,Vector3(0,.08,0),Vector3(.65,.135,.68),tint)
		var pulse := _box(crate,Vector3(0,.27,.505),Vector3(.13,.075,.055),tint)
		pulse.material_override = _mat(tint,true)
		crate_glow.append(pulse)
		var contents := Node3D.new()
		crate.add_child(contents)
		crate_contents.append(contents)
		for j in 3:
			_box(contents,Vector3((j-1)*.25,.25,.06*(j%2)),Vector3(.19,.24,.31),tint).rotation.y = .3*j
		contents.visible = not yard.has_cache(i)
		_register_meshes("cache_%d" % i,crate)
		crate.visible = not yard.has_cache(i)
		_solid(crate.position,Vector3(1.08,0,.77),StringName("cache_closed_%d" % i))
	collision_yard = null

# A lightweight transform per stock slot, two draw batches per pile.
func _make_site(i: int,yard: Yard) -> Node3D:
	var d: Dictionary = yard.sites[i]
	var at: Vector2 = d["at"]
	var kind: int = d["part"]
	var base := Node3D.new()
	base.position = Vector3(at.x,0,at.y)
	stage.add_child(base)
	var holder := Node3D.new()
	base.add_child(holder)
	site_visuals[i] = holder
	var rng := RandomNumberGenerator.new()
	rng.seed = yard.field.seed_value+i
	for point: Vector2 in yard.field.points[i]:
		var pivot := Node3D.new()
		holder.add_child(pivot)
		pivot.position = Vector3(point.x-at.x,.013,point.y-at.y)
		pivot.position.y += .036
		if kind==0 and rng.randf()<.58:
			pivot.rotation.z = PI*.5
			pivot.position.y = .171
		pivot.rotation = Vector3(rng.randf_range(-.12,.12),rng.randf()*TAU,pivot.rotation.z+rng.randf_range(-.14,.14))
		pivot.scale = Vector3.ONE*rng.randf_range(.61,.86)
	batches.instances(holder,"Parts",batches.part(self,kind))
	var shadows := batches.instances(holder,"Contacts",batches.contact)
	shadows.material_override = contact_ink
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return holder

func _terrain() -> void:
	var sea := _box(stage,Vector3(0,-.65,-14),Vector3(250,.14,212),IRON)
	water.shader = TIDE
	water.set_shader_parameter("surf_field",preload("res://assets/parts/surf.res"))
	water.set_shader_parameter("wreck_center",Yard.Arch.WRECK.get_center())
	water.set_shader_parameter("drowned_center",Yard.Arch.DROWNED.get_center())
	sea.material_override = water
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	island.build(self)
	# Keep the original quay trim separate from terrain batches so it can retire with the expansion.
	old_quay = Node3D.new()
	old_quay.name = "OriginalQuayLine"
	stage.add_child(old_quay)
	for i in range(-7,8):
		var x := i*1.92
		_box(old_quay,Vector3(x,.043,13.04),Vector3(1.88,.12,.32),"#c1c8bb")
		_box(old_quay,Vector3(x,.11,13.04),Vector3(.86,.018,.22),ORANGE if i%2==0 else IRON)
		if i%2!=0:
			_box(old_quay,Vector3(x,-.24,13.24),Vector3(.66,.62,.27),IRON)
			for offset: float in [-.16,.16]:
				_cyl(old_quay,Vector3(x+offset,.19,13.01),.092,.23,IRON,10)
				_cyl(old_quay,Vector3(x+offset,.32,13.01),.124,.07,"#ffb341",10)
	quay_line(Vector3(0,-.35,13.07),28.3)

func quay_line(at: Vector3,width: float) -> void:
	_box(old_quay,at,Vector3(width,.58,.32),"#59645c")
	for i in range(20):
		_box(old_quay,at+Vector3(-13.2+i*1.4,.03,.19),Vector3(.91,.34,.09),"#464c46")

func _puddle(at: Vector3,r: float) -> void:
	var wet := _cyl(stage,at,r,.017,"#596660",9)
	wet.scale.z = .58
	wet.rotation.y = at.x*.73

func _paved_precinct(name_: String, outline: Array, tint: String, height := .014) -> Node3D:
	var root := Node3D.new()
	root.name = name_
	stage.add_child(root)
	var poly := PackedVector2Array(outline)
	var triangles := Geometry2D.triangulate_polygon(poly)
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in triangles:
		var v := poly[index]
		geometry.set_normal(Vector3.UP)
		geometry.add_vertex(Vector3(v.x,height,v.y))
	var surface := MeshInstance3D.new()
	surface.mesh = geometry.commit()
	var material: StandardMaterial3D = _mat(tint).duplicate()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(surface)
	return root

func _paving_joint(root: Node3D, a: Vector2, b: Vector2, width: float, tint: String) -> void:
	var direction := b-a
	var center := (a+b)*.5
	var joint := _box(root,Vector3(center.x,.046,center.y),Vector3(width,.015,direction.length()),tint)
	joint.rotation.y = atan2(direction.x,direction.y)

var north_yard: Node3D

func _build_starter_precincts() -> void:
	north_yard = Node3D.new()
	north_yard.name = "NorthYardComplex"
	stage.add_child(north_yard)
	_paved_precinct("ContinuousYardPaving",Yard.YARD_FORECOURT,"#77736d")
	# Low poured plinth and the same wall and eaves tie the workshop row together.
	_box(north_yard,Vector3(-8.57,.049,3.54),Vector3(13.45,.095,2.32),"#858479")
	_box(north_yard,Vector3(-8.57,.17,2.50),Vector3(13.53,.34,.19),"#62645a")
	_box(north_yard,Vector3(-8.57,1.53,2.50),Vector3(13.53,2.50,.22),"#394e53")
	_box(north_yard,Vector3(-8.57,2.80,2.49),Vector3(13.65,.18,.32),"#788785")
	_solid(Vector3(-8.57,0,2.50),Vector3(13.53,0,.24))
	for i in 13:
		var x := -14.77+i*1.04
		_box(north_yard,Vector3(x,1.50,2.645),Vector3(.048,2.38,.05),"#496268")
		_paving_joint(north_yard,Vector2(x,4.72),Vector2(x,6.65),.027,"#615f58")
	for z: float in [4.78,5.57,6.42]:
		_paving_joint(north_yard,Vector2(-14.8,z),Vector2(-1.79,z),.027,"#69655f")
	# The press gets a high open loading bay; the shared gallery steps down towards the house.
	_box(north_yard,Vector3(-13.33,3.00,3.34),Vector3(3.54,.17,2.30),"#4c6469").rotation.x = .055
	_box(north_yard,Vector3(-13.33,2.89,4.42),Vector3(3.61,.20,.14),"#cc9259")
	_box(north_yard,Vector3(-6.73,2.33,3.46),Vector3(9.80,.14,2.10),"#4c6469").rotation.x = .065
	_box(north_yard,Vector3(-6.73,2.20,4.50),Vector3(9.80,.16,.13),"#c69b63")
	_shop_facade(north_yard,Vector3(-9.73,2.19,4.585),"ALMACÉN",1.94)
	# Zinc vent housings echo the press bay ribs and break up the shared roof.
	for x in [-8.67,-7.42,-6.17]:
		_box(north_yard,Vector3(x,2.46,3.55),Vector3(.83,.13,.61),"#344e56")
		for i in 4:
			_box(north_yard,Vector3(x,2.538,3.32+i*.142),Vector3(.70,.030,.074),"#759194")
	_box(north_yard,Vector3(-14.55,3.18,2.89),Vector3(.38,.47,.49),"#324851")
	_box(north_yard,Vector3(-14.55,3.45,2.89),Vector3(.48,.12,.58),"#789195")
	for entry: Vector3 in [Vector3(-15.07,2.83,4.37),Vector3(-11.69,2.83,3.09),Vector3(-7.93,2.19,4.42),Vector3(-4.65,2.19,4.42),Vector3(-1.83,2.19,4.42)]:
		_box(north_yard,Vector3(entry.x,entry.y*.5,entry.z),Vector3(.12,entry.y,.15),"#435657")
		_box(north_yard,Vector3(entry.x,.14,entry.z),Vector3(.22,.28,.23),"#a99368")
		_solid(Vector3(entry.x,0,entry.z),Vector3(.20,0,.20))
	for x: float in [-14.45,-10.93,-7.10,-4.30,-2.14]:
		_box(north_yard,Vector3(x,2.04,4.52),Vector3(.24,.14,.12),"#283f45")
		_box(north_yard,Vector3(x,2.02,4.59),Vector3(.17,.064,.022),"#f3c78b").material_override = _mat("#f3c78b",true)
	# Paint the open shovel bay and the receiving lane, not the public footpath.
	for x in [Yard.SCALE.x-1.11,Yard.SCALE.x+1.11]:
		_paving_joint(north_yard,Vector2(x,4.95),Vector2(x,6.45),.070,"#d4ad63")
		for i in 4:
			var z := 5.03+i*.36
			_paving_joint(north_yard,Vector2(x-.13,z),Vector2(x+.13,z+.16),.037,"#d4ad63")
	for i in 9:
		var x := -11.42+i*.82
		_paving_joint(north_yard,Vector2(x,6.52),Vector2(x+.43,6.52),.042,"#bdab83")
	for i in 2:
		var p := Vector3(-14.63,.19,4.10+i*.44)
		_box(north_yard,p,Vector3(.54,.36,.38),"#8c6a51")
		for z in [-.11,.11]:
			_box(north_yard,p+Vector3(0,.186,z),Vector3(.52,.026,.057),"#b48b64")
		_solid(p,Vector3(.52,0,.39))
	# A bench, planter and sheltered lights finish the quieter end.
	_box(north_yard,Vector3(-2.01,.31,5.30),Vector3(.42,.12,.95),"#bb8d63")
	for z: float in [4.99,5.58]:
		_box(north_yard,Vector3(-2.01,.13,z),Vector3(.27,.26,.105),"#4d5d5c")
	_solid(Vector3(-2.01,0,5.30),Vector3(.42,0,.95))
	_box(north_yard,Vector3(-1.91,.20,4.69),Vector3(.44,.40,.39),"#6f6556")
	_box(north_yard,Vector3(-1.91,.405,4.69),Vector3(.38,.035,.32),"#64734c")

func _landmarks() -> void:
	_build_shop()
	_build_recovery(collision_yard)
	_build_loader()
	_van(Vector3(Yard.CAR_HOME.x,0,Yard.CAR_HOME.y),true)
	_build_arms_port()
	for x: float in [-12.1,10.25]:
		for i in range(3):
			_barrel(Vector3(x+i*.46,0,11.38),i%2==0)
	var depot := preload("res://scripts/salvage_depot.gd").new()
	depot.build(self)
	rows.machines.append(depot)
	_container(Vector3(-47,0,6),2.82,RUST)
	preload("res://scripts/grid_spares.gd").new().stores(self)
	_solid(depot.BAY,Vector3(3.2,0,2.9)) # Keep the original order of the two footprints.
	preload("res://scripts/armature_bay.gd").new().build(self)
	preload("res://scripts/sail_store.gd").new().build(self)
	preload("res://scripts/keel_stocks.gd").new().build(self)
	preload("res://scripts/quay_lead.gd").new().build(self)

func _barrel(at: Vector3,orange: bool) -> void:
	_solid(at,Vector3(.44,0,.44))
	_cyl(stage,at+Vector3(0,.31,0),.23,.61,ORANGE if orange else SAGE,12)
	for y: float in [.12,.42,.60]:
		_cyl(stage,at+Vector3(0,y,0),.238,.044,IRON,12)

func _build_arms_port() -> void:
	arms_dock = Node3D.new()
	stage.add_child(arms_dock)
	arms_dock.position = Vector3(Yard.ARMS_PORT.x,0,Yard.ARMS_PORT.y)
	arms_dock.rotation.y = .22
	for i in 7:
		_box(arms_dock,Vector3(0,.01,1.0+i*.25),Vector3(2.2,.18,.23),"#77604b" if i%2==0 else "#a17f57")
	for side in [-1,1]:
		_cyl(arms_dock,Vector3(side*.92,.28,1.4),.13,.65,"#35404a")
		_box(arms_dock,Vector3(side*.94,.48,.84),Vector3(.22,.96,.26),"#ca9965")
	_box(arms_dock,Vector3(0,.87,.84),Vector3(2.1,.19,.25),"#c58c4d")
	arms_broken = Node3D.new()
	arms_dock.add_child(arms_broken)
	for i in 4:
		_box(arms_broken,Vector3((i-1.5)*.49,.20,.64),Vector3(.21,.15,1.1),"#95623f").rotation.y = .4*(i-1.5)
	arms_merchant = Node3D.new()
	arms_dock.add_child(arms_merchant)
	_box(arms_merchant,Vector3(0,-.17,3.8),Vector3(2.7,.64,3.8),"#38596b")
	_box(arms_merchant,Vector3(0,.19,3.8),Vector3(2.48,.15,3.54),"#8c7454")
	_box(arms_merchant,Vector3(0,.66,4.65),Vector3(1.65,.83,1.04),"#293a49")
	_box(arms_merchant,Vector3(0,1.13,4.65),Vector3(1.8,.15,1.18),"#d0a264")
	for side in [-1,1]:
		_box(arms_merchant,Vector3(side*.84,.51,3.36),Vector3(.53,.48,.61),"#aa7951")
	art.merchant(self,arms_merchant)
	arms_merchant.hide()
	_register_meshes("arms_port",arms_dock)
	merchant_spanner = art.pivot(stage,"MerchantSpanner",Vector3.ZERO)
	_box(merchant_spanner,Vector3(0,-.045,0),Vector3(.090,.44,.066),"#84959d")
	_box(merchant_spanner,Vector3(0,.162,0),Vector3(.19,.084,.085),"#b9c9c7")
	for side: int in [-1,1]:
		_box(merchant_spanner,Vector3(.092*side,.226,0),Vector3(.07,.105,.085),"#b9c9c7").rotation.z = -.26*side
	merchant_spanner.hide()

func _update_arms_port(yard: Yard) -> void:
	arms_broken.visible = yard.arms_port_day==0
	arms_merchant.visible = yard.merchant_state()!="absent"
	art.animate(yard,ticker)
	art.weather(yard)
	if arms_merchant.visible:
		art.react(yard,ticker)
	arms_merchant.set_meta("visor",yard.visor)
	var distance := yard.night_clock if yard.phase=="night" else maxf(0.,2.-yard.visit_time)
	arms_merchant.position.z = 0. if yard.reduced else distance*2.5
	while loot_nodes.size()>yard.night_loot.size():
		var old: Node3D = loot_nodes.pop_back()
		old.queue_free()
	while loot_nodes.size()<yard.night_loot.size():
		var node := Node3D.new()
		stage.add_child(node)
		_box(node,Vector3(0,.24,0),Vector3(.65,.48,.52),"#36576b")
		_box(node,Vector3(0,.49,0),Vector3(.70,.10,.55),"#d9b76e")
		_box(node,Vector3(0,.31,.28),Vector3(.23,.13,.05),"#85e2d1").material_override = _mat("#85e2d1",true)
		var token := art.pivot(node,"M01",Vector3(0,.62,0))
		art.coin(self,token)
		token.rotation.x = .55
		loot_nodes.append(node)
	for i in loot_nodes.size():
		var item: Dictionary = yard.night_loot[i]
		loot_nodes[i].visible = yard.phase=="day"
		loot_nodes[i].position = Vector3(item.x,0,item.z)

func end_merchant_scare() -> void:
	merchant_scare_time = -1.
	if is_instance_valid(merchant_spanner):
		merchant_spanner.hide()

func _animate_merchant_scare(dt: float) -> void:
	if merchant_scare_time<0. or not merchant_scene:
		return
	var before := merchant_scare_time
	merchant_scare_time += minf(dt,.05)
	var t := merchant_scare_time
	if t>=1.14:
		end_merchant_scare()
		return
	var windup := smoothstep(.08,.30,t)
	var swing := smoothstep(.30,.44,t)
	if t<.58:
		art.arm.rotation.x = lerpf(1.05*windup,-1.80,swing)*(1.-smoothstep(.46,.58,t))
	var hand := art.arm.to_global(Vector3(0,-.55,.09))
	merchant_spanner.show()
	if t<.44:
		merchant_spanner.global_position = hand
		merchant_spanner.rotation = Vector3(art.arm.rotation.x,art.arm.global_rotation.y,0)
		return
	if before<.44:
		merchant_throw_from = hand
	var flight := clampf((t-.44)/.53,0.,1.)
	var across := (worker.position-merchant_throw_from).slide(Vector3.UP).normalized()
	var back := worker.position+across*1.35+across.cross(Vector3.UP)*.25
	merchant_spanner.global_position = merchant_throw_from.lerp(back+Vector3.UP*.15,flight)+Vector3.UP*(.79*sin(PI*flight))
	merchant_spanner.rotation = Vector3(art.arm.global_rotation.x+flight*TAU*1.35,art.arm.global_rotation.y,0)
	var duck := smoothstep(.55,.69,t)*(1.-smoothstep(.82,1.10,t))
	worker.position.y -= .32*duck
	worker.rotation.x = .84*duck

func _build_marinas() -> void:
	var islands := Node3D.new()
	islands.name = "MaritimeIslands"
	stage.add_child(islands)
	maritime.build(self,islands)
	for i in Yard.Arch.PORTS.size():
		var pier := maritime.pier(self,i)
		stage.add_child(pier)
		_register_meshes("dock_%d" % i,pier)

func _build_recovery(yard: Yard) -> void:
	var panel := Yard.Conveyor.PANEL
	power_panel = _box(stage,Vector3(panel.x,.45,panel.y),Vector3(.66,.9,.64),"#425761")
	_box(power_panel,Vector3(0,.52,-.04),Vector3(.23,.18,.23),"#32454f")
	var head := _box(power_panel,Vector3(0,.68,.01),Vector3(.61,.24,.41),"#233842")
	_cyl(head,Vector3(0,.123,.04),.173,.048,"#95846e",12)
	power_switch = _cyl(head,Vector3(0,.157,.04),.130,.058,"#d7904f",12)
	var belt_plate := Label3D.new()
	belt_plate.text = "CINTA"
	belt_plate.font_size = 24
	belt_plate.pixel_size = .007
	belt_plate.outline_size = 0
	belt_plate.modulate = Color("#fff0cf")
	belt_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(belt_plate)
	belt_plate.position = Vector3(0,0,.209)
	_register_meshes("conveyor",power_panel)
	var belt_at := Vector3(panel.x,.0,panel.y)
	for gap in [.39,3.06]:
		_box(stage,belt_at+Vector3(gap,.055,0),Vector3(.33,.10,.55),"#46555b")
		_cyl(stage,belt_at+Vector3(gap,.19,0),.14,.62,"#778990",12).rotation.x = PI*.5
	_box(stage,belt_at+Vector3(1.725,.30,0),Vector3(2.67,.04,.57),"#2a3840")
	_box(stage,belt_at+Vector3(1.725,.324,0),Vector3(2.62,.008,.052),"#9b9d88")
	for side: float in [-1,1]:
		_box(stage,belt_at+Vector3(1.72,.24,side*.32),Vector3(2.91,.16,.062),"#425761")
	belt_piece = _box(stage,Vector3(panel.x,.44,panel.y),Vector3(.25,.25,.25),"#c59549")
	_build_marinas()
	var capstan := maritime.capstan(self)
	salvage_boat.channel(self)
	for machine in [yard.boat,yard.digger]:
		var model := Node3D.new()
		model.name = machine.id()
		stage.add_child(model)
		var pivot := Node3D.new()
		var hook: Node3D
		if machine.marine:
			hook = Node3D.new()
			salvage_boat.build(self,model,pivot,hook,capstan)
		else:
			_box(model,Vector3(0,.29,0),Vector3(1.3,.55,2.),"#cf8832")
			pivot.name = "Turret"
			model.add_child(pivot)
			_box(pivot,Vector3(0,.88,0),Vector3(.68,.66,.72),"#2b4248")
			_box(pivot,Vector3(0,1.3,.77),Vector3(.18,.22,1.65),"#eeae54")
			hook = _box(pivot,Vector3(0,.92,1.52),Vector3(.3,.52,.33),"#515458")
			hook.name = "Grab"
			art.digger(self,model,pivot,hook)
			_box(pivot,Vector3(0,1.1,1.52),Vector3(.045,.5,.045),art.IRON).name="Cable"
			for k in 3:
				_box(model,Vector3(.35*(k-1),.68,-.72),Vector3(.31,.28,.36),art.LEATHER).name="Cargo%d"%k
		_register_meshes(machine.id(),model)
		var nodes: Array[Node3D] = []
		for i in machine.sources().size():
			var source: Vector2 = machine.sources()[i]
			var node := MeshInstance3D.new()
			stage.add_child(node)
			if machine.marine:
				node.mesh = capstan
				node.position = Vector3(source.x,-.565,source.y)
				node.rotation = Vector3(.09,.47*sin(i*1.4),.15*cos(i))
			else:
				node.position = Vector3(source.x,.36,source.y)
				node.material_override = _mat("#91593f")
				var ore := CylinderMesh.new()
				ore.height = 1.04
				ore.top_radius = .48
				ore.bottom_radius = .85
				ore.radial_segments = 7
				node.mesh = ore
				node.rotation.z = .18*(i-1)
				_box(node,Vector3(.16,.42,0),Vector3(.78,.32,.61),"#bf7650").rotation.y = i
			nodes.append(node)
			_register_meshes(machine.id()+str(i),node)
		recovery_models[machine.id()] = [model,pivot,hook,nodes]

func _sync_recovery(yard: Yard) -> void:
	maritime.sync(0.0 if yard.reduced else ticker)
	maritime.clear_gangways(yard.boat,yard.reduced or yard.fast_render)
	power_switch.material_override = _mat("#72eaba" if yard.conveyor.enabled else "#d7904f",yard.conveyor.enabled)
	power_panel.set_meta("state",yard.conveyor.state())
	belt_piece.visible = yard.conveyor.source>=0
	belt_piece.position.x = power_panel.position.x+3.*yard.conveyor.remaining*yard.belt/Yard.Conveyor.TRAVEL
	for machine in [yard.boat,yard.digger]:
		var parts: Array = recovery_models[machine.id()]
		var model: Node3D = parts[0]
		model.visible = yard.zone==3 and (machine.marine or yard.ridge_open)
		model.position = Vector3(machine.at.x,0.,machine.at.y)
		model.rotation.y = machine.heading
		model.set_meta("state",machine.state())
		for i in parts[3].size():
			parts[3][i].visible = model.visible and not machine.extracted & (1<<i)
		if machine.marine:
			model.position.y = -.71
			salvage_boat.sync(machine,parts,-1. if yard.reduced else ticker)
			continue
		parts[1].rotation.y = machine.turret
		parts[2].position.y = .92 if yard.reduced else .92-.68*sin(machine.remaining*PI*.5)
		var cord := parts[1].get_node("Cable") as Node3D
		cord.position.y=(1.34+parts[2].position.y)*.5
		cord.scale.y=(1.34-parts[2].position.y)*2.
		for k in 3:
			model.get_node("Cargo%d"%k).visible=k<machine.cargo
		model.rotation.z = sin(ticker*24.)*.01 if machine.occupied and not yard.reduced else 0.

func _build_loader() -> void:
	for point: Vector2 in Yard.Loader.CELLS:
		var cell := Node3D.new()
		stage.add_child(cell)
		cell.position = Vector3(point.x,.08,point.y)
		loader_cells.append(cell)
		var body := _asset("battery")
		cell.add_child(body)
		body.position.y = -.63
		_box(cell,Vector3(0,.02,0),Vector3(.88,.09,.67),"#285456")
		for side in [-1,1]:
			_box(cell,Vector3(side*.39,.23,0),Vector3(.07,.46,.63),"#65ffac").material_override = _mat("#65ffac",true)
		var bolt := Sprite3D.new()
		bolt.texture = preload("res://assets/ui/energy.svg")
		bolt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bolt.pixel_size = .47/bolt.texture.get_width()
		bolt.position.y = .96
		bolt.modulate = Color("#84ffab")
		cell.add_child(bolt)
	stage.add_child(loader_root)
	loader_root.name = "V02"
	loader_root.add_child(loader_front)
	loader_front.name = "Joint"
	loader_front.add_child(bucket)
	bucket.name = "Bucket"
	_box(loader_root,Vector3(0,.61,-.53),Vector3(1.34,.73,1.08),"#d39338")
	_box(loader_root,Vector3(0,1.32,-.38),Vector3(.88,.85,.82),"#334755")
	for side in [-1,1]:
		for z in [-.67,.66]:
			_cyl(loader_front if z>0 else loader_root,Vector3(side*.65,.39,z),.39,.33,"#242b32",12).rotation.z = PI*.5
		hydraulic.append(_box(loader_front,Vector3(side*.42,.61,.72),Vector3(.15,.23,1.42),"#d39338"))
	_box(bucket,Vector3.ZERO,Vector3(1.72,.12,.76),"#6a747b")
	_box(bucket,Vector3(0,.24,-.36),Vector3(1.72,.5,.1),"#6a747b")
	_box(loader_root,Vector3(0,1.79,-.38),Vector3(1.08,.12,1.03),art.GOLD)
	_box(loader_root,Vector3(0,1.86,-.38),Vector3(.58,.04,.48),art.STEEL)
	_box(loader_root,Vector3(0,1.89,-.38),Vector3(.94,.05,.35),art.IRON)
	loader_gauge = _box(loader_root,Vector3(0,1.93,-.38),Vector3(.84,.045,.23),art.TRIM)
	for side in [-1,1]:
		art.light(self,loader_root,Vector3(side*.37,1.91,.02),Vector3(.15,.14,.12),art.AMBER)
		_box(bucket,Vector3(side*.83,.24,0),Vector3(.08,.47,.77),art.GOLD)
		_box(loader_front,Vector3(side*.43,.77,.64),Vector3(.094,.094,.91),art.TRIM)
		_box(loader_root,Vector3(side*.43,1.34,.04),Vector3(.067,.81,.079),art.GOLD)
		_box(loader_root,Vector3(side*.46,1.4,-.37),Vector3(.037,.47,.54),"#6297a7")
		for z in [-.67,.66]:
			var hub := _cyl(loader_front if z>0 else loader_root,Vector3(side*.824,.39,z),.217,.04,art.GOLD,10)
			hub.rotation.z=PI/2
			loader_hubs.append(hub)
			_box(hub,Vector3(0,-side*.027,0),Vector3(.32,.026,.076),art.IRON)
	for i in 7:
		_box(bucket,Vector3((i-3)*.255,0,.42),Vector3(.135,.095,.19),art.TRIM)
	bucket_load.name = "Load"
	bucket.add_child(bucket_load)
	_register_meshes("loader",loader_root)

func _sync_loader(yard: Yard) -> void:
	for i in loader_cells.size():
		var cell := loader_cells[i]
		cell.visible = yard.shovel.cell_present(yard,i)
		if cell.visible:
			var ready := yard.shovel.cell_available(yard,i)
			cell.position.y = .08 if yard.reduced or not ready else .1+.055*sin(ticker*2.7+i)
	loader_root.visible = yard.shovel.repaired or yard.zone>=2
	if not loader_root.visible:
		return
	var machine := yard.shovel
	loader_gauge.visible = machine.repaired
	loader_gauge.scale.x = maxf(.025,machine.charge*.01)
	loader_gauge.position.x = -.42*(1.-loader_gauge.scale.x)
	loader_gauge.material_override = _mat("#ef553e" if machine.charge<=15. else ("#ffbd42" if machine.charge<=35. else "#65ffac"),true)
	loader_root.position = Vector3(machine.at.x,.012*sin(ticker*23.) if machine.occupied and not yard.reduced else 0.,machine.at.y)
	if last_loader.is_finite() and not yard.reduced:
		for hub in loader_hubs:
			hub.rotate_object_local(Vector3.UP,-last_loader.distance_to(machine.at)/.39)
	last_loader=machine.at
	loader_root.rotation.y = machine.heading
	loader_front.rotation.y = machine.joint
	var fill := yard._mass(machine.cargo)/float(machine.capacity())
	var dump := 1.-machine.dump_left/machine.DUMP_SECONDS if machine.dump_left>0. and not yard.reduced else 0.
	var lift := smoothstep(0.,.42,dump)*(1.-smoothstep(.72,1.,dump))
	var tip := smoothstep(.33,.61,dump)*(1.-smoothstep(.68,.92,dump))
	fill *= 1.-smoothstep(.5,.71,dump)
	bucket_load.visible = dump<.71
	var curl := 0. if yard.reduced or lift>0. else sin(PI*clampf(machine.pickup_wait/machine.SCOOP_TIME,0.,1.))
	bucket.position = Vector3(0,.16+.35*fill+lift+.12*curl,1.42)
	bucket.rotation.x = tip*1.3-.22*curl
	for rod in hydraulic:
		var rise := bucket.position.y-.36
		rod.position.y=.61+rise*.5
		rod.rotation.x=-atan2(rise,1.42)
		rod.scale.z=Vector2(1.42,rise).length()/1.42
	bucket.set_meta("state",machine.bucket(yard))

func _sync_loader_cargo(yard: Yard) -> void:
	var shovel := yard.shovel
	# Snap already flying pieces if reduced motion is enabled mid-lift.
	if yard.reduced:
		for piece in bucket_pieces.values():
			if piece.has_meta("flight"):
				_finish_scoop(piece)
	var arrivals := shovel.scoop_visuals.duplicate()
	shovel.scoop_visuals.clear()
	if bucket_cargo==shovel.cargo:
		return
	bucket_cargo.assign(shovel.cargo)
	for key: Vector2i in bucket_pieces.keys():
		if key.y<bucket_cargo[key.x]:
			continue
		var piece: MeshInstance3D = bucket_pieces[key]
		bucket_load.remove_child(piece)
		piece.queue_free()
		bucket_pieces.erase(key)

	# Preserve the order of the physical pieces entering the bucket.
	var first: MeshInstance3D
	var earliest := INF
	var weight := 0
	for arrival: Dictionary in arrivals:
		var key := Vector2i(arrival.part,arrival.index)
		if key.y>=bucket_cargo[key.x] or bucket_pieces.has(key):
			continue
		var piece := _bucket_piece(key)
		weight += int(Yard.PARTS[arrival.part][1])
		if yard.reduced:
			continue
		var point: Vector2 = arrival.point
		var source := Vector3(point.x,.24,point.y)
		var orientation := piece.rotation
		var size_ := .84
		if arrival.site>=0:
			source.y = .05
			var holder := site_visuals[arrival.site]
			if is_instance_valid(holder):
				var pivot := holder.get_child(arrival.slot) as Node3D
				source.y = pivot.global_position.y
				orientation = pivot.rotation
				size_ = pivot.scale.x
		var target := piece.position
		var end_rotation := piece.rotation
		piece.global_position = source
		piece.scale = Vector3.ONE*size_
		piece.set_meta("rest",target)
		piece.set_meta("rest_rotation",end_rotation)
		var tween := piece.create_tween()
		piece.set_meta("flight",tween)
		var flight := .26+.021*(bucket_pieces.size()%5)
		if flight<earliest:
			earliest = flight
			first = piece
		tween.tween_method(func(t: float):
			var settle := smoothstep(0.,1.,t)
			piece.global_position = source.lerp(bucket_load.to_global(target),settle)+Vector3.UP*(sin(t*PI)*.55)
			piece.rotation = orientation.lerp(end_rotation,settle)+Vector3(sin(t*PI)*.85,0,sin(t*PI)*.4)
			piece.scale = Vector3.ONE*lerpf(size_,.44,settle)
		,0.,1.,flight)
		tween.tween_callback(_finish_scoop.bind(piece))
	# One pop for the sweep, on the very first actual landing. Counts rebuilt
	# from a save never come through the transient arrivals list above.
	if first:
		first.set_meta("scoop_weight",weight)
	elif weight>0:
		scoop_landed.emit(weight)
	# Existing saves contain counts, so their cargo is shown without replaying a lift.
	for part in bucket_cargo.size():
		for i in bucket_cargo[part]:
			var key := Vector2i(part,i)
			if not bucket_pieces.has(key):
				_bucket_piece(key)

func _bucket_piece(key: Vector2i) -> MeshInstance3D:
	var i := bucket_pieces.size()
	var piece := MeshInstance3D.new()
	piece.mesh = batches.part(self,key.x)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bucket_load.add_child(piece)
	piece.position = Vector3((i%5-2)*.275,.09+.48*(1.-exp(-floorf(i/10.)*.45)),(-.13 if i%10<5 else .12))
	piece.rotation = Vector3(.35*sin(i*1.1),fmod(i*2.39,TAU),.25*cos(i*1.7))
	piece.scale = Vector3.ONE*.44
	bucket_pieces[key] = piece
	return piece

func _finish_scoop(piece: MeshInstance3D) -> void:
	var tween: Tween = piece.get_meta("flight")
	tween.kill()
	piece.remove_meta("flight")
	piece.position = piece.get_meta("rest")
	piece.rotation = piece.get_meta("rest_rotation")
	piece.scale = Vector3.ONE*.44
	if piece.has_meta("scoop_weight"):
		scoop_landed.emit(int(piece.get_meta("scoop_weight")))
		piece.remove_meta("scoop_weight")

func _van(at: Vector3,_usable := true) -> void:
	# V01. Keep the historical interaction ID for saved routes.
	drive_van = Node3D.new()
	drive_van.name = "V01"
	stage.add_child(drive_van)
	drive_van.position = at
	van_chassis = Node3D.new()
	drive_van.add_child(van_chassis)
	van_body = _box(van_chassis,Vector3(0,.71,.18),Vector3(.45,.41,.62),"#e96629")
	_box(van_chassis,Vector3(0,.87,-.2),Vector3(.38,.13,.59),art.LEATHER)
	for z in [-.63,.63]:
		var fork := Node3D.new()
		drive_van.add_child(fork)
		fork.position = Vector3(0,.32,z)
		var wheel := Node3D.new()
		fork.add_child(wheel)
		van_wheels.append(wheel)
		_cyl(wheel,Vector3.ZERO,.32,.2,"#222936",16).rotation.z = PI*.5
		_cyl(wheel,Vector3.ZERO,.16,.22,"#959da3",10).rotation.z = PI*.5
		if z>0:
			fork.name = "Handlebar"
			van_steering.append(fork)
			for side in [-1,1]:
				_box(fork,Vector3(side*.14,.4,0),Vector3(.05,.81,.05),"#adb3b6")
		for side in [-1,1]:
			_cyl(wheel,Vector3(side*.122,0,0),.085,.045,art.GOLD,8).rotation.z=PI/2
			_box(wheel,Vector3(side*.116,0,0),Vector3(.012,.29,.035),art.IRON)
	for side in [-1,1]:
		_cyl(van_chassis,Vector3(side*.21,.48,0),.15,.095,art.STEEL,10).rotation.z=PI/2
		_cyl(van_chassis,Vector3(side*.22,.46,-.36),.065,.73,art.TRIM).rotation.x=1.73
		_box(van_chassis,Vector3(side*.16,.52,-.30),Vector3(.073,.095,.77),art.IRON).rotation.x=-.52
	_cyl(van_steering[0],Vector3(0,.63,.1),.18,.19,art.IRON).rotation.x=PI/2
	van_lights = _cyl(van_steering[0],Vector3(0,.63,.2),.146,.035,"#ffdf84")
	van_lights.rotation.x=PI/2
	van_lights.material_override=_mat("#ffdf84",true)
	van_broken = _box(van_chassis,Vector3(0,.88,.25),Vector3(.25,.12,.17),"#b35432")
	handlebars = Node3D.new()
	van_chassis.add_child(handlebars)
	handlebars.position = Vector3(0,1.12,.63)
	_box(handlebars,Vector3(0,.081,-.13),Vector3(.068,.063,.31),art.IRON).rotation.x=.56
	_box(handlebars,Vector3(0,.168,-.270),Vector3(.75,.061,.064),art.IRON)
	for side: float in [-1,1]:
		var grip := _box(handlebars,Vector3(side*.397,.168,-.270),Vector3(.15,.077,.081),"#293946")
		bike_grips.append(grip)
		_box(van_chassis,Vector3(side*.247,.56,.11),Vector3(.26,.059,.13),art.IRON)
	van_seat = Node3D.new()
	van_chassis.add_child(van_seat)
	# Foot origin of C02, with hips just above the seat and boots by the pegs.
	_register_meshes("car",drive_van)

func _update_van(yard: Yard,dt: float) -> void:
	drive_van.visible = yard.car_repaired or yard.zone>=1
	if not is_instance_valid(drive_van):
		return
	var travelled := 0.0 if van_last==Vector2.INF else van_last.distance_to(yard.car_position)
	van_last = yard.car_position
	var speed := minf(12.,travelled/maxf(dt,.001))
	van_velocity = lerpf(van_velocity,speed,minf(1.,dt*9.))
	var turn := yard.steering
	drive_van.position = Vector3(yard.car_position.x,0,yard.car_position.y)
	drive_van.rotation.y = yard.car_heading if yard.reduced or travelled>4. else lerp_angle(drive_van.rotation.y,yard.car_heading,minf(1.,dt*11.))
	van_travel = fposmod(van_travel+travelled/.32,TAU)
	for wheel in van_wheels:
		wheel.rotation.x = van_travel
	for steer in van_steering:
		steer.rotation.y = clampf(turn*1.1,-.48,.48) if yard.driving and not yard.reduced else 0.
	handlebars.rotation.y = van_steering[0].rotation.y*.42
	var moving := yard.driving and yard.active_machine()==null and not yard.shovel.occupied and not yard.reduced
	van_chassis.position.y = .014*sin(ticker*31.)+.022*sin(van_travel*2.0)*clampf(van_velocity/5.,0.,1.) if moving else 0.
	van_chassis.rotation.z = lerpf(van_chassis.rotation.z,clampf(-turn*speed*.08,-.39,.39) if moving else 0.,minf(1.,dt*9.))
	van_chassis.rotation.x = lerpf(van_chassis.rotation.x,-.035*clampf((speed-van_velocity)/3.,-1.,1.) if moving else 0.,minf(1.,dt*9.))
	van_broken.visible = not yard.car_repaired
	van_lights.visible = yard.car_repaired
	var mounted := yard.phase=="day" and not yard.indoors and yard.driving and yard.active_machine()==null and not yard.shovel.occupied
	seat_time = minf(.24,seat_time+dt) if mounted else 0.
	var mount := 1. if yard.reduced else smoothstep(0.,.24,seat_time)
	van_seat.position = Vector3(.43*(1.-mount),.29+.24*sin(mount*PI),-.032)
	van_body.material_override = _mat("#ed612b" if yard.car_repaired else "#8a7563")

func _container(at: Vector3,length: float,col: String) -> void:
	_solid(at,Vector3(1.38,0,length))
	_box(stage,at+Vector3(0,.66,0),Vector3(1.38,1.32,length),col)
	for i in range(10):
		for side in [-1,1]:
			_box(stage,at+Vector3(side*.71,.67,-length*.46+i*length*.102),Vector3(.072,1.21,.06),col)
	_box(stage,at+Vector3(0,1.33,0),Vector3(1.45,.12,length+.12),IRON)
	for x: float in [-.47,.47]:
		_box(stage,at+Vector3(x,.64,length*.50),Vector3(.043,1.10,.052),OYSTER)

func _build_crane() -> void:
	var p := Vector3(Shore.CRANE.x,0,Shore.CRANE.y)
	for sign_: float in [-1,1]:
		var x := sign_*2.86
		_solid(p+Vector3(x,0,-.62),Vector3(1.28,0,1.36))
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

func _build_barge() -> void:
	var center := Vector3(Shore.BARGE_MOOR.x,0,Shore.BARGE_MOOR.y)
	mooring = Node3D.new()
	mooring.name = "BargeMooring"
	stage.add_child(mooring)
	mooring.position = center
	_cyl(mooring,Vector3(-.72,.23,-.27),.16,.47,IRON)
	_cyl(mooring,Vector3(-.72,.48,-.27),.22,.11,ORANGE)
	_box(mooring,Vector3(0,.026,-.09),Vector3(.80,.033,.24),"#c1ab72")
	_register_meshes("moor",mooring)
	moored_barge = Node3D.new()
	moored_barge.name = "MooredBarge"
	stage.add_child(moored_barge)
	moored_barge.position = center
	_box(moored_barge,Vector3(0,-.17,-2.62),Vector3(2.40,.38,3.98),"#263f3b")
	_box(moored_barge,Vector3(0,.04,-2.62),Vector3(2.16,.14,3.76),"#778075")
	_box(moored_barge,Vector3(.0,.045,-.94),Vector3(1.95,.11,1.42),"#958363")
	for i in range(7):
		_box(moored_barge,Vector3(0,.114,-1.30-i*.44),Vector3(2.13,.019,.035),"#465951")
	for side: float in [-1,1]:
		_box(moored_barge,Vector3(side*1.08,.24,-2.81),Vector3(.11,.35,3.52),SAGE)
		_box(moored_barge,Vector3(side*.81,.116,-1.11),Vector3(.09,.025,1.04),ORANGE)
	_box(moored_barge,Vector3(0,.23,-4.53),Vector3(2.25,.25,.13),SAGE)
	barge_spares = Node3D.new()
	barge_spares.name = "BargeSpares"
	moored_barge.add_child(barge_spares)
	barge_spares.position = Vector3(0,.11,Shore.BARGE_LOCKER.y-center.z)
	_box(barge_spares,Vector3(0,.26,0),Vector3(.79,.52,.65),"#a47c46")
	_box(barge_spares,Vector3(0,.54,0),Vector3(.87,.10,.69),OYSTER)
	_box(barge_spares,Vector3(0,.36,.33),Vector3(.16,.12,.038),"#e0b172")

func _build_relay() -> void:
	var p := Vector3(Shore.RELAY.x,0,Shore.RELAY.y)
	var badge := _pad(Shore.RELAY,"#5d7164","feed",Vector2(1.92,1.29),"#ffda82","relay")
	stations["relay"] = badge
	_pad(Shore.DISMANTLE,"#566759","repair",Vector2(1.24,1.22),"#c4ab70","dismantle")
	# Keep the central rails traversable; the relay loads explicitly from its green pad.
	var by_track := p+Vector3(-2.44,0,.01)
	_solid(by_track,Vector3(.80,0,1.43))
	_box(stage,by_track+Vector3(0,.026,0),Vector3(.98,.052,1.64),"#7e7b66")
	_box(stage,p+Vector3(-1.22,.024,.46),Vector3(1.86,.032,.10),"#ad9669")
	_box(stage,by_track+Vector3(0,.15,0),Vector3(.80,.30,1.43),IRON)
	_box(stage,by_track+Vector3(0,.41,0),Vector3(.68,.24,1.19),SAGE)
	for z: float in [-.45,-.03,.41]:
		_box(stage,by_track+Vector3(0,.57,z),Vector3(.71,.068,.075),ORANGE)
	relay_hatch = _box(stage,by_track+Vector3(0,.61,0),Vector3(.61,.07,.87),"#485e54")
	var narrow := p+Vector3(.85,0,-.52)
	_box(stage,narrow+Vector3(0,.41,0),Vector3(.17,.82,.22),IRON)
	relay_signal = _box(stage,narrow+Vector3(0,.84,0),Vector3(.27,.19,.24),ORANGE)

func _build_dispatch() -> void:
	dispatch_siding = Node3D.new()
	dispatch_siding.position = Vector3(Shore.DISPATCH.x,0,Shore.DISPATCH.y)
	dispatch_siding.hide()
	stage.add_child(dispatch_siding)
	# A pass-through weigh pan, not a second rail siding. Keep the face of the
	# dial and the pan inside the old tappable footprint and below boot level.
	var tray := Node3D.new()
	_box(tray,Vector3(0,.021,0),Vector3(1.78,.042,1.42),IRON)
	_box(tray,Vector3(.531,.05,0),Vector3(.638,.021,1.31),"#a75332")
	for ring in [[.621,.051,IRON],[.568,.064,"#709494"],[.477,.076,"#385769"]]:
		var rim := _cyl(tray,Vector3(-.282,ring[1],0),ring[0],.014,ring[2],8)
		rim.rotation.y = PI/8
		rim.scale.z = 1.074
	for i in range(-1,2):
		_box(tray,Vector3(-.282,.086,i*.177),Vector3(.58 if i==0 else .46,.01,.064),"#476777")
	for x: float in [-.792,.197]:
		for z: float in [-.603,.603]:
			_cyl(tray,Vector3(x,.058,z),.059,.035,"#b08254",6)
	var dial := Vector3(.531,0,-.299)
	_cyl(tray,dial+Vector3.UP*.067,.278,.018,IRON,12)
	_cyl(tray,dial+Vector3.UP*.078,.211,.012,OYSTER,12)
	_box(tray,dial+Vector3(-.038,.089,-.042),Vector3(.048,.009,.258),IRON).rotation.y=.68
	for i in 3:
		_box(tray,Vector3(.531,.067,.166+i*.133),Vector3(.403,.016,.062),IRON)
	var scale_plate := MeshInstance3D.new()
	scale_plate.name = "WeighPan"
	scale_plate.mesh = batches.bake(tray)
	tray.free()
	dispatch_siding.add_child(scale_plate)
	var badge := Sprite3D.new()
	badge.texture = preload("res://assets/ui/jobs.svg")
	badge.pixel_size = .012
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.position = Vector3(0,.67,.23)
	dispatch_siding.add_child(badge)
	stations["dispatch"] = badge

func _build_shelter() -> void:
	var p := Vector3(Yard.REST.x,0,Yard.REST.y)
	var badge := _pad(Yard.REST,"#585645","bed")
	var lodge := Node3D.new()
	lodge.name = "CabinExterior"
	north_yard.add_child(lodge)
	lodge.position = p-Vector3(0,0,.96)
	lodge.rotation.y = PI
	porch.position = Vector3(0,1.85,-.90)
	porch.light_color = Color("#ffad56")
	porch.light_energy = 2.5
	porch.omni_range = 3.1
	lodge.add_child(porch)
	_box(lodge,Vector3(0,.044,.08),Vector3(2.93,.085,2.33),"#454b42")
	# Separate side and rear solids leave the south-facing doorway open.
	p = lodge.position
	_solid(p-Vector3(0,0,1.04),Vector3(2.90,0,.24))
	_box(lodge,Vector3(0,.93,1.04),Vector3(2.90,1.80,.24),"#31586b")
	for side: int in [-1,1]:
		_solid(p+Vector3(side*1.35,0,-.28),Vector3(.18,0,1.73))
		_solid(p+Vector3(side*.99,0,.60),Vector3(.89,0,.16))
		_box(lodge,Vector3(side*1.35,.93,.28),Vector3(.18,1.80,1.73),"#325168")
		_box(lodge,Vector3(side*.99,.90,-.60),Vector3(.89,1.72,.16),"#365d70")
		_box(lodge,Vector3(side*.62,.98,-.73),Vector3(.14,1.95,.16),"#d69d64")
		_box(lodge,Vector3(side*1.19,1.18,-.71),Vector3(.42,.53,.095),"#dfa66d")
		_box(lodge,Vector3(side*1.19,1.18,-.77),Vector3(.31,.41,.035),"#764a37")
		_box(lodge,Vector3(side*1.19,1.18,-.794),Vector3(.044,.41,.027),"#e0bd85")
		_box(lodge,Vector3(side*1.19,1.17,-.794),Vector3(.31,.044,.027),"#e0bd85")
	for i in 6:
		_box(lodge,Vector3(0,.32+i*.242,1.176),Vector3(2.80,.042,.030),"#466d7a")
	_box(lodge,Vector3(-.40,1.12,1.211),Vector3(.88,.64,.12),"#b78d64")
	_box(lodge,Vector3(-.40,1.12,1.286),Vector3(.70,.47,.035),"#9c7450")
	for x: float in [-.59,-.23]:
		_box(lodge,Vector3(x,1.12,1.311),Vector3(.27,.39,.025),"#d8ae68")
	_box(lodge,Vector3(-.40,.819,1.32),Vector3(.99,.10,.26),"#d69d64")
	# Two sloped panels give the cabin a silhouette instead of another flat utility roof.
	for side: int in [-1,1]:
		var roof := _box(lodge,Vector3(side*.81,2.12,.18),Vector3(1.84,.12,2.58),"#75483b")
		roof.rotation.z = side*-.37
		for i in 6:
			var seam := _box(lodge,Vector3(side*.79,2.183,-.88+i*.39),Vector3(1.80,.037,.039),"#a56950")
			seam.rotation.z = roof.rotation.z
	_box(lodge,Vector3(0,2.469,.18),Vector3(.20,.13,2.57),"#b97752")
	_box(lodge,Vector3(.91,2.39,.69),Vector3(.36,.88,.36),"#5c5260")
	_box(lodge,Vector3(.91,2.84,.69),Vector3(.48,.16,.48),"#a37d64")
	_box(lodge,Vector3(0,.10,-.98),Vector3(1.25,.17,.48),OYSTER)
	_box(lodge,Vector3(0,1.87,-.77),Vector3(1.42,.23,.74),"#b97752")
	rest_light = _box(lodge,Vector3(0,1.74,-1.06),Vector3(.65,.10,.08),"#ffda79")
	badge.position.y = 2.78

const Cabin := preload("res://scripts/cabin.gd")
var cabin: Cabin
const PumpRoom := preload("res://scripts/pump_room.gd")
var pump_room: PumpRoom
var last_room_at := Vector2.ZERO

func _room_view(yard: Yard) -> void:
	if not cabin:
		cabin = Cabin.new()
		stage.add_child(cabin)
		cabin.build(self)
	cabin.show()
	sun.hide()
	env.background_color = Color("#171a23")
	env.ambient_light_color = Color("#b4b2be")
	env.ambient_light_energy = .41
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(8.65,7.14*size.y/maxf(1,size.x))
	var target := Cabin.ORIGIN+Vector3(0,.98,0)
	cam.position = target+Vector3(.72,10,9.3)
	cam.look_at(target,Vector3.UP)
	snap_camera_next = true

func _yard_sign(parent: Node3D,at: Vector3,title: String,width: float) -> void:
	for side: int in [-1,1]:
		var x := at.x+side*width*.36
		_box(parent,Vector3(x,at.y*.50,at.z-.06),Vector3(.12,at.y,.13),"#344e47")
		_box(parent,Vector3(x,.13,at.z-.06),Vector3(.23,.25,.23),"#776a54")
	_box(parent,at,Vector3(width,.44,.17),"#b9a168")
	_box(parent,at+Vector3(0,0,.088),Vector3(width-.085,.35,.048),"#283f3a")
	_box(parent,at+Vector3(0,-.17,.12),Vector3(width-.11,.04,.034),"#dbad5a")
	for side: int in [-1,1]:
		for height: float in [-.116,.116]:
			_cyl(parent,at+Vector3(side*(width*.5-.088),height,.121),.022,.032,"#c0ad7f",6).rotation.x=PI*.5
	var label := Label3D.new()
	label.text=title
	label.font=preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
	label.font_size=52
	label.pixel_size=.005
	label.modulate=Color("#fff2cf")
	label.outline_size=0
	label.position=at+Vector3(0,.01,.129)
	parent.add_child(label)

func _shop_facade(parent: Node3D,at: Vector3,title: String,width: float) -> void:
	_box(parent,at,Vector3(width,.29,.12),"#283f3a")
	var label := Label3D.new()
	label.text = title
	label.font = preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
	label.font_size = 66
	label.pixel_size = .004
	label.modulate = Color("#fff2cf")
	label.outline_size = 0
	label.position = at+Vector3(0,.008,.075)
	parent.add_child(label)

func _build_shop() -> void:
	var store := Node3D.new()
	store.name = "RetailShop"
	north_yard.add_child(store)
	store.position = Vector3(Yard.SHOP.x,0,4.04)
	_solid(store.position+Vector3(0,0,-.29),Vector3(2.22,0,1.32))
	_contact(stage,store.position+Vector3(0,.008,0),Vector2(2.70,2.95))
	var wall := _box(store,Vector3(0,.77,-.29),Vector3(2.22,1.52,1.32),"#35675b")
	var window := _box(store,Vector3(-.25,1.08,.40),Vector3(1.40,.73,.11),"#243f45")
	_box(store,Vector3(-.25,.71,.50),Vector3(1.54,.135,.29),"#d1ab71")
	_box(store,Vector3(-.25,1.31,.469),Vector3(1.30,.041,.070),"#b4d2a6")
	_box(store,Vector3(-.20,1.08,.475),Vector3(.049,.69,.07),"#b4d2a6")
	for i in 3:
		_box(store,Vector3(-.75+i*.38,.86,.481),Vector3(.22,.19+i*.04,.060),"#dda04f" if i%2==0 else "#75a097")
	_box(store,Vector3(.78,.74,.40),Vector3(.55,1.32,.08),"#b48951")
	_cyl(store,Vector3(.66,.65,.467),.043,.08,ORANGE,8).rotation.x=PI*.5
	_box(store,Vector3(0,1.57,-.28),Vector3(2.39,.18,1.54),"#223f42")
	for i in 7:
		var canvas := _box(store,Vector3((i-3)*.33,1.58,.63),Vector3(.33,.077,.69),"#cb784b" if i%2==0 else "#e8c996")
		canvas.rotation.x=.22
		_box(store,Vector3((i-3)*.33,1.47,.96),Vector3(.33,.16,.054),"#b96c45" if i%2==0 else "#d7b584")
	_shop_facade(store,Vector3(0,1.95,.593),"TIENDA",1.58)
	# The wraparound corner gives approaching players a storefront even from the overhead camera.
	var corner := Node3D.new()
	store.add_child(corner)
	corner.position = Vector3(1.11,0,-.20)
	corner.rotation.y = PI*.5
	var side_window := _box(corner,Vector3(0,1.04,.023),Vector3(1.10,.66,.085),"#233d43")
	_box(corner,Vector3(0,.75,.084),Vector3(1.17,.094,.13),"#d1ab71")
	for i in 5:
		var trim := _box(corner,Vector3((i-2)*.24,1.47,.15),Vector3(.24,.073,.40),"#cb784b" if i%2==0 else "#e8c996")
		trim.rotation.x=.22
	_shop_facade(corner,Vector3(0,1.78,.10),"TIENDA",1.33)
	register_interaction_mesh("shop",side_window)
	register_interaction_mesh("shop",wall)
	register_interaction_mesh("shop",window)

func _build_stockroom() -> void:
	var store := Node3D.new()
	store.name = "IndustrialWarehouse"
	north_yard.add_child(store)
	store.position = Vector3(Yard.STOCKROOM.x,0,Yard.STOCKROOM.y)
	var body := Vector3(0,0,-1.97)
	_solid(store.position+body,Vector3(2.88,0,1.80))
	_contact(stage,store.position+body+Vector3(0,.009,0),Vector2(3.35,2.72))
	var wall := _box(store,body+Vector3(0,1.14,0),Vector3(2.88,2.28,1.80),"#4d6771")
	_box(store,body+Vector3(0,2.35,0),Vector3(3.09,.22,2.01),"#30444d")
	for i in 7:
		_box(store,body+Vector3((i-3)*.41,2.48,0),Vector3(.047,.046,1.92),"#637f8a")
	var door := _box(store,Vector3(0,.89,-1.035),Vector3(1.69,1.75,.11),"#263941")
	door.name = "WarehouseDoor"
	for i in 7:
		_box(store,Vector3(0,.20+i*.215,-.961),Vector3(1.54,.137,.037),"#829a9e" if i%2==0 else "#708a92")
	for side: int in [-1,1]:
		_box(store,Vector3(side*.87,.91,-.966),Vector3(.132,1.82,.094),"#b27949")
		_cyl(store,Vector3(side*1.03,.31,-.86),.073,.62,ORANGE,9)
	_box(store,Vector3(0,.058,-.58),Vector3(1.96,.11,.73),"#536061")
	for i in 5:
		_box(store,Vector3((i-2)*.34,.12,-.29),Vector3(.18,.015,.065),"#e6b461").rotation.y = -.48
	_box(store,Vector3(-1.16,.22,-.92),Vector3(.41,.44,.37),"#b48961")
	_box(store,Vector3(-1.16,.22,-.718),Vector3(.35,.061,.041),"#d9b685")
	_box(store,Vector3(1.16,.66,-1.006),Vector3(.25,.36,.15),"#344e47")
	_box(store,Vector3(1.16,.72,-.92),Vector3(.13,.072,.020),"#74c5ab").material_override=_mat("#74c5ab",true)
	register_interaction_mesh("stockroom",wall)
	register_interaction_mesh("stockroom",door)

func _sync_ground_drops(yard: Yard) -> void:
	var signature := hash(yard.ground_drops)
	if signature!=last_drops:
		last_drops = signature
		for i in drop_nodes.size():
			interact_meshes.erase("drop_%d" % i)
			drop_nodes[i].hide()
			drop_nodes[i].queue_free()
		drop_nodes.clear()
		for i in yard.ground_drops.size():
			var item := yard.ground_drops[i]
			var pile := Node3D.new()
			stage.add_child(pile)
			drop_nodes.append(pile)
			for j in mini(item.count,Yard.Loader.VISIBLE_DROP_PIECES):
				var part := MeshInstance3D.new()
				part.mesh = batches.part(self,item.part)
				var point := Yard.Loader.drop_point(item.at,j)
				pile.add_child(part)
				part.position = Vector3(point.x,.24,point.y)
				part.rotation.y = float((i+j)%11)*.4
				part.scale = Vector3.ONE*.85
				register_interaction_mesh("drop_%d" % i,part)
	for part in drop_nodes:
		part.visible = yard.phase=="day" and not yard.indoors

func _build_vendor() -> void:
	vendor_body = Node3D.new()
	vendor_body.position = Vector3(Yard.VEND.x,0,Yard.VEND.y)
	north_yard.add_child(vendor_body)
	_solid(vendor_body.position,Vector3(.80,0,.55),&"vending")
	_box(vendor_body,Vector3(0,.60,0),Vector3(.80,1.20,.55),"#628173")
	_box(vendor_body,Vector3(0,1.22,0),Vector3(.83,.10,.57),"#b5804e")
	_box(vendor_body,Vector3(-.12,.84,.29),Vector3(.46,.51,.035),"#293d39")
	_box(vendor_body,Vector3(0,.31,.29),Vector3(.61,.20,.039),"#293d39")
	_box(vendor_body,Vector3(.225,.82,.30),Vector3(.10,.09,.04),"#dfbc81")
	for x: float in [-.24,-.12,0.0]:
		_cyl(vendor_body,Vector3(x,.81,.31),.041,.19,"#d4ad75",10)
	var badge := Sprite3D.new()
	badge.texture = preload("res://assets/ui/drink.svg")
	badge.pixel_size = .012
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.position = Vector3(0,1.46,0)
	vendor_body.add_child(badge)
	stations["drink"] = badge

func _build_vault() -> void:
	vault_body = Node3D.new()
	vault_body.name = "YardSafe"
	vault_body.position = Vector3(Yard.VAULT.x,0,Yard.VAULT.y)
	stage.add_child(vault_body)
	_solid(vault_body.position,Vector3(1.08,0,.76))
	_box(vault_body,Vector3(0,.086,.02),Vector3(1.36,.18,.99),"#444a41")
	_box(vault_body,Vector3(0,.47,-.035),Vector3(1.08,.77,.71),"#394a4c")
	_box(vault_body,Vector3(0,.86,-.035),Vector3(1.13,.089,.75),"#526260")
	_box(vault_body,Vector3(0,.46,.332),Vector3(.95,.65,.054),"#202d31")
	_box(vault_body,Vector3(0,.46,.369),Vector3(.85,.55,.055),"#63736d")
	_box(vault_body,Vector3(0,.70,.406),Vector3(.67,.065,.028),"#263832")
	for i in range(5):
		vault_leds.append(_box(vault_body,Vector3(-.25+i*.124,.70,.431),Vector3(.102,.033,.016),"#394d44"))
	for y: float in [.29,.59]:
		_box(vault_body,Vector3(-.426,y,.435),Vector3(.107,.108,.086),"#a29777")
	vault_dial = Node3D.new()
	vault_dial.position = Vector3(.12,.462,.428)
	vault_body.add_child(vault_dial)
	_cyl(vault_dial,Vector3.ZERO,.126,.068,"#394443",16).rotation.x = PI*.5
	_cyl(vault_dial,Vector3(0,0,.043),.089,.028,"#d1af64",14).rotation.x = PI*.5
	_box(vault_dial,Vector3(0,0,.068),Vector3(.063,.154,.023),"#7e714c")
	_box(vault_body,Vector3(-.25,.45,.43),Vector3(.116,.16,.046),"#2b3639")
	# A physical indicator sits above the cash-level strip; it serves a separate purpose.
	_box(vault_body,Vector3(.34,.935,.17),Vector3(.36,.14,.23),"#2b3639")
	vault_signal = _box(vault_body,Vector3(.34,.971,.29),Vector3(.27,.105,.055),"#597261")
	vault_signal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Folded brass straps, bolt and luminous lock, visible from street and overhead.
	vault_latch.name = "Latch"
	vault_body.add_child(vault_latch)
	for side in [-1,1]:
		_box(vault_latch,Vector3(side*.45,.945,-.04),Vector3(.16,.10,.86),"#fbb04d")
		_box(vault_latch,Vector3(side*.45,.54,.39),Vector3(.16,.82,.16),"#db8743")
		_cyl(vault_latch,Vector3(side*.45,1.,-.28),.046,.027,"#3e4641",6)
	_box(vault_latch,Vector3(0,.27,.49),Vector3(1.13,.14,.10),"#f7b654")
	_box(vault_latch,Vector3(0,.961,-.07),Vector3(.70,.12,.58),"#1c3442")
	batches.scenery(vault_latch,0)
	_cyl(vault_latch,Vector3(0,1.04,-.07),.27,.07,"#6eeaca",6).material_override = _mat("#6eeaca",true)
	_cyl(vault_latch,Vector3(0,1.085,-.07),.087,.04,"#20364a",8)
	_box(vault_latch,Vector3(0,1.085,.025),Vector3(.078,.033,.16),"#20364a")
	_torus(vault_body,Vector3.UP*.13,.91,1.04,"#6eeaca")
	vault_pulse = vault_body.get_child(-1)
	vault_pulse.material_override = _mat("#6eeaca",true)
	vault_pulse.hide()
	vault_latch.hide()

func _combat_bar(color: String,pips: bool) -> Sprite3D:
	var bar := Sprite3D.new()
	bar.pixel_size = .020
	bar.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bar.no_depth_test = true
	bar.shaded = false
	bar.set_meta("ink",color)
	bar.set_meta("pips",pips)
	bar.set_meta("last_state",-1)
	stage.add_child(bar)
	bar.hide()
	return bar

func _paint_bar(bar: Sprite3D,life: float,hit := false) -> void:
	var size_ := clampi(roundi(life*60.0),0,60)
	var frame := size_+61*int(hit)
	if int(bar.get_meta("last_state")) == frame:
		return
	bar.set_meta("last_state",frame)
	var pips: bool = bar.get_meta("pips")
	var tint := Color("#fff0bd" if hit else str(bar.get_meta("ink")))
	var picture := Image.create_empty(72,14,false,Image.FORMAT_RGBA8)
	picture.fill(Color("#435a50" if pips else "#773d44"))
	picture.fill_rect(Rect2i(2,2,68,10),Color("#11191b"))
	if pips:
		for i in range(3):
			if size_ >= 20*(i+1):
				picture.fill_rect(Rect2i(6+i*20,4,17,6),tint)
	elif size_ > 0:
		picture.fill_rect(Rect2i(6,4,size_,6),tint)
	if bar.texture:
		(bar.texture as ImageTexture).update(picture)
	else:
		bar.texture = ImageTexture.create_from_image(picture)

func _pad(pos: Vector2,col: String,kind: String,footprint := Vector2(1.92,1.29),edge := "#ffda82",station := "") -> Sprite3D:
	var pad_mesh := _box(stage,Vector3(pos.x,.014,pos.y),Vector3(footprint.x,.025,footprint.y),col)
	register_interaction_mesh(kind if station.is_empty() else station,pad_mesh)
	for side: float in [-1,1]:
		var x := side*(footprint.x*.5-.07)
		_box(stage,Vector3(pos.x+x,.03,pos.y),Vector3(.05,.024,footprint.y),edge)
	for i in range(5):
		_box(stage,Vector3(pos.x+(i-2)*footprint.x*.16,.033,pos.y+footprint.y*.5-.09),Vector3(footprint.x*.085,.018,.14),edge).rotation.y = -.38
	var badge := Sprite3D.new()
	badge.no_depth_test = true
	badge.render_priority = 2
	var disc := Sprite3D.new()
	disc.texture = pin
	disc.pixel_size = .012
	disc.no_depth_test = true
	disc.render_priority = 1
	disc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.add_child(disc)
	badge.texture = load("res://assets/ui/"+kind+".svg")
	badge.pixel_size = .012
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.position = Vector3(pos.x,.65,pos.y+.42)
	stage.add_child(badge)
	stations[kind if station.is_empty() else station] = badge
	return badge

func register_interaction_mesh(key: String,mesh: MeshInstance3D) -> void:
	if not interact_meshes.has(key):
		interact_meshes[key] = []
	interact_meshes[key].append(mesh)

func _register_meshes(key: String,root: Node) -> void:
	if root is MeshInstance3D:
		register_interaction_mesh(key,root)
	for child in root.get_children():
		_register_meshes(key,child)

func _register_stage(key: String,first: int) -> void:
	for i in range(first,stage.get_child_count()):
		_register_meshes(key,stage.get_child(i))

func _interaction_key(key: String) -> String:
	if key=="cache":
		return "cache_%d" % current_interaction_yard.nearby_cache()
	if key=="wreck":
		return "wreck_%d" % current_interaction_yard.nearby_wreck()
	if key=="gate":
		return "gate_%d" % current_interaction_yard.zone
	if key=="mend":
		return "mend_%d" % current_interaction_yard.nearby_panel()
	return key

var current_interaction_yard: Yard

func set_interaction_highlights(keys: Array) -> void:
	if not is_setup:
		return
	if interaction_material==null:
		var shader := Shader.new()
		shader.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never; void fragment(){ float rim = pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.0); ALBEDO=vec3(1.0,0.77,0.32); ALPHA=0.16+rim*0.52; }"
		interaction_material = ShaderMaterial.new()
		interaction_material.shader = shader
	if current_interaction_yard.boat.occupied:
		hoist_eye.sync(self,keys)
	else:
		hoist_eye.hide()
	var active: Array[MeshInstance3D] = []
	for key in keys:
		if key in ["car","loader","V03"] and current_interaction_yard.driving:
			continue # Still tappable to exit, but never highlighted while occupied.
		for mesh: MeshInstance3D in interact_meshes.get(_interaction_key(key),[]):
			if mesh.is_visible_in_tree() and mesh not in active:
				active.append(mesh)
	for mesh in highlighted_meshes:
		if mesh not in active:
			mesh.material_overlay = null
	for mesh in active:
		if mesh not in highlighted_meshes:
			mesh.material_overlay = interaction_material
	highlighted_meshes = active

func interaction_at(pixel: Vector2,keys: Array[String]) -> String:
	if hoist_eye.visible and hoist_eye.key in keys and hoist_eye.hit(pixel*size/Vector2(viewport.size)):
		return hoist_eye.key
	var ray := cam.project_ray_origin(pixel)
	var direction := cam.project_ray_normal(pixel)
	var nearest := INF
	var result := ""
	for key in keys:
		var meshes: Array = interact_meshes.get(_interaction_key(key),[])
		if key=="car" and bike_seated:
			meshes = meshes+interact_meshes["bike_rider"]
		for mesh: MeshInstance3D in meshes:
			if not mesh.is_visible_in_tree() or mesh.mesh==null:
				continue
			var inv := mesh.global_transform.affine_inverse()
			var origin := inv*ray
			var local_dir := inv.basis*direction
			var hit: Variant = mesh.get_aabb().grow(.035).intersects_ray(origin,local_dir)
			if hit is Vector3:
				var point: Vector3 = mesh.global_transform*hit
				if key.begins_with("dock_") and point.y< -.4:
					continue # Submerged boards do not steal steering taps.
				var distance := ray.distance_squared_to(point)
				if distance<nearest:
					nearest = distance
					result = key
	return result

# Pixel belongs to the world viewport, just like interaction_at().
func collector_at_screen(pixel: Vector2) -> int:
	if not is_instance_valid(cam):
		return -1
	var closest := INF
	var result := -1
	for i in staff.size():
		var bot := staff[i]
		var body := bot.to_global(Vector3(0,.35,0))
		if not bot.is_visible_in_tree() or cam.is_position_behind(body):
			continue
		var from := cam.unproject_position(body)
		var edge := cam.unproject_position(body+cam.global_transform.basis.x*.49)
		var radius := maxf(20.,from.distance_to(edge))
		var square := pixel.distance_squared_to(from)
		if square<=radius*radius and square<closest:
			closest = square
			result = i
	return result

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
	if i==1:
		for j in 3:
			_torus(root,Vector3(.028*j,.055+j*.084,0),.145,.256,"#d76230" if j!=1 else "#ffa356")
		for side: float in [-1,1]:
			_box(root,Vector3(side*.214,.14,0),Vector3(.134,.297,.102),IRON)
		_cyl(root,Vector3(.11,.065,.285),.043,.39,"#e17d3d",8).rotation.z = 1.45
	elif name_ != "":
		var model := _asset(name_)
		root.add_child(model)
		model.position.y = -.63
		_tone_scrap(model)
	else:
		match i:
			0:
				_cyl(root,Vector3(0,.17,0),.21,.33,"#c8472e")
				_cyl(root,Vector3(0,.30,0),.214,.073,"#c2ced2")
				_cyl(root,Vector3(0,.055,0),.208,.10,"#e3994c")
				_cyl(root,Vector3(.065,.343,0),.067,.017,IRON,8)
			2:
				var pipe := _cyl(root,Vector3(0,.18,0),.12,.74,"#ba8250")
				pipe.rotation_degrees.z = 82
				_cyl(root,Vector3(.26,.20,0),.13,.13,"#734e3d").rotation_degrees.z = 90
			4:
				_cyl(root,Vector3(0,.24,0),.23,.42,"#c18a57",12)
				for k in 12:
					var a := k*TAU/12.
					_box(root,Vector3(sin(a)*.23,.24,cos(a)*.23),Vector3(.055,.37,.045),"#865136").rotation.y = a
				for h in [.045,.45]:
					_cyl(root,Vector3(0,h,0),.26,.075,"#697579",12)
				_cyl(root,Vector3(0,.49,0),.11,.025,IRON,10)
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
			23:
				# Pump rotor on a cast shoe; a broken casing reveals the copper vanes.
				_box(root,Vector3(0,.055,0),Vector3(.80,.11,.61),"#31454b")
				var drum := Node3D.new()
				root.add_child(drum)
				drum.position = Vector3(0,.39,0)
				drum.rotation = Vector3(-.18,.44,0)
				for spec in [[0.,.32,.48,"#238f86"],[-.25,.25,.10,"#6bcec2"],[.21,.34,.12,"#ffc25e"],[.275,.277,.04,"#263944"],[.30,.122,.11,"#ef9833"],[.359,.060,.06,"#fff0b0"]]:
					_cyl(drum,Vector3(0,0,spec[0]),spec[1],spec[2],spec[3],16).rotation.x=PI*.5
				for j in 8:
					var a := j*TAU/8
					_box(drum,Vector3(.192*cos(a),.192*sin(a),.305),Vector3(.138,.072,.052),"#fd8635" if j%2 else "#ffd26e").rotation.z=a+.30
				for j in 3:
					_box(drum,Vector3(0,.296,-.18+j*.124),Vector3(.38,.072,.055),"#69cec0")
			24:
				# A violet capacitor with ceramic feet, polarity paint and brass tabs.
				_cyl(root,Vector3(0,.33,0),.28,.56,"#8353b3",14)
				for h in [.054,.58]:
					_cyl(root,Vector3(0,h,0),.298,.091,"#42355f",14)
				_cyl(root,Vector3(0,.632,0),.268,.065,"#ddd9ba",14)
				_cyl(root,Vector3(0,.203,0),.283,.078,"#deb8fc",14)
				for side in [-1,1]:
					_cyl(root,Vector3(side*.127,.69,0),.094,.091,"#ab4732" if side==1 else "#35475b",10)
					_cyl(root,Vector3(side*.127,.78,0),.061,.12,"#ffbe57",8)
				for j in 4:
					var axis := j*PI*.5+.71
					var p := Vector3(sin(axis)*.277,.399,cos(axis)*.277)
					_box(root,p,Vector3(.19,.049,.026),"#fff0b8").rotation.y=axis
					if j%2==0:
						_box(root,p,Vector3(.05,.178,.026),"#fff0b8").rotation.y=axis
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
	if not box_shapes.has(dims):
		box_shapes[dims] = Harbor.casting(dims)
	b.mesh = box_shapes[dims]
	if dims.y<=.08:
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.material_override = _mat(hex)
	parent.add_child(b)
	b.position = at
	return b

func _cyl(parent: Node3D,at: Vector3,r: float,h: float,hex: String,n := 16) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var shape := Vector3(r,h,n)
	if not cylinder_shapes.has(shape):
		var mesh := CylinderMesh.new()
		mesh.top_radius = r
		mesh.bottom_radius = r
		mesh.height = h
		mesh.radial_segments = n
		mesh.rings = 0 # Uniform, untextured sides do not need vertical subdivisions.
		cylinder_shapes[shape] = mesh
	b.mesh = cylinder_shapes[shape]
	if h<=.065:
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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

var equipped_magnet: Node3D
var helmet_charge: MeshInstance3D
var load_lights: Array[MeshInstance3D] = []
var load_side_lights: Array[MeshInstance3D] = []
var last_charge := -1
var charge_capacity := -1
var pack_ribs: Array[MeshInstance3D] = []
var boot_ribs: Array[MeshInstance3D] = []
var last_load := -1
var load_capacity := -1
var destination := Node3D.new()
var wrecks: Array[Node3D] = []
var eyes: Array[MeshInstance3D] = []
var look_ahead := Vector2.ZERO
var bridge_camera := -1
var bridge_blend := 0.
var bridge_following := false
var showing_outer := false

func dismiss_work_camera() -> void:
	bridge_following = false
	if freight_shot>=0:
		freight_hold = -1.

func begin_bridge_camera(index: int) -> void:
	_clear_freight_shot()
	bridge_camera = index
	bridge_blend = 0.
	bridge_following = true

func _clear_bridge_camera() -> void:
	bridge_camera = -1
	bridge_blend = 0.
	bridge_following = false

var freight_shot := -1
var freight_blend := 0.
var freight_hold := 0.
var freight_shot_focus := Vector3.ZERO

func start_freight_shot(index: int,yard: Yard) -> void:
	if yard.reduced:
		return
	_clear_bridge_camera()
	freight_shot = index
	freight_blend = 0.
	freight_hold = .32
	freight_shot_focus = freight_view.repair_focus(index,0.)

func _clear_freight_shot() -> void:
	freight_shot = -1
	freight_blend = 0.
	freight_hold = 0.

func _freight_pan(yard: Yard,dt: float,movement: Vector2) -> void:
	if freight_shot<0:
		return
	if yard.phase!="day" or yard.indoors or yard.reduced:
		_clear_freight_shot()
		return
	var moving_away := movement.length_squared()>.001 or yard.driving
	var installing: bool = yard.freight.building==freight_shot
	if moving_away:
		freight_hold = -1.
	elif installing and freight_hold>=0.:
		var progress := 1.-float(yard.freight.build_left)/Yard.Freight.BUILD_SECONDS
		freight_shot_focus = freight_view.repair_focus(freight_shot,clampf(progress,0.,1.))
	elif freight_hold>=0.:
		freight_shot_focus = freight_view.repair_focus(freight_shot,1.)
		freight_hold -= dt
	# A long reverse pan over the entire route is disorienting.
	if freight_hold<0. and freight_shot_focus.distance_to(Vector3(yard.position.x,0,yard.position.y))>14.:
		snap_camera_next = true
		_clear_freight_shot()
		return
	freight_blend = move_toward(freight_blend,1. if freight_hold>=0. else 0.,dt*(2.5 if freight_hold>=0. else 1.24))
	if freight_hold<0. and freight_blend==0.:
		_clear_freight_shot()

# Other vehicles retain their own framing. The bike uses the walking camera.
const TRAVEL_VIEW_SPAN := 1.28
var ride_pan := 0.
var ride_is_loader := false
var gesture := 0.0
var gesture_name := ""

func _salvager() -> void:
	var head := worker.find_child("Head",true,false) as Node3D
	var torso := worker.find_child("Body",true,false) as Node3D
	for child in head.get_children():
		if child is MeshInstance3D:
			child.hide()
	for node in worker.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var base := node.mesh.surface_get_material(i) as BaseMaterial3D
			if not base:
				continue
			match base.resource_name:
				"uniform","bib": node.set_surface_override_material(i,_mat("#235679"))
				"gloves","boots","leather": node.set_surface_override_material(i,_mat("#ef6332"))
				"seams","boot_sole": node.set_surface_override_material(i,_mat("#14253b"))
	# Salvage helmet, inset glass, twin lamps and an asymmetric radio mast.
	var shell := "#ff7823"
	var dark := "#132039"
	_box(head,Vector3(0,.17,0),Vector3(.66,.53,.55),shell)
	_box(head,Vector3(0,.146,.204),Vector3(.62,.425,.26),dark)
	_box(head,Vector3(0,.15,.247),Vector3(.54,.34,.21),"#092539")
	_box(head,Vector3(0,.37,.22),Vector3(.69,.083,.32),"#ffb431")
	_box(head,Vector3(0,.44,0),Vector3(.12,.022,.46),"#ffdd8e")
	# Recessed battery gauge on the helmet shell, not a billboard.
	_box(head,Vector3(0,.456,.024),Vector3(.60,.065,.22),"#263538")
	_box(head,Vector3(0,.494,.024),Vector3(.51,.012,.16),"#101f20")
	helmet_charge = _box(head,Vector3(0,.508,.024),Vector3(.49,.022,.135),"#8cf58a")
	helmet_charge.name = "HelmetCharge"
	helmet_charge.material_override = _mat("#8cf58a",true)

	for side: float in [-1,1]:
		var eye := _box(head,Vector3(side*.115,.157,.359),Vector3(.062,.144,.024),dark)
		eye.material_override = _mat("#82ffef",true)
		eyes.append(eye)
		_cyl(head,Vector3(side*.34,.13,-.028),.145,.096,dark).rotation.z = PI*.5
		_cyl(head,Vector3(side*.39,.13,-.028),.096,.036,"#ffc24b").rotation.z = PI*.5
	_box(head,Vector3(-.292,.477,-.14),Vector3(.024,.26,.024),dark).rotation.z = .14
	_cyl(head,Vector3(-.31,.61,-.14),.043,.065,dark).material_override = _mat("#7bffed",true)
	_box(torso,Vector3(0,.13,-.225),Vector3(.46,.43,.22),dark)
	_box(torso,Vector3(0,.14,-.33),Vector3(.39,.34,.115),shell)
	# Cargo level is a bank of amber physical lamps on the backpack.
	_box(torso,Vector3(0,.22,-.408),Vector3(.36,.23,.04),"#29383a")
	for i in range(5):
		var lamp := _box(torso,Vector3((i-2)*.064,.22,-.439),Vector3(.049,.15,.035),"#46514d")
		lamp.name = "CargoLamp%d" % i
		load_lights.append(lamp)
	# Top-facing duplicate strip stays legible from the overhead camera.
	_box(torso,Vector3(0,.34,-.325),Vector3(.40,.035,.18),"#29383a")
	for i in range(5):
		load_side_lights.append(_box(torso,Vector3((i-2)*.072,.365,-.325),Vector3(.054,.025,.125),"#46514d"))

	# Small add-on plates for real equipment tiers; the original silhouette stays intact.
	for i in range(Yard.PACKS.size()-1):
		var rib := _box(torso,Vector3(0,.039+i*.029,-.395),Vector3(.30,.017,.024),"#d59d57")
		pack_ribs.append(rib)
	for side in ["L","R"]:
		riding_arms.append(worker.find_child("Shoulder_"+side,true,false) as Node3D)
		riding_elbows.append(worker.find_child("Elbow_"+side,true,false) as Node3D)
		riding_hands.append(worker.find_child("Hand_"+side,true,false) as Node3D)
		var foot := worker.find_child("Foot_"+side,true,false) as Node3D
		for i in range(3):
			var rib := _box(foot,Vector3((-.104 if side=="L" else .104),-.045,.052+i*.045),Vector3(.017,.041,.025),"#78cfd1")
			boot_ribs.append(rib)

	# A physical horseshoe magnet bolted to the outside of the backpack.
	equipped_magnet = Node3D.new()
	equipped_magnet.name = "EquippedMagnet"
	torso.add_child(equipped_magnet)
	equipped_magnet.position = Vector3(.30,.19,-.46)
	_box(equipped_magnet,Vector3(0,.15,0),Vector3(.34,.10,.13),"#b33c2c")
	for side: float in [-1,1]:
		_box(equipped_magnet,Vector3(side*.12,.02,0),Vector3(.10,.24,.13),"#b33c2c")
		_box(equipped_magnet,Vector3(side*.12,-.115,0),Vector3(.10,.095,.135),"#c3cdd1")
	_box(equipped_magnet,Vector3(0,.10,.08),Vector3(.12,.22,.07),"#25323a")
	equipped_magnet.hide()

func _gesture(clip: String, yard: Yard) -> void:
	if not yard.reduced and mover.has_animation(clip):
		gesture = .32
		gesture_name = clip
		anim = clip
		mover.play(clip,.065,1.65)

func _setup_anim(player: AnimationPlayer) -> void:
	if not player:
		return
	for clip in ["idle","walk","carry","carry_idle"]:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if player.has_animation("idle"):
		player.play("idle")

func _sit_on_bike() -> void:
	mover.play("idle")
	mover.seek(0.,true)
	mover.pause()
	var pose := {"Body":Vector3(15,0,0),"Head":Vector3(-12,0,0)}
	for side in ["L","R"]:
		var sign_ := -1. if side=="L" else 1.
		pose["Hip_"+side] = Vector3(-68,0,sign_*18)
		pose["Knee_"+side] = Vector3(110,0,0)
		pose["Foot_"+side] = Vector3(-42,0,0)
	for joint: String in pose:
		var pivot := worker.find_child(joint,true,false) as Node3D
		pivot.rotation_degrees = pose[joint]

func _point_arm(joint: Node3D,tip: Vector3,end: Vector3) -> void:
	# The rigid limb points down its local Y axis, with a small lateral joint offset.
	var base := joint.global_basis.orthonormalized()
	var aim := Quaternion(base*tip.normalized(),(end-joint.global_position).normalized())
	joint.global_basis = Basis(aim)*base*1.08

func _hold_handlebars() -> void:
	for i in 2:
		var arm := riding_arms[i]
		var elbow := riding_elbows[i]
		var hand := riding_hands[i]
		arm.rotation = Vector3.ZERO
		elbow.rotation = Vector3.ZERO
		var shoulder := arm.global_position
		var goal := bike_grips[i].global_position+van_chassis.global_basis.y*.038
		var reach := goal-shoulder
		var direction := reach.normalized()
		var upper := elbow.position.length()*1.08
		var lower := hand.position.length()*1.08
		var distance := minf(reach.length(),upper+lower-.001)
		var along := (upper*upper-lower*lower+distance*distance)/(2.*distance)
		var pole := van_chassis.global_basis*Vector3(-.6 if i==0 else .6,-1.,0.)
		var out := (pole-direction*pole.dot(direction)).normalized()
		_point_arm(arm,elbow.position,shoulder+direction*along+out*sqrt(maxf(0.,upper*upper-along*along)))
		_point_arm(elbow,hand.position,goal)
		hand.global_basis = van_chassis.global_basis*1.08

func _overhead(yard: Yard) -> void:
	var portrait := size.y>size.x
	var target := Vector3(0,0,8.35)
	var offset := Vector3(-9,33,.01) if portrait else Vector3(.01,33,9)
	var aspect := size.x/maxf(1.,size.y)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(48.,15.4/aspect) if portrait else maxf(18.5,36.4/aspect)
	if yard.civic.has("expansion"):
		# Keep both wall stations clear of the header and arsenal in portrait.
		# The eastern approach and the southern tide also need room off the gate.
		target = Vector3(1.,0.,12.45) if portrait else Vector3(0.,0.,12.2)
		cam.size = maxf(69.,30.6/aspect) if portrait else maxf(31.,51./aspect)
	if night_view.story>=0:
		var t: float = night_view.story
		var shot := mini(3,int(t/4.))
		target = [Vector3(2.75,.8,11.),Vector3(-15.9+smoothstep(4.,7.5,t)*1.5,.9,9.),night_view.towers[0].position+Vector3.UP*.65,Vector3(-12.4,.7,9.)][shot]
		offset = [Vector3(3,6,9),Vector3(-5,3.4,6.6),Vector3(-4,4,7),Vector3(3,5,5)][shot]
		cam.size = maxf(3.3,(4.5)/aspect)*(1. if yard.reduced else 1.06-fmod(t,4.)*.041)
		target.y -= .18
	cam.position = target+offset
	cam.look_at(target,Vector3.UP)
	snap_camera_next = true

func update_yard(yard: Yard,dt: float,selection: int,movement: Vector2) -> void:
	current_interaction_yard = yard
	if not is_setup:
		return
	civic_view.sync(yard,dt)
	old_quay.visible = not (yard.civic.enabled and yard.civic.has("expansion"))
	_sync_ground_drops(yard)
	ticker += dt
	district_effects.sync(cam,ticker,yard.reduced,yard)
	water.set_shader_parameter("tide",0.0 if yard.reduced else ticker)
	island.herbs.wind(0. if yard.reduced or yard.fast_render else ticker)
	var blackout := yard.blackout_left>0.
	var sleeping := yard.phase=="night" and not blackout
	env.background_mode = Environment.BG_SKY if yard.phase=="day" and not yard.indoors else Environment.BG_COLOR
	if bridge_camera>=0 and (yard.phase=="night" or yard.indoors or yard.reduced):
		_clear_bridge_camera()
	freight_view.sync(yard,dt)
	_freight_pan(yard,dt,movement)
	var dreaming := sleeping and night_view.story>=0 and night_view.story<4.
	worker.set_meta("action",yard.robot_action)
	var on_bike := yard.phase=="day" and not yard.indoors and yard.driving and not yard.shovel.occupied and yard.active_machine()==null
	worker.visible = blackout or ((not sleeping or dreaming) and (not yard.driving or on_bike))
	worker.rotation.x = 0.
	worker.rotation.z = 0.
	boot_shadow.visible = not sleeping and not yard.driving
	_update_van(yard,dt)
	_sync_loader(yard)
	_sync_recovery(yard)
	_update_arms_port(yard)
	rows.sync(cam,ticker,yard)
	pump_apron.update(self,yard,dt,movement)
	if not sleeping and night_view.previous_night:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		snap_camera_next = true
	withdraw_fx = maxf(0,withdraw_fx-dt)
	flash = maxf(0,flash-dt)
	worker.position = Vector3(yard.position.x,.03,yard.position.y)
	if yard.indoors and not sleeping:
		worker.position = yard.room_origin()+Vector3(yard.room_position.x,.062,yard.room_position.y)
	elif (cabin and cabin.visible and not dreaming) or (pump_room and pump_room.visible):
		if cabin:
			cabin.hide()
		if pump_room:
			pump_room.spray.emitting = false
			pump_room.hide()
		sun.show()
		env.background_color = Color("#526967")
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	boot_shadow.position = worker.position + Vector3(0,.086,0)
	if not yard.indoors and not yard.driving and not sleeping:
		worker.position.y += yard.jump_height()
		if yard.jump_left>0. and not yard.reduced:
			worker.rotation.x = -.20*sin(PI*yard.jump_left/yard.JUMP_TIME)
	if movement.length_squared() > .001:
		worker.rotation.y = lerp_angle(worker.rotation.y,atan2(movement.x,movement.y),minf(1,dt*19))
	var shifted := last_position.distance_squared_to(yard.position) > .000009
	if yard.indoors:
		shifted = last_room_at.distance_squared_to(yard.room_position)>.00001
		last_room_at = yard.room_position
	var camera_jump := last_position.distance_squared_to(yard.position)>36.0
	last_position = yard.position
	equipped_magnet.visible = yard.magnet_level>0
	_update_robot_instruments(yard)
	for eye in eyes:
		eye.scale.y = .12 if dreaming or (not yard.reduced and fmod(ticker,3.8)>.0 and fmod(ticker,3.8)<.105) else 1.0
	gesture = maxf(0,gesture-dt)
	var carrying := yard.kg()!=0
	var grounded := not (sleeping or blackout or yard.driving or yard.reduced or merchant_scene or yard.jump_left>0.)
	gait.sync(dt,grounded and (shifted or gesture<=0.),shifted,carrying)
	if mover and on_bike and not bike_seated:
		_sit_on_bike()
	elif mover and not on_bike:
		if bike_seated:
			anim = ""
		var travel_pose := ("carry" if shifted else "carry_idle") if carrying else ("walk" if shifted else "idle")
		var action := travel_pose
		if gesture>0.0 and not shifted and not yard.reduced:
			action = gesture_name
		elif shifted:
			gesture = 0.0
		mover.speed_scale = clampf(yard.speed()*.39,1.,1.65) if shifted else 1.
		if action != anim and mover.has_animation(action):
			anim = action
			mover.play(action,.14)
	bike_seated = on_bike
	cargo.visible = not on_bike # On the bike, the load is in the backpack, not in the hands.
	var cargo_hash := hash(yard.bag)
	if last_cargo != cargo_hash:
		last_cargo = cargo_hash
		_sync_cargo(yard)
	if blackout:
		var drain := 1.-yard.blackout_left/Yard.BLACKOUT_SECONDS
		var slump := smoothstep(.33,.86,drain)
		worker.position.y -= .16*slump
		worker.rotation.x = .99*slump
		for eye in eyes:
			eye.visible = drain<.60 and (drain<.28 or int(drain*20.)%2==0)
	else:
		for eye in eyes:
			eye.visible = true
	if dreaming:
		shift_atmosphere.suspend()
		_room_view(yard)
		worker.position = Cabin.ORIGIN+Vector3(-2.18,1.08,.87)
		worker.rotation = Vector3(-PI*.5,0,0)
		var focus_cot := Cabin.ORIGIN+Vector3(-1.75,.85,.05)
		cam.position = focus_cot+Vector3(3,6,4)
		cam.look_at(focus_cot,Vector3.UP)
		cam.size = maxf(3.7,3.8*size.y/size.x)*(1. if yard.reduced else 1.06-night_view.story*.038)
		return
	if yard.indoors and not sleeping:
		shift_atmosphere.suspend()
		ride_pan = 0.
		if yard.in_pump:
			if not pump_room:
				pump_room = PumpRoom.new()
				stage.add_child(pump_room)
				pump_room.build(self)
			pump_room.view(yard,dt)
		else:
			_room_view(yard)
		return
	var wide := size.x>size.y
	# Stable yaw keeps touch steering aligned. Follow actual travel, not stick pressure.
	var lead := Vector2.ZERO if yard.reduced or not shifted else movement.limit_length()*1.08
	var jump := snap_camera_next or cam.position.length_squared()<.1 or camera_jump
	look_ahead = Vector2.ZERO if jump or yard.reduced else look_ahead.lerp(lead,1.-exp(-dt*4.6))
	var deck_pitch := smoothstep(41.65,42.85,-yard.position.y) if yard.barge_state>0 and Shore.barge_lane(yard.position.x) else 0.0
	var focus := Vector3(yard.position.x+look_ahead.x-.45,0,yard.position.y+look_ahead.y-lerpf(2.45,.36,deck_pitch))
	var approach := 1.-smoothstep(1.25,3.8,yard.position.distance_to(Yard.ARMS_PORT))
	if yard.driving or blackout:
		approach = 0.
	focus = focus.lerp(arms_dock.to_global(Vector3(0,.85,.56)),approach)
	var offset := Vector3(2.1,lerpf(12.4,16.0,deck_pitch),11.85).lerp(Vector3(2.6,5.25,8.35),approach)
	island.sync(yard)
	island.construction(self,yard,ticker)
	var fov := (39.0 if wide else 46.0)+look_ahead.length()*2.2
	var riding := yard.phase=="day" and yard.driving and not on_bike
	var target_pan := 1. if riding else 0.
	if riding:
		ride_is_loader = yard.shovel.occupied
	ride_pan = target_pan if yard.reduced or jump or yard.phase=="night" or on_bike else move_toward(ride_pan,target_pan,dt*2.35)
	var pan := smoothstep(0.,1.,ride_pan)
	if pan>0.:
		var low_offset := Vector3(1.7,8.7,9.25)
		var ride_focus := Vector3(yard.position.x,.65,yard.position.y)
		var distance := lerpf(Vector2(offset.x,offset.z).length(),Vector2(low_offset.x,low_offset.z).length(),pan)
		var heading := lerp_angle(atan2(offset.x,offset.z),atan2(low_offset.x,low_offset.z),pan)
		offset = Vector3(sin(heading)*distance,lerpf(offset.y,low_offset.y,pan),cos(heading)*distance)
		focus = focus.lerp(ride_focus,pan)
	fov += pan*3.
	if not blackout:
		# Widen the ordinary field of view, preserving the port shot and other vehicles.
		var span := lerpf(lerpf(TRAVEL_VIEW_SPAN,1.,approach),1.07 if ride_is_loader else 1.,pan)
		fov = rad_to_deg(2.*atan(tan(deg_to_rad(fov)*.5)*span))
	if blackout:
		var lean := smoothstep(0.,.9,Yard.BLACKOUT_SECONDS-yard.blackout_left)
		focus = focus.lerp(worker.position+Vector3.UP*.50,lean)
		offset = offset.lerp(Vector3(2.9,5.6,7.3),lean*.58)
		fov -= 4.*lean
	if bridge_camera>=0:
		# Use the actual gantry position after the build advances this frame.
		# Moving the robot gives the player their ordinary framing back early.
		bridge_following = bridge_following and yard.zone==bridge_camera and yard.construction>0. and not yard.driving and movement.length_squared()<.001
		bridge_blend = move_toward(bridge_blend,1. if bridge_following else 0.,dt*(2.45 if bridge_following else 1.65))
		var blend := smoothstep(0.,1.,bridge_blend)
		var site: Node3D = island.cranes.get(bridge_camera,island.rigs[bridge_camera])
		# Follow the local span, not the builder's lateral wobble. At the
		# substation the span runs east, so locking world X loses the rig.
		var target := site.get_parent_node_3d().to_global(Vector3(0,0,site.position.z))
		focus = focus.lerp(target+Vector3.UP*1.02,blend)
		# Keep the normal walking yaw so the sticks never rotate under the player.
		offset = offset.lerp(Vector3(1.71,7.0,9.65),blend)
		fov = lerpf(fov,45. if wide else 64.,blend)
		if not bridge_following and bridge_blend==0.:
			_clear_bridge_camera()
	# Cut to the remote crossing instead of sweeping sideways across the island.
	var outer: bool = bridge_following and bridge_camera>=2 and yard.construction<=Yard.BUILD_SECONDS*(1.-island.OUTER_START)
	if outer!=showing_outer:
		jump = true
		showing_outer = outer
	if outer:
		var link: Rect2 = Yard.Road.LINKS[bridge_camera+2]
		var center := link.get_center()
		var progress: float = 1.-yard.construction/(Yard.BUILD_SECONDS*(1.-island.OUTER_START))
		focus = Vector3(center.x,0.,center.y+lerpf(1.35,-1.35,progress))
		offset = Vector3(1.65,8.7,9.3) # Preserve walking yaw through the cut.
		fov = 49. if wide else 62.
	if freight_shot>=0:
		var blend := smoothstep(0.,1.,freight_blend)
		focus = focus.lerp(freight_shot_focus+Vector3.UP*.8,blend)
		offset = offset.lerp(Vector3(2.1,10.6,11.85),blend)
		fov = lerpf(fov,47. if wide else 58.,blend)
	var portrait := size.x<680.
	merchant_blend = move_toward(merchant_blend,1. if merchant_scene else 0.,dt*3.2)
	if merchant_blend>0.:
		var head_at: Vector3 = art.head.global_position
		var forward := (Vector3(head_at.x,worker.position.y,head_at.z)-worker.position).normalized()
		var right := forward.cross(Vector3.UP)
		var behind := worker.position-forward*2.3+right*.83+Vector3.UP*2.55
		var stage_focus := head_at+right*(.18 if portrait else 1.85)+Vector3.UP*(.20 if portrait else -.20)
		var blend := 1. if yard.reduced and merchant_scene else smoothstep(0.,1.,merchant_blend)
		worker.rotation.y = lerp_angle(worker.rotation.y,atan2(forward.x,forward.z),minf(1.,dt*12.))
		focus = focus.lerp(stage_focus,blend)
		offset = offset.lerp(behind-stage_focus,blend)
		fov = lerpf(fov,54. if portrait else 44.,blend)
	if pump_apron.cutaway():
		focus = Vector3(-44.33,.24,-6.84)
		offset = Vector3(1.7,9.25,8.05)
		fov = 38. if wide else 64.
	cam.fov = fov
	var follow := 1. if jump or yard.reduced else 1.-exp(-dt*10.)
	cam.position = cam.position.lerp(focus+offset,follow)
	snap_camera_next = false
	cam.look_at(cam.position-offset,Vector3.UP)
	_animate_merchant_scare(dt)
	if sleeping:
		_overhead(yard)
	dispatch_siding.visible = yard.zone==3 and yard.projects["dispatch"]
	if field_layout_revision!=yard.field.layout_revision:
		field_layout_revision = yard.field.layout_revision
		for i in site_visuals.size():
			if is_instance_valid(site_visuals[i]):
				site_visuals[i].get_parent().queue_free()
				site_visuals[i] = null
		sprite_counts.fill(-1)
	var region := Rect2(Vector2.ZERO,Vector2(viewport.size)).grow(310)
	for i in range(site_visuals.size()):
		var at: Vector2 = yard.sites[i]["at"]
		var in_range := not sleeping and yard.position.distance_squared_to(at) < 320
		var holder := site_visuals[i]
		if not in_range:
			if is_instance_valid(holder):
				holder.hide()
			continue
		if not is_instance_valid(holder):
			# Build just outside the picture, well before a pile can enter it.
			if not region.has_point(cam.unproject_position(Vector3(at.x,.25,at.y))):
				continue
			holder = _make_site(i,yard)
		yard.field.sync(i,yard.stock[i])
		var shown := yard.field.masks[i]
		holder.visible = shown>0
		if sprite_counts[i] != shown:
			sprite_counts[i] = shown
			batches.sync(holder,shown)
	_sync_loader_cargo(yard)
	for key: String in stations:
		var badge: Sprite3D = stations[key]
		var at := Shore.DISPATCH if key=="dispatch" else Vector2(badge.position.x,badge.position.z-.42)
		var adjacent := yard.near(at)
		match key:
			"relay": badge.visible = yard.phase=="day" and yard.relay_open()
			"dismantle": badge.visible = yard.phase=="day" and yard.zone>=2 and yard.tool>=2 and not yard.at_dismantle()
			"dispatch": badge.visible = yard.phase=="day" and not yard.at_dispatch()
			"drink": badge.visible = yard.phase=="day" and not yard.near_vending()
			"bed": badge.visible = yard.phase=="day" and yard.energy>0 and not yard.at_bed()
			"press": badge.visible = yard.phase=="day" and yard.kg()>0 and yard.position.distance_to(Yard.SCALE)>.63 and yard.mass_pending==0
			_: badge.visible = yard.phase=="day" and not adjacent
		if key == "relay":
			badge.modulate = Color("#d0b686") if yard.mass_pending > 0 else Color("#bcf1d0")
		if key == "press":
			badge.texture = preload("res://assets/ui/feed.svg")
		badge.modulate.a = 1.0 if yard.position.distance_to(at) < 2.4 else .94
		if key!="bed":
			badge.hide()
		if key=="bed":
			var ready := yard.can_close() and yard.intro_step==Yard.Intro.DONE
			var tint := Color("#f8dda0") if ready else Color.WHITE
			tint.a = badge.modulate.a if ready else .82
			badge.modulate = tint
	rest_light.material_override = _mat("#efc079",true) if yard.can_close() else _mat("#77684e")
	for i in range(crates.size()):
		var done := yard.has_cache(i)
		crate_open[i] = 1. if done and yard.reduced else move_toward(crate_open[i],1. if done else 0.,dt*2.7)
		var opening := smoothstep(0.,1.,crate_open[i])
		crates[i].visible = not done or crate_open[i]<1.
		crates[i].scale = Vector3.ONE*(1.-smoothstep(.72,1.,crate_open[i]))
		crate_glow[i].visible = not done
		lids[i].rotation.x = -1.35*opening
		lids[i].position = Vector3(0,.47+.28*sin(opening*PI*.5),-.39+.39*cos(opening*PI*.5))
		crate_contents[i].visible = not done or opening<.75
		crate_glow[i].scale.x = 1.0 if yard.reduced else 1.0+.20*sin(ticker*3.2+i)
	for i in range(sockets.size()):
		sockets[i].material_override = _mat("#87cfac",true) if yard.salvage & (1 << i) else _mat("#605e53")
	if yard.crane and not yard.reduced:
		magnet.position.y = 2.83+sin(ticker*1.9)*.26
	mooring.visible = yard.crane
	moored_barge.visible = yard.barge_state>0
	barge_spares.visible = yard.barge_state==1
	vendor_body.visible = yard.vending
	var relay_busy := yard.mass_pending > 0 and yard.batch_port == Yard.Port.RELAY
	relay_hatch.rotation.x = -.50 if relay_busy and not yard.reduced else 0.0
	relay_signal.material_override = _mat("#99ddb1",true) if yard.relay_open() and not relay_busy else _mat("#ad7545")
	aim.visible = selection >= 0
	var blocked := yard.prybar_blocked_site() if selection<0 else -1
	prybar_hint.visible = blocked>=0
	if blocked>=0:
		var pile: Vector2 = yard.piece_at(blocked)
		prybar_hint.position = Vector3(pile.x,1.10,pile.y)
	if selection >= 0:
		var at: Vector2 = yard.piece_at(selection)
		aim.position = Vector3(at.x,.09,at.y)
		var progress := yard.work_elapsed/yard.work_duration(selection) if selection==yard.focus_site and not yard.reduced else 1.0
		aim.scale = Vector3.ONE*lerpf(.88,1.12,clampf(progress,0.0,1.0))
	_update_machinery(yard,dt)
	_update_safe(yard,dt)
	_night(yard,dt)
	night_view.update(yard,dt)
	_yard_people(yard,dt,shifted)
	if bike_seated:
		worker.global_transform = van_seat.global_transform.scaled_local(Vector3.ONE*1.08)
		_hold_handlebars()

func _update_robot_instruments(yard: Yard) -> void:
	if last_charge!=yard.energy or charge_capacity!=yard.max_energy():
		last_charge = yard.energy
		charge_capacity = yard.max_energy()
		var amount := clampf(float(yard.energy)/charge_capacity,0,1)
		helmet_charge.visible = amount>0
		helmet_charge.scale.x = maxf(.001,amount)
		helmet_charge.position.x = -.245*(1.0-amount)
		var green := Color("#73f28d")
		var yellow := Color("#ffd55a")
		var red := Color("#ff6048")
		var tint := red.lerp(yellow,amount/.5) if amount<.5 else yellow.lerp(green,(amount-.5)/.5)
		helmet_charge.material_override = _mat(tint.to_html(false),true)
	if last_load!=yard.kg() or load_capacity!=yard.capacity():
		last_load = yard.kg()
		load_capacity = yard.capacity()
		var ratio := clampf(float(last_load)/maxi(1,load_capacity),0,1)
		var count := ceili(ratio*5.0)
		var color := "#ff8056" if ratio>=1.0 else "#ffd17b"
		for i in range(5):
			var material := _mat(color,true) if i<count else _mat("#46514d")
			load_lights[i].material_override = material
			load_side_lights[i].material_override = material

	for i in pack_ribs.size():
		pack_ribs[i].visible = i<yard.pack
	for i in boot_ribs.size():
		boot_ribs[i].visible = i%3<yard.boots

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

func _update_safe(yard: Yard,dt: float) -> void:
	var robbed := yard.phase=="night" and yard.watch.lost>0
	vault_latch.visible = yard.projects.reinforce
	var since: float = yard.watch.time-yard.watch.last_block
	vault_pulse.visible = yard.phase=="night" and since<.42 and not yard.reduced and not yard.fast_render
	if vault_pulse.visible:
		vault_pulse.scale = Vector3.ONE*(.85+since*2.15)
	var light := "#ff7d69" if robbed else ("#ffc75e" if yard.cash_claim>0 else "#a5e5ad")
	vault_signal.material_override = _mat(light,true)
	var capacity := float(maxi(1,yard.vault_capacity()))
	var balance := yard.cash-(yard.watch.lost if robbed else 0)
	var lit := ceili(vault_leds.size()*float(balance)/capacity)
	for i in range(vault_leds.size()):
		vault_leds[i].material_override = _mat("#fa9b7c",true) if robbed else (_mat("#bae6af",true) if i < lit else _mat("#394d44"))

# Bright wash peaks in the 19.25 s surf loop (tools/biome_audio.py).
# The next front rolls in more slowly between the more widely spaced sets.
const SURF_PEAKS := [.49,3.89,6.64,11.07,13.66,17.14,19.74]
func _breaker_phase(seconds: float) -> float:
	var t := fposmod(seconds-SURF_PEAKS[0],19.25)+SURF_PEAKS[0]
	for i in range(1,SURF_PEAKS.size()):
		if t<SURF_PEAKS[i]:
			return inverse_lerp(SURF_PEAKS[i-1],SURF_PEAKS[i],t)
	return 0.

func _night(yard: Yard,dt: float) -> void:
	var active := yard.phase=="night" and yard.blackout_left==0.
	var time := yard.day_progress()
	var biome := Yard.Road.region(yard.position)
	# Dry intervals share the same readable time-of-day lighting.
	if (yard.day+biome)%4==0 or yard.blackout_left>0.:
		biome = -1
	var sheltered_shot := freight_shot>=0 or bridge_camera>=0 or (yard.position.distance_to(Yard.ARMS_PORT)<2. and not active)
	shift_atmosphere.sync(dt,time,active,yard.night_clock/Yard.Raids.LIMIT,biome,cam,yard.reduced,yard.fast_render,sheltered_shot)
	var sunset := 0. if active else smoothstep(.56,.90,time)
	var phase := 0. if yard.reduced else _breaker_phase(ticker)
	var speed := 0.
	var vessel := Vector4.ZERO
	if yard.zone==3:
		var boat := yard.boat
		vessel = Vector4(boat.at.x,boat.at.y,sin(boat.heading),cos(boat.heading))
		if boat.occupied and not yard.reduced and not active:
			speed = smoothstep(.15,4.6,boat.velocity.length())
	water.set_shader_parameter("boat_wake",vessel)
	water.set_shader_parameter("sea_state",Vector4(sunset,shift_atmosphere.cloud_cover,phase,speed))
	if not sheltered_shot:
		var height := sin(PI*time)
		var heading := Vector3(lerpf(-24.,-59.,height),lerpf(-21.,-72.,time),-8.)
		sun.rotation_degrees = sun.rotation_degrees.lerp(Vector3(-48.,-45.,-8.) if active else heading,1.-exp(-dt*3.4))
	if env.background_mode==Environment.BG_SKY:
		_tint_coast_sky()
	lamp.visible = active
	porch.visible = active


func _tint_coast_sky() -> void:
	# Keep the new horizon, but let main's daylight/weather palette tint it.
	# Stepped tint avoids invalidating the sky radiance on every frame.
	var sky_color := env.background_color
	var tint := Color(snappedf(sky_color.r,.04),snappedf(sky_color.g,.04),snappedf(sky_color.b,.04))
	var sky_material := env.sky.sky_material as ProceduralSkyMaterial
	var horizon := Color("#c1d9d4").lerp(tint,.65)
	if sky_material.sky_horizon_color.is_equal_approx(horizon):
		return
	sky_material.sky_horizon_color = horizon
	sky_material.ground_horizon_color = horizon
	sky_material.sky_top_color = Color("#5794bf").lerp(tint,.47)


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
	machine.sync(yard,dt)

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
	var unit: int = Yard.PARTS[last_known_piece][1]
	if yard.reduced:
		scrap_landed.emit(yard.event_value)
		return
	@warning_ignore("integer_division")
	var count := clampi(yard.event_value/unit,1,3)
	var source := Vector3(yard.pickup_origin.x,.18,yard.pickup_origin.y)
	_chips(source,mini(4,count+1))
	for i in range(count):
		var pickup := _part(last_known_piece)
		pickup.name = "PickupFlight"
		economy_fx.add_child(pickup)
		var point: Vector2 = yard.pickup_points[i] if i<yard.pickup_points.size() else yard.pickup_origin
		var launch := Vector3(point.x,.18,point.y)
		pickup.global_position = launch
		pickup.scale = Vector3.ONE*.49
		var tween := create_tween().bind_node(pickup)
		tween.tween_interval(.022*i)
		tween.tween_method(func(t: float):
			var dock := cargo.global_position+Vector3.UP*(.16+.065*i)
			pickup.global_position = launch.lerp(dock, smoothstep(0.0,1.0,t))+Vector3.UP*(sin(t*PI)*(.30+.09*i))
			pickup.rotation = Vector3(t*.76,t*(2.5+.32*i),-t*(.55+.24*i))
			pickup.scale = Vector3.ONE*lerpf(.49,.29,t)
		,0.0,1.0,.29+.021*i)
		tween.tween_callback(func():
			withdraw_fx = .15
			scrap_landed.emit(unit)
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
	if yard.event_value<=0:
		return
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
		art.coin(self,coin)
		var outward := Vector3(.19*(i-2),0,.14+.085*(i%3))
		var goal := vault_body.global_position+Vector3(.13,.62,.48) if port == Yard.Port.MAIN else origin+outward+Vector3(0,.42,0)
		var tween := create_tween().bind_node(coin)
		tween.tween_interval(i*.029)
		tween.tween_method(func(t: float):
			coin.global_position = origin.lerp(goal,t)+Vector3.UP*(sin(t*PI)*(.54+(i%3)*.10))
			coin.rotation = Vector3(.73+t*(4.1+i*.24),t*.7,.12*i)
			coin.scale = Vector3.ONE*(1.0-smoothstep(.74,1.0,t))
		,0.0,1.0,.48)
		tween.tween_callback(coin.queue_free)

func landing_dust(yard: Yard,at: Vector2,force: float) -> void:
	if yard.reduced:
		return
	if landing_cloud==null:
		var edge := Gradient.new()
		edge.offsets = PackedFloat32Array([0.,.50,1.])
		edge.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.65),Color(1,1,1,0)])
		landing_cloud = GradientTexture2D.new()
		landing_cloud.width = 32
		landing_cloud.height = 32
		landing_cloud.gradient = edge
		landing_cloud.fill = GradientTexture2D.FILL_RADIAL
		landing_cloud.fill_from = Vector2(.5,.5)
		landing_cloud.fill_to = Vector2(.5,0.)
	var burst := Node3D.new()
	burst.name = "JumpDust"
	burst.position = Vector3(at.x,yard.raised_level(at)+.15,at.y)
	fx.add_child(burst,true)
	var count := roundi(lerpf(6.,12.,force)) if not yard.fast_render else 5
	var dust_colors := [Color("#e7cca0"),Color("#cdbca3"),Color("#d6c6b8"),Color("#dfc6a9"),Color("#eaeeeb")]
	var tint: Color = dust_colors[clampi(Yard.Road.region(at),0,4)]
	var life := lerpf(.33,.51,force)
	var scatter := create_tween().set_parallel(true)
	for i in count:
		var angle := TAU*float(i)/count + .17*sin(float(i)*2.3)
		var outward := Vector3(cos(angle),0.,sin(angle))
		var mote := Sprite3D.new()
		mote.texture = landing_cloud
		mote.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mote.pixel_size = .029 + .003*(i%3)
		mote.position = outward*(.30+.055*(i%4))
		mote.scale = Vector3(.56,.39,.56)
		mote.modulate = Color(tint,.86)
		burst.add_child(mote)
		var end := mote.position+outward*(lerpf(.43,1.20,force)+.085*(i%3))+Vector3.UP*(.20+.075*(i%4))
		scatter.tween_property(mote,"position",end,life).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		scatter.tween_property(mote,"scale",Vector3(1.02,.68,1.02),life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		scatter.tween_property(mote,"modulate:a",0.,life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	scatter.chain().tween_callback(burst.queue_free)

func event(yard: Yard) -> void:
	match yard.state_event:
		"cleared":
			var wreck := wrecks[yard.event_part]
			if yard.reduced:
				wreck.hide()
			else:
				var target := wreck.position-worker.position
				worker.rotation.y = atan2(target.x,target.z)
				var mallet := Node3D.new()
				worker.add_child(mallet)
				mallet.position = Vector3(.25,.95,.18)
				_box(mallet,Vector3(0,.52,0),Vector3(.085,1.04,.085),IRON)
				_box(mallet,Vector3(0,1.02,0),Vector3(.51,.32,.34),IRON)
				for side in [-1,1]:
					_box(mallet,Vector3(side*.27,1.02,0),Vector3(.08,.35,.37),Yard.Wrecks.COLORS[yard.maul])
				mallet.rotation.x = -.52
				var impact := mallet.create_tween()
				impact.tween_property(mallet,"rotation:x",1.92,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				if yard.event_part==0:
					impact.tween_callback(Yard.Wrecks.break_bay.bind(self,wreck,yard.fast_render))
				else:
					impact.tween_callback(_chips.bind(wreck.position+Vector3.UP*.64,9,true))
				impact.tween_property(mallet,"scale",Vector3.ZERO,.14)
				impact.tween_callback(mallet.queue_free)
				if yard.event_part!=0:
					var fall := wreck.create_tween()
					fall.tween_interval(.17)
					fall.tween_property(wreck,"rotation:x",-.17,.09)
					fall.tween_property(wreck,"scale",Vector3(.96,.01,.95),.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					fall.tween_callback(wreck.hide)
		"picked":
			_take_scrap(yard)
			_gesture("pickup",yard)
		"fed":
			_send_batch(yard.event_part,yard)
			_gesture("drop",yard)
		"sold": _sell_batch(yard.event_part,yard)
	if yard.state_event == "cache_opened" and not yard.reduced:
		var origin := crates[yard.event_part].position+Vector3.UP*.65
		_chips(origin,8,true)
	if yard.state_event in ["salvage","cache_opened"] and yard.event_value>0 and not yard.reduced:
		for i in range(3):
			var chip := _box(fx,worker.position+Vector3(.13*(i-1),.43,0),Vector3(.16,.10,.10),"#e5af62")
			var up := create_tween().set_parallel(true)
			up.tween_property(chip,"position",chip.position+Vector3(.23*(i-1),.93+i*.16,0),.34)
			up.tween_property(chip,"scale",Vector3.ZERO,.42)
			up.chain().tween_callback(chip.queue_free)

func _dog_action(clip: String,yard: Yard,dt: float) -> void:
	if dog_idle_nodes.is_empty():
		for key in ["DogBody","DogHead","DogTail","EarL","EarR","Lids",
				"Front_L","Front_R","Back_L","Back_R","Front_LPad","Front_RPad","Back_LPad","Back_RPad"]:
			var n := dog.find_child(key,true,false) as Node3D
			if n:
				dog_idle_nodes[key] = [n,n.transform]
	if clip!=dog_pose:
		dog_pose = clip
		dog_pose_age = 0.
		if dog_motion:
			dog_motion.stop()
		for value: Array in dog_idle_nodes.values():
			value[0].transform = value[1]
		if dog_motion and dog_motion.has_animation(clip):
			dog_motion.play(clip,.10)
		if clip=="bark" and not yard.muted and not yard.reduced and DisplayServer.get_name()!="headless":
			if not dog_bark:
				dog_bark = AudioStreamPlayer3D.new()
				dog_bark.stream = preload("res://assets/foley/dog_alert.wav")
				dog_bark.volume_db = -25.
				dog_bark.pitch_scale = 1.18
				dog.add_child(dog_bark)
			dog_bark.play()
	dog.set_meta("action",clip)
	dog_pose_age += dt
	var t := dog_pose_age
	var ease := 1. if yard.reduced else smoothstep(0.,.28,t)
	match clip:
		"sniff":
			_dog_sniff(1. if yard.reduced else t,1. if yard.reduced else dog_roam.left)
		"rest":
			_dog_rest(1. if yard.reduced else t,1. if yard.reduced else dog_roam.left)
		"bark":
			var pip := absf(sin(t*12.))*maxf(0.,1.-t*1.35)
			_dog_joint("DogHead",Vector3(-.48*pip,0,.08))
			_dog_joint("DogBody",Vector3(-.12*pip,0,0),Vector3.UP*.045*pip)
		"mark":
			_dog_joint("Back_R",Vector3(-.48*ease,0,-.92*ease))
			_dog_joint("DogBody",Vector3(0,0,.12*ease))
			_dog_joint("DogTail",Vector3(-.25*ease,0,0))

# The toe pads stay level. Solve body pitch from the two hip heights and
# counter-rotate each ankle, rather than pushing the whole dog into the dirt.
func _dog_crouch(front: float,back: float) -> float:
	var pitch := asin((front-back)/(.144+.172))
	var drop := back+.172*sin(pitch)+.04*(1.-cos(pitch))
	_dog_joint("DogBody",Vector3(pitch,0,0),Vector3.DOWN*drop)
	for leg: String in ["Front_L","Front_R","Back_L","Back_R"]:
		var angle := -acos(1.-front/.164) if leg.begins_with("Front") else acos(1.-back/.164)
		_dog_joint(leg,Vector3(angle-pitch,0,0))
		_dog_joint(leg+"Pad",Vector3(-angle,0,0))
	return pitch

func _dog_rest(t: float,left: float) -> void:
	# Listen with one ear before opening the visor. Hind legs stand first,
	# leaving the paws out front in a play bow until the real departure.
	var tucked := smoothstep(0.,.46,t)
	var quiet := tucked*smoothstep(.42,.64,left)
	var wake := tucked*(1.-smoothstep(.27,.59,left))
	var chest := smoothstep(0.,.33,t)*smoothstep(0.,.29,left)
	var hip := smoothstep(.09,.47,t)*smoothstep(.21,.49,left)
	var pitch := _dog_crouch(.087*chest,.098*hip)
	_dog_joint("EarL",Vector3(-.45,0,1.05)*tucked*smoothstep(.61,.79,left))
	_dog_joint("EarR",Vector3(-.42,0,-.98)*tucked*smoothstep(.44,.63,left))
	dog_idle_nodes["Lids"][0].scale.y = 1.-.88*quiet
	_dog_joint("DogHead",Vector3(.42*quiet-.24*wake-pitch,-.18*quiet+.25*wake,-.14*quiet+.13*wake))
	_dog_joint("DogTail",Vector3(-.99*quiet,.74*wake*sin(left*19.),0))

func _dog_sniff(t: float,left: float) -> void:
	var low := smoothstep(0.,.21,t)*smoothstep(0.,.24,left)
	var nose := sin(PI*clampf((t-.15)/.46,0.,1.)*2.)
	var scan := smoothstep(.22,.60,t)*2.-1.
	var pitch := _dog_crouch(.053*low,0.)
	_dog_joint("DogHead",Vector3((.43+.18*nose*nose)*low-pitch,.37*scan*low,.09*scan*low))
	_dog_joint("EarL",Vector3(-.46,0,.57)*low)
	_dog_joint("EarR",Vector3(-.26,0,-.35)*low)
	_dog_joint("DogTail",Vector3(.09,-.54*scan,0)*low)

func _dog_joint(key: String,angles: Vector3,shift := Vector3.ZERO) -> void:
	if not dog_idle_nodes.has(key):
		return
	var rig: Array = dog_idle_nodes[key]
	var base: Transform3D = rig[1]
	rig[0].transform = Transform3D(base.basis*Basis.from_euler(angles),base.origin+shift)

func _yard_people(yard: Yard,dt: float,shifted: bool) -> void:
	if yard.get("dog") == true and not is_instance_valid(dog):
		var model := load("res://assets/worker/yard-dog.glb") as PackedScene
		if model:
			dog = model.instantiate() as Node3D
			stage.add_child(dog)
			art.tuerca(self,dog)
			dog.position = worker.position + Vector3(.8,0,.65)
			dog_motion = dog.find_child("AnimationPlayer",true,false) as AnimationPlayer
			if dog_motion:
				for clip in ["idle","trot"]:
					if dog_motion.has_animation(clip):
						dog_motion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if is_instance_valid(dog):
		var night := yard.phase=="night"
		dog.visible = yard.dog and (night or not (yard.boat.occupied or yard.on_island() or yard.indoors))
		dog.scale = Vector3.ONE*(2.08 if night and night_view.story<0 else 1.48)
		var clip := "idle"
		if night:
			dog_roam.at = Vector2.INF
			var spot := Vector3(yard.watch.dog_at.x,.095,yard.watch.dog_at.y)
			var drift := spot-dog.position
			dog.position = spot
			if drift.length_squared()>.00001:
				dog.rotation.y = lerp_angle(dog.rotation.y,atan2(drift.x,drift.z),minf(1,dt*12))
				clip = "trot"
			if night_view.story>=0:
				dog.rotation.y = .3
			if yard.watch.bite>.57:
				clip = "alert"
				if not yard.reduced:
					dog.position.y += .25*sin((.72-yard.watch.bite)*PI/.15)
		elif dog.visible:
			var before := dog_roam.at
			dog_roam.tick(yard,dt,yard.position)
			dog.position = Vector3(dog_roam.at.x,.04,dog_roam.at.y)
			var travel := dog_roam.at-before if before.is_finite() else Vector2.ZERO
			if travel.length_squared()>.00001:
				dog.rotation.y = lerp_angle(dog.rotation.y,atan2(travel.x,travel.y),minf(1.,dt*8.))
			clip = dog_roam.action
		_dog_action(clip,yard,dt)
	_update_staff(yard,dt)
	var offer: bool = yard.visitor_available()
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
		vera_bubble = bubble
	if vera:
		vera.visible = offer
		vera_bubble.visible = yard.energy>0 and not yard.near(Yard.VISITOR)

func _scrap_helper(second: bool) -> CollectorActing:
	var bot := CollectorActing.new()
	bot.name = "ScrapCollector"
	_box(bot,Vector3(0,.28,0),Vector3(.61,.35,.60),art.STEEL)
	_box(bot,Vector3(0,.32,.30),Vector3(.53,.21,.062),art.GLASS)
	var socket := art.pivot(bot,"carry_socket",Vector3(0,.48,0))
	_box(socket,Vector3.ZERO,Vector3(.72,.07,.67),art.IRON)
	for side in [-1,1]:
		bot.lenses.append(art.light(self,bot,Vector3(side*.11,.32,.34),Vector3(.095,.094,.023)))
		_box(socket,Vector3(side*.33,.076,0),Vector3(.07,.17,.69),art.GOLD)
		_box(socket,Vector3(0,.076,side*.31),Vector3(.65,.17,.07),art.GOLD)
		var wheel := _cyl(bot,Vector3(side*.33,.19,0),.19,.16,art.IRON,10)
		wheel.rotation.z=PI/2
		_cyl(wheel,Vector3(0,-side*.09,0),.10,.04,art.TRIM if second else art.GOLD,8)
		_box(wheel,Vector3(0,-side*.12,0),Vector3(.14,.02,.025),art.IRON)
		wheel.add_to_group("collector_wheels")
		bot.wheels.append(wheel)
	_collector_modules(bot,socket,second)
	return bot

func _collector_modules(bot: Node3D,socket: Node3D,second: bool) -> void:
	var accent: String = art.TRIM if second else art.GOLD
	var shovel := art.pivot(bot,"Scoop",Vector3(0,.13,.32))
	_box(shovel,Vector3(0,-.045,.22),Vector3(.68,.075,.39),art.STEEL).rotation.x = -.15
	_box(shovel,Vector3(0,-.065,.421),Vector3(.70,.048,.095),accent)
	for side in [-1,1]:
		_box(shovel,Vector3(.31*side,.026,.23),Vector3(.065,.14,.31),art.IRON).rotation.x = -.15
		_box(shovel,Vector3(.225*side,.069,.10),Vector3(.10,.096,.27),accent).rotation.x = .33
		for i in 2:
			_box(shovel,Vector3((.08+.14*i)*side,-.066,.47),Vector3(.054,.045,.089),art.IRON)
	shovel.hide()

	for side in [-1,1]:
		var hub := art.pivot(bot,"DriveL" if side<0 else "DriveR",Vector3(side*.397,.20,-.11))
		_box(hub,Vector3.ZERO,Vector3(.116,.17,.27),art.IRON)
		_box(hub,Vector3(side*.070,0,-.025),Vector3(.032,.119,.23),accent)
		var vane := art.pivot(hub,"Vane",Vector3(0,.018,-.13))
		_box(vane,Vector3(0,0,-.046),Vector3(.11,.12,.17),art.STEEL)
		for slat in 2:
			_box(vane,Vector3(side*.065,0,-.022-.048*slat),Vector3(.027,.08,.019),"#74ded0")
		hub.hide()

	var battery := art.pivot(bot,"Cell",Vector3(0,.36,-.37))
	_box(battery,Vector3.ZERO,Vector3(.40,.27,.15),art.IRON)
	_box(battery,Vector3(0,0,-.075),Vector3(.33,.21,.045),accent)
	for side in [-1,1]:
		var bank := art.pivot(battery,"Bank" if side<0 else "Expansion",Vector3(side*.085,0,-.103))
		_box(bank,Vector3.ZERO,Vector3(.14,.134,.027),art.GLASS)
		art.light(self,bank,Vector3(0,0,-.02),Vector3(.09,.038,.023))
	battery.hide()
	var charge: MeshInstance3D = art.light(self,bot,Vector3(0,.68,-.36),Vector3(.128,.051,.056))
	charge.name = "ChargeLamp"
	charge.hide()

	var rack := art.pivot(socket,"RackExtension",Vector3.ZERO)
	_box(rack,Vector3(0,.03,0),Vector3(.91,.065,.75),art.STEEL)
	var top := art.pivot(rack,"TopCage",Vector3.ZERO)
	for side in [-1,1]:
		_box(rack,Vector3(side*.43,.105,0),Vector3(.052,.126,.75),accent)
		_box(top,Vector3(side*.43,.23,0),Vector3(.05,.07,.72),art.IRON)
		for end in [-1,1]:
			_box(top,Vector3(side*.43,.17,end*.32),Vector3(.064,.245,.067),accent)
	rack.hide()

func _show_collector_modules(bot: Node3D,yard: Yard,second: bool) -> void:
	bot.get_node("Scoop").visible = yard.worker_upgrade_level("shovel",second)>0
	var speed := yard.worker_upgrade_level("speed",second)
	for path in ["DriveL","DriveR"]:
		bot.get_node(path).visible = speed>0
		bot.get_node(path+"/Vane").visible = speed>1
	var cell := yard.worker_upgrade_level("battery",second)
	bot.get_node("Cell").visible = cell>0
	bot.get_node("Cell/Expansion").visible = cell>1
	bot.get_node("ChargeLamp").visible = yard.worker_is_charging(second)
	var load_level := yard.worker_upgrade_level("load",second)
	bot.get_node("carry_socket/RackExtension").visible = load_level>0
	bot.get_node("carry_socket/RackExtension/TopCage").visible = load_level>1

func _collector_cargo(rack: Node3D,kind: int,count: int) -> void:
	rack.visible = count>0 and kind>=0 and kind<Yard.PARTS.size()
	if not rack.visible:
		return
	rack.set_meta("part_kind",kind)
	count = mini(count,3)
	for index in count:
		var key := "Part%d_%d" % [kind,index]
		var piece := rack.get_node_or_null(key) as Node3D
		if not piece:
			piece = _part(kind)
			piece.name = key
			piece.set_meta("part_kind",kind)
			piece.set_meta("stack",index)
			rack.add_child(piece)
		piece.scale = Vector3.ONE*(.52 if count==1 else .38)
		piece.position = Vector3(0,.04,0) if count==1 else [Vector3(-.21,.06,-.12),Vector3(.21,.06,-.09),Vector3(0,.08,.19)][index]
		piece.rotation.y = index*1.1
	for piece in rack.get_children():
		piece.visible = piece.get_meta("part_kind")==kind and piece.get_meta("stack")<count

func _update_staff(yard: Yard,dt: float) -> void:
	while staff.size()<yard.workers:
		var hand := _scrap_helper(not staff.is_empty())
		stage.add_child(hand)
		staff.append(hand)
		var load_rack := Node3D.new()
		hand.get_node("carry_socket").add_child(load_rack)
		staff_loads.append(load_rack)
	for i in staff.size():
		var loader := staff[i]
		var second := i==1
		loader.visible = i<yard.workers and yard.phase=="day"
		if not loader.visible:
			loader.previous_count = -1
			continue
		_show_collector_modules(loader,yard,second)
		var waiting := yard.freight_waits_for_space(second)
		var job := yard.freight_source(yard.worker_freight) if waiting else yard.worker_site(second)
		var progress := yard.worker_progress(second)
		var count := yard.worker_load_count(second)
		var load_rack := staff_loads[i]
		var kind: int = yard.sites[job].part if job>=0 and job<yard.sites.size() else -1
		_collector_cargo(load_rack,kind,count)
		var depot := yard.worker_depot(second)
		var pos := Vector3(depot.x+.48*i,.04,depot.y+.42*i)
		var route: PackedVector2Array = yard.worker_paths[i]
		var on_route := job>=0 and not route.is_empty()
		var old_yaw := loader.rotation.y
		if on_route:
			var pose := _freight_pose(route,1.0-absf(2.0*progress-1.0))
			pos = Vector3(pose[0].x,.04,pose[0].y)
			var heading: Vector2 = -pose[1] if yard.worker_returning(second) else pose[1]
			if heading.length_squared()>.0001 and not waiting:
				loader.rotation.y = lerp_angle(loader.rotation.y,atan2(heading.x,heading.y),minf(1,dt*14))
		loader.roll_to(pos,old_yaw,yard.reduced)
		loader.act(on_route and not waiting and progress<1.,progress,yard.collectors[i].pickup_left,count,dt,yard.reduced)

func _freight_pose(route: PackedVector2Array,t: float) -> Array[Vector2]:
	var distance := 0.0
	for i in range(1,route.size()):
		distance += route[i-1].distance_to(route[i])
	var left := distance*t
	for i in range(1,route.size()):
		var step := route[i]-route[i-1]
		if left<=step.length() or i==route.size()-1:
			return [route[i-1]+step.limit_length(left),step]
		left -= step.length()
	return [route[0],Vector2.ZERO]

func ground_direction(screen_direction: Vector2) -> Vector2:
	var right := Vector2(cam.global_transform.basis.x.x,cam.global_transform.basis.x.z).normalized()
	var down := Vector2(cam.global_transform.basis.z.x,cam.global_transform.basis.z.z).normalized()
	return (right*screen_direction.x+down*screen_direction.y).limit_length()
