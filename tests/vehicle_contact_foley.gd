extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failed := false

class SilentBed:
	extends RefCounted
	var unlocked := true

	func hush() -> void:
		pass

class GameStub:
	extends RefCounted
	var biome_audio := SilentBed.new()
	var pickup_foley := SilentBed.new()
	var pause_reasons := 0
	var opening_layer: Node
	var overlay_name := ""

	func _story_open() -> bool:
		return false

class Recorder:
	extends "res://scripts/soundstage.gd"
	var emitted: Array[String] = []
	var gain_by_key := {}

	func _ready() -> void:
		add_child(motor)
		enabled = true
		played.connect(_remember)

	func _remember(key: String) -> void:
		emitted.append(key)
		# Inspect the actual selected SFX voice and original resource.
		for voice in voices:
			if voice.playing and voice.stream==clips.get(key):
				gain_by_key[key] = voice.volume_db
				break

	func release_fixture() -> void:
		hush()
		played.disconnect(_remember)
		motor.stream = null
		for voice in voices:
			voice.stream = null
		for bed in beds.values():
			var player := bed as AudioStreamPlayer
			player.stop()
			player.stream = null
		clips.clear()
		# Test-owned objects have no owner beyond the node being freed.
		game.biome_audio = null
		game.pickup_foley = null
		game = null
		y = null

	func _quiet_world() -> void:
		pass

	# Isolate this input order without requiring art, weather, animation or UI.
	func _movement() -> void:
		pass

	func _crew() -> void:
		pass

	func _shift() -> void:
		pass

	func _weather(_dt: float) -> void:
		pass

func _initialize() -> void:
	_exercise.call_deferred()

func _exercise() -> void:
	var f := Recorder.new()
	f.game = GameStub.new()
	f.y = Yard.new()
	root.add_child(f)
	_travel_case(f,"loader","drop")
	_travel_case(f,"V04","girder")
	_travel_case(f,"V03","splash")
	_dusk_case(f,true)
	_dusk_case(f,false)
	f.emitted.clear()
	f.event("scooped")
	f.cue("port_bell")
	_count(f,"scoop",1,"A scoop still emits its existing bucket accent")
	_count(f,"port_bell",1,"Legacy bell can still play")
	_level(PackedFloat32Array([float(f.gain_by_key.get("scoop",0.)),float(f.gain_by_key.get("port_bell",0.))]),
		PackedFloat32Array([-20.,-17.]),"Scoop and bell retained configured gains")
	f.release_fixture()
	f.queue_free()
	# Match the existing soundstage suite: let the Dummy mixer release its
	# resources before the SceneTree exits; do not filter any diagnostics.
	var end := Time.get_ticks_msec()+150
	while Time.get_ticks_msec()<end:
		await process_frame
	if not failed:
		print("Vehicle foley: mute, first .05 s frame, dusk/dawn, next contact and existing gain PASS")
	quit(1 if failed else 0)

func _travel_case(f: Recorder, vehicle: String, key: String) -> void:
	# Case 1: the logical motion completes while audio is muted.
	if not _begin(f,vehicle,0):
		return
	var trim := -12. if vehicle=="loader" else -13.
	var motor_resource: AudioStream = f.motor.stream
	_level(PackedFloat32Array([f.motor.volume_db]),PackedFloat32Array([-25.]),vehicle+" idle gain before mute")
	f.y.muted = true
	f.hush()
	_progress(f,vehicle,50)
	for voice in f.voices:
		if voice.playing:
			failed = true
			printerr(vehicle+" voice active while muted")
	if f.motor.playing:
		failed = true
		printerr(vehicle+" motor active while muted")
	f.y.muted = false
	f.advance(.05)
	_count(f,key,0,vehicle+" stale contact after mute")
	_level(PackedFloat32Array([f.motor.volume_db]),PackedFloat32Array([-25.]),vehicle+" same idle gain on resume")
	if motor_resource==null or f.motor.stream!=motor_resource:
		failed = true
		printerr(vehicle+" idle resource changed on resume")
	# A later independent operation on the same ledger can fire once.
	if not _start_motion(f,vehicle,1):
		return
	f.emitted.clear()
	f.advance(.05)
	_progress(f,vehicle,50)
	_count(f,key,1,vehicle+" subsequent independent contact")
	_level(PackedFloat32Array([float(f.gain_by_key.get(key,0.))]),PackedFloat32Array([trim]),
		vehicle+" later contact keeps authored gain")
	# Case 2: re-enable while the motion is still before the contact point.
	if not _begin(f,vehicle,0):
		return
	f.y.muted = true
	f.hush()
	_progress(f,vehicle,13 if vehicle=="loader" else 19)
	_advance_motion(f,vehicle,.025)
	f.advance(.025)
	_count(f,key,0,vehicle+" premature contact while rearming")
	f.y.muted = false
	# Main advances physics before the first audible sample. The threshold
	# is crossed in THIS frame, not after an extra audible seed sample.
	_advance_motion(f,vehicle,.05)
	f.advance(.05)
	_count(f,key,1,vehicle+" contact on first audible frame")
	_level(PackedFloat32Array([float(f.gain_by_key.get(key,0.))]),PackedFloat32Array([trim]),
		vehicle+" first live contact keeps authored gain")
	_progress(f,vehicle,50)
	_count(f,key,1,vehicle+" no repeated contact")

