# QA only. One native 4.8 headless process after exact resource import. No product input changes.
extends "res://tools/test_input.gd"

const V3_HASH := "dc67a8f25cdf8e0ab4969218e943d276264cab918b9041b5976b2dc86206022b"
const AUDIO_HASH := "2b1974365b7a7dc0b41812bf88daa803c2d54834237d80a54e28423c74c93964"
const STEM_HASH := "34cbd69502f71b227556078a0938f2161e6c6f45fbb8262377d2cf6e373bf20a"
const STOCK_NOCH := "res://assets/music/noche.ogg"
const STOCK_TAIL := "res://assets/music/darsena.ogg"
const STOCK_FX := "res://assets/foley/cinema/intro.ogg"
const STEM := "res://assets/music/cinema/intro_primer_sol.ogg"

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["with-stem","without-stem","record"] or not DirAccess.dir_exists_absolute(args[1]):
		printerr("PRIMER_SOL:ARGS")
		quit(1)
		return
	if FileAccess.get_sha256("res://scripts/cinema.gd")!=V3_HASH or FileAccess.get_sha256("res://scripts/cinema_audio.gd")!=AUDIO_HASH or not str(Engine.get_version_info()["hash"]).begins_with("6b1d9928d") or AudioServer.get_driver_name()!="Dummy":
		printerr("PRIMER_SOL:BASE")
		quit(1)
		return
	var candidate := args[0]!="without-stem"
	check(ResourceLoader.exists(STEM)==candidate and FileAccess.file_exists(STEM)==candidate,"stem arm precondition")
	if candidate:
		check(FileAccess.get_sha256(STEM)==STEM_HASH,"exact raw score asset")
		var stem := load(STEM) as AudioStreamOggVorbis
		check(stem!=null and not stem.loop and absf(stem.get_length()-29.)<=.025,"exact score resource loaded; correct duration and no loop")
	if failed:
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://primer-sol-audio-%s.json"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_process(false)
	await frames(2)
	game.play_cutscenes = true
	game.pause_reasons = 0
	if args[0]=="record":
		await record_score(args[1],"entry",58.8,[59.5,59.9,60.,60.1,60.3,60.7,61.5])
		if not failed:
			await record_score(args[1],"exit",76.5,[77.8,78.3,82.,84.65,85.,88.8,89.,89.2,90.25])
	if not failed:
		await run_intro(candidate,false,false,false)
	if not failed:
		await run_intro(candidate,true,false,true)
	if not failed:
		await run_intro(candidate,true,true,true)
	var path: String = game.save_path
	game.sfx.hush()
	game.score.advance(0,0.,false)
	game.biome_audio.hush()
	game.pickup_foley.hush()
	game.queue_free()
	await frames(2)
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	OS.delay_msec(180)
	await frames(1)
	print("PRIMER_SOL_NATIVE:", "FAIL" if failed else "PASS", " ",args[0])
	quit(int(failed))

func time_to(film,at: float) -> void:
	game._process(at-film.t)
	check(is_equal_approx(film.t,at),"production intro clock reached target")

func path_of(voice) -> String:
	return voice.stream.resource_path if is_instance_valid(voice) and voice.stream!=null else ""

func run_intro(candidate: bool,sfx_muted: bool,music_muted: bool,reduced: bool) -> void:
	game.state.muted = sfx_muted
	game.state.music_muted = music_muted
	game.state.reduced = reduced
	game._screen("intro")
	var film = game.cinema
	check(film!=null and film.y.reduced==reduced,"effective intro/reduced")
	if not film:
		return
	var fx = film.soundtrack.effects
	check(path_of(fx)==("" if sfx_muted else STOCK_FX),"stock foley rail / effects switch")
	time_to(film,59.95)
	check(path_of(film.soundtrack.score)==("" if music_muted else STOCK_NOCH),"no music replacement before 60")
	var stock_db := -8.+linear_to_db(maxf(.0001,smoothstep(0.,.72,59.95-54.)*smoothstep(0.,.86,61.-59.95)))
	if not music_muted and is_instance_valid(film.soundtrack.score):
		check(is_equal_approx(film.soundtrack.score.volume_db,stock_db),"legacy envelope retained")
	time_to(film,60.)
	if not music_muted:
		check(path_of(film.soundtrack.score)==(STEM if candidate else STOCK_NOCH),"entry exactly 60 or untouched fallback")
		if candidate and is_instance_valid(film.soundtrack.score):
			check(is_zero_approx(film.soundtrack.score.volume_db),"baked gain copied at 0 dB")
	time_to(film,65.)
	check(path_of(film.soundtrack.score)==(STEM if candidate and not music_muted else ""),"silent region retains the new source or stock gap")
	time_to(film,78.25)
	var score = film.soundtrack.score
	check(path_of(score)==("" if music_muted else (STEM if candidate else STOCK_TAIL)),"correct score cue at first sun")
	check(fx==film.soundtrack.effects,"foley voice not restarted across either switch")
	if not music_muted and is_instance_valid(score):
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		game._process(0.10)
		check(is_equal_approx(film.t,78.25) and score.stream_paused,"focus/background overlap must hold score and story clock")
		if is_instance_valid(fx):
			check(fx.stream_paused,"unchanged foley also paused")
		game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		check(not score.stream_paused and score==film.soundtrack.score,"unpause restores same musical voice")
	if reduced and not music_muted:
		await _touch_button(game.opening_layer.get_node("Skip") as Button)
	else:
		time_to(film,88.95)
		if candidate and not music_muted:
			check(path_of(film.soundtrack.score)==STEM,"music does not exit before 89")
		time_to(film,89.)
		if not music_muted:
			check(path_of(film.soundtrack.score)==STOCK_TAIL,"Dársena resumes at 89")
			var tail = film.soundtrack.score
			if is_instance_valid(tail):
				check(absf(tail.volume_db+3.)<.01,"no second Dársena fade")
				if candidate:
					check(tail!=score,"candidate starts the legacy tail on a new score player at 89")
					# Playback position is valid after at least one audio block, not
					# synchronously when play(offset) queues the change.
					await create_timer(.065,true,false,true).timeout
					check(absf(tail.get_playback_position()-26.)<.17,"candidate resumed legacy tail in original phase")
				else:
					check(tail==score,"stock fallback keeps the existing Dársena voice; synthetic clock jumps do not seek its mixer")
		time_to(film,96.)
		await frames(2)
	check(not is_instance_valid(film) and game.cinema==null and not is_instance_valid(game.opening_layer),"finish/real touch-Saltar removes film")
	check(not is_instance_valid(score) and not is_instance_valid(fx) and game.world.cam.current,"cinematic buses released and gameplay camera restored")
	check(game.move_finger==-2 and game.combat_finger==-2 and game.movement==Vector2.ZERO and game.pause_reasons==0,"gameplay input state restored")
	# Let the production gameplay dispatcher start its own score in the unmuted case.
	game._process(1./24.)
	var active := 0
	for voice in game.score.players:
		active += int(voice.playing)
	check(active==(0 if music_muted else 1),"gameplay score returns exactly once or stays muted")

