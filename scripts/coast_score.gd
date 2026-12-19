extends Node

enum { YARD, OUTFALL, PLANT, GRAVEYARD, NIGHT, RIDGE, OFFSHORE }
const CUES := [
	preload("res://assets/music/entrada.ogg"),
	preload("res://assets/music/taller.ogg"),
	preload("res://assets/music/muelle.ogg"),
	preload("res://assets/music/darsena.ogg"),
	preload("res://assets/music/noche.ogg"),
	preload("res://assets/music/sierra.ogg"),
	preload("res://assets/music/islas.ogg")
]
const FADE := 1.15
# The authored loops leave headroom (~-27 dBFS RMS) before mixing.
# Keep them audible while leaving the short press and tool sounds room.
const LEVEL := -1.5
const STARTUP_FADE := .28
const EDGE_DELAY := .26
var players: Array[AudioStreamPlayer] = []
var active := -1
var active_cue := -1
var outgoing_cue := -1
var wanted := -1
var dwell := 0.0
var blend := 1.0
var fade_span := FADE
# In-memory only: never carry playback between saves or change a new district's opening.
var interrupted_cue := -1
var interrupted_at := 0.0

func _ready() -> void:
	for i in range(2):
		var player := AudioStreamPlayer.new()
		# Don't expand a full song to a Web Audio sample on each crossing.
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.volume_db = -80
		add_child(player)
		players.append(player)

func advance(cue: int, dt: float, audible: bool) -> void:
	if not audible:
		if active >= 0:
			interrupted_cue = active_cue
			interrupted_at = players[active].get_playback_position()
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

	# Turning back across a seam should reverse the two live envelopes, not
	# finish the wrong district, stop the original loop and start it again.
	if active >= 0 and blend < 1. and cue==outgoing_cue and dwell>=EDGE_DELAY and players[1-active].playing:
		outgoing_cue = active_cue
		active_cue = cue
		active = 1-active
		blend = 1.-blend
	if active >= 0 and blend < 1:
		blend = minf(1,blend+dt/fade_span)
		players[active].volume_db = LEVEL+linear_to_db(maxf(.0001,sin(blend*PI*.5)))
		var old := players[1-active]
		if old.playing:
			old.volume_db = LEVEL+linear_to_db(maxf(.0001,cos(blend*PI*.5)))
			if blend >= 1:
				old.stop()
	if cue != active_cue and blend >= 1 and (active < 0 or dwell >= EDGE_DELAY):
		var startup := active<0
		var old_time := (interrupted_at if interrupted_cue==cue else 0.0) if startup else players[active].get_playback_position()
		interrupted_cue = -1
		active = 0 if startup else 1-active
		outgoing_cue = active_cue
		active_cue = cue
		# Fade in quickly when starting cold; keep the long equal-power district blend.
		fade_span = STARTUP_FADE if startup else FADE
		blend = .18 if startup else 0.0
		var track := CUES[cue].duplicate() as AudioStreamOggVorbis
		track.loop = true
		players[active].stream = track
		players[active].volume_db = LEVEL+linear_to_db(sin(blend*PI*.5)) if startup else -80.0
		players[active].play(fposmod(old_time,track.get_length()))

func _exit_tree() -> void:
	for player in players:
		player.stop()
		player.stream = null
