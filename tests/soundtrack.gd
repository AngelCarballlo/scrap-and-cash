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
	game.play_cutscenes = false
	game.save_path = "user://scrap-yard-score-test-%d.json"%Time.get_ticks_usec()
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
	check(score.CUES.size()==7,"Every mainland district, offshore and night need separate cues")
	var paths := {}
	for cue in score.CUES.size():
		var track: AudioStreamOggVorbis = score.CUES[cue]
		check(not paths.has(track.resource_path),"No district may reuse another track")
		paths[track.resource_path] = true
		if cue!=4:
			check(absf(track.get_length()-40.)<.001,"Day cue "+str(cue)+" must stay on the shared loop boundary")
		score.advance(cue,.4,true)
		score.advance(cue,1.3,true)
		score.advance(cue,1.3,true)
		check(score.active_cue==cue and score.players[score.active].playing,"Zone "+str(cue)+" must play its own loop")
		check(score.players[score.active].stream.loop,"Cue must loop locally")
		await create_timer(.07).timeout
	check(game._music_cue()==0,"First yard starts with the entry cue")
	var y = game.state
	for district in 5:
		y.position = y.Arch.PORTS[district][1]
		check(game._music_cue()==[0,1,2,3,5][district],"Wrong music at "+str(y.Arch.PORTS[district][0]))
	y.position = y.COAST.BARGE_LOCKER
	check(game._music_cue()==3,"Walking onto the barge stays in the graveyard")
	y.boat.repaired = true
	y.boat.occupied = true
	y.driving = true
	y.position = y.Arch.PORTS[3][2]
	check(game._music_cue()==6,"Boarding starts the offshore score")
	y.boat.occupied = false
	y.driving = false
	for island in y.Arch.CENTERS:
		y.position = island
		check(game._music_cue()==6,"Stay offshore after landing on "+str(island))
	game.state.phase = "night"
	check(game._music_cue()==4,"Night overrides geography")
	y.boat.repaired = false
	game.state.music_muted = true
	game.state.phase = "day"
	game.state.position = game.state.HOME
	var new_state = game.state.get_script().new()
	check(new_state.restore(game.state.snapshot()) and new_state.music_muted,"Music mute survives reload without silencing foley")
	score.advance(2,.1,true)
	check(score.active_cue==6,"A brief brush with the mainland must not restart the music")
	score.advance(2,.4,true)
	score.advance(2,.2,true)
	check(score.players[0].playing and score.players[1].playing,"Two decks overlap during a real crossfade")
	await create_timer(.07).timeout
	score.advance(4,.05,false)
	check(not score.players[0].playing and not score.players[1].playing,"Mute silences both fading decks")
	score.advance(4,.1,true)
	score.advance(4,1.3,true)
	check(score.active_cue==4 and score.players[score.active].playing,"Unmute after a partial fade must resume the soundtrack")
	# Turn back on an open boundary: a brief brush must not churn decks.
	# Once the return holds, reverse the live blend without restarting either loop.
	for hz in [30,60,120]:
		var dt := 1./int(hz)
		score.advance(0,0.,false)
		score.advance(0,dt,true)
		score.advance(0,.35,true)
		var home := int(score.active)
		var track = score.players[home].stream
		for i in ceili((score.EDGE_DELAY+.23)/dt):
			score.advance(2,dt,true)
		var away := 1-home
		check(score.active_cue==2 and score.players[home].playing,"Both decks must be live before the turn")
		for i in floori((score.EDGE_DELAY-.04)/dt):
			score.advance(0,dt,true)
		check(score.active_cue==2,"A short return across the seam should not reverse the fade")
		for i in ceili(.10/dt):
			score.advance(0,dt,true)
		check(score.active==home and score.active_cue==0 and score.players[home].stream==track,
			"A sustained return must reuse the original playing deck at %d Hz"%hz)
		var away_db:float=score.players[away].volume_db
		score.advance(0,dt,true)
		check(score.players[away].volume_db<away_db,"The district left behind must already be fading down")
		score.advance(0,1.3,true)
		check(score.active==home and not score.players[away].playing,"Return must finish with only the original deck")
	# Let the audio server release playback before tearing down the scene.
	score.advance(4,.05,false)
	await create_timer(.11).timeout
	game.queue_free()
	await process_frame
	await create_timer(.11).timeout
	if not failures:
		print("Soundtrack: six day loops + night, region and night routing, transition, and persisted mute PASS")
	quit(1 if failures else 0)
