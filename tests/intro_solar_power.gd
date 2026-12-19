# godot --headless --fixed-fps 24 -s tests/intro_solar_power.gd
extends "res://tools/test_input.gd"

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://intro-power-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.play_cutscenes = true
	var w = game.world
	var energy: int = game.state.energy
	for reduced in [false,true]:
		game.state.reduced = reduced
		root.size = Vector2i(390,844) if reduced else Vector2i(844,390)
		game.size = Vector2(root.size)
		await frames(1)
		for at in [67.,83.,96.]:
			game._screen("intro")
			var film = game.cinema
			film.advance(61.)
			check(w.eyes[0].visible,"the last robot has not shut down yet")
			check(not film.advance(6.),"should still be in the winter shot")
			if reduced:
				for flake in film.sparks:
					check(not flake.visible,"moving snow in reduced motion")
			for eye in w.eyes:
				check(film.lens.is_position_in_frustum(eye.global_position),"face outside framing")
			check(film.lens.is_position_in_frustum(w.helmet_charge.global_position),"battery outside framing")
			check(not w.eyes[0].visible and not w.status_beacon.visible and not w.helmet_charge.visible,"no light leaks in the dormant robot")
			check(not w.mover.is_playing(),"the sleeping robot cannot idle behind the shot")
			if at>=83.:
				film.advance(16.)
				check(w.helmet_charge.visible and not w.eyes[0].visible,"sun reaches the battery before the eyes")
			if at==96.:
				film.advance(3.)
				check(w.eyes[0].visible and w.status_beacon.visible,"robot wakes")
				check(not film.advance(9.98),"film ended before the final shot")
				game._process(.03) # Normal production dispatch owns completion at 96 s.
			else:
				await _touch_button(game.opening_layer.get_node("Skip") as Button)
			check(w.cam.current and not game.cinema,"camera returned")
			check(w.status_beacon.visible and w.helmet_charge.visible and w.eyes[0].visible,"instruments restored on exit")
			check(w.mover.is_playing(),"gameplay animation restored")
			check(game.state.energy==energy,"the film must never write gameplay charge")
			if game.overlay_name!="":
				game._close()
			await frames(1) # Retire the previous film before constructing the next rig.
	var path: String = game.save_path
	game.queue_free()
	await frames(2)
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	quit(int(failed))
