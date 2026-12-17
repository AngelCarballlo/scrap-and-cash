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
	var old_pixel := project(Vector3(40.,.45,-8.))
	press(old_pixel)
	check(not y.conveyor.enabled,"The old cube position must not activate a belt under the T-02 quote")
	y.conveyor.tick(y,1./60.)
	check(y.stock[12]==7,"The old overlap must not reserve a motor")
	# The original ray can now meet visible hopper hardware. Reset this
	# fixture so the refusal below always starts with two stopped machines.
	y.freight = Yard.Freight.new()
	y.conveyor = Yard.Conveyor.new()
	y.stock[12] = 7
	var by_belt := Yard.Conveyor.PANEL+Vector2(-1.,.55)
	approach(by_belt)
	press(project(world.freight_view.lamps[1].global_position))
	check(not y.conveyor.enabled and y.freight.building<0,"A distant hopper does not operate the nearby belt")
	press(project(world.power_switch.global_position))
	check(y.conveyor.enabled and y.freight.building<0,"The belt is usable even with a broken hopper")
	press(project(world.power_switch.global_position))
	y.cash = 649
	approach(OLD_PANEL)
	var hopper_pixel := project(world.freight_view.lamps[1].global_position)
	check(game._object_at(hopper_pixel)=="freight_1","The hopper resolves to T-02 in this aspect ratio")
	press(hopper_pixel)
	check(y.cash==649 and y.freight.building<0 and not y.conveyor.enabled
		and y.bag[0]==2 and y.stock[12]==7 and game.shift_notice.contains("Faltan"),
		"An unaffordable hopper repair leaves cash, source and inventory untouched")

	y.cash = 680
	approach(OLD_PANEL)
	press(project(world.freight_view.lamps[1].global_position))
	check(y.cash==30 and y.freight.building==1 and y.bag[0]==2 and y.stock[12]==7
		and not y.conveyor.enabled,"The real T-02 touch charges 650 once without running the conveyor")
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(FileAccess.get_file_as_string(game.save_path)))
		and restored.cash==30 and restored.freight.building==1 and restored.stock[12]==7
		and not restored.conveyor.enabled,"The saved repair and stopped conveyor remain independent")
	press(project(world.freight_view.lamps[1].global_position))
	check(y.cash==30 and y.freight.jobs.is_empty(),"A second tap during the build charges nothing")
	y.freight.tick(y,5.,false)
	y.belt = 0
	approach(OLD_PANEL)
	press(project(world.freight_view.lamps[1].global_position))
	check(y.freight.repaired(1) and y.freight.jobs.size()==1 and y.freight.jobs[0].mass==2
		and y.bag[0]==0 and y.cash==30 and y.stock[12]==7,"Repaired T-02 ships bag cargo at no second charge, even without a belt")

	approach(by_belt)
	var belt_pixel := project(world.power_switch.global_position)
	check(game.status_panel.visible and game.status_label.text.contains("Cinta automática") and game.status_label.text.contains("Planta")
		and game._object_at(belt_pixel)=="conveyor","A nearby unowned belt is identified, not sold as a cart repair")
	press(belt_pixel)
	y.conveyor.tick(y,1./60.)
	check(y.stock[12]==7 and not y.conveyor.enabled and y.cash==30,"The unowned belt cannot extract stock or charge")

	y.belt = 1
	approach(by_belt)
	check(game.status_panel.visible and game.status_label.text.contains("Activar envío automático") and game.status_label.text.contains("La Mandíbula"),"The purchased conveyor has its own action")
	press(project(world.power_switch.global_position))
	check(y.conveyor.enabled and y.freight.repaired(1) and y.freight.jobs.size()==1 and y.cash==30,"Only the genuine belt touch toggles the belt")
	y.conveyor.tick(y,1./60.)
	check(y.conveyor.source==12 and y.stock[12]==6,"The authorized belt reserves exactly one motor")
	approach(Yard.Conveyor.PANEL+Vector2(0,1.3))
	press(project(world.power_switch.global_position))
	check(not y.conveyor.enabled and y.conveyor.source==12 and y.stock[12]==6,"Stopping the belt keeps its reserved motor")
	check(restored.restore(JSON.parse_string(FileAccess.get_file_as_string(game.save_path)))
		and restored.freight.repaired(1) and restored.freight.jobs.size()==1 and restored.stock[12]==6
		and restored.conveyor.source==12 and not restored.conveyor.enabled,"An in-flight freight job and a paused motor both survive reload")

	# The relay west of the relocated conveyor still accepts its own sack.
	y.salvage |= 1<<Yard.COAST.RELAY_COMPONENT
	y.bag[0] = 4
	approach(Yard.COAST.RELAY+Vector2(0,1.1))
	check("relay" in game._available_objects() and "conveyor" not in game._available_objects(),
		"The relay apron retains its separate sale target")
	check(y.feed_touched(Yard.Port.RELAY)==4 and y.batch_port==Yard.Port.RELAY
		and y.conveyor.source==12 and y.stock[12]==6,"Relay sale still leaves the paused conveyor batch alone")

	y.zone = 1
	approach(OLD_PANEL)
	check("freight_1" not in game._available_objects() and "conveyor" not in game._available_objects()
		and not y.conveyor.toggle(y),"A save below Central cannot operate either endpoint")
	game.queue_free()
	await frames(2)
	print("T-02 and conveyor ",root.size,": ","FAIL" if failed else "PASS")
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
