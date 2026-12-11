extends SceneTree

var game
var failed := false

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr(why)

func peak(capture: AudioEffectCapture) -> float:
	var result := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		result = maxf(result,maxf(absf(frame.x),absf(frame.y)))
	return result

func exercise() -> void:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 3.0
	AudioServer.add_bus_effect(0,capture)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.control_pause = true
	game.save_path = "user://scrap-yard-no-write-score-proof.json"
	root.add_child(game)
	await create_timer(1.6).timeout
	var signal_peak := peak(capture)
	check(game.score.active_cue==0 and signal_peak>.009 and signal_peak<.25,"Entry cue must output a quiet, unclipped PCM mix")
	game.state.position.y = -10
	await create_timer(.81).timeout
	check(game.score.active_cue==2 and game.score.players[0].playing and game.score.players[1].playing and peak(capture)>.009,"Muelle must overlap audible entry deck during crossfade")
	game.state.music_muted = true
	await create_timer(.22).timeout
	peak(capture)
	await create_timer(.25).timeout
	check(peak(capture)<.001,"Muting must silence the real music bus")
	game.state.music_muted = false
	game.state.phase = "night"
	await create_timer(1.5).timeout
	check(game.score.active_cue==4 and peak(capture)>.009,"Night cue must produce real PCM after unmute")
	print("Godot bus: audible entry, overlapping decks, mute, audible night. Entry peak ",signal_peak)
	AudioServer.remove_bus_effect(0,0)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
