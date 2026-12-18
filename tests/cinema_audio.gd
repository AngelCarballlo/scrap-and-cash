extends SceneTree

const Cinema = preload("res://scripts/cinema.gd")
const Soundtrack = preload("res://scripts/cinema_audio.gd")

class AudioHost extends Node:
	var key := "intro"
	var y := {"muted":false,"music_muted":false}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	# A timing edit should fail here if the matching stem wasn't re-baked.
	for key in Cinema.LENGTH:
		var length: float = Cinema.LENGTH[key]
		var clip := load("res://assets/foley/cinema/"+key+".ogg") as AudioStreamOggVorbis
		assert(not clip.loop and absf(clip.get_length()-length)<.03,key)
		var phrases: Array = Soundtrack.MUSIC[key]
		assert(phrases[0][0]==0.)
		for i in phrases.size():
			var cue: Array = phrases[i]
			var end: float = phrases[i+1][0] if i+1<phrases.size() else length
			assert(end>cue[0])
			if cue[1]!="":
				var music := load("res://assets/music/"+cue[1]+".ogg") as AudioStreamOggVorbis
				assert(cue[2]+end-cue[0]<=music.get_length()+.01,key)
	for effects_off in [false,true]:
		for music_off in [false,true]:
			var film := AudioHost.new()
			root.add_child(film)
			film.y.muted = effects_off
			film.y.music_muted = music_off
			var track = Soundtrack.new()
			track.start(film)
			track.mix(film,0.,96.)
			assert(is_instance_valid(track.score)!=music_off)
			assert(is_instance_valid(track.effects)!=effects_off)
			for paused in [true,false]:
				track.pause(paused)
				for player in film.get_children():
					assert(player.stream_paused==paused)
			track.mix(film,65.,96.)
			assert(not track.score)
			track.mix(film,81.,96.)
			assert(is_instance_valid(track.score)!=music_off)
			track.stop()
			for player in film.get_children():
				assert(not player.playing)
			film.queue_free()
			await process_frame
	OS.delay_msec(180)
	await process_frame
	print("23 stems, score ranges, effects/music switches, pause and stop PASS")
	quit()
