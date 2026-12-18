extends RefCounted

# Select different phrases of the original coast score. Each row is
# [start in film, title, offset in song, mix trim]. No title has to loop.
const MUSIC = {
	"intro":[[0.,"entrada",0.,-4.],[10.,"noche",0.,-6.],[29.,"sierra",15.,-7.],
		[38.,"islas",20.,-3.],[54.,"noche",12.,-8.],[61.,"",0.,0.],[73.,"darsena",10.,-3.]],
	"coin":[[0.,"entrada",20.,-5.],[4.7,"noche",5.33,-6.]],
	"first_watch":[[0.,"noche",8.,-6.]],
	"boss_hammer":[[0.,"noche",0.,-5.]],
	"boss_spider":[[0.,"sierra",20.,-7.]],
	"boss_king":[[0.,"noche",10.66,-4.]],
	"merchant":[[0.,"muelle",15.,-6.]],
	"port":[[0.,"muelle",0.,-5.]],
	"voyage":[[0.,"islas",5.,-3.]],
	"moto":[[0.,"entrada",10.,-4.]],
	"loader":[[0.,"taller",20.,-5.]],
	"drain":[[0.,"taller",5.,-4.]],
	"grid":[[0.,"sierra",0.,-4.]],
	"biome_0":[[0.,"entrada",30.,-3.]],
	"biome_1":[[0.,"taller",30.,-3.]],
	"biome_2":[[0.,"muelle",30.,-3.]],
	"biome_3":[[0.,"islas",30.,-3.]],
	"biome_4":[[0.,"sierra",30.,-3.]],
	"build_warehouse":[[0.,"entrada",5.,-4.]],
	"build_foundry":[[0.,"sierra",10.,-5.]],
	"build_robotics":[[0.,"muelle",10.,-4.]],
	"build_expansion":[[0.,"darsena",30.,-4.]],
	"build_ramp":[[0.,"islas",15.,-4.]]
}

var score: AudioStreamPlayer
var effects: AudioStreamPlayer
var phrases: Array
var current := -1

func player(parent: Node, path: String, db: float, offset := 0.) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	voice.stream = load(path+".ogg")
	voice.volume_db = db
	parent.add_child(voice)
	voice.play(offset)
	return voice

func start(film: Node) -> void:
	if not film.y.muted:
		effects = player(film,"res://assets/foley/cinema/"+film.key,0.)
	if not film.y.music_muted:
		phrases = MUSIC[film.key]

func mix(film: Node, time: float, duration: float) -> void:
	if phrases.is_empty():
		return
	if current+1<phrases.size() and time>=phrases[current+1][0]:
		while current+1<phrases.size() and time>=phrases[current+1][0]:
			current += 1
		if score:
			score.stop()
			score.queue_free()
			score = null
		var cue: Array = phrases[current]
		if cue[1]!="":
			score = player(film,"res://assets/music/"+cue[1],-70.,cue[2]+time-cue[0])
	if score:
		var end: float = phrases[current+1][0] if current+1<phrases.size() else duration
		var gain := smoothstep(0.,.72,time-phrases[current][0])*smoothstep(0.,.86,end-time)
		score.volume_db = phrases[current][3]+linear_to_db(maxf(.0001,gain))

func pause(paused: bool) -> void:
	if effects:
		effects.stream_paused = paused
	if score:
		score.stream_paused = paused

func stop() -> void:
	if effects:
		effects.stop()
	if score:
		score.stop()
