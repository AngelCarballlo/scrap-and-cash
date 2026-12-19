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
var siding := Yard.Siding.new()
const SidingRoom := preload("res://scripts/siding_room.gd")
var siding_room: SidingRoom
var recovery_models := {}
var salvage_boat := preload("res://scripts/salvage_boat.gd").new()
var loader_cells: Array[Node3D] = []
var loader_gauge: MeshInstance3D
const LOADER_WHEEL_RADIUS := .39
var loader_wheels: Array[Node3D] = []
var hydraulic: Array[Node3D] = []
var last_loader := Vector2.INF
var seat_time := 0.
var loader_root := Node3D.new()
var loader_front := Node3D.new()
var bucket := Node3D.new()
var bucket_load := Node3D.new()
var bucket_marks: Array[MeshInstance3D] = []
var bucket_pieces := {}
var bucket_cargo: Array[int] = []
var drive_van: Node3D
var van_body: MeshInstance3D
var van_broken: Node3D
var van_lights: Node3D
var arms_dock: Node3D
var arms_broken: Node3D
var arms_merchant: Node3D
var loot_root: Node3D
var loot_nodes: Array[Node3D] = []
var night_loot_display := preload("res://scripts/night_loot_display.gd").new()
var van_chassis: Node3D
var van_wheels: Array[Node3D] = []
var van_steering: Array[Node3D] = []
var bike_fork_stays: Array[MeshInstance3D] = []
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
var lids: Array[Node3D] = []
var sockets: Array[MeshInstance3D] = []
var magnet: Node3D
const CacheRewardsView := preload("res://scripts/cache_rewards_view.gd")
const CACHE_OPEN_SECONDS := .81
var crate_latches: Array[Node3D] = []
var crate_platforms: Dictionary = {}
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
var pickup_flights: Dictionary[MeshInstance3D,int] = {}
var last_position := Yard.HOME
var economy_fx: Node3D
var dynamo_shop: Node3D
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
var jump_ring: MeshInstance3D
var jump_ring_ink: StandardMaterial3D
var jump_pressure: MeshInstance3D
var jump_pressure_ink: StandardMaterial3D
var jump_charge_waved := false
var jump_recover := 0.
var jump_recover_time := .20
var jump_impact := 0.
var generation := -1
var capture_anchor := false
var dog: Node3D
const DogRoam := preload("res://scripts/dog_roam.gd")
var dog_roam := DogRoam.new()
var dog_motion: AnimationPlayer
var dog_pose := ""
var dog_pose_age := 0.
var dog_mark_lift := 0.
var dog_idle_nodes: Dictionary = {}
var dog_bark: AudioStreamPlayer3D
var merchant_scene := false
var merchant_scare_time := -1.
var merchant_spanner: Node3D
var merchant_throw_from := Vector3.ZERO
var merchant_blend := 0.
var merchant_cue := -1
var merchant_cue_age := 0.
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
	yard.rescue_legacy_digger()
	stage.add_child(destination)
	_torus(destination,Vector3.ZERO,.21,.26,"#fbd16b")
	destination.get_child(0).material_override = _mat("#ffe177",true)
	destination.hide()
	for i in Yard.Wrecks.CENTERS.size():
		var wreck := Yard.Wrecks.build(self,i)
		wreck.visible = yard.blocked(i)
		wrecks.append(wreck)
		_register_meshes("wreck_%d" % i,wreck)
	for port in [Yard.Port.MAIN,Yard.Port.CRANE]:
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
	for rail: Rect2 in Yard.Wrecks.BAY_RAILS+Yard.Wrecks.STORE_WALLS:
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
		for side in [-1.,1.]:
			_box(crate,Vector3(side*.235,.205,.397),Vector3(.197,.16,.026),"#394e58")
			_box(crate,Vector3(side*.235,.205,.411),Vector3(.147,.026,.022),"#a3a89a")
		var latch := Node3D.new()
		crate.add_child(latch)
		latch.position = Vector3(0,.23,.403)
		_box(latch,Vector3(0,.055,0),Vector3(.24,.19,.091),"#172b37")
		_box(latch,Vector3(0,.054,.052),Vector3(.155,.11,.025),"#718b8a")
		crate_latches.append(latch)
		var hinge := Node3D.new()
		crate.add_child(hinge)
		hinge.position = Vector3(0,.47,-.385)
		lids.append(hinge)
		var lid := _box(hinge,Vector3(0,0,.385),Vector3(1.13,.15,.82),tint)
		_box(lid,Vector3(0,.062,.015),Vector3(.81,.034,.63),"#384d54")
		_box(lid,Vector3(0,.088,.09),Vector3(.38,.022,.16),"#9bafaa")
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
		var pulse := _box(latch,Vector3(0,.054,.072),Vector3(.103,.043,.022),tint)
		pulse.material_override = _mat(tint,true)
		crate_glow.append(pulse)
		var contents := Node3D.new()
		crate.add_child(contents)
		crate_contents.append(contents)
		CacheRewardsView.build(self,contents,i,Shore.CACHE_COLORS[i])
		contents.hide()
		_register_meshes("cache_%d" % i,crate)
		var bay := Yard.Siding.CACHES.find(i)
		crate.visible = not yard.has_cache(i) and (bay<0 or yard.station_open(bay))
		if bay>=0:
			var platform := Node3D.new()
			stage.add_child(platform)
			platform.position = crate.position
			platform.visible = yard.station_open(bay)
			crate_platforms[i] = platform
			CacheRewardsView.build_platform(self,platform)
			crate.position.y += .082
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
	var mesh := batches.part(self,kind)
	var bounds := mesh.get_aabb()
	for point: Vector2 in yard.field.points[i]:
		var pivot := Node3D.new()
		holder.add_child(pivot)
		var rolled := (kind==0 and rng.randf()<.58) or (kind==4 and (i+holder.get_child_count())%4==0)
		var factor := rng.randf_range(.72,.86)
		# Keep crowded, pre-existing slots distinct without changing their centres.
		var span := maxf(bounds.size.x,bounds.size.z)
		for other: Vector2 in yard.field.points[i]:
			if point!=other:
				factor = minf(factor,maxf(.60,point.distance_to(other)/span))
		var yaw := rng.randf()*TAU
		if kind in [6,7,20,23] and holder.get_child_count()%3!=0:
			# Bias exposed rotors towards the open side of the pile, never billboard them.
			yaw = yaw*.36-1.13+(.98 if kind==6 else (-1.05 if kind!=23 else 0.))
		var foot := bounds.position.x if rolled else bounds.position.y
		pivot.position = Vector3(point.x-at.x,.006-foot*factor,point.y-at.y)
		pivot.rotation = Vector3(0,yaw,PI*.5 if rolled else 0.)
		pivot.scale = Vector3.ONE*factor
	batches.instances(holder,"Parts",mesh)
	var shadows := batches.instances(holder,"Contacts",batches.contact)
	shadows.material_override = contact_ink
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return holder

const SEA_WATERLINE := -.58

