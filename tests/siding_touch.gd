extends "res://tools/test_input.gd"

const S := Yard.Siding
const Route := preload("res://scripts/route.gd")
var y:Yard
var w

func screen(point:Vector3) -> Vector2:
	return w.global_position+w.cam.unproject_position(point)*w.size/Vector2(w.viewport.size)

func tap(at:Vector2):
	touch(at,7,true)
	emulated_mouse(at,true)
	touch(at,7,false)
	emulated_mouse(at,false)

func target(key:String) -> Vector2:
	var mesh:MeshInstance3D = w.interact_meshes[key][0]
	var at := screen(mesh.to_global(mesh.get_aabb().get_center()))
	check(game.get_global_rect().has_point(at) and game._object_at(at)==key,"Tap "+key+" at "+str(at)+" got "+game._object_at(at))
	return at

func settle():
	await frames(2)
	for i in 175:
		if game.route.path.is_empty():
			break
		await frames(1)
	await frames(2)

func start():
	var flags:=OS.get_cmdline_user_args()
	root.size=Vector2i(320,568) if "small" in flags else Vector2i(390,844) if "portrait" in flags else Vector2i(1056,594)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.state.field.seed_value=61374
	game.save_path="user://workshop-touch-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	y=game.state
	w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	y.zone=3
	y.ridge_open=true
	y.boat.repaired=true
	y.day=6
	y.day_clock=Yard.DAY_LIMIT*.3
	y.arms_port_day=2
	y.central_awake=true
	y.intro_step=Yard.Intro.DONE
	y.tool=3
	y.energy=0

func exercise():
	await start()
	for id in S.DOORS.size():
		y.position=S.DOORS[id]+Vector2.DOWN*.48
		w.snap_camera_next=true
		await frames(4)
		check(S.at_door(y,id),"Door "+str(id))
		tap(target("workshop_%d"%id))
		await frames(4)
		check(y.in_siding and y.station==id,"Enter "+str(id))
		if y.station!=id:
			break
		var slot:int = 0 if S.ORDERS[id].is_empty() else S.ORDERS[id][0]
		var point := screen(w.siding_room.knobs[slot].global_position)
		check(game._object_at(point)=="siding_%d"%slot,"Visible control "+str(id))
		tap(point)
		await settle()
		check(y.circuits[id]!=0,"Tap engages one control "+str(id))
		tap(target("siding_exit"))
		await settle()
		check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe exit "+str(id))
	game.queue_free()
	await frames(2)
	print("Industrial touch ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
