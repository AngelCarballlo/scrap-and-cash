extends SceneTree

const Yard := preload("res://scripts/yard.gd")
class PilotWorld extends "res://scripts/world.gd":
	func _terrain() -> void:
		super._terrain()
		preload("res://tools/perimeter_pilot/perimeter_pilot_roads.gd").paint(self)
		for node in stage.get_children():
			if not node is MeshInstance3D or not node.material_override is ShaderMaterial:
				continue
			var ground: ShaderMaterial = node.material_override
			if ground.shader!=preload("res://assets/parts/island.gdshader") or ground.get_shader_parameter("district")!=0:
				continue
			var pilot_ground := ShaderMaterial.new()
			pilot_ground.shader = preload("res://tools/perimeter_pilot/perimeter_pilot_ground.gdshader")
			pilot_ground.set_shader_parameter("district",0)
			pilot_ground.set_shader_parameter("roads",island.road_mask)
			node.material_override = pilot_ground
		# The original quay decoration becomes an internal line after expansion.
		for child in stage.get_children():
			if child is MeshInstance3D and absf(child.position.x)<=14.1 and absf(child.position.z-13.06)<.21:
				child.free()
const Defenses := preload("res://tools/perimeter_pilot/perimeter_pilot_models.gd")
const Workshops := preload("res://tools/perimeter_pilot/perimeter_pilot_workshops.gd")
const Wave := preload("res://tools/perimeter_pilot/perimeter_pilot_wave.gd")
const FONT := preload("res://assets/fonts/SpaceGrotesk_700Bold.ttf")
const LEFT := -18.3
const RIGHT := 18.1
const NORTH := -.15
const SOUTH := 15.25
const WEST_GATE := 6.35
const SEA_GATE := 9.2
const STORAGE := Vector2(-9.73,3.8)
const FOUNDRY := Vector2(5.35,1.35)
const GARAGE := Vector2(11.25,1.35)
const DOCK := Vector2(10.92,21.32)
const LAND_START := Vector2(-24.4,1.0)
const SEA_START := Vector2(9.4,28.0)
const LIT := "#fcf2d8"

var yard := Yard.new()
var world := PilotWorld.new()
var cam: Camera3D
var setpiece := Node3D.new()
var hud := CanvasLayer.new()
var title: Label
var copy: Label
var buttons := HBoxContainer.new()
var repair_btn: Button
var build_btn: Button
var robot_btn: Button
var wave_btn: Button
var wave := Wave.new()
var visuals := {}
var mounts := {}
var barriers: Array[Rect2] = []
var gates: Array[Dictionary] = []
var notices := {}
var staging := Node3D.new()
var repaired := false
var built := false
var robot_built := false
var night := false
var ready := false
var args: PackedStringArray = OS.get_cmdline_user_args()
var footage := false
var smoke := false
var motion := Vector2.ZERO

func _initialize() -> void:
	setup.call_deferred()

func setup() -> void:
	footage = args.has("capture")
	smoke = args.has("smoke")
	if footage:
		root.size = Vector2i(1280,720)
	yard.begin_intro()
	yard.intro_step = Yard.Intro.DONE
	yard.position = Vector2(-2.2,9.)
	yard.day_clock = 36.
	yard.muted = true
	world.size = Vector2(root.size)
	root.add_child(world)
	world.setup(yard)
	world.night_view.hide()
	_clear_workshop_aisle()
	world.stage.add_child(setpiece)
	setpiece.add_child(staging)
	_perimeter()
	_workshops()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.stage.add_child(cam)
	cam.current = true
	_camera(false)
	_interface()
	root.size_changed.connect(_resize)
	root.window_input.connect(_pilot_input)
	wave.fire.connect(_fire)
	wave.removed.connect(_removed)
	ready = true
	if smoke:
		await process_frame
		_run_smoke()
	elif footage:
		await _capture()

func _resize() -> void:
	if not ready:
		return
	world.size = Vector2(root.size)
	_camera(night)

func _camera(dark: bool) -> void:
	var target := Vector3(-1.,0.,8.55 if not dark else 11.6)
	var aspect := world.size.x/maxf(1.,world.size.y)
	cam.size = maxf(34.5 if dark else 30.5,50./aspect)
	cam.position = target+Vector3(5.6,29.,23.0)
	cam.look_at(target,Vector3.UP)