func _terrain() -> void:
	var sea := _box(stage,Vector3(0,SEA_WATERLINE-.07,-14),Vector3(250,.14,212),IRON)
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
	arms_dock.rotation.y = -.08 # Approach west of the adjacent salvage berth.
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
	preload("res://scripts/cinema_art.gd").waterfront(self,arms_dock,arms_merchant)
	arms_merchant.hide()
	_register_meshes("arms_port",arms_dock)
	merchant_spanner = art.pivot(stage,"MerchantSpanner",Vector3.ZERO)
	_box(merchant_spanner,Vector3(0,-.045,0),Vector3(.090,.44,.066),"#84959d")
	_box(merchant_spanner,Vector3(0,.162,0),Vector3(.19,.084,.085),"#b9c9c7")
	for side: int in [-1,1]:
		_box(merchant_spanner,Vector3(.092*side,.226,0),Vector3(.07,.105,.085),"#b9c9c7").rotation.z = -.26*side
	merchant_spanner.hide()

# Dock-local Z. Furthest joist ends at 2.85, bow strip starts at 1.835.
# Keep 20 cm clear even while rolling, including on skips and reduced motion.
const MOORING_Z := 2.85 + .20 - 1.835

func berth_merchant(distance: float) -> void:
	arms_merchant.position.z = MOORING_Z + maxf(0.,distance)

func _update_arms_port(yard: Yard) -> void:
	arms_broken.visible = yard.arms_port_day==0
	arms_merchant.visible = yard.merchant_state()!="absent"
	art.animate(yard,ticker)
	art.weather(yard)
	if arms_merchant.visible:
		art.react(yard,ticker)
	arms_merchant.set_meta("visor",yard.visor)
	var distance := yard.night_clock if yard.phase=="night" else maxf(0.,2.-yard.visit_time)
	berth_merchant(0. if yard.reduced else distance*2.5)

func _sync_night_loot(yard: Yard) -> void:
	if yard.phase!="day" or yard.indoors or yard.night_loot.is_empty():
		if loot_root:
			loot_root.hide()
		return
	var changed := night_loot_display.refresh(yard,yard.position)
	if not loot_root:
		loot_root = Node3D.new()
		loot_root.name = "NightLoot"
		stage.add_child(loot_root)
	loot_root.show()
	if not changed:
		return
	while loot_nodes.size()<night_loot_display.points.size():
		var node := Node3D.new()
		loot_root.add_child(node)
		_box(node,Vector3(0,.24,0),Vector3(.65,.48,.52),"#36576b")
		_box(node,Vector3(0,.49,0),Vector3(.70,.10,.55),"#d9b76e")
		_box(node,Vector3(0,.31,.28),Vector3(.23,.13,.05),"#85e2d1").material_override = _mat("#85e2d1",true)
		var token := art.pivot(node,"M01",Vector3(0,.62,0))
		art.coin(self,token)
		token.rotation.x = .55
		loot_nodes.append(node)
	for i in loot_nodes.size():
		var active := i<night_loot_display.points.size()
		loot_nodes[i].visible = active
		if active:
			var at := night_loot_display.points[i]
			loot_nodes[i].position = Vector3(at.x,0,at.y)

func cue_merchant(line: int) -> void:
	merchant_cue = line
	merchant_cue_age = 0.

func _animate_merchant_exchange(yard: Yard, dt: float) -> void:
	if not arms_merchant.visible:
		return
	art.arm.rotation.z = 0.
	art.head.rotation.y = 0.
	if not merchant_scene or merchant_cue<0:
		return
	# The captain's expression is not an echo of the player's HUD state.
	var expression := "angry" if merchant_scare_time>=0. else ("happy" if merchant_cue>=3 else "neutral")
	for face in art.faces:
		art.faces[face].visible = face==expression
	if yard.reduced or merchant_scare_time>=0.:
		return
	merchant_cue_age = minf(2.4,merchant_cue_age+minf(dt,.05))
	var t := merchant_cue_age
	var beat := smoothstep(.04,.31,t)*(1.-smoothstep(.59,1.08,t))
	match merchant_cue:
		0:
			# A short check of the dock, then eye contact.
			art.head.rotation.y = -.22*beat
			art.head.rotation.x += .17*beat
			art.arm.rotation.x -= .46*beat
		2:
			# Indicate the coastline before lowering the hand.
			art.arm.rotation.z = .78*beat
			art.arm.rotation.x -= .62*beat
			art.head.rotation.y = .19*beat
		3:
			art.arm.rotation.x -= .94*beat
			art.arm.rotation.z = .15*beat
			art.head.rotation.x -= .16*beat
		4:
			art.head.rotation.x += .22*beat
			art.arm.rotation.x = lerpf(art.arm.rotation.x,-.54,beat)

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
	var windup := smoothstep(.045,.315,t)
	var swing := smoothstep(.315,.44,t)
	var recoil := smoothstep(.44,.55,t)*(1.-smoothstep(.59,.91,t))
	art.head.rotation.x += .17*windup-.13*swing+.04*recoil
	art.head.rotation.y = -.14*windup*(1.-swing)
	art.arm.rotation.z = .17*windup*(1.-swing)
	if t<.70:
		art.arm.rotation.x = lerpf(1.05*windup,-1.80,swing)*(1.-smoothstep(.46,.70,t))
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
	var side := across.cross(Vector3.UP)
	var back := worker.position+across*1.35+side*.25
	# The prop sweeps beside the visor before curving into the foreground.
	# Its release, landing and dodge timings are unchanged.
	var side_arc := smoothstep(0.,.17,flight)*(1.-smoothstep(.24,.54,flight))
	merchant_spanner.global_position = merchant_throw_from.lerp(back+Vector3.UP*.15,flight)+Vector3.UP*(.79*sin(PI*flight))+side*(.54*side_arc)
	merchant_spanner.rotation = Vector3(art.arm.global_rotation.x+flight*TAU*1.35,art.arm.global_rotation.y,0)
	var duck := smoothstep(.52,.67,t)*(1.-smoothstep(.80,1.10,t))
	worker.position.y -= .34*duck
	worker.rotation.x = .76*duck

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
	siding.build(self,yard)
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
	siding.sync(self,yard)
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
		var arm := _box(loader_front,Vector3(side*.42,.61,.52),Vector3(.15,.23,1.),"#d39338")
		_box(arm,Vector3(0,.154,0),Vector3(.094,.094,.89),art.TRIM)
		hydraulic.append(arm)
	_build_bucket()
	_box(loader_root,Vector3(0,1.79,-.38),Vector3(1.08,.12,1.03),art.GOLD)
	_box(loader_root,Vector3(0,1.86,-.38),Vector3(.58,.04,.48),art.STEEL)
	_box(loader_root,Vector3(0,1.89,-.38),Vector3(.94,.05,.35),art.IRON)
	loader_gauge = _box(loader_root,Vector3(0,1.93,-.38),Vector3(.84,.045,.23),art.TRIM)
	for side in [-1,1]:
		art.light(self,loader_root,Vector3(side*.37,1.91,.02),Vector3(.15,.14,.12),art.AMBER)
		_box(loader_root,Vector3(side*.43,1.34,.04),Vector3(.067,.81,.079),art.GOLD)
		_box(loader_root,Vector3(side*.46,1.4,-.37),Vector3(.037,.47,.54),"#6297a7")
		for z in [-.67,.66]:
			var axle := loader_front if z>0 else loader_root
			loader_wheels.append(_loader_wheel(axle,Vector3(side*.65,LOADER_WHEEL_RADIUS,z),side))
	bucket_load.name = "Load"
	bucket.add_child(bucket_load)
	_register_meshes("loader",loader_root)

