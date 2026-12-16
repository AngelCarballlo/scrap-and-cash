extends Node

const SAMPLES := [
	preload("res://assets/foley/collect/pop_0.wav"),
	preload("res://assets/foley/collect/pop_1.wav"),
	preload("res://assets/foley/collect/pop_2.wav"),
	preload("res://assets/foley/collect/pop_3.wav"),
	preload("res://assets/foley/collect/pop_4.wav"),
	preload("res://assets/foley/collect/pop_5.wav"),
]
const NOTES := [0,1,2]
var _last := -1000
var _note := 0
var _voice := 0
var _players: Array[AudioStreamPlayer] = []

# Keep a rapid cluster legible, with a fresh first note after a pause.
func cue(now: int, mass: int, scooped: bool) -> int:
	if now-_last<34:
		return -1
	if now-_last>290:
		_note = 0
	_last = now
	if mass>=6 or scooped:
		return 4
	var index := 5 if _note==NOTES.size() else int(NOTES[_note])
	_note = (_note+1)%(NOTES.size()+1)
	return index

func collect(mass: int, scooped := false) -> void:
	var index := cue(Time.get_ticks_msec(),mass,scooped)
	if index<0 or DisplayServer.get_name()=="headless":
		return
	if _players.is_empty():
		for i in 4:
			var voice := AudioStreamPlayer.new()
			add_child(voice)
			_players.append(voice)
	var player := _players[_voice]
	_voice = (_voice+1)%_players.size()
	player.stream = SAMPLES[index]
	player.volume_db = -11.5 if scooped else (-13. if index==5 else -10.)
	player.play()

func hush() -> void:
	for player in _players:
		player.stop()
	_last = -1000
