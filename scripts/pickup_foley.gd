extends Node

const SAMPLES := [
	preload("res://assets/foley/collect/pop_0.wav"),
	preload("res://assets/foley/collect/pop_1.wav"),
	preload("res://assets/foley/collect/pop_2.wav"),
	preload("res://assets/foley/collect/pop_3.wav"),
	preload("res://assets/foley/collect/pop_4.wav"),
]
const NOTES := [0,2,1,3]
var _last := -1000
var _note := 0
var _voice := 0
var _players: Array[AudioStreamPlayer] = []

# Keep a rapid cluster legible, with a fresh first note after a pause.
func cue(now: int, mass: int, scooped: bool) -> int:
	if now-_last<55:
		return -1
	if now-_last>290:
		_note = 0
	_last = now
	if mass>=6 or scooped:
		return 4
	var index: int = NOTES[_note]
	_note = (_note+1)%NOTES.size()
	return index

func collect(mass: int, scooped := false) -> void:
	var index := cue(Time.get_ticks_msec(),mass,scooped)
	if index<0 or DisplayServer.get_name()=="headless":
		return
	if _players.is_empty():
		for i in 3:
			var voice := AudioStreamPlayer.new()
			add_child(voice)
			_players.append(voice)
	var player := _players[_voice]
	_voice = (_voice+1)%_players.size()
	player.stream = SAMPLES[index]
	player.volume_db = -11.0 if scooped else -10.
	player.play()

func hush() -> void:
	for player in _players:
		player.stop()
	_last = -1000
