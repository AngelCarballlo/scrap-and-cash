extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://clearance-%s.json"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var y = game.state
	y.day = 3
	y.arms_port_day = 2
	y.visit_time = 3.
	y.intro_step = y.Intro.DONE
	y.position = y.ARMS_PORT
	var dock: Node3D = game.world.arms_dock
	var boat: Node3D = game.world.arms_merchant
	game.play_cutscenes = true
	game._screen("merchant")
	# Project the rendered meshes into the pier's local frame, including
	# fenders, handrails, captain and rolled hull. Z separates both groups.
	var local := dock.global_transform.affine_inverse()
	var edge := -INF
	var moving: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in dock.find_children("*","MeshInstance3D",true,false):
		if boat.is_ancestor_of(mesh):
			moving.append(mesh)
		elif mesh.is_visible_in_tree():
			edge = maxf(edge,(local * mesh.global_transform * mesh.get_aabb()).end.z)
	var gap := INF
	var last := INF
	for frame in 362:
		if frame==361:
			game._finish_opening()
		elif frame>0:
			game.cinema.advance(1./30.)
		if not boat.is_visible_in_tree() or boat.position.z>last+.001:
			printerr("Boat vanished or reversed at frame ",frame)
			quit(1)
			return
		last = boat.position.z
		for mesh in moving:
			var bounds := local * mesh.global_transform * mesh.get_aabb()
			gap = minf(gap,bounds.position.z-edge)
	print("Dock edge ",edge," minimum hull/crew clearance ",gap)
	game.queue_free()
	await process_frame
	quit(int(not is_finite(gap) or gap<.15 or gap>.30))