func _loader_wheel(axle: Node3D,at: Vector3,side: int) -> MeshInstance3D:
	# Rubber, treads and hub share the same axle. Keep one painted mesh per wheel.
	var parts := Node3D.new()
	_cyl(parts,Vector3.ZERO,LOADER_WHEEL_RADIUS,.33,"#242b32",16).rotation.z = PI*.5
	var hub := _cyl(parts,Vector3(side*.174,0,0),.217,.04,art.GOLD,10)
	hub.rotation.z = PI*.5
	_box(hub,Vector3(0,-side*.027,0),Vector3(.32,.026,.076),art.IRON)
	for i in 8:
		var angle := (i+.5)*TAU/8.
		var outside := Vector3.UP.rotated(Vector3.RIGHT,angle)
		var block := _box(parts,outside*.380,Vector3(.29,.018,.072),"#39434d")
		block.rotation.x = angle
	return art.Workyard.batch(self,axle,parts,"TreadLeft" if side<0 else "TreadRight",at)

func _build_bucket() -> void:
	# One wear assembly; only the four lamps, the load and the lift move.
	var plates := Node3D.new()
	_box(plates,Vector3.ZERO,Vector3(1.72,.12,.76),art.STEEL)
	_box(plates,Vector3(0,.22,-.35),Vector3(1.72,.5,.11),art.IRON)
	_box(plates,Vector3(0,.02,.335),Vector3(1.74,.115,.114),"#536575")
	_box(plates,Vector3(0,.48,-.338),Vector3(1.66,.09,.205),art.GLASS)
	for side in [-1,1]:
		_box(plates,Vector3(side*.82,.14,-.01),Vector3(.108,.34,.74),"#ce7320")
		_box(plates,Vector3(side*.82,.321,-.046),Vector3(.123,.165,.75),art.GOLD).rotation.x=.41
		_box(plates,Vector3(side*.82,.358,-.275),Vector3(.106,.238,.226),art.AMBER)
		_cyl(plates,Vector3(side*.879,.225,-.218),.119,.04,art.IRON,12).rotation.z=PI*.5
		_cyl(plates,Vector3(side*.90,.225,-.218),.064,.05,art.TRIM,8).rotation.z=PI*.5
		for i in 2:
			_box(plates,Vector3(side*.876,.155,.078+i*.123),Vector3(.019,.203,.068),art.IRON).rotation.x=.38
		_box(plates,Vector3(side*.665,.477,-.338),Vector3(.211,.108,.217),art.GOLD)
	for i in 7:
		var x := (i-3)*.248
		_box(plates,Vector3(x,.02,.355),Vector3(.172,.122,.15),art.IRON)
		_box(plates,Vector3(x,-.002,.446),Vector3(.13,.08,.13),art.TRIM).rotation.x=.1
	art.Workyard.batch(self,bucket,plates,"CuttingEdge",Vector3.ZERO)
	for i in 4:
		var lamp_at := Vector3((i-1.5)*.258,.537,-.338)
		var mark := _box(bucket,lamp_at,Vector3(.215,.042,.143),art.AMBER)
		mark.name = "LoadCell%d"%i
		mark.material_override = _mat(art.AMBER,true)
		bucket_marks.append(mark)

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
	if machine.occupied and last_loader.is_finite() and not yard.reduced and machine.at!=last_loader:
		# Sideways slip doesn't spin a tire; backing up rolls it in the other direction.
		var travel := (machine.at-last_loader)/LOADER_WHEEL_RADIUS
		var rear_roll := travel.dot(Vector2.from_angle(PI*.5-machine.heading))
		var front_roll := travel.dot(Vector2.from_angle(PI*.5-machine.heading-machine.joint))
		for wheel in loader_wheels:
			wheel.rotate_x(front_roll if wheel.get_parent()==loader_front else rear_roll)
	last_loader=machine.at
	loader_root.rotation.y = machine.heading
	loader_front.rotation.y = machine.joint if machine.occupied else 0.
	var fill := yard._mass(machine.cargo)/float(machine.capacity())
	var dump := 1.-machine.dump_left/machine.DUMP_SECONDS if machine.dump_left>0. and not yard.reduced else 0.
	var lift := smoothstep(0.,.42,dump)*(1.-smoothstep(.72,1.,dump))
	var tip := smoothstep(.33,.61,dump)*(1.-smoothstep(.68,.92,dump))
	fill *= 1.-smoothstep(.5,.71,dump)
	bucket_load.visible = dump<.71
	for i in bucket_marks.size():
		bucket_marks[i].visible = fill>i*.25
	bucket_marks[-1].material_override = _mat("#ff6545" if fill>=1. else art.AMBER,true)
	var curl := 0. if yard.reduced or lift>0. else sin(PI*clampf(machine.pickup_wait/machine.SCOOP_TIME,0.,1.))
	bucket.position = Vector3(0,.16+.35*fill+lift+.12*curl,1.42)
	bucket.rotation.x = tip*1.3-.22*curl
	_align_pistons()
	bucket.set_meta("state",machine.bucket(yard))

func _align_pistons() -> void:
	# The silver piston and lift arm share the backplate pin as it curls.
	var hinge := Vector3(0,.61,.01)
	var pin_at := bucket.transform*Vector3(0,.25,-.395)
	var reach := pin_at-hinge
	var middle := (pin_at+hinge)*.5
	for rod in hydraulic:
		rod.position = Vector3(rod.position.x,middle.y,middle.z)
		rod.rotation.x = -atan2(reach.y,reach.z)
		rod.scale.z = reach.length()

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
	var floor_y := .09+.48*(1.-exp(-floorf(i/10.)*.45))
	piece.rotation = Vector3(.35*sin(i*1.1),fmod(i*2.39,TAU),.25*cos(i*1.7))
	piece.scale = Vector3.ONE*.44
	# Load from the centre out. Account for each part's tilt before seating it.
	var rest := piece.transform*piece.mesh.get_aabb()
	var x: float = [0.,-.28,.28,-.56,.56][i%5]
	piece.position = Vector3(x,floor_y-rest.position.y,.125 if i%10<5 else -.12)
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
				bike_fork_stays.append(_box(fork,Vector3(side*.14,.4,0),Vector3(.05,1.,.05),"#adb3b6"))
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
	_box(handlebars,Vector3(0,.005,0),Vector3(.34,.056,.075),art.STEEL)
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
	if drive_van.visible:
		_update_bike_fork()
	van_broken.visible = not yard.car_repaired
	van_lights.visible = yard.car_repaired
	var mounted := yard.phase=="day" and not yard.indoors and yard.driving and yard.active_machine()==null and not yard.shovel.occupied
	seat_time = minf(.24,seat_time+dt) if mounted else 0.
	var mount := 1. if yard.reduced else smoothstep(0.,.24,seat_time)
	van_seat.position = Vector3(.43*(1.-mount),.29+.24*sin(mount*PI),-.032)
	van_body.material_override = _mat("#ed612b" if yard.car_repaired else "#8a7563")

