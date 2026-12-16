extends SceneTree
const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func _initialize() -> void:
	exercise.call_deferred()

func touch(at: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.canceled = canceled
	root.push_input(event,true)

func frames() -> void:
	for i in 3:
		await process_frame

func exercise() -> void:
	for expanded in [false,true]:
		root.size = Vector2i(320,568) if not expanded else Vector2i(1024,576)
		var game = (load("res://main.tscn") as PackedScene).instantiate()
		game.save_path = "user://aurora-%d.json"%Time.get_ticks_usec()
		game.play_cutscenes = false
		root.add_child(game)
		await frames()
		var y: Yard = game.state
		y.intro_step = Yard.Intro.DONE
		y.central_awake = true
		y.zone = 2
		y.day = 9
		y.position = Yard.REST
		y.energy = 0
		y.reduced = expanded
		if expanded:
			y.civic._built = 3
		y.watch.panels.fill(0)
		check(y.close_shift() and y.watch.is_expanded==expanded,"Begin the right layout")
		y.tick(3.)
		await frames()
		var w := y.watch
		var view = game.world.night_view
		var unit: Dictionary = w.enemies[0]
		var point: Vector2 = view.target(0)
		if game._combat_ui(point):
			y.tick(1.3)
			await frames()
			point = view.target(0)
		check(not game._combat_ui(point),"Normal target can be touched")
		touch(point,true)
		touch(point,false,true)
		check(w.actions.is_empty(),"No discharge from a cancelled tap")
		touch(point-Vector2(30,0),true)
		var drag := InputEventScreenDrag.new()
		drag.position = point
		root.push_input(drag,true)
		touch(point,false)
		if expanded:
			check(unit.at.x< -20. and unit.hp<unit.max,"Cuts reach the visible left approach beyond the original yard")
		check(w.actions.size()==1 and w.actions[0][1]==0,"Releasing a cut never spends a second charge")
		var before: int = unit.hp
		touch(point,true)
		touch(point,false)
		check(unit.hp<before and w.aurora_wait>0. and w.actions.size()==2,"A tap on the visible body channels Aurora")
		check(game.aurora_gauge.is_visible_in_tree(),"A visible charge gauge shares the existing HUD")
		game._hud()
		game._fit_all_text()
		check(not game.energy_text.get_global_rect().intersects(game.aurora_gauge.get_global_rect()),"A changing energy value stays inside its rail")
		for tick in 450:
			y.tick(1./30.)
			if w.charging_firefly():
				break
		y.tick(.65)
		await frames()
		var agent: Array = view.agents[w.firefly_index]
		var bot: Dictionary = w.enemies[w.firefly_index]
		point = view.target(w.firefly_index)
		check(w.charging_firefly() and not game._combat_ui(point) and root.get_visible_rect().has_point(point),"The core is open, on-screen and not under a control")
		check(bot.at.distance_to(w.raid_ports[bot.panel])>=2.4,"Wings stop clear of the gate lintel")
		check(agent[0].is_visible_in_tree() and agent[1].has("wings") and absf(agent[1].wings[0].rotation.y)>1.,"The real wings open, including with reduced motion")
		check(game.night_dog.text.contains("Luciérnaga"),"The HUD explains the live counter")
		check(not game.world.worker.is_visible_in_tree(),"No player on the floor")
		y.passive_watch = true
		touch(point,true)
		touch(point,false)
		check(w.charging_firefly(),"A passive watch cannot be played")
		y.passive_watch = false
		touch(point,true)
		touch(point,false)
		check(bot.state=="done" and w.combat_fx.any(func(fx): return fx.kind=="aurora" and fx.reverse),"One tap flips the charge")
		if expanded:
			check(w.combat_fx.any(func(fx): return fx.kind=="aurora" and fx.get("height",0.)>2.),"A sky link hits the scout, not its shadow")
		y.tick(42.)
		y.position = Yard.HOME # Keep this externally advanced dawn outside the cabin.
		await frames()
		check(view.agents.is_empty() and not game.night_bottom.visible,"Clean daylight transition")
		game.queue_free()
		await frames()
	print("Aurora touch: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
