extends "res://tools/test_input.gd"

# Test the visible rig through the scene. The simulation owns every choice/cargo change.
func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://companion-acting-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	await frames(2)
	var y: Yard = game.state
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y.position = Yard.SHOP
	y.cash = 900
	y.muted = true
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(not y.buy("dog") and not w.dog,"No dog on the first shift")
	y.day = 4
	y.zone = 2
	y.intro_step = Yard.Intro.DONE
	check(y.buy("dog"),"Adopt once")
	w.dog_roam._rng.seed = 30
	y.position = Vector2(-7,8)
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(w.dog.visible,"Adopted dog appears")
	var body: Node3D = w.dog.find_child("DogBody",true,false)
	var skull: Node3D = body.find_child("DogHead",true,false)
	var ear: Node3D = skull.find_child("EarL",true,false)
	var other: Node3D = skull.find_child("EarR",true,false)
	var pad: Node3D = body.find_child("Front_LPad",true,false)
	var sole := pad.global_position.y if pad else INF
	var heard := false
	var rest_y := body.position.y
	var rest_ear := 0.
	var left_rest := false
	for frame in 110:
		w.update_yard(y,.05,-1,Vector2.ZERO)
		if w.dog_pose!="rest":
			continue
		check(pad!=null and absf(pad.global_position.y-sole)<.001,"Ground the front paw through the bow")
		if ear and other and absf(ear.rotation.z+other.rotation.z)>.6:
			heard = true
		if w.dog_pose_age>.7 and w.dog_roam.left>1.:
			rest_y = body.position.y
			if ear:
				rest_ear = ear.rotation.z
		if w.dog_roam.left<.12:
			left_rest = true
			check(body.position.y>rest_y+.07 and rest_y<.17,"Rise before leaving the rest")
			check(ear!=null and absf(ear.rotation.z-rest_ear)>.5,"Ear unfolds before departure")
			break
	check(rest_y<.17 and left_rest,"Seeded rest and exit reached")
	check(heard,"Ears rise separately")
	y.enter_cabin()
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(not w.cam.is_position_in_frustum(w.dog.global_position),"The dog stays outside the cabin")
	y.leave_cabin()
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(w.dog.visible and body.position.is_finite(),"Rejoin outside")

	for id in ["warehouse","expansion","robotics","collector_1"]:
		y.position = Yard.Civic.site(id)
		for part in y.civic.recipe(id):
			y.bag[part] = y.civic.recipe(id)[part]
		check(y.civic.build(y,id),"Build "+id)
	check(y.order_worker(0,3),"A job awaiting better tools")
	w.update_yard(y,.05,-1,Vector2.ZERO)
	var bot: Node3D = w.staff[0]
	var shovel: Node3D = bot.get_node("Scoop")
	check(not shovel.visible,"No free shovel")
	for part in y.worker_upgrade_recipe("shovel"):
		y.warehouse[part] = y.worker_upgrade_recipe("shovel")[part]
	check(y.upgrade_worker("shovel"),"Fit scoop")
	for i in 12:
		y.tick(.05)
		w.update_yard(y,.05,-1,Vector2.ZERO)
	var parked := shovel.rotation.x
	check(shovel.visible and parked<-.4,"Fold tool while parked")
	check(y.order_worker(0,0),"Order cans")
	var lowest := -INF
	for i in 100:
		y.tick(.05)
		w.update_yard(y,.05,-1,Vector2.ZERO)
		check(is_equal_approx(bot.position.y,.04),"The axle stays on the ground")
		check(w.staff_loads[0].visible==(y.worker_load_count()>0),"Tray only shows actual cargo")
		if y.collectors[0].pickup_left>0.:
			lowest = maxf(lowest,shovel.rotation.x)
		if y.worker_load_count()>0:
			break
	check(lowest>parked+.4 and y.worker_load_count()>0,"Real pick reaches down then loads")
	check(y.order_worker(0,3),"Queue a blocked order after this delivery")
	for i in 180:
		y.tick(.05)
		w.update_yard(y,.05,-1,Vector2.ZERO)
		if y.worker_load_count()==0 and is_equal_approx(shovel.rotation.x,parked):
			break
	check(y.worker_load_count()==0 and not w.staff_loads[0].visible and is_equal_approx(shovel.rotation.x,parked),"Fold away only after returning the load")
	y.reduced = true
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(absf(shovel.rotation.x)<.001,"Reduced motion resets articulated tool")
	game.queue_free()
	await frames(2)
	print("Companion acting: ","FAIL" if failed else "PASS")
	quit(int(failed))