func _update_bike_fork() -> void:
	# The chassis banks above the grounded wheel; the two stays follow both mounts.
	var crown := van_steering[0].transform.affine_inverse()*van_chassis.transform*handlebars.transform
	for i in bike_fork_stays.size():
		var pin := Vector3((i*2-1)*.14,-.005,0.)
		var tip := crown*Vector3(pin.x,.005,0.)
		var span := tip-pin
		var basis := Basis(Quaternion(Vector3.UP,span.normalized()))
		bike_fork_stays[i].transform = Transform3D(basis.scaled_local(Vector3(1.,span.length(),1.)),(pin+tip)*.5)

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
				var bottom := part.mesh.get_aabb().position.y
				part.position = Vector3(point.x,.01-bottom*.85,point.y)
				part.rotation.y = float((i+j)%11)*.4
				part.scale = Vector3.ONE*.85
				# At the display limit a sixth part would refill the tip under its own lift.
				for flight in pickup_flights:
					if flight.mesh==part.mesh and flight.get_meta("loose_slot",Vector2.INF)==point:
						part.hide()
						flight.tree_exiting.connect(part.show,CONNECT_ONE_SHOT)
						break
				register_interaction_mesh("drop_%d" % i,part)
			var span := .88 if item.count==1 else 1.48
			_contact(pile,Vector3(item.at.x,0,item.at.y),Vector2.ONE*span)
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

# The exact same mesh as the field, with a floor-level attachment point
# for the carry socket, crew tray and inventory portrait pass.
func _part(i: int) -> Node3D:
	var root := Node3D.new()
	var piece := MeshInstance3D.new()
	piece.mesh = batches.part(self,i)
	root.add_child(piece)
	piece.position.y = -piece.mesh.get_aabb().position.y
	return root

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
const BATTERY_BAR_WIDTH := .49
var helmet_charge: Node3D
var helmet_wells: Array[Node3D] = []
var helmet_bars: Array[MeshInstance3D] = []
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
var status_beacon: MeshInstance3D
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
	_box(head,Vector3(0,.494,.024),Vector3(.57,.012,.17),"#101f20")
	# Dínamo spark keeps the same target, whether the cells are full or dark.
	helmet_charge = Node3D.new()
	helmet_charge.name = "HelmetCharge"
	helmet_charge.position = Vector3(0,.508,.024)
	head.add_child(helmet_charge)
	for i in Yard.BATTERY_CAPACITY.size():
		var well := Node3D.new()
		well.name = "BatteryCell%d" % i
		helmet_charge.add_child(well)
		well.position.y = -.003
		_box(well,Vector3.ZERO,Vector3(BATTERY_BAR_WIDTH,.012,.148),"#4b6261")
		var bar := _box(well,Vector3(0,.012,0),Vector3(BATTERY_BAR_WIDTH,.022,.133),"#8cf58a")
		bar.name = "Charge"
		helmet_wells.append(well)
		helmet_bars.append(bar)

	for side: float in [-1,1]:
		var eye := _box(head,Vector3(side*.115,.157,.359),Vector3(.062,.144,.024),dark)
		eye.material_override = _mat("#82ffef",true)
		eyes.append(eye)
		_cyl(head,Vector3(side*.34,.13,-.028),.145,.096,dark).rotation.z = PI*.5
		_cyl(head,Vector3(side*.39,.13,-.028),.096,.036,"#ffc24b").rotation.z = PI*.5
	_box(head,Vector3(-.292,.477,-.14),Vector3(.024,.26,.024),dark).rotation.z = .14
	status_beacon = _cyl(head,Vector3(-.31,.61,-.14),.043,.065,dark)
	status_beacon.material_override = _mat("#7bffed",true)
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
		target = [Vector3(2.75,.8,11.),Vector3(-15.9+smoothstep(4.,7.5,t)*1.5,.9,9.),vault_body.position+Vector3.UP*.65,Vector3(-12.4,.7,9.)][shot]
		offset = [Vector3(3,6,9),Vector3(-5,3.4,6.6),Vector3(-4,4,7),Vector3(3,5,5)][shot]
		cam.size = maxf(3.3,(4.5)/aspect)*(1. if yard.reduced else 1.06-fmod(t,4.)*.041)
		target.y -= .18
	cam.position = target+offset
	cam.look_at(target,Vector3.UP)
	snap_camera_next = true

