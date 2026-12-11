extends SceneTree

var game
var out: String
var failed := false
const STICK := Vector2(88,761)
const ACTION := Vector2(322,762)
const STARTER_PATH := "user://scrap-yard-input-proof.json"

func _initialize() -> void:
	exercise.call_deferred()

func settle(n: int) -> void:
	for i in range(n):
		await process_frame
		await RenderingServer.frame_post_draw

func tap(at: Vector2,held_frames := 1) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	press.global_position = at
	root.push_input(press,true)
	await settle(held_frames)
	var release: InputEventMouseButton = press.duplicate()
	release.pressed = false
	root.push_input(release,true)
	await settle(1)

func screen(id: int,pressed: bool) -> void:
	var input := InputEventScreenTouch.new()
	input.index = id
	input.pressed = pressed
	input.position = STICK
	root.push_input(input,true)

func go(at: Vector2) -> void:
	screen(3,true)
	for i in range(500):
		var difference: Vector2 = at-game.state.position
		if difference.length() <= .23:
			break
		var b: Basis = game.world.cam.global_transform.basis
		var right := Vector2(b.x.x,b.x.z).normalized()
		var down := Vector2(b.z.x,b.z.z).normalized()
		var aim := difference.normalized()
		var delta := Vector2(aim.dot(right),aim.dot(down))*48.0
		var drag := InputEventScreenDrag.new()
		drag.index = 3
		drag.position = STICK+delta
		drag.relative = delta
		root.push_input(drag,true)
		await settle(1)
	screen(3,false)
	await settle(1)
	if game.state.position.distance_to(at)>.36:
		printerr("Touch route did not reach ",at, " actual ",game.state.position)
		failed = true

func draw(active: bool) -> void:
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if active else SubViewport.UPDATE_DISABLED

func cap(name_: String) -> void:
	var image := root.get_texture().get_image()
	if image == null or image.save_png(out.path_join(name_+".png")) != OK:
		printerr("Could not save frame ",name_)
		failed = true

func trip(capture := false) -> int:
	var last := -1
	for load_index in range(5):
		var index: int = game.state.best_site()
		if index < 0:
			break
		if index == last:
			await go(Vector2(game.state.sites[index]["at"])+Vector2(0,1.85))
		last = index
		var before: int = game.state.kg()
		await go(game.state.sites[index]["at"])
		if game.state.kg() <= before:
			break
		if capture and load_index==0:
			cap("01-patio")
	var old_cash: int = game.state.cash
	if capture:
		cap("motion/00")
	await go(game.state.SCALE)
	if capture:
		await settle(4)
		cap("02-prensa")
	var frame_index := 1
	for i in range(360):
		if game.state.mass_pending == 0:
			break
		await settle(1)
		if capture and i%3==0:
			cap("motion/%02d" % frame_index)
			frame_index += 1
	if capture:
		await settle(4)
		cap("motion/%02d" % frame_index)
	return game.state.cash-old_cash

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-yard-captures"
	DirAccess.make_dir_recursive_absolute(out.path_join("motion"))
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = STARTER_PATH
	for suffix in ["",".bak",".tmp",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STARTER_PATH+suffix))
	root.add_child(game)
	game.state.intro_step = game.state.Intro.DONE
	await settle(5)
	if not game.world.mover or not game.world.mover.has_animation("walk") or not game.world.piston:
		printerr("Visible animated actor or independently animated physical machine missing")
		quit(1)
		return
	if game.world.position != Vector2.ZERO or game.world.size != game.size:
		printerr("3D yard does not cover the full viewport")
		quit(1)
		return
	if game.world.stage.find_children("*","Label3D",true,false).size() != 0:
		printerr("Visible world text survived")
		quit(1)
		return
	game.state.warehouse[1] = 1 # Stored-material fixture, no missions.
	await go(game.state.STASH)
	await tap(ACTION)
	if game.overlay_name != "jobs" or not game.thumbs.has(1) or game.thumbs.values().has(null):
		printerr("Warehouse did not display the stored pieces as actual textures")
		quit(1)
		return
	cap("05-pedido")
	await tap((game.overlay.get_node("Card/CloseModal") as Button).get_global_rect().get_center())
	var initial := await trip(true)
	draw(false)
	if initial<=0:
		printerr("Actual routed stock/scale input did not pay: ",game.state.snapshot())
		quit(1)
		return
	for i in range(7):
		if game.state.cash>=86:
			break
		await trip()
	await go(game.state.SHOP)
	await tap(ACTION)
	if game.overlay_name!="shop":
		printerr("Touch action did not open the physical shop")
		quit(1)
		return
	draw(true)
	await settle(3)
	cap("03-mejoras")
	draw(false)
	await tap(Vector2(185,326))
	if game.state.tool!=1:
		printerr("Visible purchase did not equip pry tool")
		quit(1)
		return
	await tap((game.overlay.get_node("Card/CloseModal") as Button).get_global_rect().get_center())
	await go(Vector2(2.85,5.4))
	await go(Vector2(3.43,4.15))
	await go(game.state.sites[4]["at"])
	if game.state.bag[3]<=0:
		printerr("Pry upgrade could not harvest the first bolted pile. Load: ",game.state.bag," Position: ",game.state.position)
		quit(1)
		return
	for i in range(14):
		if game.state.cash>=120 and game.state.can_close():
			break
		await trip()
	await go(game.state.SHOP)
	await tap(ACTION)
	await tap(Vector2(190,216))
	await tap(Vector2(181,326))
	if not game.state.lights:
		printerr("Could not buy the physical warning light with collected scrap")
		quit(1)
		return
	await tap((game.overlay.get_node("Card/CloseModal") as Button).get_global_rect().get_center())
	await go(game.state.REST)
	await settle(15)
	if game.state.phase!="night":
		printerr("Walking to the bed did not close the shift")
		quit(1)
		return
	while game.state.night_clock<game.state.warn_after()+.18 and game.state.phase=="night":
		await settle(1)
	draw(true)
	await settle(3)
	cap("04-noche")
	var check_cash: int = game.state.cash
	var check_health: int = game.state.integrity
	for strike_index in range(2):
		game.state.position = game.state.raid_position()
		await settle(1)
		await tap(ACTION)
		await settle(11)
	for i in range(420):
		if game.state.phase=="day":
			break
		await settle(1)
	if game.state.day<2 or game.state.integrity!=check_health or game.state.cash!=check_cash:
		printerr("Timed real-touch counterplay did not preserve the vault")
		failed = true
	for suffix in ["",".bak",".tmp",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STARTER_PATH+suffix))
	print("Real touch/GL: full-screen yard, visual storage, joystick-only collection, crusher sale, tool upgrade, lights and night. ", "PASS" if not failed else "FAIL")
	quit(1 if failed else 0)
