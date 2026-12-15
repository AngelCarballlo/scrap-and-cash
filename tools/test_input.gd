extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var game
var failed := false

func _initialize():
	exercise.call_deferred()

func exercise():
	quit(1)

func check(ok: bool, issue: String):
	if not ok:
		failed=true
		printerr(issue)

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func touch(at: Vector2,id: int, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.index = id
	e.pressed = down
	root.push_input(e,true)

func emulated_mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.device = InputEvent.DEVICE_ID_EMULATION
	event.pressed = down
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	root.push_input(event,true)

func _find_button(copy: String) -> Button:
	for node in game.overlay.find_children("*","Button",true,false):
		if node.accessibility_name==copy or node.text==copy:
			return node
	return null

func _touch_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	touch(at,7,true)
	emulated_mouse(at,true)
	await frames(1)
	touch(at,7,false)
	emulated_mouse(at,false)
	await frames(2)
