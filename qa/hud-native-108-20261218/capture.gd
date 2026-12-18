extends "res://tools/test_input.gd"

# QA only: six total single post-draw captures, no synthetic scene or animations.
const WINDOWS := {"portrait":Vector2i(320,568),"inset":Vector2i(568,320),"wide":Vector2i(1056,594)}
const USABLE := {"portrait":320,"inset":480,"wide":1056}

func point(a: Vector2, scale_px: Vector2) -> Array:
	return [roundi(a.x*scale_px.x),roundi(a.y*scale_px.y)]

func exercise():
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[1] not in ["A","B"] or not WINDOWS.has(args[2]) or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var arm: String=args[1]
	var profile: String=args[2]
	var output: String=args[0]
	if not DirAccess.dir_exists_absolute(output) or FileAccess.file_exists(output.path_join("shot.png")) or FileAccess.file_exists(output.path_join("receipt.json")):
		quit(2)
		return
	seed(68131)
	var dims: Vector2i=WINDOWS[profile]
	root.size=dims
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes=false
	game.save_path="user://hud-107-render.json" # caller supplies a private, fresh XDG home per shot.
	game.state.field.seed_value=68131
	root.add_child(game)
	await frames(5)
	var y=game.state
	var w=y.watch
	y.day=10
	y.zone=2
	y.central_awake=true
	y.intro_step=Yard.Intro.DONE
	y.arms_port_day=2
	y.position=Yard.REST
	y.cash=1100
	y.energy=0
	y.reduced=false
	w.arsenal.assign([1,1,1])
	w.panels.fill(0)
	check(y.close_shift() and y.phase=="night" and w.aurora_online,"Real central-connected encounter")
	game.set_process(false)
	y.tick(3.)
	var featured: Dictionary={}
	for u: Dictionary in w.enemies:
		if u.state not in ["waiting","done"]:
			featured=u
			break
	check(not featured.is_empty(),"Live attacker in the raid")
	if failed:
		quit(1)
		return
	var scene := "core" if profile=="portrait" else "missile" if profile=="inset" else "hold"
	if scene=="core":
		for i in 600:
			if w.charging_firefly():
				break
			y.tick(.05)
		y.tick(.2)
		check(w.charging_firefly(),"Windup visible at the fixed point")
		featured=w.enemies[w.firefly_index] if w.charging_firefly() else featured
	elif scene=="missile":
		game._pick_arm(2)
		check(w.fire(2,featured.at,featured.at),"Actual missile launch and cooldown")
		y.tick(.10)
	else:
		game._pick_arm(1)
		for i in 3:
			check(w.fire(1,featured.at,featured.at),"Prepared simulation salvo")
			if i!=2:
				y.tick(.20)
	check(not game._story_open(),"No tutorial overlay in this late-game shot")
	game.world.snap_camera_next=true
	# Settle camera/render scene with frozen simulation and accumulate the
	# actual night camera's transition, not the daylight transform.
	for i in 32:
		game.world.update_yard(y,1./60.,y.nearest_site(),Vector2.ZERO,0.)
	game._process(0.)
	var px: float=game.notice_pixels
	if profile=="inset":
		var safe: Rect2=game.notice_safe
		var margin: float=(safe.size.x-float(USABLE[profile])/px)*.5
		game.notice_safe=Rect2(safe.position+Vector2(margin,0.),safe.size-Vector2(2.*margin,0.))
	game._show_watch()
	game._fit_all_text()
	game.combat_canvas.queue_redraw()
	check(game.night_bottom.is_visible_in_tree() and root.size==dims,"Real night overlay and natural viewport")
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img==null or img.is_empty() or img.get_size()!=dims:
		quit(3)
		return
	var game_box: Rect2=game.get_global_rect()
	var world_box: Rect2=game.world.get_global_rect()
	check(game_box.position.is_zero_approx() and world_box.position.is_zero_approx() and game_box.size.is_equal_approx(world_box.size),"Framebuffer covers both canvases")
	var scale_px:=Vector2(img.get_size())/game_box.size
	check((game_box.size*px).distance_to(Vector2(img.get_size()))<=1.5,"Pixel map agrees with canvas fit")
	var hud_rect: Rect2=game.night_bottom.get_global_rect()
	var aim: Vector2=game._combat_screen(featured.at)
	check(game.get_global_rect().has_point(aim) and (arm=="A" or not game._combat_ui(aim)),"Featured target point on the accessible battlefield")
	var centre: Vector2=aim
	var rocket: Vector2=aim
	var radius := 0.
	if scene=="core":
		radius = maxf(23.,game.world.size.y/game.world.cam.size*1.59)
	elif scene=="missile":
		var found := false
		for e: Dictionary in w.combat_fx:
			if e.kind=="warning" and e.end>w.time:
				centre=game._combat_screen(e.b)
				radius=22.
				rocket=centre-Vector2(0.,clampf((float(e.end)-w.time)/.55,0.,1.)*150.)
				found=true
				break
		check(found,"Live launch warning exists at its original ground point")
	else:
		var found := false
		for e: Dictionary in w.combat_fx:
			if e.kind=="gun" and e.end>w.time:
				centre=game._combat_screen(e.b)
				var alpha:=clampf((float(e.end)-w.time)/.15,0.,1.)
				radius=3.+4.*alpha
				rocket=centre-Vector2(0.,68.+30.*alpha)
				found=true
		check(found,"Live tracer exists at its launch point")
	var blocked := 0
	for i in 8:
		if game._combat_ui(centre+Vector2.from_angle(i*TAU/8.)*radius):
			blocked+=1
	var cam: Camera3D=game.world.cam
	check(cam.projection==Camera3D.PROJECTION_ORTHOGONAL,"Orthographic night camera")
	var basis := cam.global_basis
	var axes: Array=[]
	for v: Vector3 in [basis.x,basis.y,basis.z,cam.global_position]:
		axes.append([roundi(v.x*100000.),roundi(v.y*100000.),roundi(v.z*100000.)])
	if failed:
		quit(1)
		return
	var active:=0
	for u: Dictionary in w.enemies:
		if u.state not in ["waiting","done"]:
			active+=1
	var payload := {"arm":arm,"profile":profile,"event":scene,"window":[dims.x,dims.y],"usable":roundi(game.notice_safe.size.x*px),
		"day":int(y.day),"zone":int(y.zone),"wave":int(w.wave),"phase":y.phase,"tick":roundi(w.time/Yard.Raids.STEP),"energy_milli":roundi(w.combat_energy*1000),
		"heat_milli":roundi(w.heat*1000.),"selected":int(game.selected_arm),"active":active,"actions":w.actions.size(),
		"charging":w.charging_firefly(),"cooldown_milli":roundi(w.arm_wait[2]*1000.),
		"aim_px":point(aim,scale_px),"aim_blocked":game._combat_ui(aim),"camera":axes,"fov_milli":roundi(cam.fov*1000.),
		"camera_size_milli":roundi(cam.size*1000.),"projection":int(cam.projection),
		"scale_ppm":point(Vector2.ONE*1000000.,scale_px),"hud_px":point(hud_rect.position,scale_px)+point(hud_rect.end,scale_px),
		"fx_px":point(centre,scale_px),"radius_centi":point(Vector2.ONE*radius*100.,scale_px),"tracer_tip_px":point(rocket,scale_px),"blocked_samples":blocked}
	var file := output.path_join("shot.png")
	if img.save_png(file)!=OK:
		quit(3)
		return
	payload["png_sha256"]=FileAccess.get_sha256(file)
	var receipt:=FileAccess.open(output.path_join("receipt.json"),FileAccess.WRITE)
	if not receipt:
		quit(3)
		return
	receipt.store_string(JSON.stringify(payload))
	receipt.close()
	quit(0)

