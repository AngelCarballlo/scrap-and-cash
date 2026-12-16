extends SceneTree

var game
var out: String

func _initialize() -> void:
	exercise.call_deferred()

func settle(n: int) -> void:
	for i in range(n):
		await process_frame
		await RenderingServer.frame_post_draw

func capture(name_: String) -> void:
	await settle(4)
	var start := Time.get_ticks_usec()
	await settle(8)
	var elapsed := maxi(1,Time.get_ticks_usec()-start)
	var view: SubViewport = game.world.viewport
	print("FRAME ",JSON.stringify({
		"name":name_,"size":str(root.size),"fps_sample":snappedf(8000000./elapsed,.1),
		"nodes":get_node_count(),"static_mib":snappedf(OS.get_static_memory_usage()/1048576.,.1),
		"draw_calls":view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	}))
	var image := root.get_texture().get_image()
	if image == null or image.save_png(out.path_join(name_ + ".png")) != OK:
		push_error("Cannot capture " + name_)
		quit(1)

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/hud-preview"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://hud-preview-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 48732
	game.play_cutscenes = false # This fixture captures gameplay, not videos.
	root.add_child(game)
	game.state.central_awake = true
	await capture("01-inicio")
	game.state.intro_step = game.state.Intro.DONE
	game.state.cash = 320
	game.state.energy = 73
	game.state.bag[0] = 2
	game.state.position = game.state.SHOP
	await capture("02-dia")
	game.shop()
	await capture("03-tienda")
	game._close()
	game.state.position = Vector2(0,8.7)
	game.state.energy = 22
	await capture("05-energia-baja")
	game.guide()
	await capture("06-ajustes")
	game.starter_help()
	await capture("15-guia-indice")
	for page in game.HELP_SECTIONS.size():
		game.starter_help(page)
		await capture("16-guia-%d" % (page+1))
	game._close()
	game.state.phase = "night"
	game.state.watch.begin(game.state)
	game._end_story()
	await capture("04-noche")
	game.state.phase = "day"
	game.state.day = 3
	game.state.zone = 1
	game.state.cash = 3000
	game.state.energy = 100
	game.state.position = game.state.SHOP
	game.shop_tab = "plant"
	game.shop()
	await capture("07-baterias")
	game._close()
	game.state.watch.panels[1] = 0
	game.shop_tab = "security"
	game.shop()
	await capture("08-vallas-tienda")
	game._close()
	game.state.workers = 1
	game.state.worker_clock = 2.
	game.state.position = Vector2(-4.2,5.0)
	await capture("09-robot-recolector")
	game.state.position = game.state.Raids.PORTS[1]+Vector2(1.2,0)
	game.state.watch.panels[1]=3
	await capture("10-valla-malla")
	game.state.watch.upgrade_fence()
	await capture("11-valla-acero")
	game.state.watch.upgrade_fence()
	await capture("12-valla-blindada")
	game.state.day = 1
	game.state.watch.fence_tier = 0
	game.state.watch.panels.assign([3,3,3,3,3,3,3])
	game.state.watch.told = false
	game.state.phase = "night"
	game.state.watch.begin(game.state)
	game.tale_time=5.0
	await capture("21-ladrones-entrada")
	game.tale_time=6.25
	await capture("13-cinematica-rotura")
	game.tale_time=12.4
	await capture("22-ladrones-dentro")
	game._end_story()
	game.state.day=4
	game.state.watch.begin(game.state)
	game.state.watch.advance(game.state,10.0)
	game.state.night_clock=10.0
	await capture("14-enemigos")
	game.state.phase="day"
	game.state.zone=1
	game.state.position=game.state.CAR_HOME+Vector2(1.7,0)
	game.state.cash=2000
	game.state.energy=100
	await capture("17-moto-rota")
	game.state.bag[1] = 1
	game.state.warehouse[2] = 2
	game.vehicle_repair_menu("car")
	await capture("18-reparar-moto")
	game._repair_vehicle("car")
	game.state.board_car()
	game.state.walk(Vector2.RIGHT,.12)
	await capture("19-conduccion")
	for mesh in game.world.interact_meshes["car"]:
		assert(mesh.material_overlay==null,"Occupied motorcycle must not be highlighted")
	game.state.exit_car()
	game.state.position=game.state.Road.GATES[0]+Vector2.RIGHT
	await capture("20-transicion-zona")
	game.state.phase = "day"
	game.state.day = 2
	game.state.zone = 0
	game.state.merchant_intro_seen = false
	game.state.arms_port_day = 0
	game.state.position = game.state.ARMS_PORT
	game.state.cash = 3000
	await capture("22a-mision-puerto")
	game._repair_arms_port()
	game._close()
	game.state.day = 3
	game.state.tick(3.)
	await capture("23-contrabandista")
	game.arms_port_menu()
	await capture("23a-primera-visita")
	game.set_process(false)
	game._advance_merchant_line()
	for frame in 44:
		game.world.update_yard(game.state,1./60.,-1,Vector2.ZERO)
	await capture("23b-esquiva")
	game.set_process(true)
	game._close()
	game.state.merchant_intro_seen = true
	for expression in ["neutral","unsure","angry","happy"]:
		game.state.react(expression)
		game.state.expression_left = 10.
		await capture("C01-"+expression)
	game.state.react("neutral")
	game.arms_port_menu()
	await capture("24-arsenal-tienda")
	for expression in ["neutral","unsure","angry","happy"]:
		game.state.react(expression)
		game.state.expression_left = 10.
		await capture("tienda-"+expression)
	game._close()
	game.state.phase = "night"
	game.state.day = 5
	game.state.watch.arsenal.assign([1,1,1])
	game.state.watch.begin(game.state)
	game.state.watch.advance(game.state,17.0)
	game.state.night_clock = 17.0
	await capture("25-noche-arsenal")
	var boss: Dictionary = game.state.watch.enemies[-1]
	boss.at=Vector2(2,8)
	boss.state="breach"
	boss.panel=3
	boss.slam_pending=true
	boss.windup=.8
	game.state.watch.combat_fx.append({"kind":"boss_warning","a":boss.at,"b":boss.at,"end":game.state.watch.time+.8})
	await capture("26-demoledor")
	game.state.phase="day"
	await settle(2)
	game.state.phase="night"
	game.state.day=10
	game.state.watch.begin(game.state)
	game.state.watch.advance(game.state,16.2)
	game.state.night_clock=16.2
	boss=game.state.watch.enemies[-1]
	boss.at=Vector2(2,8)
	boss.state="inside"
	boss.panel=3
	game.state.watch.combat_fx.append({"kind":"jam","a":boss.at,"b":boss.at,"end":game.state.watch.time+.8})
	await capture("27-arana")
	game.state.phase="day"
	await settle(2)
	game.state.phase="night"
	game.state.day=15
	game.state.watch.begin(game.state)
	game.state.watch.advance(game.state,16.2)
	game.state.night_clock=16.2
	boss=game.state.watch.enemies[-1]
	boss.at=Vector2(2,8)
	boss.state="inside"
	boss.panel=3
	await capture("28-rey")
	game.state.watch._hurt(boss,100,"missile")
	game.state.watch.combat_fx.append({"kind":"blast","a":boss.at,"b":boss.at,"end":game.state.watch.time+.6})
	await capture("29-impacto-misil")
	game.state.phase="day"
	await settle(2)
	game.state.phase="night"
	game.state.day=2
	game.state.watch.begin(game.state)
	game.state.watch.advance(game.state,2.)
	game.state.night_clock=2.
	var target: Dictionary = game.state.watch.enemies[0]
	target.at=Vector2(0,8)
	target.state="inside"
	target.hp=2
	game.state.watch.fire(0,Vector2(-1,8),Vector2(1,8))
	await capture("30-tajo")
	game.selected_arm=1
	var other: Dictionary=game.state.watch.enemies[1]
	other.state="inside"
	other.at=Vector2(1,8)
	other.hp=1
	game.state.watch.fire(1,other.at,other.at)
	await capture("31-metralleta")
	game.state.phase = "day"
	game.state.day = 6
	game.state.zone = 0
	game.state.salvage = 0
	game.state.position = Vector2(10.3,8.1)
	game.state.energy = 100
	game.state.cash = 300
	await capture("32-cofre-cerrado")
	assert(game.state.recover()==4,"Optional chest must open explicitly")
	game._flush_event()
	await capture("33-cofre-abierto")
	game.state.zone = 2
	game.state.position = game.state.shovel.at+Vector2.RIGHT*1.7
	game.state.cash = 1000
	await capture("34-pala")
	for part in game.state.VEHICLE_REPAIR_PARTS["loader"]:
		game.state.warehouse[part] = game.state.VEHICLE_REPAIR_PARTS["loader"][part]
	assert(game.state.use_loader() and game.state.use_loader())
	await capture("35-pala-conduccion")
	assert(game.state.exit_car())
	game.state.zone = 3
	game.state.cash = 18000
	game.state.tool = 3
	game.state.position = game.state.Recovery.PIER
	for part in game.state.VEHICLE_REPAIR_PARTS["V03"]:
		game.state.warehouse[part] = game.state.VEHICLE_REPAIR_PARTS["V03"][part]
	assert(game.state.boat.use(game.state) and game.state.boat.use(game.state))
	await capture("36-barco")
	assert(game.state.boat.use(game.state))
	game.state.position = game.state.COAST.PASS
	assert(game.state.begin_work())
	await capture("37-derrumbe")
	game.state.advance_work(3.)
	game.state.position = game.state.digger.at+Vector2.RIGHT
	for part in game.state.VEHICLE_REPAIR_PARTS["V04"]:
		game.state.warehouse[part] = game.state.VEHICLE_REPAIR_PARTS["V04"][part]
	assert(game.state.digger.use(game.state) and game.state.digger.use(game.state))
	await capture("38-excavadora")
	game.state.digger.use(game.state)
	game.state.position = Vector2(41,-9)
	await capture("Z03-central")
	game.state.position = Vector2(-34,-37)
	await capture("Z04-pecio")
	for location in [Vector2(-49,-6),Vector2(26,-57),Vector2(1.8,-3),Vector2(-39,-28),Vector2(44,-29)]:
		game.state.position=location
		game.world.snap_camera_next=true
		await capture("ruta%d"%int(location.x))
	game.state.position = game.state.Road.GATES[0]+Vector2.RIGHT
	game.state.zone = 0
	game.state.ridge_open = false
	game.state.reduced = false
	game.set_process(false)
	for step in 6:
		game.state.construction = 3.-step*.6
		game.state.zone = 1 if step==5 else 0
		game.world.snap_camera_next = true
		game.world.update_yard(game.state,.016,-1,Vector2.ZERO)
		await capture("puente-%d"%step)
	for gate in [1,2,3]:
		game.state.zone=gate
		game.state.position=game.state.Road.GATES[gate]-game.state.Road.OUT[gate]*1.3
		game.state.construction=1.5
		game.world.snap_camera_next=true
		game.world.update_yard(game.state,.016,-1,Vector2.ZERO)
		await capture("obra%d"%gate)
	game.state.construction=0.
	root.size = Vector2i(600,960)
	game.set_process(true)
	game.state.position = game.state.HOME
	game.state.dog = true
	await capture("Z01-600x960")
	game.set_process(false)
	game.state.zone=3
	game.state.ridge_open=true
	var w = game.world
	w.update_yard(game.state,.016,-1,Vector2.ZERO)
	game.chart()
	await capture("carta")
	w.stretch=false
	w.viewport.size=Vector2i(1350,1040)
	w.viewport.scaling_3d_scale=1.
	w.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	w.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	w.cam.size=109.
	w.cam.far=300.
	var island_center := Vector3(0,0,-27)
	w.cam.position=island_center+Vector3(0,118,66)
	w.cam.look_at(island_center)
	await settle(4)
	w.viewport.get_texture().get_image().save_png(out.path_join("isla.png"))
	game.queue_free()
	await settle(2)
	quit()