func update_yard(yard: Yard,dt: float,selection: int,movement: Vector2,charge := 0.) -> void:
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
	var on_bike := not sleeping and not yard.indoors and yard.driving and not yard.shovel.occupied and yard.active_machine()==null
	worker.visible = (not sleeping or dreaming) and (not yard.driving or on_bike)
	worker.rotation.x = 0.
	worker.rotation.z = 0.
	boot_shadow.visible = not sleeping and not yard.driving
	_update_van(yard,dt)
	_sync_loader(yard)
	siding.show_result(self,yard,dt,movement)
	_sync_recovery(yard)
	_update_arms_port(yard)
	_sync_night_loot(yard)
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
	elif (cabin and cabin.visible and not dreaming) or (pump_room and pump_room.visible) or (siding_room and siding_room.visible):
		if siding_room:
			siding_room.hide()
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
	if dynamo_shop:
		dynamo_shop.sync(self,yard,dt)
	for eye in eyes:
		eye.scale.y = .12 if dreaming or (not yard.reduced and fmod(ticker,3.8)>.0 and fmod(ticker,3.8)<.105) else 1.0
	gesture = maxf(0,gesture-dt)
	var carrying := yard.kg()!=0
	var grounded := not (sleeping or blackout or yard.driving or yard.reduced or merchant_scene or yard.jump_left>0.)
	gait.sync(dt,grounded and (shifted or gesture<=0.),shifted,carrying)
	var jump_ground := not (sleeping or blackout or yard.driving or merchant_scene or yard.jump_left>0. or yard.indoors or yard.on_island())
	_jump_art(yard,dt,charge if jump_ground else 0.,jump_ground,shifted and movement.length_squared()>.001)
	if mover and on_bike and not bike_seated:
		_sit_on_bike()
	elif mover and not on_bike and blackout and worker.visible:
		if anim!="shutdown":
			anim = "shutdown"
			mover.play("idle")
			mover.seek(0.,true)
			mover.pause()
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
	if not pickup_flights.is_empty() and (yard.reduced or yard.indoors or yard.phase!="day" or merchant_scene or bridge_camera>=0 or freight_shot>=0):
		settle_pickups()
	var cargo_hash := hash(yard.bag)
	if last_cargo != cargo_hash:
		last_cargo = cargo_hash
		_sync_cargo(yard)
	_shutdown_pose(yard,blackout,on_bike)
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
		if yard.in_siding:
			if not siding_room:
				siding_room = SidingRoom.new()
				stage.add_child(siding_room)
				siding_room.build(self)
			siding_room.view(yard,dt)
		elif yard.in_pump:
			if not pump_room:
				pump_room = PumpRoom.new()
				stage.add_child(pump_room)
				pump_room.build(self)
			pump_room.view(yard,dt)
		else:
			_room_view(yard)
			var dusk := 1. if blackout else shift_atmosphere.nightfall(yard.day_progress())
			env.ambient_light_color = env.ambient_light_color.lerp(Color("#899dcc"),dusk)
			env.ambient_light_energy = lerpf(env.ambient_light_energy,.31,dusk)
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
	# Preserve the ordinary field of view on the first frame of the shutdown.
	var span := lerpf(lerpf(TRAVEL_VIEW_SPAN,1.,approach),1.07 if ride_is_loader else 1.,pan)
	fov = rad_to_deg(2.*atan(tan(deg_to_rad(fov)*.5)*span))
	if blackout and worker.visible:
		var lean := smoothstep(.15,1.30,Yard.BLACKOUT_SECONDS-yard.blackout_left)
		focus = focus.lerp(worker.position+Vector3.UP*.52,lean*.86)
		offset = offset.lerp(Vector3(2.9,5.6,7.3),lean*.44)
		fov -= 3.*lean
	if bridge_camera>=0:
		# Use the actual gantry position after the build advances this frame.
		# Moving the robot gives the player their ordinary framing back early.
		bridge_following = bridge_following and yard.zone==bridge_camera and yard.construction>0. and not yard.driving and movement.length_squared()<.001
		bridge_blend = move_toward(bridge_blend,1. if bridge_following else 0.,dt*(2.45 if bridge_following else 1.65))
		var blend := smoothstep(0.,1.,bridge_blend)
		var site: Node3D = island.cranes.get(bridge_camera,island.rigs[bridge_camera])
		var target := site.get_parent_node_3d().to_global(Vector3(0,0,site.position.z))
		var work_focus := target+Vector3.UP*1.02
		if bridge_camera==1:
			var gate := gate_zones[1] as Node3D
			var gantry_frame := gate.get_parent_node_3d()
			work_focus = gantry_frame.to_global(Vector3(0,1.32+gate.position.y*.66,site.position.z*.57))
		focus = focus.lerp(work_focus,blend)
		# Keep the normal walking yaw so the sticks never rotate under the player.
		offset = offset.lerp(Vector3(1.71,7.0,9.65),blend)
		fov = lerpf(fov,45. if wide else 64.,blend)
		if not bridge_following and bridge_blend==0.:
			_clear_bridge_camera()
	# Cut to the remote crossing as the first tread emerges. Until then
	# stay with the finished near span; its construction timing is unchanged.
	var outer: bool = bridge_following and bridge_camera>=2 and island.outer_tread_emerged(bridge_camera-2,SEA_WATERLINE)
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
	var portrait := size.x<=size.y
	_animate_merchant_exchange(yard,dt)
	merchant_blend = move_toward(merchant_blend,1. if merchant_scene else 0.,dt*3.2)
	if merchant_blend>0.:
		var head_at: Vector3 = art.head.global_position
		var forward := (Vector3(head_at.x,worker.position.y,head_at.z)-worker.position).normalized()
		var right := forward.cross(Vector3.UP)
		var behind := worker.position-forward*2.2+right*.89+Vector3.UP*2.42
		# Compose the face in the open part of the frame: left of the
		# panel on wide screens, above the subtitle strip on portrait.
		var anchor := Vector2(.53,.37) if portrait else Vector2(.37,.43)
		var merchant_fov := 42. if portrait else 36.
		var gaze := (head_at-behind).normalized()
		var lateral := gaze.cross(Vector3.UP).normalized()
		var up := lateral.cross(gaze)
		var field := behind.distance_to(head_at)*tan(deg_to_rad(merchant_fov*.5))
		var stage_focus := head_at-lateral*((anchor.x*2.-1.)*field*size.x/maxf(1.,size.y))+up*((anchor.y*2.-1.)*field)
		var blend := 1. if yard.reduced and merchant_scene else smoothstep(0.,1.,merchant_blend)
		worker.rotation.y = lerp_angle(worker.rotation.y,atan2(forward.x,forward.z),minf(1.,dt*12.))
		focus = focus.lerp(stage_focus,blend)
		offset = offset.lerp(behind-stage_focus,blend)
		fov = lerpf(fov,merchant_fov,blend)
	if siding.reveal>=0:
		var target: Vector2 = Shore.CACHES[Yard.Siding.CACHES[siding.reveal]][0]
		var blend: float = siding.camera_blend()
		focus = focus.lerp(Vector3(target.x,.54,target.y),blend)
		offset = offset.lerp(Vector3(1.38,5.65,5.27),blend)
		fov = lerpf(fov,38. if wide else 52.,blend)
	elif not (yard.indoors or yard.driving or yard.reduced or blackout or sleeping or merchant_scene or bridge_camera>=0 or freight_shot>=0 or pump_apron.cutaway()) and movement.is_zero_approx():
		for i in crate_open.size():
			var t := crate_open[i]
			if not yard.has_cache(i) or t>=1. or yard.position.distance_to(Shore.CACHES[i][0])>2.:
				continue
			var blend := smoothstep(.03,.26,t)*(1.-smoothstep(.6,.99,t))
			# A brief nudge during this voluntary tap, not an input lock.
			focus = focus.lerp(crates[i].position+Vector3.UP*.68,.26*blend)
			offset *= 1.-.21*blend
			break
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
			"dispatch": badge.visible = yard.phase=="day" and not yard.at_dispatch()
			"drink": badge.visible = yard.phase=="day" and not yard.near_vending()
			"bed": badge.visible = yard.phase=="day" and yard.energy>0 and not yard.at_bed()
			"press": badge.visible = yard.phase=="day" and yard.kg()>0 and yard.position.distance_to(Yard.SCALE)>.63 and yard.mass_pending==0
			_: badge.visible = yard.phase=="day" and not adjacent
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
		var bay := Yard.Siding.CACHES.find(i)
		var available: bool = bay<0 or siding.cache_ready_for_view(bay,yard)
		if bay>=0:
			var platform: Node3D = crate_platforms[i]
			var at: Vector2 = Shore.CACHES[i][0]
			platform.visible = available
			platform.position.y = .025+yard.raised_level(at)+siding.cache_elevation(bay)
			crates[i].position.y = platform.position.y+.082
		var old := crate_open[i]
		var stopped := yard.reduced or yard.phase!="day" or yard.indoors
		crate_open[i] = 1. if done and stopped else move_toward(old,1. if done else 0.,dt/CACHE_OPEN_SECONDS)
		var t := crate_open[i]
		crates[i].visible = (not done and available) or (done and t<1.)
		crates[i].scale = Vector3.ONE*(1.-smoothstep(.77,1.,t))
		var latch := smoothstep(0.,.20,t)
		crate_latches[i].rotation.x = .83*latch
		lids[i].rotation.x = -1.81*smoothstep(.13,.46,t)+.11*smoothstep(.46,.59,t)
		var lift := smoothstep(.23,.52,t)
		var prize := crate_contents[i]
		prize.visible = done and t>.23 and t<.93
		if prize.visible:
			# Lift the installed part above the foreground robot's visor.
			# Keep the camera and controls unchanged, even at the narrowest view.
			prize.position = Vector3(0,lerpf(.28,1.81,lift),lerpf(0.,-.10,lift))
			prize.rotation.y = lerpf(-.23,.27,lift)
			prize.scale = Vector3.ONE*lerpf(.68,1.33,lift)*(1.-smoothstep(.74,.93,t))
		if done and not stopped and old<.46 and t>=.46 and t<1.:
			_cache_sparks(crates[i],Shore.CACHE_COLORS[i],yard.fast_render)
		crate_glow[i].visible = not done and available
	for i in range(sockets.size()):
		sockets[i].material_override = _mat("#87cfac",true) if yard.salvage & (1 << i) else _mat("#605e53")
	if yard.crane and not yard.reduced:
		magnet.position.y = 2.83+sin(ticker*1.9)*.26
	mooring.visible = yard.crane
	moored_barge.visible = yard.barge_state>0
	barge_spares.visible = yard.barge_state==1
	vendor_body.visible = yard.vending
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

