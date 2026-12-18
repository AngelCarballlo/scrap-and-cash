extends "res://tools/test_input.gd"

const Raid := preload("res://scripts/yard_raids.gd")
const SEED := 41875
var metadata_only := false

func cycle() -> void:
	await process_frame
	if not metadata_only:
		await RenderingServer.frame_post_draw

func step_to(y: Yard, tick: int) -> void:
	for i in 1261:
		if y.phase!="night" or roundi(y.watch.time/Raid.STEP)>=tick:
			return
		y.tick(Raid.STEP)
	check(false,"Bounded fixed-step progression")

func format_point(p: Vector2) -> Array:
	return [p.x,p.y]

func pixel(p: Vector3) -> Vector2:
	var w = game.world
	var q: Vector2 = w.cam.unproject_position(p)*w.size/Vector2(w.viewport.size)+w.global_position
	return q*Vector2(root.size)/game.get_viewport_rect().size

func exercise():
	var args := OS.get_cmdline_user_args()
	if args.size() not in [4,5]:
		quit(2)
		return
	var arm: String = args[0]
	var layout: String = args[1]
	var motion: String = args[2]
	var out: String = args[3]
	metadata_only = args.size()==5 and args[4]=="state-only"
	if arm not in ["A","B"] or layout not in ["wide","compact"] or motion not in ["normal","reduced"] or not DirAccess.dir_exists_absolute(out) or (DisplayServer.get_name()=="headless")!=metadata_only:
		quit(2)
		return
	var dims := Vector2i(1056,594) if layout=="wide" else Vector2i(320,568)
	root.size = dims
	seed(SEED)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://spider-native-fixture-only.json"
	game.state.field.seed_value = SEED
	game.state.fast_render = true
	root.add_child(game)
	game.set_process(false)
	await cycle()
	await cycle()
	var y: Yard = game.state
	var w = game.world
	if metadata_only:
		w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	check(root.size==dims,"Exact native drawable size")
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.arms_port_day = 2
	y.zone = 2
	y.day = 10
	y.position = Yard.REST
	y.cash = 1500
	y.energy = 0
	y.reduced = motion=="reduced"
	y.fast_render = true
	w.set_fluency(true)
	y.civic.start_new()
	y.civic._built = 1279
	y._register_civic_solids()
	check(y.close_shift(),"Open a normal night at the expanded wall")
	var watch := y.watch
	var boss_index := watch.enemies.find_custom(func(e): return e.get("boss",-1)==1)
	if boss_index<0:
		quit(1)
		return
	var pulse_tick := -1
	var distance := -1.
	for tick in range(1,570):
		y.tick(Raid.STEP)
		for fx in watch.combat_fx:
			if fx.kind=="jam":
				var d := Vector2(fx.b).distance_to(watch.civic_origin("tower"))
				if d<6.:
					pulse_tick = roundi((float(fx.end)-.55)/Raid.STEP)
					distance = d
					break
		if pulse_tick>=0:
			break
	check(pulse_tick==519 and distance>0. and distance<6.,"Natural west tower pulse")
	step_to(y,pulse_tick+9)
	w.snap_camera_next = true
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	game._hud()
	await cycle()
	var at: Vector2 = w.night_view.target(boss_index)+w.global_position
	check(not game._combat_ui(at),"Actual Spider can be touched through the native HUD")
	var boss: Dictionary = watch.enemies[boss_index]
	var hp: int = boss.hp
	var energy: float = watch.combat_energy
	var actions := watch.actions.size()
	var before_tick := roundi(watch.time/Raid.STEP)
	touch(at,7,true)
	touch(at,7,false)
	var after_tick := roundi(watch.time/Raid.STEP)
	check(watch.actions.size()==actions+1 and watch.actions[-1][1]==Raid.AURORA and watch.actions[-1][2]==boss_index and boss.hp<hp and is_equal_approx(energy-watch.combat_energy,Raid.AURORA_COST),"One real player tap damages the Spider through Aurora")
	var tap_receipt := [before_tick,after_tick,actions,watch.actions.size(),hp,int(boss.hp),energy,watch.combat_energy]
	step_to(y,pulse_tick+30)
	for i in 4:
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
		game._hud()
		await cycle()
	check(roundi(watch.time/Raid.STEP)==pulse_tick+30,"Exactly one second after the pulse, at a frozen simulation tick")
	check(not watch.combat_fx.any(func(fx): return fx.kind in ["jam","aurora"] and fx.end>watch.time),"No old pulse ring or Aurora effect left at capture")
	var tower: Node3D = w.civic_view.arms.tower
	var anchor := tower.get_node("Beacon") as Node3D
	var center := pixel(anchor.global_position+Vector3.UP*.30)
	var mark := w.night_view.find_child("CivicJamTower",true,false) as Node3D
	var marked := is_instance_valid(mark) and mark.is_visible_in_tree()
	var box := Rect2()
	check(marked==(arm=="B"),"Only V2 marks the jammed tower")
	if marked:
		var first := true
		for bar: MeshInstance3D in mark.get_children():
			for corner in 8:
				var p := pixel(bar.to_global(bar.get_aabb().get_endpoint(corner)))
				box = Rect2(p,Vector2.ZERO) if first else box.expand(p)
				first = false
		check(minf(box.size.x,box.size.y)>=10.,"Marker projects at readable size")
	check(not (w.night_view.find_child("CivicJamCoil",true,false) is Node3D),"No unrelated mark on the other station")
	if failed:
		quit(1)
		return
	if not metadata_only:
		var image := root.get_texture().get_image()
		check(image!=null and image.get_size()==dims,"Unaltered game framebuffer at exact dimensions")
		if not failed:
			check(image.save_png(out.path_join("hold.png"))==OK,"Save one framebuffer PNG")
	if failed:
		quit(1)
		return
	var receipt := {
		"mode":"state-only" if metadata_only else "native-post-draw","arm":arm,"layout":layout,"motion":motion,
		"size":[dims.x,dims.y],"pulse_tick":pulse_tick,"hold_tick":roundi(watch.time/Raid.STEP),"distance":distance,
		"tap":tap_receipt,"mark":marked,"center":format_point(center),
		"bounds":[box.position.x,box.position.y,box.end.x,box.end.y] if marked else [],
		"sha256":"" if metadata_only else FileAccess.get_sha256(out.path_join("hold.png"))
	}
	var f := FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
	if not f:
		quit(1)
		return
	f.store_string(JSON.stringify(receipt)+"\n")
	f.close()
	print("SPIDER_NATIVE_OK ",arm," ",layout," ",motion," ",receipt.mode)
	quit()
