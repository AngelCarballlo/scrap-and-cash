extends SceneTree
const Yard := preload("res://scripts/yard.gd")
const Siding := Yard.Siding
var game
var y: Yard
var w
var out: String
var failed := false
var sim_tick := 0
var grant_tick := 0
var mask_before := -1
var cash_before := -1
var active_cache := -1
var layout := ""
var arm := ""
var records := {}
const NORTH_START := Vector2(36.,-64.15)
const NORTH_BEGIN := Vector2(36.,-65.)
const NORTH_END := Vector2(36.3,-72.)

func p2(v: Vector2) -> Array:
	return [snappedf(v.x,.0001),snappedf(v.y,.0001)]

func p3(v: Vector3) -> Array:
	return [snappedf(v.x,.0001),snappedf(v.y,.0001),snappedf(v.z,.0001)]

func projected(pt: Vector3,scale: Vector2) -> Dictionary:
	# First use the game's own virtual-coordinate projection, then convert
	# that canvas to the exact framebuffer size observed in this same draw.
	var view: Vector2 = w.cam.unproject_position(pt)*Vector2(w.size)/Vector2(w.viewport.size)+Vector2(w.global_position)
	return {"virtual":p2(view),"pixel":p2(view*scale)}

func scene_frame(scale: Vector2) -> Dictionary:
	var cam: Camera3D = w.cam
	var env: Environment = w.env
	var sun: DirectionalLight3D = w.sun
	var weather = w.shift_atmosphere
	return {"camera":p3(cam.global_position)+p3(cam.global_transform.basis.x)+p3(cam.global_transform.basis.y)+p3(cam.global_transform.basis.z),
		"fov":cam.fov,"projection":cam.projection,"robot":p2(y.position),"robot_node":p3(w.worker.global_position),
		"feet":projected(w.worker.global_position,scale),"visor":projected(w.worker.global_position+Vector3.UP*.91,scale),
		"day":y.day,"day_clock":y.day_clock,"world_tick":w.ticker,"phase":y.phase,"sim_tick":sim_tick,
		"sun_rot":p3(sun.rotation_degrees),"sun_rgb":[sun.light_color.r,sun.light_color.g,sun.light_color.b],"sun_energy":sun.light_energy,
		"ambient_rgb":[env.ambient_light_color.r,env.ambient_light_color.g,env.ambient_light_color.b],"ambient_energy":env.ambient_light_energy,
		"fog":env.fog_enabled,"fog_density":env.fog_density,"weather":weather.weather_kind,
		"ground_coating":float(weather.terrain[4].get_shader_parameter("coating"))}

func native_frame(name_: String,direction := Vector2.ZERO) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	# No other await or simulation between this image and anything in its receipt.
	var image := root.get_texture().get_image()
	var canvas_size := Vector2(game.size)
	if image==null or image.get_size()!=root.size or canvas_size.x<=0. or canvas_size.y<=0.:
		failed=true
		return
	# This comparison uses the unrotated, fullscreen canvas_items game, not a
	# letterboxed or transformed subwindow. Fail closed if its layout changes.
	var extend := root.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS and root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_EXPAND
	if not extend or not Vector2(game.global_position).is_zero_approx() or not Vector2(w.global_position).is_zero_approx() or not Vector2(w.size).is_equal_approx(canvas_size):
		failed=true
		return
	var pixel_size := image.get_size()
	var scale := Vector2(pixel_size)/canvas_size
	var frame := scene_frame(scale)
	frame["size"]=[pixel_size.x,pixel_size.y]
	frame["canvas_size"]=p2(canvas_size)
	frame["scale"]=p2(scale)
	var world_view := Vector2i(w.viewport.size)
	frame["world_viewport"]=[world_view.x,world_view.y]
	if name_=="06-core":
		var chest: Node3D = w.crates[active_cache]
		var prize: Node3D = w.crate_contents[active_cache]
		var active_icon := game.status_panel.get_node_or_null("InstalledPart") as TextureRect
		var active_name := game.status_panel.get_node_or_null("InstalledName") as Label
		var used_badge: bool = active_name!=null and game.reward_badge.is_visible_in_tree()
		var serialized: Dictionary = y.snapshot()
		frame.merge({"cache":active_cache,"phase_ticks":sim_tick-grant_tick,"mask_before":mask_before,"mask":y.salvage,
			"saved_mask":serialized.get("salvage",-1),"cash_before":cash_before,"cash":y.cash,
			"chest":p3(chest.global_position),"prize":p3(prize.global_position),"prize_screen":projected(prize.global_position,scale),
			"shown":game.status_panel.is_visible_in_tree(),"chest_visible":chest.visible,"prize_visible":prize.visible,
			"effect":game.status_label.text,"title":active_name.text if active_name!=null else "",
			"icon":active_icon!=null and active_icon.is_visible_in_tree(),"badge":game.reward_badge.text if used_badge else ""})
	else:
		var side := Vector2(-direction.y,direction.x)
		var at := y.position
		frame.merge({"start":p2(NORTH_START),"walk_ticks":24,
			"ahead":projected(Vector3(at.x+1.6*direction.x,.02,at.y+1.6*direction.y),scale),
			"east":projected(Vector3(at.x+.65*side.x,.02,at.y+.65*side.y),scale),
			"west":projected(Vector3(at.x-.65*side.x,.02,at.y-.65*side.y),scale),
			"outdoor":not y.indoors,"walking":not y.driving})
	var path := out.path_join(name_+".png")
	if image.save_png(path)!=OK:
		failed=true
		return
	frame["sha256"]=FileAccess.get_sha256(path)
	records[name_]=frame

