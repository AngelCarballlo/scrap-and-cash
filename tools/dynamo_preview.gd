extends SceneTree

# godot --fixed-fps 30 -s tools/dynamo_preview.gd -- /tmp/dynamo
var game
var out: String

func _initialize() -> void:
	preview.call_deferred()

func settle(frames := 3) -> void:
	for i in frames:
		await process_frame
		await RenderingServer.frame_post_draw

func capture(stem: String) -> void:
	await settle()
	var frame:=root.get_texture().get_image()
	if frame==null or frame.save_webp(out.path_join(stem+".webp"),true,.90)!=OK:
		push_error("Cannot save "+stem)
		quit(1)
	print(stem," ",root.size)

func booth(stem: String) -> void:
	var w=game.world
	game.set_process(false)
	var target: Vector3=w.dynamo_shop.global_position+Vector3(0,1.3,.5)
	w.cam.position=target+Vector3(1.,1.4,6.6)
	w.cam.look_at(target)
	await capture(stem)
	w.snap_camera_next=true
	game.set_process(true)
	await settle()

func preview() -> void:
	var args:=OS.get_cmdline_user_args()
	out=args[0] if not args.is_empty() else "/tmp/dynamo"
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(390,844)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://dynamo-preview-%d.json"%Time.get_ticks_usec()
	game.state.field.seed_value=48732
	root.add_child(game)
	var y=game.state
	y.intro_step=y.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.pack=1
	y.energy=64
	y.central_awake=true
	y.civic._built=15
	y.position=y.dynamo.FRONT
	y._register_civic_solids()
	y.field.clear_civic_paths(y)
	y.bag[23]=1
	y.warehouse[12]=2
	y.warehouse[13]=1
	game.world.snap_camera_next=true
	await settle()
	await booth("taller-n0")
	game._dynamo_menu()
	await capture("n0")
	game.cargo_menu.filled=[0,1,2,3]
	game.cargo_menu._update()
	game.cargo_menu._install()
	await capture("tutorial")
	game._close()
	await settle()
	await booth("taller-n1")
	for tier in [1,2,3]:
		y.dynamo.level=tier
		y.dynamo.returned=[0,4,11,26][tier]
		y.bag.fill(0)
		y.warehouse.fill(0)
		if tier<3:
			for part in y.dynamo.RECIPES[tier]:
				y.warehouse[part]+=1
		root.size=Vector2i(844,390) if tier==2 else Vector2i(390,844)
		await settle()
		game._dynamo_menu()
		await capture("n%d"%tier)
		game._close()
	y.dynamo.returned=0
	y.position=y.SCALE
	game.world.snap_camera_next=true
	await settle()
	y.bag[10]=1
	await settle(11)
	await capture("recarga")
	game.queue_free()
	await settle()
	quit()
