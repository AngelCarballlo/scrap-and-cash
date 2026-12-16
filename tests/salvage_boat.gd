extends "res://tools/test_input.gd"

var sounds: Array[String] = []

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://salvage-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var y: Yard = game.state
	y.zone = 3
	y.day = 5
	y.arms_port_day = 2
	y.position = Yard.Recovery.PIER
	y.intro_step = Yard.Intro.DONE
	var parts: Array = w.recovery_models.V03
	var hull: Node3D = parts[0]
	w._sync_recovery(y)
	var foam := w.stage.get_node_or_null("ChannelFoam") as MultiMeshInstance3D
	check(foam and foam.multimesh.instance_count>0,"Channel foam replaces lane markings")
	var mark: Vector3 = w.salvage_boat.fleck(2,0.).origin
	var next: Vector3 = w.salvage_boat.fleck(2,1.).origin
	check(is_equal_approx(fposmod(next.x-mark.x,Yard.Recovery.CHANNEL.size.x),.44),"Surface foam follows the east-going drift")
	var hatch := hull.get_node_or_null("EngineHatch") as Node3D
	var lamp := hull.get_node_or_null("RunningLight") as Node3D
	check(hatch and hatch.rotation.x>1. and lamp and not lamp.visible,"Broken boat exposes the empty motor bay")
	y.bag[6] = 1
	y.bag[7] = 1
	check(y.boat.use(y) and y.boat.use(y),"Repair and board")
	w._sync_recovery(y)
	check(hatch and is_zero_approx(hatch.rotation.x) and lamp and lamp.visible,"Repair closes the hatch and lights the pilot")
	game.sfx.enabled = true
	game.biome_audio.unlocked = true
	y.music_muted = true
	game.sfx.played.connect(func(key: String): sounds.append(key))
	y.boat.at = y.boat.sources()[3]+Vector2(1.75,1.3)
	y.position = y.boat.at
	check(y.boat.begin(y,3),"Start at an oblique angle")
	game._flush_event()
	var source: MeshInstance3D = parts[3][3]
	var start := source.global_position
	for i in 8:
		y.walk(Vector2.ZERO,.25)
		w._sync_recovery(y)
		game._flush_event()
		game.sfx.advance(.25)
		if i==3:
			var eye := source.to_global(Vector3(0,.463,0))
			check(parts[2].global_position.distance_to(eye)<.06,"Magnet meets this eye, not a fixed point off the bow")
			check(y.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Restore while latched")
		if i==5:
			check(source.global_position.y>start.y+.5 and source.visible and y.boat.cargo==0,"Carry the source before posting cargo")
	check(y.boat.cargo==1 and y.boat.extracted==8 and not source.visible and hull.get_node("Cargo0").visible,"Stow it exactly once")
	check(sounds.count("winch")==1 and sounds.count("splash")==1 and sounds.count("hold")==1,"One cue per phase "+str(sounds))
	y.reduced = true
	w._sync_recovery(y)
	var rest := hull.transform
	var still := foam.multimesh.get_instance_transform(2) if foam else Transform3D.IDENTITY
	w.ticker += 2.4
	w._sync_recovery(y)
	check(hull.transform.is_equal_approx(rest),"No motion at rest in reduced mode")
	check(foam and foam.multimesh.get_instance_transform(2)==still,"Reduced mode freezes channel foam")
	game.sfx.hush()
	game.queue_free()
	# Fixed-step tests can finish before the audio thread drains stopped voices.
	var end := Time.get_ticks_msec()+150
	while Time.get_ticks_msec()<end:
		await process_frame
	quit(int(failed))