func _p(p: Vector2,h := .0) -> Vector3:
	return Vector3(p.x,h,p.y)

func _clear_workshop_aisle() -> void:
	var aisle := Rect2(2.45,.1,12.2,5.8)
	for i in yard.field.points.size():
		var mask: int = yard.field.masks[i]
		for slot in yard.field.points[i].size():
			var bit := 1<<slot
			if (mask & bit)!=0 and aisle.has_point(yard.field.points[i][slot]):
				mask &= ~bit
				yard.stock[i] -= 1
		yard.field.masks[i] = mask

func _perimeter() -> void:
	var stone := "#465754"
	var edge := "#777f72"
	_wall(Vector2(LEFT,NORTH),Vector2(-1.6,NORTH),stone,edge)
	_wall(Vector2(1.6,NORTH),Vector2(RIGHT,NORTH),stone,edge)
	_wall(Vector2(LEFT,NORTH),Vector2(LEFT,WEST_GATE-1.6),stone,edge)
	_wall(Vector2(LEFT,WEST_GATE+1.6),Vector2(LEFT,SOUTH),stone,edge)
	_wall(Vector2(RIGHT,NORTH),Vector2(RIGHT,SOUTH),stone,edge)
	_wall(Vector2(LEFT,SOUTH),Vector2(SEA_GATE-1.6,SOUTH),stone,edge)
	_wall(Vector2(SEA_GATE+1.6,SOUTH),Vector2(RIGHT,SOUTH),stone,edge)
	_gate(Vector2(LEFT,WEST_GATE),PI*.5,"#f4af53")
	_gate(Vector2(SEA_GATE,SOUTH),0.,"#62d2d6")
	_gate(Vector2(0,NORTH),0.,"#888b79")
	# The painted approaches are baked into the terrain by PilotWorld.
	for i in 10:
		var z := 19.65+i*.37
		world._box(setpiece,Vector3(SEA_GATE,.055,z),Vector3(2.55,.14,.355),"#856356" if i%2 else "#a58367")
	for side: int in [-1,1]:
		for z in [19.9,21.25,22.58]:
			world._box(setpiece,Vector3(SEA_GATE+1.14*side,-.23,z),Vector3(.17,.95,.18),"#354955")
	_label_world(Vector2(LEFT-1.,WEST_GATE),1.85,"PORTÓN OESTE","#ffd183")
	_label_world(Vector2(SEA_GATE,19.5),1.1,"RAMPA SUR","#8adedc")
	# A stable wrecked marker on the sea approach makes the lane legible.
	for p in [Vector2(7.7,23.72),Vector2(10.7,23.72),Vector2(7.8,25.9),Vector2(10.67,25.9)]:
		var buoy := world._cyl(setpiece,_p(p,-.47),.13,.22,"#526b67",9)
		buoy.material_override = world._mat("#579eaa",true)

func _wall(a: Vector2,b: Vector2,stone: String,edge: String) -> void:
	var span := a.distance_to(b)
	var p := Node3D.new()
	setpiece.add_child(p)
	p.position = _p(a.lerp(b,.5))
	p.rotation.y = -atan2(b.y-a.y,b.x-a.x)
	world._box(p,Vector3(0,.27,0),Vector3(span,.54,.39),stone)
	world._box(p,Vector3(0,.56,0),Vector3(span,.09,.43),edge)
	world._box(p,Vector3(0,1.10,0),Vector3(span,.095,.25),"#647577")
	var n := maxi(2,roundi(span/.42))
	for i in n:
		var x := -.5*span+(i+.5)*span/n
		world._box(p,Vector3(x,.82,0),Vector3(.037,.53,.06),"#586e70")
	for i in maxi(2,ceili(span/2.75)+1):
		var x := -.5*span+i*span/maxi(1,ceili(span/2.75))
		world._box(p,Vector3(x,.69,0),Vector3(.22,1.38,.26),"#3b4e56")
		world._box(p,Vector3(x,1.40,0),Vector3(.31,.09,.33),"#708082")
	barriers.append(Rect2(Vector2(minf(a.x,b.x),minf(a.y,b.y)),Vector2(absf(a.x-b.x),absf(a.y-b.y))).grow(.26))

