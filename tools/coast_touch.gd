extends SceneTree

var game
var out: String
var failed := false
var taking := false
var frame_index := 0
const STICK := Vector2(88,761)
const ACTION := Vector2(322,762)
const PATH := "user://coast-proof.json"

func _initialize() -> void:
	exercise.call_deferred()

func frames(n: int) -> void:
	for i in range(n):
		await process_frame
	await RenderingServer.frame_post_draw

func touch(at: Vector2,id: int, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.index = id
	e.pressed = down
	root.push_input(e,true)

func mouse(at: Vector2) -> void:
	for down: bool in [true,false]:
		var e := InputEventMouseButton.new()
		e.pressed = down
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		root.push_input(e,true)
		await frames(1)

func go(at: Vector2) -> void:
	var thumb: Vector2 = game.stick_track.get_global_rect().get_center()
	touch(thumb,4,true)
	for j in range(600):
		var d: Vector2 = at-game.state.position
		if d.length() < .29:
			break
		var b: Basis = game.world.cam.global_transform.basis
		var right := Vector2(b.x.x,b.x.z).normalized()
		var down := Vector2(b.z.x,b.z.z).normalized()
		var dir := d.normalized()
		var drag := InputEventScreenDrag.new()
		drag.index = 4
		drag.position = thumb+Vector2(dir.dot(right),dir.dot(down))*48
		root.push_input(drag,true)
		await process_frame
		if taking and j%5==0:
			await RenderingServer.frame_post_draw
			capture("walk/%03d" % frame_index)
			frame_index += 1
	touch(thumb,4,false)
	await frames(1)
	check(game.state.position.distance_to(at)<.42,"Routed movement could not reach "+str(at))

func capture(key: String) -> void:
	var shot := root.get_texture().get_image()
	check(shot != null and shot.save_png(out.path_join(key+".png"))==OK,"Missing frame "+key)

func close_center() -> Vector2:
	return (game.overlay.get_node("Card/CloseModal") as Button).get_global_rect().get_center()

func check(ok: bool, issue: String) -> void:
	if not ok:
		failed = true
		printerr(issue)

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/yard-coast-shots"
	DirAccess.make_dir_recursive_absolute(out.path_join("walk"))
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+tail))
	game.save_path = PATH
	root.add_child(game)
	await frames(8)
	capture("01-entrada")
	taking = true
	await go(Vector2(-10.7,5.9))
	taking = false
	for i in range(4):
		await frames(4)
		capture("walk/%03d" % frame_index)
		frame_index += 1
	check(game.state.crew_parts()==1 and game.state.cash>=48,"Actual touch must uncover the first component and pay")
	await frames(4)
	capture("02-hallazgo")
	await mouse(Vector2(111,89))
	check(game.overlay_name=="chart","Chart icon must open the visual goal")
	await frames(3)
	capture("03-carta")
	await mouse(close_center())
	# Establish advanced gear for this separate rendering fixture; movement and crane use real input.
	game.state.zone = 3
	game.state.tool = 3
	game.state.pack = 2
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for point: Vector2 in [Vector2(11.9,-1.7),Vector2(-11.8,-13.6)]:
		await go(point)
	check(game.state.relay_open(),"Muelle component enables the rail transfer")
	if game.state.kg()==0:
		game.state.bag[0] = 4
	await go(Vector2(1.05,-9.6))
	check(game.state.kg()==0 and game.state.mass_pending>0 and game.state.batch_port==1,"Walk-on railway relay accepts scrap without an action button")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(5)
	capture("06-relevo")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await go(Vector2(11,-34))
	check(game.state.crew_parts()==4,"Every coastal route must be reachable and yield a part")
	await go(Vector2(-4.3,-38.5))
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(6)
	capture("04-grua")
	await mouse(ACTION)
	check(game.state.crane,"Touch action must start the crane")
	await frames(2)
	check(game.state.mass_pending>0 and game.state.money_pending>0,"Restored crane must take the haul without a button")
	await frames(6)
	capture("05-activa")
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+tail))
	print("Coast desktop/GL: walkover recovery, chart, four caches, operational crane: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
