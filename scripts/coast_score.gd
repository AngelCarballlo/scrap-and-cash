extends Node

const CUES := [
	preload("res://assets/music/entrada.ogg"),
	preload("res://assets/music/taller.ogg"),
	preload("res://assets/music/muelle.ogg"),
	preload("res://assets/music/darsena.ogg"),
	preload("res://assets/music/noche.ogg")
]
const FADE := 1.15
const LEVEL := -14.0
const EDGE_DELAY := .26
var players: Array[AudioStreamPlayer] = []
var active := -1
var active_cue := -1
var wanted := -1
var dwell := 0.0
var blend := 1.0

func _ready() -> void:
	for i in range(2):
		var player := AudioStreamPlayer.new()
		player.volume_db = -80
		add_child(player)
		players.append(player)

func advance(cue: int, dt: float, audible: bool) -> void:
	if not audible:
		if active >= 0:
			for player in players:
				player.stop()
			active = -1
			active_cue = -1
			blend = 1.0
		return
	if cue != wanted:
		wanted = cue
		dwell = 0.0
	dwell += dt

	if active >= 0 and blend < 1:
		blend = minf(1,blend+dt/FADE)
		players[active].volume_db = LEVEL+linear_to_db(maxf(.0001,sin(blend*PI*.5)))
		var old := players[1-active]
		if old.playing:
			old.volume_db = LEVEL+linear_to_db(maxf(.0001,cos(blend*PI*.5)))
			if blend >= 1:
				old.stop()
	if cue != active_cue and blend >= 1 and (active < 0 or dwell >= EDGE_DELAY):
		var old_time := players[active].get_playback_position() if active>=0 else 0.0
		active = 0 if active < 0 else 1-active
		active_cue = cue
		blend = 0
		var track := CUES[cue].duplicate() as AudioStreamOggVorbis
		track.loop = true
		players[active].stream = track
		players[active].volume_db = -80
		players[active].play(fposmod(old_time,track.get_length()))

func _exit_tree() -> void:
	for player in players:
		player.stop()
		player.stream = null
