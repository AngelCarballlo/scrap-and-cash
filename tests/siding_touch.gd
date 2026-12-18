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
		if id==S.LOFT:
			check(w.siding_room.knobs.size()==1,"Aparejos has one hook, no crank taps")
			var start_x:float=w.siding_room.device.position.x
			var hook:=screen(w.siding_room.knobs[0].global_position)
			check(game._object_at(hook)=="siding_0","Visible hook")
			tap(hook)
			await settle()
			check(w.siding_room.haul_rope.visible,"Rope visibly attached")
			# The winding wing shares the haul aisle's depth, not its track.
			for at:Vector2 in [Vector2(S.LOFT_HOOK.x,3.34),Vector2(3.43,3.34),Vector2(3.43,2.54)]:
				tap(screen(S.ORIGIN+Vector3(at.x,0.,at.y)))
				await settle()
			var side_pull:=y.loft_pull
			tap(screen(S.ORIGIN+Vector3(4.05,0.,2.54)))
			await settle()
			check(y.room_position.distance_to(Vector2(4.05,2.54))<.20,"Touch can walk inside the winding wing")
			check(is_equal_approx(y.loft_pull,side_pull) and not w.siding_room.haul_rope.visible,
				"Winding wing does not pull the load or draw the rope through its partition")
			for at:Vector2 in [Vector2(4.05,3.34),Vector2(S.LOFT_HOOK.x,3.34),S.LOFT_HOOK]:
				tap(screen(S.ORIGIN+Vector3(at.x,0.,at.y)))
				await settle()
			check(w.siding_room.haul_rope.visible,"Returning to the main aisle keeps the hook attached")
			tap(screen(S.ORIGIN+Vector3(.25,0.,S.LOFT_HOOK.y)))
			await settle()
			check(w.siding_room.device.position.x>start_x+.50 and not y.station_open(id),"Load slides on the rail")
			tap(screen(S.ORIGIN+Vector3(S.LOFT_STOP+.15,0.,S.LOFT_HOOK.y)))
			await settle()
			check(y.station_open(id) and not w.siding_room.haul_rope.visible,"Loft completion releases rope")
			tap(target("siding_exit"))
			await settle()
			check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe loft exit")
			await frames(140)
			continue
		if id==S.LIGHT:
			check(w.siding_room.knobs.is_empty(),"Optics uses the floor marks, not three tap targets")
			check(screen(w.siding_room.notice.global_position).y>59.,"Optics heading clears the HUD band")
			var mark:=S.OPTICS_MARK
			var reticle_center:=S.Faro.SIGHT_FACE
			var entry_pin:Vector3=w.siding_room.sight_pin.position
			check(entry_pin.y<reticle_center.y-.22,"Reticle not aligned at central entrance")
			tap(screen(S.ORIGIN+Vector3(0.,0.,mark.y+.48)))
			await settle()
			var middle_pin:Vector3=w.siding_room.sight_pin.position
			check(not y.station_open(id) and middle_pin.y>entry_pin.y+.08 and middle_pin.y<reticle_center.y-.06,"Reticle follows straight walking before unlocking")
			tap(screen(S.ORIGIN+Vector3(.66,0.,mark.y)))
			await settle()
			check(not y.station_open(id),"Walking to the side of the sightline keeps the lamp off")
			tap(screen(S.ORIGIN+Vector3(mark.x,0.,mark.y)))
			await settle()
			check(y.station_open(id),"Walking to the floor mark switches on the lamp")
			var aligned_pin:Vector3=w.siding_room.sight_pin.position
			check(aligned_pin.is_equal_approx(reticle_center),"Reticle centered on the sight receiver after alignment")
			tap(target("siding_exit"))
			await settle()
			check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe optics exit")
			# Let the existing exterior reveal finish before moving to the next fixture.
			await frames(140)
			continue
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
