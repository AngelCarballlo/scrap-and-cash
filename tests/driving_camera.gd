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
	var right_before := w.ground_direction(Vector2.RIGHT)
	y.car_heading = PI*.5
	settle(w,y,Vector2.RIGHT)
	check(w.ground_direction(Vector2.RIGHT).dot(right_before)>.98,"A held steering input keeps the same ground direction")
	settle(w,y)
	check((w.cam.position.x-y.position.x)< -3.,"Camera catches up behind the new heading when the input is released")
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
	var reduced_right := w.ground_direction(Vector2.RIGHT)
	y.car_heading = PI
	settle(w,y,Vector2.RIGHT)
	check(w.ground_direction(Vector2.RIGHT).dot(reduced_right)>.98,"Reduced motion preserves the direction of a held input")
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	check(w.cam.position.z-y.position.y>3.,"Reduced motion instantly reframes behind the bike on release")
	check(y.exit_car(),"Dismount the bike")
	y.reduced = false
	y.zone = 1
	y.shovel.repaired = true
	y.position = y.shovel.at
	settle(w,y)
	check(y.use_loader(),"Board the actual loader")
	settle(w,y)
	check(w.cam.position.y>8. and w.cam.position.y<foot_offset.y-1.,"Loader pans closer, but stays higher than the bike")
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
