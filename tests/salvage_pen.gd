extends "res://tools/test_input.gd"

func exercise():
	root.size=Vector2i(528,1060)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://salvage-pen-%s.json"%Time.get_ticks_usec()
	game.state.field.seed_value=161226
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y:Yard=game.state
	var pen=game.world.stage.get_node_or_null("SalvagePen") as MeshInstance3D
	check(pen!=null,"The old sandbox has been replaced by the loading skip")
	if pen:
		check(pen.mesh.get_surface_count()==1 and pen.mesh.surface_get_array_index_len(0)<3300,"One bounded mesh for the entire welded basket")
		var envelope:AABB=pen.mesh.get_aabb()
		check(envelope.end.y<=.8 and envelope.size.x<3.12 and envelope.size.z<3.12,"Corner shoes and rubber rub rails fit the original jump")
	var center:=Yard.COAST.CORRAL.get_center()
	y.energy=78.
	y.jump_boots=1
	y.intro_step=Yard.Intro.DONE
	for i in 8:
		var outward:=Vector2.from_angle(PI*i/4.)
		y.position=center+outward*3.1
		for j in 52:
			y.walk(-outward,1./60)
		check(not Yard.COAST.CORRAL.has_point(y.position) and y.nearby_cache()==-1,"No walk-in or reaching over the side")
		y.position=center+outward*3.1
		check(y.start_jump(-outward,1.),"Charged jump into skip")
		for j in 17:
			y._advance_jump(1./60)
		check(y.nearby_cache()==-1,"Must land before opening")
		for j in 20:
			y._advance_jump(1./60)
		check(y.nearby_cache()==12,"Open from the landing, not through the rail")
		check(y.start_jump(outward,1.),"Jump back out")
		for j in 37:
			y._advance_jump(1./60)
		check(not Yard.COAST.CORRAL.has_point(y.position),"The loading skip must not trap the robot")
	y.position=center+Vector2.RIGHT*3.1
	y.start_jump(Vector2.LEFT,1.)
	y._advance_jump(Yard.JUMP_TIME)
	var old_charge := y.jump_charge_rate()
	var old_bag := y.bag.duplicate()
	check(y.recover()==12 and y.recover()==-1 and y.bag==old_bag and is_equal_approx(y.jump_charge_rate(),old_charge*1.45),"One permanent charging coil, not inventory scrap")
	# Let the original opening animation finish before checking visibility.
	for j in ceili(game.world.CACHE_OPEN_SECONDS/.05)+1:
		game.world.update_yard(y,.05,-1,Vector2.ZERO)
	check(not game.world.crates[12].visible and pen!=null and pen.visible,"The skip stays after taking its contents")
	print("Salvage skip: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(2)
	quit(int(failed))
