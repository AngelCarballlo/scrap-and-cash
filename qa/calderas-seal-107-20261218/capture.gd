extends "res://tests/siding_touch.gd"

const BEHIND := Vector2(-46.4,27.8)
const SEED := 61374
var render:bool
var out:String
var arm:String
var layout:String
var binding:Array
var snaps:Dictionary={}

func xy(v:Vector2) -> Array:
	return [v.x,v.y]

func xyz(v:Vector3) -> Array:
	return [v.x,v.y,v.z]

func rgb(c:Color) -> Array:
	return [c.r,c.g,c.b]

func check_or_quit(ok:bool,label:String) -> bool:
	if not ok:
		printerr("CALDERAS_QA_FAIL "+label)
		quit(1)
	return ok

func initialize_fixture() -> void:
	seed(SEED)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.state.field.seed_value=SEED
	game.save_path="user://calderas-capture.json"
	root.add_child(game)
	await frames(4)
	y=game.state
	w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if render else SubViewport.UPDATE_DISABLED
	y.zone=3
	y.ridge_open=true
	y.boat.repaired=true
	y.day=6
	y.day_clock=Yard.DAY_LIMIT*.3
	y.arms_port_day=2
	y.central_awake=true
	y.intro_step=Yard.Intro.DONE
	y.tool=3
	y.energy=100
	# The only placement is the initial accessible fixture at the real landing.
	y.position=Yard.Arch.PORTS[6][1]

func go(at:Vector2) -> bool:
	game.route.plan(y,at)
	if not check_or_quit(not game.route.path.is_empty(),"route_empty"):
		return false
	for i in 480:
		if game.route.path.is_empty():
			break
		await frames(1)
	return check_or_quit(game.route.path.is_empty() and y.position.distance_to(at)<.53,"route_did_not_arrive")

func read_boiler(bank:MeshInstance3D,steam:CPUParticles3D) -> Dictionary:
	var gauge:=bank.get_node_or_null("PressureNeedle") as MeshInstance3D
	var slots:=bank.get_node_or_null("CombustionSlots") as MeshInstance3D
	var mat:=slots.get_active_material(0) as StandardMaterial3D if slots!=null else null
	var val:Dictionary={"steam_visible":steam.visible,"steam_emitting":steam.emitting,"budget":steam.amount,
		"cutaway":bank.material_override is ShaderMaterial,"nozzle":xyz(steam.global_position),
		"needle":null if gauge==null else gauge.rotation.z,"slots":null if mat==null else rgb(mat.albedo_color)}
	return val

func state(key:String,id:int,bank:MeshInstance3D,steam:CPUParticles3D) -> bool:
	# Leave the real follow camera to settle. Wait for a natural phase window after
	# a full wake-up period; do not write time, pose, light or rendering parameters.
	await frames(60)
	for i in 270:
		var cycle:=fposmod(w.ticker,4.0)
		if cycle>=.91 and cycle<=.95:
			break
		await frames(1)
	var before_player:Vector2=y.position
	var before_time:float=y.day_clock
	var before_cam:Transform3D=w.cam.global_transform
	if render:
		await RenderingServer.frame_post_draw
	var phase:=fposmod(w.ticker,4.)
	var cut:Dictionary=read_boiler(bank,steam)
	var goal:=0 if key=="cold" else 300
	var vent:=arm=="A" or goal==300
	if not check_or_quit(y.day==6 and y.phase=="day" and not y.indoors and not y.station_open(id)
		and y.circuits[id]==goal and not y.has_cache(S.CACHES[id]) and y.jump_left==0. and not game.jump_armed
		and game.overlay_name=="" and not game._story_open() and is_instance_valid(w.worker) and w.worker.visible
		and absf(y.day_clock-before_time)<=.018 and y.position.distance_to(before_player)<.001
		and before_cam.is_equal_approx(w.cam.global_transform)
		and phase>=.89 and phase<=.97 and cut.cutaway==false
		and cut.steam_visible==vent and cut.steam_emitting==vent and cut.budget==18
		and ((cut.needle!=null and cut.slots!=null) if arm=="B" else (cut.needle==null and cut.slots==null)),
		"invalid_shutter"):
		return false
	var image_digest:=""
	if render:
		var image:=root.get_texture().get_image()
		var file:=out.path_join(key+".png")
		if not check_or_quit(image!=null and not image.is_empty() and image.get_size()==root.size
			and not FileAccess.file_exists(file) and image.save_png(file)==OK,"framebuffer"):
			return false
		image_digest=FileAccess.get_sha256(file)
	var c:Camera3D=w.cam
	cut.merge({"player":xy(y.position),"phase":phase,"day_clock":y.day_clock,"tick":w.ticker,
		"pressure":y.circuits[id],"open":y.station_open(id),"claim":y.has_cache(S.CACHES[id]),
		"camera":{"axes":[xyz(c.global_basis.x),xyz(c.global_basis.y),xyz(c.global_basis.z)],"origin":xyz(c.global_position),
			"fov":c.fov,"projection":c.projection},
		"light":{"sun":w.sun.light_energy,"ambient":w.env.ambient_light_energy,"sun_rgb":rgb(w.sun.light_color),
			"ambient_rgb":rgb(w.env.ambient_light_color),"fog":w.env.fog_enabled,"sky":w.env.background_mode},
		"png_sha256":image_digest})
	snaps[key]=cut
	return true