func _gate(p: Vector2,yaw: float,tint: String) -> void:
	var t := Node3D.new()
	setpiece.add_child(t)
	t.position = _p(p)
	t.rotation.y = yaw
	var leaves: Array[Node3D] = []
	for side in [-1,1]:
		world._box(t,Vector3(side*1.64,.82,0),Vector3(.36,1.65,.53),"#30404c")
		world._box(t,Vector3(side*1.64,1.70,0),Vector3(.42,.11,.58),tint)
		var hinge := Node3D.new()
		t.add_child(hinge)
		hinge.position.x = side*1.47
		leaves.append(hinge)
		var x: float = -side*.74
		world._box(hinge,Vector3(x,.66,0),Vector3(1.47,1.24,.15),"#4c646b")
		for row in 4:
			world._box(hinge,Vector3(x,.29+row*.23,.088),Vector3(1.40,.065,.037),"#6b8181")
		for z in [-.10,.10]:
			var brace := world._box(hinge,Vector3(x,.65,z),Vector3(1.56,.11,.075),"#303f49")
			brace.rotation.z = side*.59
		world._box(hinge,Vector3(x,1.05,.112),Vector3(.38,.115,.033),tint)
	world._box(t,Vector3(0,1.60,0),Vector3(3.49,.18,.42),"#465854")
	for i in 7:
		var lamp := world._box(t,Vector3(-1.14+i*.38,1.61,.224),Vector3(.17,.068,.025),tint)
		lamp.material_override = world._mat(tint,true)
	var size := Vector2(.42,3.04) if absf(yaw)>.5 else Vector2(3.04,.42)
	gates.append({"at":p,"leaves":leaves,"progress":0.,"collision":Rect2(p-size*.5,size)})

func _advance_gates(dt: float) -> void:
	for gate in gates:
		var target := 1. if not night and yard.position.distance_to(gate.at)<2.95 else 0.
		gate.progress = move_toward(gate.progress,target,dt*2.15)
		var angle := smoothstep(0.,1.,gate.progress)*1.61
		gate.leaves[0].rotation.y = angle
		gate.leaves[1].rotation.y = -angle

func _walk_barriers() -> Array[Rect2]:
	var closed := barriers.duplicate()
	for gate in gates:
		if gate.progress<.85 and yard.position.distance_squared_to(gate.at)<24.:
			closed.append(gate.collision)
	return closed

func _workshops() -> void:
	Workshops.mount(world,"foundry",_p(FOUNDRY))
	Workshops.mount(world,"robot_garage",_p(GARAGE))
	barriers.append(Rect2(FOUNDRY-Vector2(2.16,1.26),Vector2(4.32,2.52)))
	barriers.append(Rect2(GARAGE-Vector2(2.16,1.26),Vector2(4.32,2.52)))
	notices.storage = _label_world(STORAGE,3.35,"ALMACÉN POR REPARAR","#ffdc9c")
	for i in 3:
		var board := world._box(staging,Vector3(-9.72,1.00+.225*i,4.69),Vector3(.99,.16,.09),"#876046")
		board.rotation.z = .07*(i-1)

func _label_world(at: Vector2,height: float,text_: String,color: String) -> Label3D:
	var tag := Label3D.new()
	tag.font = FONT
	tag.text = text_
	tag.font_size = 34
	tag.pixel_size = .008
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color(color)
	tag.outline_size = 8
	tag.outline_modulate = Color("#19262b")
	tag.no_depth_test = true
	setpiece.add_child(tag)
	tag.position = _p(at,height)
	return tag

func _interface() -> void:
	root.add_child(hud)
	var body := PanelContainer.new()
	body.position = Vector2(24,16)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#172529eb")
	bg.border_color = Color("#6a807d")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(10)
	bg.content_margin_left = 17
	bg.content_margin_right = 17
	bg.content_margin_top = 9
	bg.content_margin_bottom = 10
	body.add_theme_stylebox_override("panel",bg)
	hud.add_child(body)
	var stack := VBoxContainer.new()
	body.add_child(stack)
	title = _line("PILOTO · DESGUACE AMPLIADO",25,LIT)
	copy = _line("Recinto libre · Defensa y Robótica en la franja norte",16,"#c0d3cc")
	stack.add_child(title)
	stack.add_child(copy)
	var bottom := MarginContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -58
	bottom.offset_left = 24
	bottom.offset_right = -24
	hud.add_child(bottom)
	bottom.add_child(buttons)
	buttons.add_theme_constant_override("separation",10)
	repair_btn = _button("Reparar almacén",_repair)
	build_btn = _button("Fabricar defensas",_build_defenses)
	robot_btn = _button("Montar mini robot",_build_robot)
	wave_btn = _button("Probar oleada",_begin)
	_refresh()

