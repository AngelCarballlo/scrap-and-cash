extends SceneTree
# Run in either revision with a real renderer, e.g.
# godot --fixed-fps 60 --script tools/first_watch_reel.gd -- /tmp/watch portrait before
var game
var out: String
var previous: bool
const FPS := 12

func _initialize() -> void:
	record.call_deferred()

func frame(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image==null or image.save_jpg(out.path_join(label+".jpg"),.94)!=OK:
		push_error("Cannot capture "+label)
		quit(1)

func record() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	previous = "before" in args
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390,844) if "portrait" in args else Vector2i(960,540)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://reel-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var y = game.state
	y.intro_step = y.Intro.DONE
	y.central_awake = true
	y.position = y.REST
	y.cash = 450
	y.energy = 0
	y.close_shift()
	game._flush_event()
	var total := 16*FPS
	if not previous:
		total = ceili(float(load("res://scripts/first_watch.gd").END)*FPS)
	for i in total:
		if previous and i%FPS!=0:
			continue
		game.tale_time = i/float(FPS)
		game._story_frame(0.)
		game.world.update_yard(y,1./FPS,-1,Vector2.ZERO)
		game._hud()
		game.combat_canvas.queue_redraw()
		game._fit_all_text()
		await frame("night-%03d"%i)
	game._end_story()
	y.tick(42.)
	y.day = 3
	y.visit_time = 3.
	y.arms_port_day = 2
	y.position = y.ARMS_PORT
	y.cash = 2200
	for i in 12:
		game.world.update_yard(y,1./FPS,-1,Vector2.ZERO)
	game.arms_port_menu()
	for i in 12*FPS:
		if i>0 and i%(FPS*5/2)==0:
			game._advance_merchant_line()
		game._process(1./FPS)
		if not previous or i%FPS==0:
			await frame("deck-%03d"%i)
	quit()
