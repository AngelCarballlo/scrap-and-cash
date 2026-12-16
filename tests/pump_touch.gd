extends "res://tools/test_input.gd"

const Pump = preload("res://scripts/pump_station.gd")
const Save = preload("res://scripts/local_save.gd")

func screen(point:Vector3) -> Vector2:
	var w=game.world
	return w.global_position+w.cam.unproject_position(point)*w.size/Vector2(w.viewport.size)

func spot(key:String) -> Vector2:
	var mesh:MeshInstance3D=game.world.interact_meshes[key][0]
	var p:=screen(mesh.global_position)
	check(game.world.get_global_rect().has_point(p) and game._object_at(p)==key,key+" not tappable at "+str(p))
	return p

func tap(at:Vector2):
	touch(at,7,true)
	emulated_mouse(at,true)
	touch(at,7,false)
	emulated_mouse(at,false)

func drag(at:Vector2,move:Vector2,canceled:=false):
	touch(at,7,true)
	var e:=InputEventScreenDrag.new()
	e.index=7
	e.position=at+move
	root.push_input(e,true)
	var up:=InputEventScreenTouch.new()
	up.index=7
	up.position=e.position
	up.canceled=canceled
	root.push_input(up,true)

func settle():
	await frames(2)
	for step in 280:
		if game.route.path.is_empty():
			break
		await frames(1)
	await frames(2)

func walk_to_middle():
	tap(screen(Pump.ORIGIN+Vector3(.0,0.,1.4)))
	await settle()
	check(game.state.room_position.distance_to(Vector2(0.,1.4))<.2,"Bridge traversable")

func checkpoint(stage:int):
	var copy:=Yard.new()
	check(Save.read(game.save_path,copy) and copy.pump_stage==stage and not copy.indoors and copy.position.is_equal_approx(Pump.RETURN),"Disk checkpoint stage "+str(stage))

func exercise():
	var portrait:bool="portrait" in OS.get_cmdline_user_args()
	root.size=Vector2i(390,844) if portrait else Vector2i(1056,594)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.state.field.seed_value=48732
	game.save_path="user://pump-touch-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	var y:Yard=game.state
	var w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	y.zone=1
	y.day=4
	y.arms_port_day=2
	y.central_awake=true
	y.intro_step=Yard.Intro.DONE
	y.position=Vector2(-61.35,5.6)
	y.jump_boots=1
	w.snap_camera_next=true
	await frames(3)
	check("pump_door" not in game._available_objects(),"No distance highlight")
	tap(spot("pump_door"))
	await settle()
	check(not y.indoors and y.near(Pump.DOOR) and "pump_door" in game._available_objects(),"Approach without auto entering")
	var hatch:=spot("pump_door")
	touch(hatch,7,true)
	await frames(20)
	check(not y.indoors and not game.jump_armed,"Holding door does not arm jump")
	touch(hatch,7,false)
	await frames(3)
	check(y.in_pump and game.move_finger==-2 and not game.intro_card.visible and not game.status_panel.visible,"Enter on release; no cabin panel")
	checkpoint(0)
	check(game._object_at(screen(w.pump_room.wheel.global_position))!="pump_wheel","Wheel disengaged")
	tap(spot("pump_rake"))
	await settle()
	check(y.pump_stage==1 and y.room_position.distance_to(Pump.EAST)<.14,"Approach and lift")
	checkpoint(1)
	await walk_to_middle()
	tap(spot("pump_wheel"))
	await settle()
	check(y.pump_notch==1 and y.pump_stage==1,"One tap, one notch")
	drag(spot("pump_wheel"),Vector2(70.,.0),true)
	await frames(2)
	check(y.pump_notch==1 and game.move_finger==-2,"Cancelled turn")
	var time:float=y.day_clock
	var motion:float=w.pump_room.time
	game.guide()
	await frames(7)
	check(y.day_clock==time and motion==w.pump_room.time,"Pause stops machines and clock")
	game._close()
	game._notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	await frames(5)
	check(y.day_clock==time and motion==w.pump_room.time,"Background pause freezes equipment")
	game._notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	drag(spot("pump_wheel"),Vector2(55.,.0))
	await frames(3)
	check(y.pump_stage==2 and game._available_objects().is_empty(),"Snap and disengage")
	checkpoint(2)
	await walk_to_middle()
	tap(spot("pump_exit"))
	await settle()
	check(not y.indoors and y.position==Pump.RETURN and w.pump_apron.shot>0. and not w.pump_room.visible,"Return to threshold with first-use reveal")
	await frames(50)
	check(w.pump_apron.cutaway(),"T-01 reveal")
	var before:=y.position
	tap(game.size*.55)
	await frames(2)
	check(w.pump_apron.shot==0. and game.route.path.is_empty() and y.position==before,"Skip with no remote route")
	y.fast_render=true
	y.reduced=true
	tap(spot("pump_door"))
	await frames(4)
	check(y.in_pump and w.pump_room.rubbish.position.x>5. and w.pump_room.fluids[0].scale.y==w.pump_room.fluids[1].scale.y and not w.pump_room.overflow.visible,"No replay on reduced-motion return")
	y.day_clock=Yard.DAY_LIMIT-.015
	await frames(3)
	check(y.phase=="night" and y.passive_watch and not y.indoors and not w.pump_room.visible and w.pump_apron.shot==0.,"Darkness takes priority")
	game.queue_free()
	await frames(3)
	print("Pump touch ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