func record_score(out: String, kind: String, start: float, marks: Array) -> void:
	# Music only. Seeking a visual clock here would put the one-shot foley at the
	# wrong phase; exercise that independent rail in run_intro without recording.
	var prefix := out.path_join("primer-sol-%s-master"%kind)
	var output := prefix+".wav"
	var receipt := prefix+".json"
	if FileAccess.file_exists(output) or FileAccess.file_exists(receipt):
		check(false,"record output must be new")
		return
	game.state.muted = true
	game.state.music_muted = false
	game.state.reduced = true
	var bus := AudioServer.get_bus_index("Master")
	if bus!=0 or AudioServer.is_bus_mute(bus) or not is_zero_approx(AudioServer.get_bus_volume_db(bus)):
		check(false,"real Master must be 0 dB and unmuted")
		return
	game._screen("intro")
	var film = game.cinema
	if not film:
		check(false,"record intro open")
		return
	check(film.y.muted and not film.y.music_muted and not is_instance_valid(film.soundtrack.effects),"score-only Master routing at entry")
	var record := AudioEffectRecord.new()
	record.format = AudioStreamWAV.FORMAT_16_BITS
	var slot := AudioServer.get_bus_effect_count(bus)
	AudioServer.add_bus_effect(bus,record)
	await physics_frame
	var clock := Time.get_ticks_usec()
	record.set_recording_active(true)
	time_to(film,start)
	var points: Array = []
	var last_scene: float = film.t
	var max_step := 0.0
	for at: float in marks:
		while film.t<at:
			await process_frame
			var elapsed := float(Time.get_ticks_usec()-clock)/1000000.
			var target := minf(at,maxf(film.t,start+elapsed))
			max_step = maxf(max_step,target-last_scene)
			time_to(film,target)
			last_scene = target
		var voice = film.soundtrack.score
		if not is_instance_valid(voice) or is_instance_valid(film.soundtrack.effects) or not film.y.muted or film.y.music_muted:
			check(false,"missing music or unexpected cinematic foley/mute")
			break
		# Seeking is asynchronous at the switch. PCM and the very next mark check phase.
		var boundary := 60. if kind=="entry" else 89.
		var position: Variant = null if at==boundary else voice.get_playback_position()
		points.append([at, float(Time.get_ticks_usec()-clock)/1000000.,path_of(voice),position,voice.volume_db])
	record.set_recording_active(false)
	var wave := record.get_recording()
	AudioServer.remove_bus_effect(bus,slot)
	var duration := float(Time.get_ticks_usec()-clock)/1000000.
	var end: float = marks[-1]
	check(wave!=null and wave.stereo and wave.data.size()>4 and absf(wave.get_length()-(end-start))<=.20,"Master PCM duration and format")
	check(points.size()==marks.size() and max_step<=.10 and duration<=end-start+.45 and not AudioServer.is_bus_mute(bus) and is_zero_approx(AudioServer.get_bus_volume_db(bus)),"Master capture wall cadence and gain")
	if not failed:
		check(wave.save_to_wav(output)==OK,"Master WAV write")
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(wave.data)
		var f := FileAccess.open(receipt,FileAccess.WRITE)
		if f:
			check(f.store_string(JSON.stringify({
				"schema":2,"kind":kind,"story_start":start,"story_end":end,
				"cinema_sha":FileAccess.get_sha256("res://scripts/cinema.gd"),
				"cinema_audio_sha":FileAccess.get_sha256("res://scripts/cinema_audio.gd"),
				"score_asset_sha":FileAccess.get_sha256(STEM),"driver":AudioServer.get_driver_name(),
				"master_db":AudioServer.get_bus_volume_db(bus),
				"cinema_fx_instances":int(is_instance_valid(film.soundtrack.effects)),
				"sfx_muted":film.y.muted,"music_muted":film.y.music_muted,
				"wall_seconds":duration,"max_step":max_step,"sample_rate":wave.mix_rate,
				"stereo":wave.stereo,"pcm_bytes":wave.data.size(),"pcm_sha256":h.finish().hex_encode(),
				"points":points,
			})),"Master receipt write")
			f.close()
		else:
			check(false,"Master receipt open")
	game._finish_opening()
	await frames(2)
