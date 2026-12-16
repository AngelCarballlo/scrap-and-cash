extends "res://tools/test_input.gd"
const Save := preload("res://scripts/local_save.gd")
const STAND := Vector2(60.6,-.24)
const PANEL := Vector2(43.4,-9.98)
var y
var w

func screen(point:Vector3) -> Vector2:
	return w.global_position+w.cam.unproject_position(point)*w.size/Vector2(w.viewport.size)

func target(key:String) -> Vector2:
	var mesh:MeshInstance3D = w.interact_meshes[key][0]
	var at := screen(mesh.to_global(mesh.get_aabb().get_center()))
	check(game.get_global_rect().has_point(at) and game._object_at(at)==key,"Tap "+key+" at "+str(at)+" got "+game._object_at(at))
	return at

func tap(at:Vector2):
	touch(at,7,true)
	emulated_mouse(at,true)
	touch(at,7,false)
	emulated_mouse(at,false)

func drag(at:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=7
	e.position=at
	root.push_input(e,true)

func cancel(at:Vector2):
	var e:=InputEventScreenTouch.new()
	e.index=7
	e.position=at
	e.canceled=true
	root.push_input(e,true)

func settle():
	await frames(2)
	for i in 175:
		if game.route.path.is_empty():
			break
		await frames(1)
	await frames(2)

func verify_save(kind:int):
	var copy:=Yard.new()
	check(Save.read(game.save_path,copy) and copy.belt_reserve==kind and not copy.indoors and copy.position.is_equal_approx(y.position),"Reload exterior, filter "+str(kind))
	check(copy.salvage==y.salvage and copy.pump_stage==y.pump_stage and copy.cleared==y.cleared and y.bag==copy.bag and copy.stock==y.stock and copy.field.seed_value==y.field.seed_value,"Unchanged masks, bag and stock")

func arrive(p:Vector2):
	y.position=p
	w.snap_camera_next=true
	await frames(3)

func photo(_name:String):
	pass

func start():
	var flags:=OS.get_cmdline_user_args()
	root.size=Vector2i(320,568) if "small" in flags else Vector2i(390,844) if "portrait" in " ".join(flags) else Vector2i(1056,594)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.state.field.seed_value=61374
	game.save_path="user://siding-touch-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	y=game.state
	w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	y.zone=2
	y.day=6
	y.day_clock=Yard.DAY_LIMIT*.3
	y.arms_port_day=2
	y.central_awake=true
	y.intro_step=Yard.Intro.DONE
	y.belt=1
	y.tool=2
	# Build storage through the same progression gate the live game uses.
	y.position = Yard.Civic.WAREHOUSE
	for part: int in y.civic.recipe("warehouse"):
		y.bag[part] += y.civic.recipe("warehouse")[part]
	check(y.kg()<=y.capacity() and y.civic.build(y,"warehouse"),"Fixture legally opens storage")
	y.bag[6]=1
	y.warehouse[7]=1
	var locked:Dictionary=y.snapshot()
	locked.civic.built=0
	check(not Yard.new().restore(locked),"Locked warehouse cannot contain an alternator")
	y.pump_stage=1
	y.jump_boots=1
	y.stock.fill(0)
	for i in range(12,18):
		y.stock[i]=1
	y.stock[12]=2
	await arrive(STAND)
	for k in [6,7,8]:
		print("PATTERN ",k,": ",w.batches.part(w,k).get_aabb())

func exercise():
	await start()
	await photo("01-door")
	if not w.interact_meshes.has("siding_door"):
		check(false,"No entrance on the south apron of SwitchHouse")
		await finish()
		return
	var stop:Vector2=y.position
	tap(target("siding_door"))
	await frames(3)
	check(y.in_siding and y.indoors and not y.at_bed() and not game.intro_card.visible,"Substation, not the cabin")
	verify_save(-1)
	var sockets:Array[Vector2]=[]
	for i in 4:
		sockets.append(screen(w.siding_room.anchor(i)))
		check(game._object_at(sockets[i])=="siding_"+str(i),"Tap pad "+str(i))
		if i>0:
			check(sockets[i].distance_to(sockets[i-1])>51.,"One finger fits between detents")
	print("SLOTS ",sockets)
	await photo("02-room")
	var here:Vector2=y.room_position
	tap(sockets[1])
	await settle()
	check(y.belt_reserve==6 and here.distance_to(y.room_position)>1.1 and y.stock[12]==2 and y.stock[16]==1,"Tap approaches, then guards both sites with belt off")
	verify_save(6)
	await photo("03-motor")
	var at:Vector2=y.room_position
	touch(sockets[1],7,true)
	drag(sockets[3])
	touch(sockets[0],9,true)
	touch(sockets[0],9,false)
	await frames(3)
	check(y.belt_reserve==6 and y.room_position==at and game.move_finger==7,"Drag preview has no side effects")
	await photo("04-preview")
	cancel(sockets[3])
	await frames(2)
	check(game.move_finger==-2 and y.belt_reserve==6 and y.room_position==at,"Cancelled drag")
	touch(sockets[1],7,true)
	drag(Vector2(4,4))
	touch(Vector2(4,4),7,false)
	check(y.belt_reserve==6,"Release off rail")
	touch(sockets[1],7,true)
	drag(sockets[3])
	touch(sockets[3],7,false)
	await settle()
	check(y.belt_reserve==8,"Drag across two samples")
	verify_save(8)
	await photo("05-plate")
	tap(sockets[3])
	check(y.belt_reserve==-1,"A tap on the jaw releases it")
	tap(sockets[2])
	check(y.belt_reserve==7,"Select alternator with one tap")
	touch(sockets[2],7,true)
	drag(sockets[0])
	touch(sockets[0],7,false)
	check(y.belt_reserve==-1,"Return to cradle")
	tap(sockets[1])
	touch(sockets[1],7,true)
	drag(sockets[2])
	game._notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var clock:float=y.day_clock
	await frames(3)
	game._notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	touch(sockets[2],7,false)
	check(y.belt_reserve==6 and y.day_clock==clock and game.move_finger==-2,"Background drops drag without a tick")
	touch(sockets[1],7,true)
	drag(sockets[3])
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await frames(3)
	check(y.day_clock==clock and game.move_finger==-2 and w.siding_room.preview<0.,"Loss of window focus cancels the jaw")
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	touch(sockets[3],7,false)
	await frames(2)
	check(y.day_clock>clock and y.belt_reserve==6,"Stale release cannot change the saved detent after refocus")
	verify_save(6)
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and not w.siding_room.visible and y.position.is_equal_approx(stop),"Exit where the robot entered")
	await photo("06-out")
	await arrive(PANEL)
	await photo("07-retained")
	tap(screen(w.power_switch.global_position))
	await frames(6)
	check(y.conveyor.source==13 and y.stock[12]==2 and y.stock[16]==1,"Power switch extracts the first alternator")
	await photo("08-flight")
	tap(screen(w.power_switch.global_position))
	verify_save(6)
	var copy:=Yard.new()
	check(Save.read(game.save_path,copy) and copy.conveyor.source==13 and not copy.conveyor.enabled,"Paused in flight on disk")
	check(copy.conveyor.toggle(copy),"Real switch after reload")
	for i in 510:
		copy.tick(1./60.)
	check(copy.cash==84 and copy.mass_total==8 and copy.stock[12]==2 and copy.stock[16]==1,"After reload only one alternator sold")
	print("SOLD ",copy.cash," motors=",copy.stock[12],"/",copy.stock[16]," flight=",copy.conveyor.source)
	await arrive(stop)
	y.reduced=true
	tap(target("siding_door"))
	await frames(4)
	check(y.in_siding and y.belt_reserve==6,"Second visit")
	y.day_clock=Yard.DAY_LIMIT-.01
	await frames(3)
	check(y.phase=="night" and y.passive_watch and not y.indoors and not y.in_siding and y.position.is_equal_approx(stop) and not w.siding_room.visible,"Night returns to safe exterior")
	await finish()

func finish():
	game.queue_free()
	await frames(3)
	print("C1 touch ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
