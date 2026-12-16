extends "res://tools/test_input.gd"

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://salvage-depot-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	var y: Yard = game.state
	var w = game.world
	var depot := w.stage.get_node_or_null("NorthSalvage") as MeshInstance3D
	check(depot!=null,"The original north pair shares a recovery line")
	for rect: Rect2 in [Rect2(-15.69,-5.41,1.38,2.82),Rect2(-8.90,-8.15,3.2,2.9)]:
		var solids := y.solids.filter(func(r: Rect2): return r.is_equal_approx(rect.grow(.18)))
		check(solids.size()==1,"Keep exactly one original collision per end of the slipway")
	y.position = Vector2(-11.,-3.)
	for i in 90:
		y.walk(Vector2.UP,1./60.)
	check(y.position.y < -6.2,"The rail bed is flush, not a barrier")
	if depot:
		y.zone = 3
		y.tool = 3
		y.position = Vector2(-9.8,-3.8)
		for mask in [0,5,14,15,31,16]:
			y.salvage = mask
			y.crane = mask==31
			var before := y.snapshot()
			w.update_yard(y,0.,-1,Vector2.ZERO)
			for i in 4:
				var present := y.has_cache(i) and not y.crane
				check(depot.get_node("Casting%d" % i).visible==present,"Only recovered, not installed, pieces in the moulds")
			check(depot.get_node("Taut").visible==(y.crew_parts()==4),"Lift on the fourth part")
			check(depot.get_node("Pennant").visible==y.crane,"Repair is distinct from finding four parts")
			check(before==y.snapshot(),"Viewing a mould never changes the save")
		y.position = Vector2(-7.3,-8.7)
		w.update_yard(y,0.,-1,Vector2.ZERO)
		check(depot.material_override!=null,"Walking behind the shell keeps the robot visible")
	game.queue_free()
	await frames(2)
	print("Salvage depot: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
