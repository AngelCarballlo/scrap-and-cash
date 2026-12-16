extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func view_scale(w: World,old_fov: float) -> float:
	return tan(deg_to_rad(w.cam.fov)*.5)/tan(deg_to_rad(old_fov)*.5)

func settle(w: World,y: Yard) -> void:
	for i in 48:
		w.update_yard(y,1./60.,-1,Vector2.ZERO)

func exercise() -> void:
	for bounds: Vector2 in [Vector2(390,844),Vector2(1280,720)]:
		var y := Yard.new()
		y.zone = 2
		y.intro_step = Yard.Intro.DONE
		y.car_repaired = true
		y.shovel.repaired = true
		var w := World.new()
		w.size = bounds
		root.add_child(w)
		w.setup(y)
		w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		y.position = y.car_position
		y.car_heading = 0.
		var wide := bounds.x>bounds.y
		var old_walk := 39. if wide else 46.
		settle(w,y)
		check(is_equal_approx(view_scale(w,old_walk),1.28),"Walking shows a wider field than the old 1.10 scale at "+str(bounds))
		var foot_offset := w.cam.position-Vector3(y.position.x,0.,y.position.y)
		var direction := w.ground_direction(Vector2.RIGHT)
		check(y.board_car(),"Mount the repaired bike")
		settle(w,y)
		check(is_equal_approx(view_scale(w,old_walk),1.28),"Bike shares the wider walking lens at "+str(bounds))
		check((w.cam.position-Vector3(y.position.x,0.,y.position.y)).distance_to(foot_offset)<.01,"Bike uses walking height, angle and framing")
		check(w.ground_direction(Vector2.RIGHT).is_equal_approx(direction),"Bike retains walking steering axes")
		check(y.exit_car(),"Dismount the bike")
		settle(w,y)
		check(is_equal_approx(view_scale(w,old_walk),1.28) and w.ground_direction(Vector2.RIGHT).is_equal_approx(direction),"Dismount keeps the shared lens and heading")
		y.position = y.shovel.at
		check(y.use_loader(),"Mount the repaired loader")
		settle(w,y)
		check(is_equal_approx(view_scale(w,old_walk+3.),1.07),"Loader covers 7% more at "+str(bounds))
		check(y.exit_car(),"Dismount the loader")
		settle(w,y)
		y.zone = 3
		y.boat.repaired = true
		y.boat.occupied = true
		y.driving = true
		y.position = Yard.Arch.PORTS[3][2]
		settle(w,y)
		check(is_equal_approx(view_scale(w,old_walk+3.),1.),"Boat's settled lens was not changed")
		w.queue_free()
		await process_frame
	print("Camera framing: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
