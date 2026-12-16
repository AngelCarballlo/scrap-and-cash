extends SceneTree

var game
var failed := false

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr(why)

func metric(capture: AudioEffectCapture) -> Vector2:
	var pcm := capture.get_buffer(capture.get_frames_available())
	if pcm.is_empty():
		return Vector2.ZERO
	var edge := 0.0
	var sum := 0.0
	for frame in pcm:
		edge = maxf(edge,maxf(absf(frame.x),absf(frame.y)))
		sum += frame.length_squared()
	return Vector2(sqrt(sum/(pcm.size()*2.0)),edge)

func exercise() -> void:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 3.0
	AudioServer.add_bus_effect(0,capture)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.sfx.enabled = true
	game.play_cutscenes = false
	game.save_path = "user://scrap-yard-score-proof-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	root.size = Vector2i(390,844)
	await process_frame
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await create_timer(.48).timeout
	var startup := metric(capture)
	check(game.score.active_cue==0 and startup.x>.012,"Music should be audible within half a second; startup RMS "+str(startup.x))
	await create_timer(1.45).timeout
	var entry := metric(capture)
	check(entry.x>.024 and entry.y<.35,"Entry should have room for foley without disappearing; RMS/peak "+str(entry))
	game.state.position = Vector2(41,-6)
	await create_timer(.81).timeout
	var dock := metric(capture)
	check(game.score.active_cue==2 and game.score.players[0].playing and game.score.players[1].playing and dock.x>.023,"Central must overlap audible entry deck during crossfade")
	game._play("heavy_pick")
	await create_timer(.35).timeout
	var combined := metric(capture)
	check(combined.y<.65,"Music plus game foley must leave ample headroom; peak "+str(combined.y))
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await create_timer(.17).timeout
	metric(capture)
	await create_timer(.2).timeout
	check(metric(capture).y<.001 and game.score.active_cue==-1,"Suspending the game silences both decks")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await create_timer(.46).timeout
	check(game.score.active_cue==2 and metric(capture).x>.012,"Resuming restarts only the current district")
	game.state.music_muted = true
	await create_timer(.22).timeout
	metric(capture)
	await create_timer(.25).timeout
	check(metric(capture).y<.001,"Muting must silence the real music bus")
	game.state.music_muted = false
	game.state.central_awake = true
	game.state.watch.told = true
	game.state._open_night(false)
	await create_timer(1.1).timeout
	var night := metric(capture)
	check(game.score.active_cue==4 and night.x>.023,"Night cue must produce present PCM after unmute")
	print("Godot bus: start %.3f RMS, entry %.3f RMS/%.3f peak, dock %.3f RMS, foley overlap %.3f peak, night %.3f RMS." %
		[startup.x,entry.x,entry.y,dock.x,combined.y,night.x])
	AudioServer.remove_bus_effect(0,0)
	game.score.advance(4,.05,false)
	game.sfx.hush()
	game.queue_free()
	# Audio drivers retire the streams asynchronously.
	await create_timer(.2).timeout
	quit(1 if failed else 0)
