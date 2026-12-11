extends "res://tools/coast_touch.gd"

const SAVE := "user://night-signal-proof.json"

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-night"
	DirAccess.make_dir_recursive_absolute(out)
	var wide := OS.get_cmdline_user_args().has("wide")
	root.size = Vector2i(844,390) if wide else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+tail))
	game.save_path = SAVE
	root.add_child(game)
	await frames(5)
	var y = game.state
	y.intro_step = y.Intro.DONE
	y.cash = 1000
	y.day = 1
	y.energy = 0
	y.position = y.REST + Vector2(0,-1.3)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await go(y.REST)
	if y.phase=="day":
		await _advance_until(.0,true)
	check(y.phase=="night","Approaching the bed with touch starts the night")
	# Walk from the bed into the thief's route instead of placing the player in striking range.
	await go(Vector2(1.45,7.86))
	for i in range(150):
		if y.can_strike():
			break
		await process_frame
	check(y.can_strike(),"The player can steer from the bed into reach before the deadline")
	check(game.status_label.text.contains("$66 en juego"),"The warning quotes the actual $66 at risk")
	check(_lamp_is("#ffb45c"),"The threatened safe has its own amber lamp")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(1)
	capture("01-en-juego")
	await mouse(game.action_panel.get_global_rect().get_center())
	check(y.raid_hp==1,"Actual action tap fends off the intruder")
	check(game.world.mover.current_animation=="ward_off" and game.world.mover.get_animation("ward_off").get_track_count()==3,"A valid player hit plays the actual procedural swing on three joints")
	check(not game.world.strike_ring.visible and game.deter_copy.text=="Recarga","Cooldown suppresses the ready ring and action appearance")
	await frames(1)
	capture("01b-golpe")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in range(30):
		if y.can_strike():
			break
		await process_frame
	await frames(1)
	await mouse(game.action_panel.get_global_rect().get_center())
	check(y.deterred and _lamp_is("#a5e5ad"),"A second tap saves the cash and makes the lamp green immediately")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	await frames(1)
	capture("02-a-salvo")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if y.phase=="night":
		await _advance_until(.0,true)
	check(y.cash==1000,"Successful defense preserves cash")

	y.day = 1
	y.energy = 0
	y.reduced = true
	y.position = y.REST + Vector2(0,-1.3)
	await go(y.REST)
	if y.phase=="day":
		await _advance_until(.0,true)
	await _advance_until(1.17)
	check(_lamp_is("#ffb45c"),"Reduced motion retains the amber warning")
	for i in range(330):
		if y.night_theft>0:
			break
		await process_frame
	await frames(1)
	check(y.cash==934 and y.night_theft==66,"Ignoring the encounter loses exactly the quoted amount")
	check(_lamp_is("#ff7d69") and game.status_label.text=="Robaron $66","Loss stays visibly distinct in reduced motion")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	y.position = y.VAULT+Vector2(1.0,1.0)
	await frames(3)
	capture("03-robo")
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+tail))
	game.queue_free()
	await process_frame
	await process_frame
	print("Night signal: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func _advance_until(clock: float, transition := false) -> void:
	var y = game.state
	var phase: String = y.phase
	for i in range(330):
		if (transition and y.phase!=phase) or (not transition and (y.phase!="night" or y.night_clock>=clock)):
			return
		await process_frame
	check(false,"Timed out waiting for night state")

func _lamp_is(expected: String) -> bool:
	var lamp = game.world.get("vault_signal")
	return lamp != null and lamp.material_override.albedo_color.is_equal_approx(Color(expected))