func _dusk_case(f: Recorder, contact_at_dusk: bool) -> void:
	if not _begin(f,"loader",0):
		return
	var y := f.y
	y.reduced = true # No unrelated blackout animation is needed for this fixture.
	var threshold := Yard.Loader.DUMP_SECONDS*.42
	for i in (13 if contact_at_dusk else 12):
		y.tick(.05)
		f.advance(.05)
	if y.shovel.dump_left<=threshold:
		failed = true
		printerr("Fixture crossed the loader threshold before dusk")
	y.day_clock = Yard.DAY_LIMIT-.025
	y.tick(.05) # Actual Yard order: tick shovel, then open the night.
	f.event(y.state_event)
	f.advance(.05) # Actual audible-but-night branch; never a direct vehicle call.
	if y.phase!="night" or y.muted or not f.can_play() or f.motor.playing or (y.shovel.dump_left<=threshold)!=contact_at_dusk:
		failed = true
		printerr("Invalid dusk fixture: phase, mixer, or threshold")
	_count(f,"drop",0,"No vehicle contact emitted on dusk frame")
	var frozen := y.shovel.dump_left
	var night_day := y.day
	for frame in 900:
		var serial := y.serial
		y.tick(.05)
		if y.serial!=serial:
			f.event(y.state_event)
		f.advance(.05)
		if y.phase=="day":
			break
	if y.phase!="day" or y.day!=night_day+1 or not is_equal_approx(y.shovel.dump_left,frozen):
		failed = true
		printerr("Invalid dawn fixture: did not enter day with a frozen vehicle clock")
	_count(f,"drop",0,"Never replay yesterday's contact as dawn begins")
	y.tick(.05)
	f.advance(.05)
	_count(f,"drop",0 if contact_at_dusk else 1,"Only a fresh threshold after sunrise sounds")
	for i in 30:
		y.tick(.05)
		f.advance(.05)
	_count(f,"drop",0 if contact_at_dusk else 1,"No duplicate while old dump settles")
	if _start_motion(f,"loader",1):
		f.emitted.clear()
		f.advance(.05)
		_progress(f,"loader",30)
		_count(f,"drop",1,"A later independent dump always sounds normally")

func _begin(f: Recorder, vehicle: String, index: int) -> bool:
	f.hush()
	f.y = Yard.new()
	f.y.intro_step = Yard.Intro.DONE
	f.y.central_awake = true
	f.y.driving = true
	f.emitted.clear()
	if not _start_motion(f,vehicle,index):
		return false
	f.advance(.05)
	return true

func _start_motion(f: Recorder, vehicle: String, index: int) -> bool:
	var y := f.y
	var started: bool
	if vehicle=="loader":
		y.shovel.occupied = true
		y.shovel.repaired = true
		y.shovel.at = Yard.SCALE
		y.position = y.shovel.at
		y.mass_pending = 0 # Previous batch already left the press.
		y.shovel.cargo[0] = 2
		started = y.shovel.start_dump(y)
	else:
		var machine := y.boat if vehicle=="V03" else y.digger
		machine.occupied = true
		machine.repaired = true
		machine.at = machine.sources()[index]
		y.position = machine.at
		started = machine.begin(y,index)
	if not started:
		failed = true
		printerr("Could not start fixture motion: "+vehicle)
	return started

func _advance_motion(f: Recorder, vehicle: String, dt: float) -> void:
	var y := f.y
	if vehicle=="loader":
		y.shovel.tick(y,dt)
	else:
		var machine := y.boat if vehicle=="V03" else y.digger
		machine.tick(y,Vector2.ZERO,dt)

func _progress(f: Recorder, vehicle: String, frames: int) -> void:
	for i in frames:
		_advance_motion(f,vehicle,.05)
		f.advance(.05)

func _count(f: Recorder, key: String, expected: int, label: String) -> void:
	var actual := f.emitted.count(key)
	if expected!=actual:
		failed = true
		printerr("%s: expected %d, received %d" % [label,expected,actual])

func _level(actual: PackedFloat32Array, expected: PackedFloat32Array, label: String) -> void:
	for i in expected.size():
		if not is_equal_approx(actual[i],expected[i]):
			failed = true
			printerr("%s: expected %f dB, received %f dB" % [label,expected[i],actual[i]])
