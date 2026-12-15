extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func settle(w: World,y: Yard,movement := Vector2.ZERO) -> void:
	for i in 90:
		w.update_yard(y,1./60.,-1,movement)

func exercise() -> void:
	var y := Yard.new()
	var w := World.new()
	w.size = Vector2(320,568)
	root.add_child(w)
	w.setup(y)
	y.car_repaired = true
	y.position = y.car_position
	y.car_heading = 0.
	settle(w,y)
	var foot_offset := w.cam.position-Vector3(y.position.x,0,y.position.y)
	check(y.board_car(),"Mount the actual repaired bike")
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	var mounted_step := w.cam.position-Vector3(y.position.x,0,y.position.y)
	check(mounted_step.distance_to(foot_offset)>0.01 and mounted_step.distance_to(foot_offset)<2.,"Mount begins a pan, not a cut")
	settle(w,y)
	var ride_offset := w.cam.position-Vector3(y.position.x,0,y.position.y)
	check(ride_offset.y>2.6 and ride_offset.y<4.2 and ride_offset.z< -3.,"Bike sits low behind the rider rather than looking down")
	var down_angle := rad_to_deg(asin(clampf(w.cam.basis.z.y,-1.,1.)))
	check(down_angle>12. and down_angle<w.cam.fov*.5-5.,"Rider has road depth and horizon inside the frame")
	var rider := w.cam.unproject_position(Vector3(y.position.x,1.15,y.position.y))
	check(rider.y/float(w.viewport.size.y)>.62 and rider.y/float(w.viewport.size.y)<.9,"Rider sits below center with visible road ahead: %f" % (rider.y/float(w.viewport.size.y)))
	y.car_heading = PI*.5
	settle(w,y,Vector2.RIGHT)
	check((w.cam.position.x-y.position.x)<-3., "Camera follows behind the new heading before releasing the held turn")
	var start_heading := y.car_heading
	var backwards := Vector2(-1.,0.)
	y.reverse_input = true
	for i in 45:
		y._ride(backwards,1./60.)
		w.update_yard(y,1./60.,-1,backwards)
	check(y.bike_speed<-.05 and absf(angle_difference(start_heading,y.car_heading))<.09,"Sustained reverse rolls back without turning the bike around")
	check(w.cam.position.x-y.position.x>3.,"While reversing the camera shows the space behind the bike")
	y.reverse_input = false
	y._ride(Vector2.ZERO,1./15.)
	settle(w,y)
	check(w.cam.position.x-y.position.x< -3.,"Releasing reverse restores the forward view")
	check(y.exit_car(),"Dismount with a free exit")
	var before_exit := w.cam.position
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(w.cam.position.distance_to(before_exit)<3.,"Dismount pans back instead of snapping")
	settle(w,y)
	var back_on_foot := w.cam.position-Vector3(y.position.x,0,y.position.y)
	check(back_on_foot.distance_to(foot_offset)<.1,"Walking framing is restored")
	y.reduced = true
	y.position = y.car_position
	check(y.board_car(),"Mount again with reduced motion")
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(w.cam.position.y<foot_offset.y-3.,"Reduced motion changes frame immediately without a pan")
	y.car_heading = PI
	w.update_yard(y,1./60.,-1,Vector2.RIGHT)
	check(w.cam.position.z-y.position.y>3.,"Reduced motion reframes behind the bike even while steering")
	check(y.exit_car(),"Dismount the bike")
	y.reduced = false
	y.zone = 1
	y.shovel.repaired = true
	y.position = y.shovel.at
	settle(w,y)
	check(y.use_loader(),"Board the actual loader")
	settle(w,y)
	check(w.cam.position.y>8. and w.cam.position.y<foot_offset.y-1.,"Loader pans closer, but stays higher than the bike")
	y.shovel.heading = PI*.5
	settle(w,y,Vector2.RIGHT)
	check(w.cam.position.x-y.position.x< -4.,"Loader keeps its elevated view but follows a held turn")
	y.reverse_input = true
	for i in 50:
		y._ride(Vector2.LEFT,1./60.)
		w.update_yard(y,1./60.,-1,Vector2.LEFT)
	check(y.shovel.speed<-.05 and y.shovel.heading>1.45 and y.shovel.heading<1.7,"Loader can hold reverse without a U-turn")
	check(w.cam.position.x-y.position.x>4.,"Loader looks behind while backing up")
	check(y.exit_car(),"Dismount the loader")
	# Main's sunset/blackout must keep priority over the ride shot.
	y.position = y.car_position
	y.intro_step = Yard.Intro.DONE
	y.day_clock = y.DAY_LIMIT*.48
	check(y.board_car(),"Mount the bike before the shift ends")
	settle(w,y)
	var sky := w.env.sky.sky_material as ProceduralSkyMaterial
	var noon := sky.sky_horizon_color
	y.day_clock = y.DAY_LIMIT*.98
	settle(w,y)
	check(w.env.background_mode==Environment.BG_SKY and not sky.sky_horizon_color.is_equal_approx(noon),"Daytime sky keeps the new horizon and follows main's sunset lighting")
	y._open_night(true)
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(y.blackout_left>0. and w.worker.visible and not w.bike_seated and w.ride_pan==0.,"Blackout shows the robot's fall on the ground, not the seated rider or drive camera")
	check(w.env.background_mode==Environment.BG_COLOR and w.cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"Blackout keeps its own framing")
	y.blackout_left = 0.
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(w.cam.projection==Camera3D.PROJECTION_ORTHOGONAL and not w.worker.visible and not w.bike_seated,"Guard mode takes the overhead camera after blackout")
	await check_held_touch()
	print("Driving camera: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))


func check_held_touch() -> void:
	root.size = Vector2i(390,844)
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://drive-camera-test-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	for i in 6:
		await process_frame
	game.set_process(false)
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.car_repaired = true
	y.position = y.car_position
	y.car_heading = 0.
	check(y.board_car(),"Mount the bike in the real main scene")
	settle(game.world,y)
	var start := Vector2(192,400)
	var touch := InputEventScreenTouch.new()
	touch.position = start
	touch.index = 3
	touch.pressed = true
	game._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = start+Vector2(38.,-23.)
	game._input(drag)
	for i in 65:
		game._process(1./60.)
	var fov_heading: Vector3 = game.world.cam.global_basis.z
	check(game.move_finger==3 and game.dragged,"The actual touch is still held during the turn")
	check(absf(angle_difference(y.car_heading,-1.03))<.14,"Camera rotation does not rotate a held input into an endless turn")
	check(absf(fov_heading.x)>.50,"Gameplay camera has already turned before finger release")
	touch.pressed = false
	touch.position = drag.position
	game._input(touch)
	check(game.move_finger==-2,"The real release clears the gesture")
	var heading_before: float = y.car_heading
	var free_space := Vector2(-8.,5.)
	y.position = free_space
	y.car_position = free_space
	y.bike_speed = 0.
	touch.pressed = true
	touch.position = start
	game._input(touch)
	drag.position = start+Vector2(0.,38.)
	game._input(drag)
	for i in 65:
		game._process(1./60.)
	var backwards := -Vector2(sin(heading_before),cos(heading_before))
	var camera_back := Vector2(game.world.cam.global_basis.z.x,game.world.cam.global_basis.z.z).normalized()
	check(game.move_finger==3 and y.reverse_input and y.bike_speed<-.05
		and (y.position-free_space).dot(backwards)>.3 and camera_back.dot(backwards)<-.9,
		"Holding a real backward gesture moves in reverse and shows the path behind")
	game.queue_free()
	await process_frame
