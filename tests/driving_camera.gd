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
	y.zone = 1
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
	check(mounted_step.distance_to(foot_offset)<.02,"Mount does not rotate or reframe the camera")
	settle(w,y)
	var right_before := w.ground_direction(Vector2.RIGHT)
	y.car_heading = PI*.5
	settle(w,y,Vector2.RIGHT)
	check(w.ground_direction(Vector2.RIGHT).is_equal_approx(right_before),"Camera keeps its orientation even while the rider steers")
	settle(w,y)
	check((w.cam.position-Vector3(y.position.x,0,y.position.y)).distance_to(foot_offset)<.02,"Releasing the steering does not start a pan")
	check(y.exit_car(),"Dismount with a free exit")
	settle(w,y)
	check((w.cam.position-Vector3(y.position.x,0,y.position.y)).distance_to(foot_offset)<.02,"Walking still uses the shared frame")
	y.reduced = true
	y.position = y.car_position
	check(y.board_car(),"Mount again with reduced motion")
	y.car_heading = PI
	settle(w,y,Vector2.RIGHT)
	check(w.ground_direction(Vector2.RIGHT).is_equal_approx(right_before),"Reduced motion keeps the same camera while the bike turns")
	check((w.cam.position-Vector3(y.position.x,0,y.position.y)).distance_to(foot_offset)<.02,"Reduced motion also keeps the walking height and distance")
	check(y.exit_car(),"Dismount the bike")
	y.reduced = false
	y.zone = 2
	y.shovel.repaired = true
	y.position = y.shovel.at
	settle(w,y)
	check(y.use_loader(),"Board the actual loader")
	settle(w,y)
	check(w.cam.position.y>8. and w.cam.position.y<foot_offset.y-1.,"Loader retains its own closer view")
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
	print("Driving camera: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
