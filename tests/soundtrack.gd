extends SceneTree

var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = load("res://main.tscn").instantiate()
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.save_path = "user://scrap-yard-score-test.json"
	root.add_child(game)
	await process_frame
	if not "score" in game:
		printerr("Actual scene has no adaptive music")
		quit(1)
		return
	var score = game.score
	score.advance(0,.01,false)
	score.advance(0,.01,true)
	check(score.players[score.active].volume_db>-18.0,"Starting the score must not wait at an effectively silent level")
	score.advance(0,.33,true)
	check(score.players[score.active].volume_db>=-2.0 and score.blend==1.0,"Audible mix must settle in under a third of a second")
	for cue in range(5):
		score.advance(cue,.4,true)
		score.advance(cue,1.3,true)
		score.advance(cue,1.3,true)
		check(score.active_cue==cue and score.players[score.active].playing,"Zone "+str(cue)+" must play its own loop")
		check(score.players[score.active].stream.loop,"Cue must loop locally")
		await create_timer(.07).timeout
	check(game._music_cue()==0,"First yard starts with the entry cue")
	game.state.position = game.state.COAST.RELAY
	check(game._music_cue()==2,"Central has its own cue")
	game.state.phase = "night"
	check(game._music_cue()==4,"Night overrides geography")
	game.state.music_muted = true
	game.state.phase = "day"
	game.state.position = game.state.HOME
	var new_state = game.state.get_script().new()
	check(new_state.restore(game.state.snapshot()) and new_state.music_muted,"Music mute survives reload without silencing foley")
	score.advance(2,.4,true)
	score.advance(2,.2,true)
	check(score.players[0].playing and score.players[1].playing,"Two decks overlap during a real crossfade")
	await create_timer(.07).timeout
	score.advance(4,.05,false)
	check(not score.players[0].playing and not score.players[1].playing,"Mute silences both fading decks")
	score.advance(4,.1,true)
	score.advance(4,1.3,true)
	check(score.active_cue==4 and score.players[score.active].playing,"Unmute after a partial fade must resume the soundtrack")
	# Let the audio server release playback before tearing down the scene.
	score.advance(4,.05,false)
	await create_timer(.11).timeout
	game.queue_free()
	await process_frame
	await create_timer(.11).timeout
	if not failures:
		print("Soundtrack: five synced loops, region and night routing, transition, and persisted mute PASS")
	quit(1 if failures else 0)
