extends SceneTree

var game
var out:String
var y
const DOORS := [Vector2(60.6,-1.29),Vector2(-31,-45.14),Vector2(30,-48.24),
	Vector2(-45,30.77),Vector2(62.3,32.07),Vector2(-12.3,-71.88),Vector2(-39.4,-75.73),Vector2(-19.62,31.12)]
const SOLVE := [[0,1,2,0],[],[0,2,0,2,1],
	[0,0,0,1,2],[],[0,0,1,2,2],[0,1,2],[2,0,1]]

func _initialize():
	run.call_deferred()

func frame(label:String):
	game.world.snap_camera_next=true
	var start:=Time.get_ticks_usec()
	for i in 5:
		await process_frame
		await RenderingServer.frame_post_draw
	var ms:float=(Time.get_ticks_usec()-start)/5000.
	var viewport:SubViewport=game.world.viewport
	print(label," avg ms ",ms," draw calls ",viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	var shot:=root.get_texture().get_image()
	if shot==null or shot.save_jpg(out.path_join(label+".jpg"),.93)!=OK:
		quit(1)

func run():
	var args:=OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(390,844) if args[1]=="portrait" else Vector2i(1056,594)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.state.field.seed_value=61374
	game.save_path="user://workshop-preview-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	y=game.state
	y.zone=3
	y.ridge_open=true
	y.boat.repaired=true
	y.day=6
	y.day_clock=y.DAY_LIMIT*.3
	y.arms_port_day=2
	y.central_awake=true
	y.intro_step=y.Intro.DONE
	y.tool=3
	y.belt=1
	y.energy=100
	await process_frame
	y.position=Vector2(39.8,-7.2)
	await frame("central-patio")
	y.position=Vector2(-46.,-6.57)
	await frame("bombeo-01-inundado")
	y.position=y.Pump.RETURN
	await frame("bombeo-02-estacion")
	y.enter_pump()
	await frame("bombeo-03-interior")
	y.room_position=y.Pump.EAST
	y.operate_pump("pump_rake")
	await frame("bombeo-04-rejilla")
	y.room_position=y.Pump.WEST
	for k in 3:
		y.operate_pump("pump_wheel")
		await frame("bombeo-0%d-giro"%(k+5))
	y.leave_pump()
	game.world.pump_apron.pending=false
	game.world.pump_apron.shot=0.
	y.position=Vector2(-46.,-6.57)
	await frame("bombeo-08-seco")
	y.position=Vector2(-46.,-8.1)
	await frame("bombeo-09-paso")
	for id in DOORS.size():
		y.position=DOORS[id]+Vector2.DOWN*.48
		await frame("%02d-puerta"%id)
		y.position=y.COAST.CACHES[y.Siding.CACHES[id]][0]+Vector2.DOWN*1.14
		await frame("%02d-bloqueado"%id)
		y.position=DOORS[id]+Vector2.DOWN*.48
		if not y.enter_siding(id):
			push_error("Cannot enter "+str(id))
			quit(1)
			return
		await frame("%02d-interior"%id)
		var modern:=args[2]!="before"
		if modern and id==y.Siding.LOFT:
			# Attach the actual hook and walk the marked central haul aisle.
			y.room_position=y.Siding.LOFT_HOOK
			if not y.operate_station(0):
				push_error("Cannot attach the Aparejos hook")
				quit(1)
				return
			for step in 80:
				y.walk_inside(Vector2.RIGHT,1./60.)
				if y.station_open(id):
					break
		elif modern and id==y.Siding.LIGHT:
			# From the entry at the centre, walk across the optical floor mark.
			for step in 30:
				y.walk_inside(Vector2.UP,1./60.)
				if y.station_open(id):
					break
		var solution:Array=SOLVE[id] if modern else [[0,2,1,1],[0,0,2,2,1],[1,1,1,0,0,2,2],[0,0,1,1,2,2],[1,1,2],[0,0,1,2,2,2],[2,2,1,0,0,0],[2,2,2,1,1,0]][id]
		for i in solution.size():
			var slot:int=solution[i]
			y.room_position=y.Siding.controls(id)[slot]
			if not y.operate_station(slot):
				push_error("Station %d rejected control %d on step %d"%[id,slot,i])
				quit(1)
				return
			if id==0:
				await frame("00-conexion-%d"%i)
		if not y.station_open(id):
			push_error("Station %d still has a closed reward (circuit %d)"%[id,y.circuits[id]])
			quit(1)
			return
		await frame("%02d-resuelto"%id)
		y.leave_siding()
		for i in 2:
			await process_frame
		game.world.siding.remaining=.42
		await frame("%02d-acceso"%id)
		game.world.siding.remaining=0.
		y.position=y.COAST.CACHES[y.Siding.CACHES[id]][0]+Vector2.DOWN*1.14
		await frame("%02d-recompensa"%id)
	quit()