func _line(t: String,px: int,hex: String) -> Label:
	var label := Label.new()
	label.text = t
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",Color(hex))
	return label

func _button(t: String,action: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(157,40)
	b.pressed.connect(action)
	buttons.add_child(b)
	return b

func _refresh() -> void:
	repair_btn.disabled = repaired or night
	build_btn.disabled = not repaired or built or night
	robot_btn.disabled = not repaired or robot_built or night
	wave_btn.disabled = not built or (night and wave.active)
	wave_btn.text = "Repetir oleada" if night else "Probar oleada"

func _repair() -> void:
	if repaired: return
	repaired = true
	notices.storage.text = "ALMACÉN DE PIEZAS"
	notices.storage.modulate = Color("#94dbc5")
	for plank in staging.get_children(): plank.queue_free()
	copy.text = "Almacén reparado · Lleva piezas a Defensas o Robótica"
	_refresh()

func _build_defenses() -> void:
	if not repaired or built: return
	built = true
	var models := Defenses.new()
	mounts.tower = models.mount(world,"tower",Vector3(LEFT,0,WEST_GATE+1.85),-PI*.5)
	mounts.mortar = models.mount(world,"mortar",Vector3(LEFT-.76,0,SOUTH-2.20),-PI*.5)
	mounts.coil = models.mount(world,"coil",_p(DOCK,-.05),0.)
	_label_world(Vector2(LEFT,WEST_GATE+2.25),2.52,"TORRE","#ffca7e")
	_label_world(Vector2(LEFT-.76,SOUTH-2.20),1.95,"MORTERO","#ffca7e")
	_label_world(DOCK,2.45,"BOBINA","#80e8ec")
	copy.text = "Torre al muro · Mortero fuera · Bobina sobre la rampa"
	_refresh()

func _build_robot() -> void:
	if not repaired or robot_built: return
	robot_built = true
	var bot: Node3D = world._scrap_helper(false)
	setpiece.add_child(bot)
	bot.position = _p(GARAGE+Vector2(.6,1.43))
	copy.text = "Mini robot montado en su garaje · El patio queda libre"
	_refresh()

func _begin() -> void:
	if not built or (night and wave.active):
		return
	night = true
	yard.phase = "night"
	yard.night_clock = 5.
	_camera(true)
	title.text = "PILOTO · OLEADA DE TIERRA Y MAR"
	copy.text = "Toca enemigos para ayudar a las defensas"
	var land := PackedVector2Array([LAND_START,Vector2(-22.2,4.0),Vector2(-20.9,5.8),Vector2(LEFT-.29,WEST_GATE)])
	var sea := PackedVector2Array([SEA_START,Vector2(9.15,23.5),Vector2(9.2,19.4),Vector2(SEA_GATE,SOUTH+.28)])
	var sites := {}
	for name in mounts:
		var at: Vector3 = mounts[name].position
		sites[name] = Vector2(at.x,at.z)
	wave.configure(land,sea,sites)
	_refresh()

func _process(dt: float) -> bool:
	if not ready:
		return false
	var step := minf(dt,.04)
	_advance_gates(step)
	if not night and not footage and not smoke:
		motion = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		var d := world.ground_direction(motion)*4.0*step
		var collision := _walk_barriers()
		for axis in 2:
			var next := yard._walk_axis(yard.position,axis,d[axis],collision)
			if yard.land(next,false):
				yard.position = next
		yard.update_action(not motion.is_zero_approx(),step)
	if night and wave.active:
		wave.tick(step)
		_sync_agents()
		copy.text = "%d desplegados   ·   %d frenados   ·   %d llegaron al muro" % [wave.deployed,wave.repelled,wave.breaches]
	if night and not wave.active and wave.deployed>0 and wave_btn.disabled:
		copy.text = "Oleada terminada · %d frenados · %d llegaron al muro" %[wave.repelled,wave.breaches]
		_refresh()
	world.update_yard(yard,step,-1,motion)
	cam.current = true
	return false

func _pilot_input(e: InputEvent) -> bool:
	if not ready or hud==null:
		return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		quit()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.global_position.y<root.size.y-60:
		var pixel: Vector2 = e.global_position*Vector2(world.viewport.size)/world.size
		var point := cam.project_ray_origin(pixel)
		var ray := cam.project_ray_normal(pixel)
		var floor_hit: Variant = Plane(Vector3.UP,0.).intersects_ray(point,ray)
		if floor_hit==null:
			return false
		var v := Vector2(floor_hit.x,floor_hit.z)
		if night: return wave.tap(v)
		if v.distance_to(STORAGE)<2.5: _repair()
		elif v.distance_to(FOUNDRY)<2.4: _build_defenses()
		elif v.distance_to(GARAGE)<2.4: _build_robot()
	return false

func _sync_agents() -> void:
	for unit: Dictionary in wave.units:
		var id: int = unit.id
		var at: Vector2 = unit.pos
		if not visuals.has(id):
			visuals[id] = _agent(unit.kind)
		var actor: Node3D = visuals[id]
		var position := _p(at,-.42 if not yard.land(at,false) else .0)
		var d := position-actor.position
		if actor.has_meta("started") and Vector2(d.x,d.z).length()>.002:
			actor.rotation.y = atan2(d.x,d.z)
		actor.set_meta("started",true)
		actor.position = position
		var hull := actor.get_node("Hull") as Node3D
		hull.position.y = .07*sin(wave.time*(12. if unit.slow<=0. else 5.)+id)
		actor.get_node("Slow").visible = unit.slow>0.

func _agent(kind: String) -> Node3D:
	var node := Node3D.new()
	setpiece.add_child(node)
	var hull := Node3D.new()
	hull.name = "Hull"
	node.add_child(hull)
	var sea := kind=="amphibian"
	var ram := kind=="ram"
	var color := "#2e8e96" if sea else ("#914c3d" if ram else "#ad543e")
	var s := 1.24 if ram else .90
	world._box(hull,Vector3(0,.43,0)*s,Vector3(.74,.58,.60)*s,color)
	world._box(hull,Vector3(0,.75,.03)*s,Vector3(.47,.33,.41)*s,"#263944")
	for k in [-1,1]:
		world._box(hull,Vector3(k*.375,.23,.04)*s,Vector3(.18,.28,.66)*s,"#202d36")
		var eye := world._box(hull,Vector3(k*.11,.78,.245)*s,Vector3(.11,.092,.03)*s,"#f68c5c")
		eye.material_override = world._mat("#f68c5c",true)
		if sea:
			world._box(hull,Vector3(k*.44,.39,.01)*s,Vector3(.21,.105,.51)*s,"#697d6b")
	if ram:
		world._box(hull,Vector3(0,.38,.43)*s,Vector3(.88,.22,.21)*s,"#6b6b61")
		world._box(hull,Vector3(0,.39,.55)*s,Vector3(.43,.13,.06)*s,"#f1ae62")
	var slow := world._cyl(node,Vector3(0,.015,0),.43,.017,"#6cc7d1",12)
	slow.name = "Slow"
	slow.material_override = world._mat("#6cc7d1",true)
	slow.hide()
	return node

func _removed(id: int,where: Vector2) -> void:
	if visuals.has(id):
		visuals[id].queue_free()
		visuals.erase(id)
	_flash(_p(where,.35),"#d98c64",.21)

func _beam(from: Vector3,to: Vector3,hex: String,width: float,life := .13) -> void:
	if from.distance_to(to)<.018: return
	var spark := world._box(setpiece,(from+to)*.5,Vector3(width,width,from.distance_to(to)),hex)
	spark.material_override = world._mat(hex,true)
	spark.look_at(to,Vector3.RIGHT if absf(from.direction_to(to).y)>.98 else Vector3.UP)
	var fade := spark.create_tween()
	fade.tween_property(spark,"scale",Vector3(.13,.13,1.),life)
	fade.tween_callback(spark.queue_free)

func _flash(at: Vector3,hex: String,life: float) -> void:
	var p := world._cyl(setpiece,at,.28,.10,hex,9)
	p.material_override = world._mat(hex,true)
	var tween := p.create_tween()
	tween.tween_property(p,"scale",Vector3(.08,.08,.08),life)
	tween.tween_callback(p.queue_free)

func _fire(kind: String,origin: Vector2,target: Vector2) -> void:
	var at := _p(target,.62)
	if kind=="tap":
		_beam(at+Vector3.UP*2.35,at,"#f1d8ae",.13,.18)
		return
	var muzzle: Vector3 = mounts[kind].get_node("Muzzle").global_position
	if kind=="tower":
		_beam(muzzle,at,"#ffca73",.065)
		_flash(muzzle,"#ffae59",.11)
	elif kind=="coil":
		var previous := muzzle
		for i in range(1,6):
			var part := muzzle.lerp(at,float(i)/5.)
			if i<5:
				part += Vector3(.20*cos(i*3.),.19*sin(i*3.),.24*sin(i*1.7))
			_beam(previous,part,"#80edf2",.081,.19)
			previous = part
	else:
		var shot := world._cyl(setpiece,muzzle,.12,.17,"#f0ab54",8)
		shot.material_override = world._mat("#f0ab54",true)
		var t := shot.create_tween()
		t.tween_method(func(p: float):
			shot.global_position = muzzle.lerp(at,p)+Vector3.UP*sin(PI*p)*3.2,0.,1.,.34)
		t.tween_callback(func():
			if is_instance_valid(shot): shot.queue_free()
			for i in 7:
				var k := TAU*float(i)/7.
				_flash(at+Vector3(cos(k)*.68,.04,sin(k)*.68),"#f9b578",.27)
		)

func _run_smoke() -> void:
	var pass_: bool = barriers.size()==9 and gates.size()==3 and not repaired and not built
	var east_closed := barriers.any(func(r: Rect2): return r.has_point(Vector2(RIGHT,9.2)))
	if not east_closed:
		printerr("East fence must not leave an unmarked opening")
	pass_ = pass_ and east_closed
	var painted: Image = world.island.road_mask.get_image()
	for point: Vector2 in [Vector2(LEFT,WEST_GATE),Vector2(0,NORTH),Vector2(SEA_GATE,SOUTH)]:
		var pixel := Vector2i(((point+Vector2(80,86))*8.).round())
		if painted.get_pixelv(pixel).r>.12:
			printerr("The road does not connect through portón ",point)
			pass_ = false
	var previous := yard.position
	yard.position = Vector2(LEFT+.81,WEST_GATE)
	var closed_ok := _walk_barriers().any(func(r: Rect2): return r.has_point(Vector2(LEFT,WEST_GATE)))
	_advance_gates(.50)
	var opens_ok := not _walk_barriers().any(func(r: Rect2): return r.has_point(Vector2(LEFT,WEST_GATE)))
	night = true
	_advance_gates(.50)
	var closes_at_night := _walk_barriers().any(func(r: Rect2): return r.has_point(Vector2(LEFT,WEST_GATE)))
	if not (closed_ok and opens_ok and closes_at_night):
		printerr("A marked portón must open on a daytime approach and shut at night")
	pass_ = pass_ and closed_ok and opens_ok and closes_at_night
	night = false
	yard.position = previous
	_repair()
	_build_defenses()
	_build_robot()
	pass_ = pass_ and robot_built and mounts.size()==3 and build_btn.disabled
	_begin()
	for i in 480:
		wave.tick(1./30.)
	pass_ = pass_ and wave.repelled>0 and wave.deployed==16 and wave.repelled+wave.breaches==16
	print("Pilot integrated: ",pass_,"; ships and land: ",wave.deployed,"; repelled ",wave.repelled)
	quit(0 if pass_ else 1)

func _capture() -> void:
	_repair()
	_build_defenses()
	_build_robot()
	buttons.get_parent().hide()
	copy.text = "Almacén, taller de defensas y garaje de robots · Patio despejado"
	for i in 50: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("/tmp/perimeter-day.jpg",.94)
	if args.has("still"):
		_begin()
		for i in 267: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("/tmp/perimeter-night.jpg",.94)
		quit()
		return
	_begin()
	for i in 730:
		await process_frame
		if i==269:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("/tmp/perimeter-night.jpg",.94)
	print("CAPTURE_PASS ",wave.deployed," units / ",wave.repelled," repelled")
	quit()