func north_road() -> void:
	# Second location AFTER the stock frame. Real walking along the branch
	# with the regular follow camera, no forced pose or fake geometry.
	y.position=NORTH_START
	w.snap_camera_next=true
	w.update_yard(y,1./60.,-1,Vector2.ZERO)
	sim_tick+=1
	var direction := NORTH_BEGIN.direction_to(NORTH_END)
	for _tick in 24:
		y.walk(direction,1./60.)
		if not y.land(y.position,false):
			failed=true
			return
		w.update_yard(y,1./60.,-1,direction)
		sim_tick+=1
	if y.position.y>=-65.2:
		failed=true
		return
	game.shift_notice_time=0. # Unrelated 06-core countdown ends before this witness.
	game._hud()
	await native_frame("north-road",direction)


func _initialize() -> void:
	run.call_deferred()

func shot(name_: String) -> void:
	if name_=="06-core":
		await native_frame(name_)

func step(seconds: float) -> void:
	for i in roundi(seconds*60.):
		w.update_yard(y,1./60.,-1,Vector2.ZERO)
		sim_tick+=1

func stamp(name_: String,seconds: float) -> void:
	step(seconds)
	await shot(name_)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]) or args[1] not in ["compact","wide"] or args[2] not in ["A","B"] or DisplayServer.get_name().to_lower()!="x11":
		quit(1)
		return
	out=args[0]
	layout=args[1]
	arm=args[2]
	root.size=Vector2i(1056,594) if layout=="wide" else Vector2i(320,568)
	seed(68131)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://chest-preview-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 68131
	root.add_child(game)
	for i in 5:
		await process_frame
	game.set_process(false)
	y = game.state
	w = game.world
	y.zone = 3
	y.ridge_open = true
	y.boat.repaired = true
	y.day = 6
	y.day_clock = Yard.DAY_LIMIT*.31
	y.arms_port_day = 2
	y.central_awake = true
	y.intro_step = Yard.Intro.DONE
	y.tool = 3
	y.belt = 1
	y.energy = Yard.Energy.MAX_ENERGY
	var id := Siding.ORE
	var cache: int = Siding.CACHES[id]
	y.position = Siding.DOORS[id]+Vector2.DOWN*.3
	y.enter_siding(id)
	step(.10)
	# Deterministic point immediately after a successful workshop. The
	# scene transitions, crate, camera, receipt and player all run normally.
	y.circuits[id] = Siding.COMPLETE
	step(.05)
	y.leave_siding()
	w.snap_camera_next = true
	await stamp("01-shutter",.12)
	await stamp("02-first-light",.42)
	await stamp("03-discovery",.32)
	step(1.15)
	y.position = y.COAST.CACHES[cache][0]+Vector2.DOWN*.85
	w.snap_camera_next = true
	step(.17)
	game._hud()
	await shot("04-chest")
	active_cache=cache
	mask_before=y.salvage
	cash_before=y.cash
	grant_tick=sim_tick
	if y.recover()!=cache:
		push_error("Could not claim workshop reward")
		quit(1)
		return
	game._event()
	game._hud()
	await stamp("05-latch",.10)
	await stamp("06-core",.27)
	if layout=="wide" and not failed:
		await north_road()
	if failed or records.size()!=(2 if layout=="wide" else 1):
		quit(1)
		return
	var f := FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
	if f==null:
		quit(1)
		return
	f.store_string(JSON.stringify({"arm":arm,"layout":layout,"mode":"native-post-draw","fixture":"iron-ridge-stock-06-core","frames":records}))
	f.close()
	print("IRON_QA_OK ",arm," ",layout)
	quit(0)
