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
	# Marking is a one-legged pose: lift the right paw outwards, never through
	# the left hock, and set it down before the next trot begins.
	var right: Node3D = body.find_child("Back_RPad",true,false)
	var other_rear: Node3D = body.find_child("Back_LPad",true,false)
	w.dog_roam.action = "mark"
	w.dog_roam.at = y.position+Vector2(3.,0.)
	w.dog_roam.left = 1.3
	w.update_yard(y,0.,-1,Vector2.ZERO)
	var neutral: Vector3 = w.dog.to_local(right.global_position)
	var planted: Vector3 = w.dog.to_local(other_rear.global_position)
	for frame in 76:
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
		var toe: Vector3 = w.dog.to_local(right.global_position)
		if frame==35:
			print("mark peak dx/dy: ",toe.x-neutral.x," / ",toe.y-neutral.y)
			check(w.dog_pose=="mark" and toe.x>neutral.x+.06 and toe.y>neutral.y+.04,"Right paw lifts to its own side")
			check(w.dog.to_local(other_rear.global_position).distance_to(planted)<.004,"Supporting rear paw stays planted")
		elif frame==75:
			print("mark paw distance to stand before trot: ",toe.distance_to(neutral))
			check(w.dog_pose=="mark" and toe.distance_to(neutral)<.012,"Paw returns before trot instead of snapping at clip change")
	_mark_to_trot(y,w,right,false)
	_mark_to_trot(y,w,right,true)
	_mark_toggle_motion(y,w,right)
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

func _mark_to_trot(y: Yard,w,right: Node3D,reduced: bool) -> void:
	const DT := 1./60.
	y.reduced = reduced
	y.position = Vector2(-7.,8.)
	w.dog_roam._rng.seed = 44
	w.dog_roam.at = y.position+Vector2(4.5,0.)
	w.dog_roam.action = "idle"
	w.dog_roam.left = 1.8
	w.update_yard(y,0.,-1,Vector2.ZERO)
	w.dog_roam.action = "mark"
	var neutral: Vector3 = w.dog.to_local(right.global_position)
	var previous := neutral
	var elapsed := -1
	for frame in 64:
		var direction := Vector2.LEFT if frame>=30 else Vector2.ZERO
		y.walk(direction,DT)
		w.update_yard(y,DT,-1,direction)
		w.dog_motion.advance(DT)
		var toe: Vector3 = w.dog.to_local(right.global_position)
		if frame==29 and reduced:
			check(toe.x>neutral.x+.025 and toe.distance_to(neutral)<.080,"Reduced motion holds a smaller lifted pose")
		if w.dog_roam.action=="trot":
			elapsed += 1
			if elapsed==0:
				check(w.dog_pose=="trot" and w.dog_roam.left>1.,"Walking away starts the normal trot immediately, before the idle ends")
			if elapsed<=12:
				check(toe.distance_to(previous)<.045,"Rear paw settles without a snap as the gait blends in")
		previous = toe
	check(elapsed>=12,"Real movement interrupted the mark and advanced the trot")
	y.reduced = false

func _mark_toggle_motion(y: Yard,w,right: Node3D) -> void:
	w.dog_roam.action = "idle"
	w.dog_roam.left = 1.8
	w.update_yard(y,0.,-1,Vector2.ZERO)
	var neutral: Vector3 = w.dog.to_local(right.global_position)
	w.dog_roam.action = "mark"
	var previous := neutral
	for frame in 76:
		if frame==32 or frame==53:
			game._motion()
			check(y.reduced==(frame==32),"Real motion setting toggles")
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
		var toe: Vector3 = w.dog.to_local(right.global_position)
		check(w.dog_pose=="mark","Motion setting leaves the current pose active")
		if frame>=32:
			check(toe.distance_to(previous)<.025,"Toggling motion never snaps the lifted paw")
		if frame==52:
			check(toe.distance_to(neutral)<.080,"Mark settles at its reduced amplitude")
		elif frame==75:
			check(toe.x>neutral.x+.10,"Mark settles back at its full amplitude")
		previous = toe
