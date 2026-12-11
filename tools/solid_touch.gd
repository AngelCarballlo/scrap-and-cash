extends "res://tools/coast_touch.gd"

const SAVE := "user://solid-touch-proof.json"

func _steer(direction: Vector2, n: int) -> void:
	touch(STICK,4,true)
	for i in range(n):
		var b: Basis = game.world.cam.global_transform.basis
		var right := Vector2(b.x.x,b.x.z).normalized()
		var down := Vector2(b.z.x,b.z.z).normalized()
		var drag := InputEventScreenDrag.new()
		drag.index = 4
		drag.position = STICK+Vector2(direction.dot(right),direction.dot(down))*48
		root.push_input(drag,true)
		await process_frame
	touch(STICK,4,false)
	await frames(2)

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-solid"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+tail))
	game.save_path = SAVE
	root.add_child(game)
	await frames(4)
	var y = game.state
	var scene := game.world.viewport as SubViewport
	scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await go(Vector2(-.1,5.3))
	var first: int = y.kg()
	var feet: Vector2 = y.position
	check(first>0 and first<y.capacity(),"Releasing the touch stick after first contact leaves space to harvest")
	for i in range(40):
		await process_frame
	check(y.position.is_equal_approx(feet) and y.kg()>first,"More scrap enters the bag while the touch control is released and feet remain still")
	scene.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(1)
	capture("01-recogida-quieto")
	scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Route around the press, then walk onto its front plate without a button.
	await go(Vector2(-.96,8.1))
	await go(y.SCALE)
	check(y.mass_pending>first and y.kg()==0,"Press remains approachable and its front plate auto-unloads the stationary haul")
	scene.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(1)
	capture("02-placa")
	scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Close to the starter service hut, drive straight into its left face.
	y.position = Vector2(3.35,9.25)
	await _steer(Vector2.RIGHT,23)
	var stopped: Vector2 = y.position
	check(stopped.x<4.2 and stopped.x>3.7,"Touch sticks meet the actual hut instead of crossing it")
	await _steer(Vector2(1,-1).normalized(),17)
	check(y.position.y<stopped.y-.9,"Sustained diagonal touch slides along the hut")
	scene.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(1)
	capture("03-borde")
	scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Let the physical batch pay before testing the ordinary gate and bedtime journeys.
	for i in range(330):
		if y.mass_pending==0:
			break
		await process_frame
	check(y.mass_pending==0 and y.cash>=215,"A stationary load settles and covers the gate fee")
	y.intro_step = y.Intro.DONE
	# The portrait regression isolates gate geometry, not the upgrade economy.
	y.tool = 1
	y.mass_total = 20
	y.position = Vector2(0,y.gate_z()+1.3)
	await _steer(Vector2.UP,25)
	check(y.position.y>=y.gate_z()+.34 and game.gate_card.visible,"A solid closed barrier still exposes its purchase action")
	await mouse(game.gate_pay.get_global_rect().get_center())
	check(y.zone==1 and not game.gate_card.visible,"The first barrier opens from its normal front approach")
	await _steer(Vector2.UP,23)
	check(y.position.y<3.0,"Opening the gate clears the travel lane")
	y.position = Vector2(2.3,4.2)
	await _steer(Vector2.UP,25)
	check(y.position.y>3.32 and y.position.y<3.48,"A thin post stays solid after the gate opens")
	# Release and steer from the open side of the shelter, keeping the bed usable.
	y.energy = 0
	y.position = y.REST+Vector2(0,-1.15)
	await go(y.REST)
	await frames(17)
	check(y.phase=="night","The new shelter walls do not obstruct the bed's open entrance")
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+tail))
	game.queue_free()
	await process_frame
	await process_frame
	print("Solid touch: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
