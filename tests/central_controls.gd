extends "res://tools/test_input.gd"

const OLD_PANEL := Vector2(40.,-8.)
var y: Yard
var world: Control

func exercise():
	root.size = Vector2i(390,844) if "portrait" in OS.get_cmdline_user_args() else Vector2i(1056,594)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://central-controls-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	game.set_process(false) # Settle the camera without advancing extraction timers.
	y = game.state
	world = game.world
	y.intro_step = Yard.Intro.DONE
	y.day = 8
	y.arms_port_day = 2
	y.central_awake = true
	y.zone = 2
	y.reduced = true
	y.tool = 2
	y.cash = 680
	y.bag[0] = 2
	y.stock[12] = 7
	y.belt = 1

	approach(OLD_PANEL)
	check(game.status_panel.visible and game.status_label.text.contains("650"),"T-02 quotes the work at the original overlap")
	for key in ["conveyor","relay","dismantle"]:
		check(not world.interact_meshes.has(key) and key not in game._available_objects(),"Removed interaction "+key)
	y.cash = 649
	approach(OLD_PANEL)
	var hopper_pixel := project(world.freight_view.lamps[1].global_position)
	check(game._object_at(hopper_pixel)=="freight_1","The hopper resolves to T-02 in this aspect ratio")
	press(hopper_pixel)
	check(y.cash==649 and y.freight.building<0
		and y.bag[0]==2 and y.stock[12]==7 and game.shift_notice.contains("Faltan"),
		"An unaffordable hopper repair leaves cash, source and inventory untouched")

	y.cash = 680
	approach(OLD_PANEL)
	press(project(world.freight_view.lamps[1].global_position))
	check(y.cash==30 and y.freight.building==1 and y.bag[0]==2 and y.stock[12]==7
		,"The real T-02 touch charges 650 once without running the conveyor")
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(FileAccess.get_file_as_string(game.save_path)))
		and restored.cash==30 and restored.freight.building==1 and restored.stock[12]==7
		,"The saved repair remains independent")
	press(project(world.freight_view.lamps[1].global_position))
	check(y.cash==30 and y.freight.jobs.is_empty(),"A second tap during the build charges nothing")
	y.freight.tick(y,5.,false)
	y.belt = 0
	approach(OLD_PANEL)
	press(project(world.freight_view.lamps[1].global_position))
	check(y.freight.repaired(1) and y.freight.jobs.size()==1 and y.freight.jobs[0].mass==2
		and y.bag[0]==0 and y.cash==30 and y.stock[12]==7,"Repaired T-02 ships bag cargo at no second charge, even without a belt")

	y.zone = 1
	approach(OLD_PANEL)
	check("freight_1" not in game._available_objects(),"Locked district")
	game.queue_free()
	await frames(2)
	print("T-02 controls ",root.size,": ","FAIL" if failed else "PASS")
	quit(int(failed))

func approach(point: Vector2) -> void:
	y.position = point
	game.shift_notice_time = 0.
	game.freight_hint_pending = false
	world.snap_camera_next = true
	for i in 3:
		world.update_yard(y,1./60.,y.nearest_site(),Vector2.ZERO)
	game._hud()

func project(point: Vector3) -> Vector2:
	return world.cam.unproject_position(point)*world.size/Vector2(world.viewport.size)+world.global_position

func press(at: Vector2) -> void:
	touch(at,3,true)
	touch(at,3,false)
