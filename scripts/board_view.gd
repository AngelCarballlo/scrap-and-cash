extends SubViewportContainer

signal tile_pressed(index: int)

const DIR := "res://assets/3d/"
const NAMES := ["plus", "battery", "fan", "radio", "fuse", "relay", "motor", "coil", "shell"]
const GAP := 1.61
var preview_only := false
var camera: Camera3D
var viewport: SubViewport
var stage: Node3D
var model_cache: Dictionary = {}
var slots: Array[Node3D] = []
var inner: Array[Node3D] = []
var props: Array[Node3D] = []
var displayed: Array[int] = []
var sparks_material := StandardMaterial3D.new()

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE if preview_only else Control.MOUSE_FILTER_STOP
	viewport = SubViewport.new()
	viewport.size = Vector2i(maxi(1, int(size.x)), maxi(1, int(size.y)))
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	stage = Node3D.new()
	viewport.add_child(stage)
	var en := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d9e8ff")
	env.ambient_light_energy = 0.51
	env.ambient_light_sky_contribution = 0
	en.environment = env
	stage.add_child(en)
	_lamp(Vector3(-52, -38, -7), Color("#fff1da"), .73)
	_lamp(Vector3(-42, 139, 0), Color("#98d5ff"), .36)
	_lamp(Vector3(-72, 39, 0), Color("#ffe4c1"), .22)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.86
	camera.position = Vector3(2.0, 14.4, 7.7)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 0.15, 0), Vector3.UP)
	camera.current = true
	sparks_material.albedo_color = Color("#ffdf70")
	sparks_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if preview_only:
		camera.size = 2.0
		camera.position = Vector3(1.7, 2.9, 2.9)
		camera.look_at(Vector3(0, .85, 0), Vector3.UP)
		return
	stage.add_child(_model("bench"))
	for i in range(16):
		var h := Node3D.new()
		stage.add_child(h)
		h.position = place_point(i)
		h.add_child(_model("tile"))
		var highlight := _model("tile_marked")
		h.add_child(highlight)
		highlight.hide()
		slots.append(h)
		inner.append(highlight)
		props.append(null)
		displayed.append(-1)

func _lamp(rotation_degrees_: Vector3, color: Color, brightness: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = rotation_degrees_
	light.light_color = color
	light.light_energy = brightness
	light.shadow_enabled = brightness > .6
	stage.add_child(light)

func _model(name_: String) -> Node3D:
	if not model_cache.has(name_):
		model_cache[name_] = load(DIR + name_ + ".glb")
	var item: PackedScene = model_cache[name_]
	return item.instantiate() as Node3D

func place_point(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * GAP, 0, (i / 4 - 1.5) * GAP)

func prop_preview(i: int) -> void:
	var previous := stage.get_node_or_null("Prop")
	if previous:
		stage.remove_child(previous)
		previous.queue_free()
	var p := _model(NAMES[i])
	p.name = "Prop"
	stage.add_child(p)

func set_cells(cells: Array[int], hot: Array, new_index := -1, reduced := false) -> void:
	for i in range(16):
		slots[i].get_child(0).visible = not hot.has(i)
		inner[i].visible = hot.has(i)
		if displayed[i] == cells[i] and is_instance_valid(props[i]):
			continue
		if is_instance_valid(props[i]):
			slots[i].remove_child(props[i])
			props[i].queue_free()
		var p := _model(NAMES[cells[i]])
		slots[i].add_child(p)
		props[i] = p
		displayed[i] = cells[i]
		if i == new_index and not reduced:
			p.position.y = .65
			create_tween().tween_property(p, "position:y", 0.0, .24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func play_break(indexes: Array[int], reduced: bool, moves: Dictionary = {}) -> void:
	if reduced:
		return
	for order in range(indexes.size()):
		var i := indexes[order]
		var item := props[i]
		if not is_instance_valid(item):
			continue
		var lag := minf(order * .038, .24)
		var motion := create_tween().set_parallel(true)
		motion.tween_property(item, "position:y", .87, .22).set_delay(lag).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		motion.tween_property(item, "scale", Vector3.ZERO, .19).set_delay(lag + .10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		motion.tween_property(item, "rotation", Vector3(.35,.52,0), .25).set_delay(lag)
		for j in range(3):
			var spark := MeshInstance3D.new()
			var cube := BoxMesh.new()
			cube.size = Vector3.ONE * .093
			cube.material = sparks_material
			spark.mesh = cube
			spark.position = Vector3(0, .91, 0)
			spark.hide()
			slots[i].add_child(spark)
			var delay := create_tween()
			delay.tween_interval(lag+.05)
			delay.tween_callback(_spark.bind(spark,j))
	for origin: int in moves:
		var piece := props[origin]
		if not is_instance_valid(piece):
			continue
		var goal := place_point(int(moves[origin])) - place_point(origin)
		var shift := create_tween()
		shift.tween_interval(.11)
		shift.tween_property(piece,"position",goal,.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(.46).timeout

func _spark(spark: MeshInstance3D, i: int) -> void:
	spark.show()
	var a := i * TAU / 3.0
	var motion := create_tween()
	motion.set_parallel(true)
	motion.tween_property(spark,"position",Vector3(cos(a)*.58,1.35,sin(a)*.58),.20)
	motion.tween_property(spark,"scale",Vector3.ZERO,.21)
	motion.chain().tween_callback(spark.queue_free)

func tile_at(screen: Vector2) -> int:
	# Projection used for taps is the same camera as the visible model.
	var local := screen * Vector2(viewport.size) / size
	var origin := camera.project_ray_origin(local)
	var direction := camera.project_ray_normal(local)
	var hit: Variant = Plane(Vector3.UP, .82).intersects_ray(origin, direction)
	if hit == null:
		return -1
	var col := roundi(hit.x / GAP + 1.5)
	var row := roundi(hit.z / GAP + 1.5)
	if col < 0 or col > 3 or row < 0 or row > 3:
		return -1
	return row * 4 + col

func _gui_input(event: InputEvent) -> void:
	if preview_only:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := tile_at(event.position)
		if i >= 0:
			tile_pressed.emit(i)
			accept_event()
