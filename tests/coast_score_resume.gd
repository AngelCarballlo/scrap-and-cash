extends SceneTree

const Score := preload("res://scripts/coast_score.gd")
var failures := PackedStringArray()

func _initialize() -> void:
	exercise.call_deferred()

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr(label)

func voices(score) -> int:
	var count := 0
	for voice in score.players:
		count += int(voice.playing)
	return count

# process_frame may race the audio callback, especially with a dummy driver.
func reaches(voice: AudioStreamPlayer, position: float, tolerance := .42) -> bool:
	var until := Time.get_ticks_msec()+1500
	while Time.get_ticks_msec()<until:
		if voice.playing and absf(voice.get_playback_position()-position)<tolerance:
			return true
		await process_frame
	return false

func clock_runs(voice: AudioStreamPlayer) -> bool:
	var start := voice.get_playback_position()
	var until := Time.get_ticks_msec()+1500
	while Time.get_ticks_msec()<until:
		var delta := voice.get_playback_position()-start
		if voice.playing and delta>.035 and delta<.6:
			print("native Ogg playback advanced ",delta," s; mixer ",AudioServer.get_mix_rate()," Hz")
			return true
		await process_frame
	return false

# Ogg PLAYBACK_TYPE_STREAM resources retire on the audio thread, not on
# process_frame. The existing biome audio regression applies the same drain.
func release_score(instance: Score) -> void:
	for player in instance.players:
		player.stop()
		player.stream = null
	instance.queue_free()
	var started := Time.get_ticks_msec()
	var age := AudioServer.get_time_since_last_mix()
	var callbacks := 0
	while Time.get_ticks_msec()-started<1200:
		await process_frame
		var now := AudioServer.get_time_since_last_mix()
		if now+.001<age:
			callbacks += 1
		age = now
		if callbacks>=3 and Time.get_ticks_msec()-started>=350:
			break
	expect(callbacks>=3,"FIXTURE: no three closing mixer callbacks")
	expect(not is_instance_valid(instance),"fixture: score instance was not retired")

func exercise() -> void:
	var score := Score.new()
	root.add_child(score)
	score.advance(Score.PLANT,0.1,false)
	expect(voices(score)==0 and score.active==-1,"unstarted score must stay silent")
	score.advance(Score.PLANT,0.1,true)
	expect(voices(score)==1,"one voice on an actual cold start")
	var voice: AudioStreamPlayer = score.players[score.active]
	voice.seek(12.5)
	if not (await reaches(voice,12.5)) or not (await clock_runs(voice)):
		printerr("FIXTURE: no running Ogg clock after seek to 12.5 seconds")
		voice = null
		await release_score(score)
		quit(2)
		return
	var checkpoint := voice.get_playback_position()
	score.advance(0,0.,false) # cinema or application pause: argument is not the active track
	score.advance(0,0.,false) # no overwrite from a second suspend or mute notification
	expect(voices(score)==0 and score.active==-1,"all music voices mute during interruption")
	score.advance(Score.PLANT,.1,true)
	await process_frame
	expect(voices(score)==1,"only one music voice after re-entry")
	expect(await reaches(score.players[score.active],checkpoint),"same district must resume its interrupted phrase")
	score.advance(0,0.,false)
	score.advance(Score.OFFSHORE,0.,false)
	expect(voices(score)==0,"a district change while muted must not start a voice")
	score.advance(Score.OFFSHORE,.1,true)
	await process_frame
	expect(voices(score)==1 and score.active_cue==Score.OFFSHORE,"resume into new district, not old district")
	expect(score.players[score.active].get_playback_position()<.5,"different district must start at its own beginning")
	# Main._music_cue() maps sailing and disembarked offshore islands to the
	# same cue: an interruption between them preserves the same composition.
	var offshore: AudioStreamPlayer = score.players[score.active]
	offshore.seek(8.0)
	if not (await reaches(offshore,8.0)) or not (await clock_runs(offshore)):
		printerr("FIXTURE: no running offshore Ogg clock")
		offshore = null
		voice = null
		await release_score(score)
		quit(2)
		return
	var at_sea := offshore.get_playback_position()
	score.advance(0,0.,false)
	score.advance(Score.OFFSHORE,.1,true)
	expect(voices(score)==1 and (await reaches(score.players[score.active],at_sea)),"sea to island is the same composition; preserve its phrase")
	for i in 12:
		score.advance(Score.OFFSHORE,.1,true)
	for i in 3:
		score.advance(Score.OUTFALL,.1,true)
	expect(voices(score)==2,"audible normal district transition still crossfades")
	score.advance(0,0.,false)
	expect(voices(score)==0,"interruption stops both sides of a live crossfade")
	voice = null
	offshore = null
	await release_score(score)
	var next_game := Score.new()
	root.add_child(next_game)
	next_game.advance(Score.PLANT,0.,false)
	expect(voices(next_game)==0,"fresh inactive score cannot start a background voice")
	next_game.advance(Score.PLANT,.1,true)
	await process_frame
	expect(voices(next_game)==1 and next_game.players[next_game.active].get_playback_position()<.5,"no bookmark survives into a new score instance")
	await release_score(next_game)
	if failures.is_empty():
		print("Coast score: same phrase, silence, new district, seam and fresh instance PASS")
	quit(0 if failures.is_empty() else 1)
