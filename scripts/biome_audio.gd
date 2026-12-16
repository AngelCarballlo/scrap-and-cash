extends Node

const Arch := preload("res://scripts/archipelago.gd")
const Road := preload("res://scripts/road.gd")
const Rows := preload("res://scripts/industrial_rows.gd")

enum { SEA, WRECK, OUTLET, TESLA }
const CLIPS := [
	preload("res://assets/audio/mar.ogg"),
	preload("res://assets/audio/pecio.ogg"),
	preload("res://assets/audio/vertido.ogg"),
	preload("res://assets/audio/central.ogg"),
]
# The rendered beds average -18.5 dBFS. Keep the surf beneath nearby detail
# and leave space for the score, collectibles and machinery.
const TRIM := [-20.5, -17., -18., -19.]
var players: Array[AudioStreamPlayer] = []
var unlocked := not OS.has_feature("web")
var last_point := Vector2.INF
var target := Vector4.ZERO
var gain := Vector4.ZERO

func _ready() -> void:
	set_process_input(not unlocked)
	for clip: AudioStreamOggVorbis in CLIPS:
		var voice := AudioStreamPlayer.new()
		clip.loop = true
		voice.stream = clip
		voice.volume_db = -80.
		add_child(voice)
		players.append(voice)

func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.is_pressed() and not e.is_echo():
		unlocked = true
		set_process_input(false)

# Follow the coastline, not the rectangular bounds of each biome. A shared
# edge backed by cliffs or another region is not a beach.
func _surf(p: Vector2) -> float:
	var area := Road.region(p)
	if area < 0:
		return 1. if Arch.water_at(p) or Arch.island_at(p)>=0 else 0.
	var shore := Road.contour(area)
	var nearest := 8.
	for i in shore.size():
		var edge := Geometry2D.get_closest_point_to_segment(p,shore[i-1],shore[i])
		var distance := p.distance_to(edge)
		if distance<nearest and (distance<.01 or Arch.water_at(edge+p.direction_to(edge)*.4)):
			nearest = distance
	return 1.-smoothstep(1.,8.,nearest)

func _levels(p: Vector2) -> Vector4:
	var hull := minf(p.distance_to(Arch.WRECK.get_center()),p.distance_to(Arch.DROWNED.get_center())+3.)
	var pipe := minf(p.distance_to(Arch.OUTLET.get_center()),p.distance_to(Rows.CENTERS[0])+2.)
	return Vector4(_surf(p),1.-smoothstep(5.,22.,hull),1.-smoothstep(3.,19.,pipe),
		1.-smoothstep(5.,23.,p.distance_to(Rows.CENTERS[1])))

func advance(yard, world_time: float, dt: float, active: bool) -> void:
	if not unlocked or not active or yard.muted or yard.indoors or yard.phase!="day":
		hush()
		return
	if last_point.distance_squared_to(yard.position)>.09:
		last_point = yard.position
		target = _levels(last_point)
	gain = gain.lerp(target,1.-exp(-5.3*dt))
	for i in players.size():
		var voice := players[i]
		if gain[i]<.002:
			if voice.playing:
				voice.stop()
			continue
		voice.volume_db = TRIM[i]+linear_to_db(gain[i])
		if not voice.playing:
			# Resume mid-cycle so a wave, pressure pulse or arc stays in phase
			# with the existing district effects, even when arriving by boat.
			voice.play(fposmod(world_time,voice.stream.get_length()))

func hush() -> void:
	if gain==Vector4.ZERO:
		return
	gain = Vector4.ZERO
	for voice in players:
		voice.stop()