func _shutdown_pose(yard: Yard,blackout: bool,on_bike: bool) -> void:
	var warning := yard.phase=="day" and yard.day_progress()>=21./24.
	var drain := 1.-yard.blackout_left/Yard.BLACKOUT_SECONDS if blackout else 0.
	var dim := smoothstep(.26,.65,drain)
	var eye_tint := "#82ffef"
	var beacon_tint := "#7bffed"
	if warning or blackout:
		eye_tint = "#ffc26b" if dim<.37 else "#ad6737"
		beacon_tint = "#ffd281" if dim<.67 else "#543a33"
	var lit := not blackout or dim<.89
	status_beacon.material_override = _mat(beacon_tint,lit)
	for eye in eyes:
		eye.material_override = _mat(eye_tint,lit)
		eye.visible = lit
		if blackout:
			eye.scale.y = maxf(.10,1.-dim)
	if blackout and dim>=.74:
		var unpowered := _mat("#46514d")
		for i in load_lights.size():
			load_lights[i].material_override = unpowered
			load_side_lights[i].material_override = unpowered
		# This is only an unpowered display; keep the real load for dawn.
		last_load = -1
	if not blackout or not worker.visible:
		return
	if on_bike:
		# Keep the real rider anchored to the seat and hands to the handlebars.
		gait.head.rotation.x = lerpf(deg_to_rad(-12.),.48,smoothstep(.22,.80,drain))
	else:
		gait.shutdown(drain)

func _update_robot_instruments(yard: Yard) -> void:
	if last_charge!=yard.energy or charge_capacity!=yard.max_energy():
		last_charge = yard.energy
		charge_capacity = yard.max_energy()
		var amount := clampf(float(yard.energy)/charge_capacity,0,1)
		var count := yard.battery_tier+1
		var gap := .042
		var panel := BATTERY_BAR_WIDTH if count==1 else .54
		var width := (panel-gap*(count-1))/count
		var green := Color("#73f28d")
		var yellow := Color("#ffd55a")
		var red := Color("#ff6048")
		var tint := red.lerp(yellow,amount/.5) if amount<.5 else yellow.lerp(green,(amount-.5)/.5)
		var lit := _mat(tint.to_html(false),true)
		for i in helmet_wells.size():
			var well := helmet_wells[i]
			well.visible = i<count
			if not well.visible:
				continue
			well.position.x = -.5*panel+.5*width+i*(width+gap)
			well.scale.x = width/BATTERY_BAR_WIDTH
			var fraction := clampf(amount*count-i,0.,1.)
			var bar := helmet_bars[i]
			bar.visible = fraction>0.
			bar.scale.x = maxf(.001,fraction)
			bar.position.x = -.5*BATTERY_BAR_WIDTH*(1.-fraction)
			bar.material_override = lit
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
	# Stock, weight and save already changed. Only defer the model in the hands.
	var settled := yard.bag.duplicate()
	for pickup in pickup_flights.keys():
		var part := pickup_flights[pickup]
		if settled[part]>0:
			settled[part] -= 1
		else:
			# Already dropped, sold or stored before the arc could finish.
			_land_scrap(pickup)
	var slot := 0
	for kind in range(settled.size()):
		for i in range(settled[kind]):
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
	var night_lighting := yard.phase=="night"
	var time := yard.day_progress()
	var twilight := 1. if night_lighting else shift_atmosphere.nightfall(time)
	var biome := Yard.Road.region(yard.position)
	# Dry intervals share the same readable time-of-day lighting.
	if (yard.day+biome)%4==0 or yard.blackout_left>0.:
		biome = -1
	var sheltered_shot := twilight==0. and (freight_shot>=0 or bridge_camera>=0 or yard.position.distance_to(Yard.ARMS_PORT)<2.)
	shift_atmosphere.sync(dt,time,night_lighting,yard.night_clock/Yard.Raids.LIMIT,biome,cam,yard.reduced,yard.fast_render,sheltered_shot)
	var sunset := smoothstep(.56,.90,time)*(1.-twilight)
	var phase := 0. if yard.reduced else _breaker_phase(ticker)
	var speed := 0.
	var vessel := Vector4.ZERO
	if yard.zone==3:
		var boat := yard.boat
		vessel = Vector4(boat.at.x,boat.at.y,sin(boat.heading),cos(boat.heading))
		if boat.occupied and not yard.reduced and not night_lighting:
			speed = smoothstep(.15,4.6,boat.velocity.length())
	water.set_shader_parameter("boat_wake",vessel)
	water.set_shader_parameter("sea_state",Vector4(sunset,shift_atmosphere.cloud_cover,phase,speed))
	if not sheltered_shot:
		var height := sin(PI*time)
		var heading := Vector3(lerpf(-24.,-59.,height),lerpf(-21.,-72.,time),-8.)
		sun.rotation_degrees = sun.rotation_degrees.lerp(heading.lerp(Vector3(-48.,-45.,-8.),twilight),1.-exp(-dt*3.4))
	if env.background_mode==Environment.BG_SKY:
		_tint_coast_sky(twilight)
	lamp.visible = twilight>=.62
	porch.visible = twilight>=.62


func _tint_coast_sky(twilight: float) -> void:
	# Keep the new horizon, but let main's daylight/weather palette tint it.
	# Stepped tint avoids invalidating the sky radiance on every frame.
	var sky_color := env.background_color
	var tint := Color(snappedf(sky_color.r,.04),snappedf(sky_color.g,.04),snappedf(sky_color.b,.04))
	var sky_material := env.sky.sky_material as ProceduralSkyMaterial
	var nightward := snappedf(twilight,.05)
	var horizon := Color("#c1d9d4").lerp(tint,lerpf(.65,1.,nightward))
	if sky_material.sky_horizon_color.is_equal_approx(horizon):
		return
	sky_material.sky_horizon_color = horizon
	sky_material.ground_horizon_color = horizon
	sky_material.sky_top_color = Color("#5794bf").lerp(tint,lerpf(.47,1.,nightward))


