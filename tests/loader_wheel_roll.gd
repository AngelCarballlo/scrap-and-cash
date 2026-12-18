extends "res://tools/test_input.gd"

const DT := 1./60.

func exercise() -> void:
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://loader-wheel-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	await frames(2)
	var y: Yard = game.state
	var w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y.intro_step = Yard.Intro.DONE
	y.day = 4
	y.zone = 2
	y.shovel.repaired = true
	y.shovel.at = Vector2(45.,3.8)
	y.position = y.shovel.at
	check(y.use_loader(),"Mount the actual loader")
	w.update_yard(y,0.,-1,Vector2.ZERO)
	var tires: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in w.loader_root.find_children("*","MeshInstance3D",true,false):
		if String(mesh.name).begins_with("Tread") or (mesh.mesh is CylinderMesh and is_equal_approx(mesh.mesh.top_radius,.39)):
			tires.append(mesh)
	check(tires.size()==4,"Each wheel has a visible tire")
	if tires.is_empty():
		quit(1)
		return
	var pose: Array[Quaternion] = []
	for tire in tires:
		pose.append(tire.global_basis.get_rotation_quaternion())
	var start: Vector2 = y.position
	for i in 12:
		y.walk_and_collect(Vector2.DOWN,DT)
		w.update_yard(y,DT,-1,Vector2.DOWN)
	var traveled := y.position.distance_to(start)
	check(traveled>.15 and traveled<1.,"The loader accelerates on a real road")
	print("ROLL_TRAVEL ",traveled," expected radians ",traveled/.39)
	for i in tires.size():
		var rolled := pose[i].angle_to(tires[i].global_basis.get_rotation_quaternion())
		print("ROLL_TIRE ",i," ",rolled)
		check(absf(rolled-traveled/.39)<.02,"The tire itself rolls the same distance as the loader")
	for i in 15:
		y.walk_and_collect(Vector2.ZERO,DT)
		w.update_yard(y,DT,-1,Vector2.ZERO)
	check(y.shovel.speed==0.,"The loader brakes naturally")
	var stopped: Quaternion = tires[0].global_basis.get_rotation_quaternion()
	for i in 6:
		y.walk_and_collect(Vector2.ZERO,DT)
		w.update_yard(y,DT,-1,Vector2.ZERO)
	check(tires[0].global_basis.get_rotation_quaternion().angle_to(stopped)<.002,"A tire never rolls while stationary")
	y.reduced = true
	start = y.position
	for i in 8:
		y.walk_and_collect(Vector2.DOWN,DT)
		w.update_yard(y,DT,-1,Vector2.DOWN)
	check(y.position.distance_to(start)>.12,"Reduced motion still drives the real loader")
	check(tires[0].global_basis.get_rotation_quaternion().angle_to(stopped)<.002,"Reduced motion leaves the tire still")
	check_signed_roll(y,w,tires)
	game.queue_free()
	await frames(2)
	print("Loader tire roll: ","FAIL" if failed else "PASS")
	quit(int(failed))

func check_signed_roll(y: Yard,w,tires: Array[MeshInstance3D]) -> void:
	y.reduced = false
	y.position = Vector2(45.,3.8)
	y.shovel.at = y.position
	y.shovel.heading = 0.
	y.shovel.joint = 0.
	y.shovel.speed = 0.
	w.update_yard(y,0.,-1,Vector2.ZERO)
	var backpedals := 0
	var steer_difference := false
	for frame in 14:
		var before: Array[Basis] = []
		for tire in tires:
			before.append(tire.basis)
		var previous := y.position
		y.walk_and_collect(Vector2.UP,DT)
		w.update_yard(y,DT,-1,Vector2.UP)
		var travel := y.position-previous
		var rear := travel.dot(Vector2(sin(y.shovel.heading),cos(y.shovel.heading)))
		var nose := y.shovel.heading+y.shovel.joint
		var front := travel.dot(Vector2(sin(nose),cos(nose)))
		if rear<-.001:
			backpedals += 1
		steer_difference = steer_difference or absf(front-rear)>.001
		for i in tires.size():
			var signed_roll := (before[i].inverse()*tires[i].basis).get_euler().x
			var progress := front if tires[i].get_parent().name=="Joint" else rear
			check(absf(signed_roll-progress/.39)<.004,"Each axle rolls with its own signed ground movement during a real turn")
	check(backpedals>4 and steer_difference,"Steer reverses axle travel and articulates the front")
