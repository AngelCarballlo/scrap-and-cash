extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func exercise() -> void:
	var game = preload("res://main.tscn").instantiate()
	game.save_path = "user://helmet-battery-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var y = game.state
	var w = game.world
	y.intro_step = y.Intro.DONE
	var head := w.worker.find_child("Head",true,false) as Node3D
	var anchor := head.get_node_or_null("HelmetCharge") as Node3D
	check(anchor!=null and anchor.position.is_equal_approx(Vector3(0,.508,.024)),
		"Dynamo keeps its original center target regardless of battery fill or tier")
	if not anchor:
		quit(1)
		return
	for tier in 4:
		y.battery_tier = tier
		var capacity := [100,140,200,280][tier] as int
		check(y.max_energy()==capacity,"Battery capacity must not change")
		for charge: int in [capacity, capacity-1, floori(capacity*.75), floori(capacity*.50), floori(capacity*.25), 1, 0]:
			y.energy = charge
			w.update_yard(y,1./60.,-1,Vector2.ZERO)
			var visible_cells := 0
			var total_displayed := 0.
			for i in 4:
				var bank := anchor.get_node_or_null("BatteryCell%d" % i) as Node3D
				if not bank or not bank.visible:
					continue
				visible_cells += 1
				var bar := bank.get_node("Charge") as MeshInstance3D
				var fraction := clampf(float(charge)/capacity*(tier+1)-i,0.,1.)
				check(bar.visible==(fraction>.0),"Cells deplete one by one in the same order across tiers")
				if bar.visible:
					check(is_equal_approx(bar.scale.x,fraction),"The active bar reads the remaining charge in its cell")
					total_displayed += bar.scale.x
			check(visible_cells==tier+1,"One, two, three or four visible positions, including uncharged cells")
			check(is_equal_approx(total_displayed/(tier+1),float(charge)/capacity),"Display tracks exact total energy")
	print("Helmet battery segments: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