func _intake(port: int) -> Vector3:
	match port:
		Yard.Port.CRANE: return Vector3(Shore.CRANE.x+.55,.35,Shore.CRANE.y)
		_: return machine.to_global(Vector3(0,.39,1.30))

func _throat(port: int) -> Vector3:
	match port:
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

func _cache_sparks(parent: Node3D,tint: String,low_cost: bool) -> void:
	var origin := Vector3.UP*.83
	for i in (4 if low_cost else 8):
		var angle := .43+i*2.39996
		var dir := Vector3(cos(angle),0.,sin(angle))
		var color := tint if i%3 else "#f4e8b5"
		var fleck := _box(parent,origin+dir*.19,Vector3(.026,.087,.027),color)
		fleck.material_override = _mat(color,true)
		fleck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fleck.rotation.z = -.42+cos(angle)*.68
		var burst := create_tween().bind_node(fleck)
		burst.tween_method(func(t: float):
			fleck.position = origin+dir*lerpf(.19,.72,t)+Vector3.UP*(sin(PI*t)*(.16+.053*(i%4)))
			fleck.scale = Vector3.ONE*(1.-smoothstep(.44,1.,t))
		,0.,1.,.32)
		burst.tween_callback(fleck.queue_free)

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

func _pickup_pose(yard: Yard,i: int,pickup: MeshInstance3D) -> Transform3D:
	var mesh := pickup.mesh
	var point := yard.pickup_origin
	if i<yard.pickup_points.size():
		point = yard.pickup_points[i]
		var site := yard.focus_site
		if site>=0 and is_instance_valid(site_visuals[site]):
			var slot := yard.field.points[site].find(point)
			if slot>=0:
				return (site_visuals[site].get_child(slot) as Node3D).global_transform
	else:
		# Tap events fire before the loose stacks are rebuilt for this frame.
		for pile in drop_nodes:
			for piece: MeshInstance3D in pile.get_children():
				if piece.mesh!=mesh or not Vector2(piece.position.x,piece.position.z).is_equal_approx(point):
					continue
				var top := piece
				while not top.visible and top.get_index()>0:
					top = pile.get_child(top.get_index()-1)
				pickup.set_meta("loose_slot",Vector2(top.position.x,top.position.z))
				top.hide()
				return top.global_transform
	# Off-camera or not yet drawn.
	return Transform3D(Basis.IDENTITY*.8,Vector3(point.x,.006-.8*mesh.get_aabb().position.y,point.y))

# Do not let a lift follow the carrier across a camera cut.
func settle_pickups() -> void:
	for piece in pickup_flights.keys():
		_land_scrap(piece)

func _land_scrap(piece: MeshInstance3D) -> void:
	if not pickup_flights.has(piece):
		return
	var part := pickup_flights[piece]
	pickup_flights.erase(piece)
	economy_fx.remove_child(piece)
	piece.queue_free()
	last_cargo = -1
	withdraw_fx = .15
	scrap_landed.emit(Yard.PARTS[part][1])

func _take_scrap(yard: Yard) -> void:
	last_known_piece = yard.event_part
	if yard.reduced:
		scrap_landed.emit(yard.event_value)
		return
	var unit: int = Yard.PARTS[last_known_piece][1]
	@warning_ignore("integer_division")
	var count := yard.event_value/unit
	last_cargo = -1 # Picking and unloading can cancel out in one frame.
	for i in count:
		var pickup := MeshInstance3D.new()
		pickup.name = "PickupFlight"
		pickup.mesh = batches.part(self,last_known_piece)
		pickup_flights[pickup] = last_known_piece
		economy_fx.add_child(pickup)
		var launch := _pickup_pose(yard,i,pickup)
		pickup.global_transform = launch
		var size_ := launch.basis.get_scale().x
		var spin := 1. if i%2==0 else -1.
		# A single flash on the leading piece, never a second spray of fake scrap.
		var glint: Sprite3D
		if i==0 and not yard.fast_render:
			glint = Sprite3D.new()
			glint.texture = preload("res://assets/ui/pickup_glint.svg")
			glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			glint.hide()
			pickup.add_child(glint)
		var tween := pickup.create_tween()
		tween.tween_interval(.022*i)
		tween.tween_method(func(t: float):
			var pull := smoothstep(.06,1.,t)
			var lift := sin(t*PI)
			var dock := load_side_lights[2].global_position if bike_seated else cargo.global_position+Vector3.UP*(.09+.045*i)
			var at := launch.origin.lerp(dock,pull)+Vector3.UP*(lift*(.39+.075*i))
			at += cam.global_basis.x*(spin*.085*lift)
			var turn := launch.basis.rotated(Vector3.UP,spin*1.85*pull).rotated(Vector3.RIGHT,.74*lift)
			var scale_ := lerpf(size_,.15 if bike_seated else .35,pull)
			pickup.global_transform = Transform3D(turn*(scale_/size_),at)
			if glint:
				glint.visible = t>.14 and t<.65
				glint.global_position = at+cam.global_basis*Vector3(.14,.21,.22)
				glint.pixel_size = .008*maxf(0.,sin((t-.14)*PI/.51))
		,0.0,1.0,.29+.021*i)
		tween.tween_callback(_land_scrap.bind(pickup))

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

func _jump_art(yard: Yard,dt: float,charge: float,on_ground: bool,stepping: bool) -> void:
	# Keep the ordinary foot targets from the first step through the end of landing recovery.
	gait.jump_stride = on_ground and jump_recover>0. and (gait.jump_stride or stepping)
	if charge<=0.:
		if jump_ring and jump_ring.visible:
			stop_jump_charge()
		if jump_recover<=0. and gait.jump_bend<=0.:
			return
	var tier := clampi(yard.jump_boots,1,3)
	var progress := clampf(charge/yard.jump_charge_cap(),0.,1.)
	var preload_pose := smoothstep(.08,1.,progress)
	var heel := jump_impact*smoothstep(0.,1.,jump_recover/jump_recover_time)
	jump_recover = maxf(0.,jump_recover-dt)
	var bend := maxf((.18+.055*(tier-1))*preload_pose,heel)
	if yard.reduced:
		bend = maxf(.105*smoothstep(.08,.33,progress),.45*heel)
	gait.jump_bend = move_toward(gait.jump_bend,bend,dt*2.35) if on_ground else 0.
	gait.jump_tremor = .017*sin(ticker*46.)*smoothstep(.72,1.,progress)*(tier-1)*.5 if not yard.reduced else 0.
	if charge<=0.:
		return
	if not jump_ring:
		var ring := TorusMesh.new()
		ring.inner_radius = .91
		ring.outer_radius = 1.
		ring.rings = 32
		ring.ring_segments = 6
		jump_ring = MeshInstance3D.new()
		jump_ring.name = "JumpChargeRing"
		jump_ring.mesh = ring
		jump_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jump_ring_ink = StandardMaterial3D.new()
		jump_ring_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		jump_ring_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		jump_ring.material_override = jump_ring_ink
		stage.add_child(jump_ring)
	jump_ring.visible = progress>.10
	jump_ring.position = Vector3(yard.position.x,yard.raised_level(yard.position)+.061,yard.position.y)
	var radius := .52+.13*(tier-1)+(0. if yard.reduced else .36*progress)
	jump_ring.scale = Vector3(radius,.08,radius)
	jump_ring_ink.albedo_color = Color(.71,.95,.80,lerpf(.18,.79,progress))
	var pressure := smoothstep(Yard.JUMP_CHARGE_BASE-.055,yard.jump_charge_cap(),charge) if tier>1 and not yard.reduced else 0.
	if pressure>0.:
		if not jump_pressure:
			jump_pressure = _jump_pressure_mesh()
			jump_pressure_ink = jump_ring_ink.duplicate()
			jump_pressure.material_override = jump_pressure_ink
			stage.add_child(jump_pressure)
		jump_pressure.show()
		jump_pressure.position = jump_ring.position+Vector3.UP*.016
		var reach := radius*(1.07+.22*pressure+.08*(tier-2))
		jump_pressure.scale = Vector3(reach,1.,reach)
		jump_pressure_ink.albedo_color = Color(.81,.98,.90,pressure*(.56+.22*(tier-2)))
	elif jump_pressure:
		jump_pressure.hide()
	if tier>1 and not yard.reduced and not jump_charge_waved and charge>=Yard.JUMP_CHARGE_BASE:
		jump_charge_waved = true
		_jump_puff(yard,yard.position,.18+.14*(tier-2),tier,"JumpChargeDust",true)

