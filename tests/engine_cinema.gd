extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var render := not args.is_empty() and args[0] in ["portrait","landscape"]
	var record := args.size()>1 and args[0]=="audio"
	var movie := args.size()>1 and args[0]=="movie"
	# MovieWriter allocates its buffer before this script starts. Keep the
	# --resolution supplied by the caller so portrait recordings aren't cropped.
	if render:
		root.size = Vector2i(390,844) if args[0]=="portrait" else Vector2i(1056,594)
	var game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://reel-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.play_cutscenes = true
	var y = game.state
	y.arms_port_day = 2
	y.day = 3
	y.visit_time = 3.
	y.zone = 3
	y.car_repaired = true
	y.shovel.repaired = true
	if record:
		var created := DirAccess.make_dir_recursive_absolute(args[1])
		assert(created==OK)
	var sequence: Array = game.Cinema.LENGTH.keys()
	if movie:
		sequence = Array(args[1].split(","))
	elif record and args.size()>2:
		sequence = Array(args[2].split(","))
	for id in sequence:
		for portrait in [true,false]:
			if (movie or record) and portrait:
				continue
			if render and portrait!=(args[0]=="portrait"):
				continue
			y.phase = "day"
			y.day = 3 if id=="merchant" else 2
			y.arms_port_day = 2 if id in ["merchant","port"] else 0
			y.day_clock = y.DAY_LIMIT*.3
			y.civic._built = 0
			game.world.night_view.update(y,0.)
			y.boat.repaired = true
			y.intro_step = y.Intro.DONE
			y.ridge_open = true
			y.circuits[0] = y.Siding.COMPLETE
			y.pump_stage = 2
			if id.begins_with("build_"):
				y.civic.enabled = true
				y.civic._built |= 1<<y.Civic.IDS.find(id.trim_prefix("build_"))
			if id.begins_with("boss_"):
				y.day = 5*(["boss_hammer","boss_spider","boss_king"].find(id)+1)
				y.central_awake = true
				y._open_night(false)
				for i in y.watch.enemies.size():
					var e = y.watch.enemies[i]
					if e.kind==id:
						y.watch._spawn(e,i,y.day)
			if id=="first_watch":
				y.day = 1
				y.central_awake = true
				y._open_night(false)
			if not render and not movie and not record:
				game.size = Vector2(390,844) if portrait else Vector2(844,390)
			y.boat.occupied = id=="voyage"
			y.driving = y.boat.occupied
			y.position = y.HOME
			if id=="moto":
				y.position = y.car_position+Vector2.RIGHT
			if id=="loader":
				y.position = y.shovel.at+Vector2.RIGHT*2.
			if id in ["port","merchant"]:
				y.position = y.ARMS_PORT
			if id=="voyage":
				y.position = y.boat.at
				y.boat.velocity = Vector2.RIGHT
			if id=="coin":
				y.position = y.SCALE
			game.world.snap_camera_next = true
			game.world.update_yard(y,1.,-1,Vector2.ZERO)
			var capture: AudioEffectCapture
			if record:
				capture = AudioEffectCapture.new()
				capture.buffer_length = 1.
				AudioServer.add_bus_effect(0,capture)
			game._screen(id)
			var film = game.cinema
			assert(film.lens.current)
			if id.begins_with("boss_"):
				assert(film.actor[1].kind==id)
			if record:
				await record_mix(capture,film,args[1])
				AudioServer.remove_bus_effect(0,0)
			var fps := roundi(1./root.get_process_delta_time()) if movie else 5
			var steps := int(game.Cinema.LENGTH[id]*fps)
			for i in (0 if record else steps):
				if movie:
					await process_frame
				if film.advance(1./fps):
					break
				assert(film.lens.transform.is_finite())
				if id=="intro" and film.t>=45. and film.t<54.:
					assert(film.lens.position.y>=4.)
					assert(film.lens.is_position_in_frustum(film.ship.global_position))
				if render and (i in [int(steps*.17),int(steps*.33),int(steps*.46),int(steps*.72),int(steps*.81)] or (id=="intro" and i%20==0)):
					await process_frame
					await RenderingServer.frame_post_draw
					var photo := root.get_texture().get_image()
					var result := photo.save_jpg("res://frames/%s-%03d.jpg"%[id,i],.92)
					assert(result==OK)
			game._finish_opening()
			if game.overlay_name!="":
				game._close()
			assert(game.world.cam.current and not game.cinema)
			if movie or record:
				continue
			game._screen(id)
			game._finish_opening()
			if game.overlay_name!="":
				game._close()
			await process_frame
		print(id," PASS")
	game.queue_free()
	await create_timer(.15).timeout
	# The dummy mixer drains on wall time even with --fixed-fps.
	OS.delay_msec(180)
	await process_frame
	quit()

# godot --headless --max-fps 30 -s tests/engine_cinema.gd -- audio /tmp/reel
# Advance on actual Master frames. The dummy audio driver runs in real time.
func record_mix(capture: AudioEffectCapture, film, directory: String) -> void:
	var buffer := PackedVector2Array()
	var rate := AudioServer.get_mix_rate()
	while film.t<film.LENGTH[film.key]:
		await process_frame
		var n := capture.get_frames_available()
		if n>0:
			buffer.append_array(capture.get_buffer(n))
			film.advance(n/rate)
	assert(capture.get_discarded_frames()==0)
	var peak := 0.
	var pcm := PackedByteArray()
	pcm.resize(buffer.size()*4)
	for i in buffer.size():
		var pair := buffer[i]
		peak = maxf(peak,maxf(absf(pair.x),absf(pair.y)))
		pcm.encode_s16(i*4,roundi(pair.x*32767.))
		pcm.encode_s16(i*4+2,roundi(pair.y*32767.))
	print(film.key," Master peak ",linear_to_db(peak)," dBFS")
	assert(peak>.001 and peak<1.)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = int(rate)
	wav.data = pcm
	var result := wav.save_to_wav(directory.path_join(film.key+".wav"))
	assert(result==OK)
