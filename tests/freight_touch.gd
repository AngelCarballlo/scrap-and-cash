extends SceneTree

var game
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://freight-touch-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	var y = game.state
	var w = game.world
	y.intro_step = y.Intro.DONE
	y.zone = 1
	y.cash = 1000
	y.position = y.Freight.STATIONS[0]+Vector2(0,1.3)
	w.snap_camera_next = true
	await frames(5)
	var original:Vector3 = w.cam.position
	check("freight_0" in game._available_objects(),"Nearby broken hopper can be interacted with")
	check(game.status_label.text.contains("Reparar"),"Repair price is advertised before the action")
	game._start_action("freight_0")
	check(y.cash==680 and y.freight.building==0 and w.freight_shot==0,"One charge starts the build and its camera")
	await frames(50)
	check(not game.status_panel.visible and not game.top.visible and not game.gate_card.visible
		and not game.intro_card.visible and not game.gain_pill.visible,
		"The freight shot shows no progress, construction text or HUD over the scene")
	var early:Vector3=w.cam.position
	await frames(166)
	check(w.cam.position.distance_to(early)>13. and w.freight_shot_focus.distance_to(w.machine.position)<24.,"Camera follows the line, not merely a fixed station")
	await frames(89)
	check(y.freight.repaired(0) and not game.status_panel.visible,"The first hint waits until the shot ends")
	for i in 120:
		if w.freight_shot==-1:
			break
		await process_frame
	check(w.freight_shot==-1 and w.cam.position.distance_to(original)<1.9,"Shot releases naturally back to the robot")
	check(game.status_panel.visible and game.status_label.text=="Ya puedes enviar chatarra desde aquí."
		and game.shift_notice_time>=4.94,"The first hint starts with five seconds after the shot")
	y.bag[0]=4
	game._start_action("freight_0")
	check(y.cash==680 and y.kg()==0 and y.freight.jobs.size()==1,"Sending via the world uses the hopper with no second charge")
	for i in 300:
		if game.shift_notice_time<=.35:
			break
		await process_frame
	check(game.status_panel.visible and game.status_panel.modulate.a<1.
		and game.status_panel.modulate.a>0.,"The first hint fades rather than cutting")
	await frames(61)
	check(game.shift_notice_time<=0. and game.status_panel.modulate.a==1.
		and game.status_label.text!="Ya puedes enviar chatarra desde aquí.","Tutorial goes away and shipping does not replay it")
	y.zone = 2
	y.position = y.Freight.STATIONS[1]+Vector2(0,1.3)
	y.cash = 1700
	y.reduced = true
	w.snap_camera_next = true
	await frames(5)
	game._start_action("freight_1")
	check(y.freight.building==1 and w.freight_shot==-1,"Reduced movement skips the second cinematic without skipping the repair")
	await frames(30)
	check(not game.status_panel.visible,"Reduced movement still has no construction notice")
	await frames(278)
	check(y.freight.repaired(1) and game.shift_notice_time<=0.,"Carro repairs once and doesn't show the introduction again")
	game.queue_free()
	await frames(2)
	print("Freight world controls and camera: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