func _jump_pressure_mesh() -> MeshInstance3D:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arc in 4:
		var start := TAU*arc/4.+.09
		for i in 6:
			var a := start+.67*i/6.
			var b := start+.67*(i+1)/6.
			var from := Vector3(cos(a),0.,sin(a))
			var to := Vector3(cos(b),0.,sin(b))
			var r0 := 1.-.085*sin(PI*i/6.)
			var r1 := 1.-.085*sin(PI*(i+1)/6.)
			for v in [from, to, from*r0, to, to*r1, from*r0]:
				strip.add_vertex(v)
	var mesh := MeshInstance3D.new()
	mesh.name = "JumpChargePressure"
	mesh.mesh = strip.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func stop_jump_charge() -> void:
	jump_charge_waved = false
	if jump_ring:
		jump_ring.hide()
	if jump_pressure:
		jump_pressure.hide()

func landing_dust(yard: Yard,at: Vector2,force: float) -> void:
	var tier := clampi(yard.jump_boots,1,3)
	jump_recover_time = .19+.034*(tier-1)
	jump_recover = jump_recover_time
	jump_impact = .10+.054*force+.039*(tier-1)
	if not yard.reduced:
		_jump_puff(yard,at,force,tier,"JumpDust",false)

func _jump_puff(yard: Yard,at: Vector2,force: float,tier: int,effect_name: String,charging: bool) -> void:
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
	burst.name = effect_name
	burst.position = Vector3(at.x,yard.raised_level(at)+.15,at.y)
	fx.add_child(burst,true)
	var count := (3+tier if charging else roundi(lerpf(6.,10.,force))+tier-1) if not yard.fast_render else (3 if charging else 5)
	var tier_radius := (tier-1)*(.13 if charging else .23)
	var tier_size := 1.+(tier-1)*(.09 if charging else .15)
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
		mote.pixel_size = (.030+.003*(i%3))*tier_size
		mote.position = outward*(.30+.055*(i%4))
		mote.scale = Vector3(.62,.44,.62)
		mote.modulate = Color(tint,.71 if charging else .94)
		burst.add_child(mote)
		var end := mote.position+outward*(lerpf(.43,1.20,force)+.085*(i%3)+tier_radius)+Vector3.UP*(.09 if charging else .21+.075*(i%4)+.065*(tier-1))
		scatter.tween_property(mote,"position",end,life).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		scatter.tween_property(mote,"scale",Vector3(1.02,.68,1.02),life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		scatter.tween_property(mote,"modulate:a",0.,life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	scatter.chain().tween_callback(burst.queue_free)

func event(yard: Yard) -> void:
	if dynamo_shop and yard.state_event in ["fed","freight_waiting"] and yard.dynamo.gain>0 and not yard.reduced:
		dynamo_shop.charge_left=dynamo_shop.CHARGE_TIME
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
			if not yard.on_bike():
				_gesture("pickup",yard)
		"fed":
			_send_batch(yard.event_part,yard)
			_gesture("drop",yard)
		"sold": _sell_batch(yard.event_part,yard)
		"civic_built":
			# Early repairs can be the first event that mounts the workshop models.
			if civic_view.additions.is_empty() and yard.Civic.IDS[yard.event_value] in ["foundry","robotics"]:
				civic_view.sync(yard,0.)
			civic_view.Workshops.activate(civic_view.additions,yard)
	if yard.state_event == "salvage" and yard.event_value>0 and not yard.reduced:
		for i in range(3):
			var chip := _box(fx,worker.position+Vector3(.13*(i-1),.43,0),Vector3(.16,.10,.10),"#e5af62")
			var up := create_tween().set_parallel(true)
			up.tween_property(chip,"position",chip.position+Vector3(.23*(i-1),.93+i*.16,0),.34)
			up.tween_property(chip,"scale",Vector3.ZERO,.42)
			up.chain().tween_callback(chip.queue_free)

func _dog_action(clip: String,yard: Yard,dt: float) -> void:
	if dog_idle_nodes.is_empty():
		for key in ["DogBody","DogHead","DogTail","EarL","EarR","Lids",
				"Front_L","Front_R","Back_L","Back_R","MarkLeg","Front_LPad","Front_RPad","Back_LPad","Back_RPad"]:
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
	match clip:
		"sniff":
			_dog_sniff(1. if yard.reduced else t,1. if yard.reduced else dog_roam.left)
		"rest":
			_dog_rest(1. if yard.reduced else t,1. if yard.reduced else dog_roam.left)
		"bark":
			var pip := absf(sin(t*12.))*maxf(0.,1.-t*1.35)
			_dog_joint("DogHead",Vector3(-.48*pip,0,.08))
			_dog_joint("DogBody",Vector3(-.12*pip,0,0),Vector3.UP*.045*pip)
	if clip=="mark" or dog_mark_lift>0.:
		if clip=="mark":
			var peak := .35 if yard.reduced else 1.
			var lift := peak*smoothstep(0.,.28,t)*smoothstep(0.,.27,dog_roam.left)
			# Below this speed the pose keeps its normal easing; a live setting change cannot snap it.
			dog_mark_lift = move_toward(dog_mark_lift,lift,dt*5.6)
		else:
			dog_mark_lift = move_toward(dog_mark_lift,0.,dt*5.)
		# The visible leg settles on top of the trot clip if roaming cuts the pose short.
		_dog_joint("MarkLeg",Vector3(-.48*dog_mark_lift,0,.92*dog_mark_lift))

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