func exercise():
	var flags:=OS.get_cmdline_user_args()
	if not check_or_quit(flags.size()==8 and flags[0].is_absolute_path() and DirAccess.dir_exists_absolute(flags[0])
		and flags[1] in ["compact","wide"] and flags[2] in ["A","B"] and flags[3] in ["state-only","native-post-draw"],"args"):
		return
	out=flags[0]; layout=flags[1]; arm=flags[2]; render=flags[3]=="native-post-draw"
	binding=[flags[4],flags[5],flags[6],flags[7]]
	var disp:=DisplayServer.get_name().to_lower()
	if not check_or_quit((disp=="x11") if render else (disp=="headless"),"display"):
		return
	for f in ["cold.png","pressure.png","receipt.json"]:
		if not check_or_quit(not FileAccess.file_exists(out.path_join(f)),"nonempty"):
			return
	var dims:=Vector2i(1056,594) if layout=="wide" else Vector2i(320,568)
	root.size=dims
	await initialize_fixture()
	var id:=S.STEAM
	var fixture_start:=xy(y.position)
	var hatch:Vector2=S.DOORS[id]+Vector2.DOWN*.48
	var bank:=w.stage.get_node("SteamBank") as MeshInstance3D
	var steam:=bank.get_node("Steam") as CPUParticles3D
	if not await go(hatch) or not await state("cold",id,bank,steam):
		return
	var trace:Dictionary={"landing":fixture_start,"hatch":xy(y.position),"pressure_steps":[0],"rear":[],"back":[],
		"rear_cutaway":false,"before_rear_slots":null,"on_foot":true}
	tap(target("workshop_%d"%id))
	await frames(5)
	if not check_or_quit(not failed and y.in_siding and y.station==id,"real_hatch"):
		return
	for i in 3:
		var at:=screen(w.siding_room.knobs[0].global_position)
		if not check_or_quit(game._object_at(at)=="siding_0","real_valve"):
			return
		tap(at)
		await settle()
		trace.pressure_steps.append(y.circuits[id])
		if not check_or_quit(y.circuits[id]==100*(i+1) and not y.station_open(id),"real_pressure"):
			return
	tap(target("siding_exit"))
	await settle()
	await frames(2)
	if not check_or_quit(not failed and not y.indoors and y.position.distance_to(hatch)<.54,"real_exit"):
		return
	trace.before_rear_slots=read_boiler(bank,steam).slots
	if not await go(BEHIND):
		return
	await frames(2)
	trace.rear=xy(y.position)
	trace.rear_cutaway=bank.material_override is ShaderMaterial
	if not check_or_quit(trace.rear_cutaway and y.circuits[id]==300,"actual_cutaway"):
		return
	if not await go(hatch):
		return
	trace.back=xy(y.position)
	trace.on_foot=not y.driving and not y.shovel.occupied and y.active_machine()==null and y.jump_left==0.
	if not await state("pressure",id,bank,steam):
		return
	if not check_or_quit(root.size==dims and trace.on_foot and
		(arm=="A" or trace.before_rear_slots==snaps.pressure.slots),"actual_return"):
		return
	var vi:=Engine.get_version_info()
	var version:="%d.%d.%s.%s.%s"%[vi.major,vi.minor,vi.status,vi.build,String(vi.hash).substr(0,9)]
	var doc:={"spec":"calderas-capture-v1","arm":arm,"layout":layout,"mode":flags[3],"display":disp,
		"binding":binding,"window":xy(Vector2(root.size)),"version":version,"fps":60,
		"seed":SEED,"day":y.day,"trace":trace,"frames":snaps}
	var f:=FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
	if not check_or_quit(f!=null,"write_receipt"):
		return
	f.store_string(JSON.stringify(doc)+"\n")
	f.close()
	print("CALDERAS_QA_OK ",arm," ",layout," ",flags[3])
	game.queue_free()
	await frames(2)
	quit(0)
