extends Node
## Scene-local foley only. Observe animation/simulation, never mutate either.
const Yard := preload("res://scripts/yard.gd")
const ROOT := "res://assets/foley/yard/"
const OLD := "res://assets/foley/"
const LEGACY := {
	"port_bell":-17., "dog_alert":-8., "weigh_sale":-6., "press_cash":-7.5,
	"freight_cart":-14., "freight_cable":-14., "freight_repair":-9.,
	"upgrade":-7., "gate":-8., "heavy_pick":-10., "pick":-10.,
}
const MAX_VOICES := 8
const COOLDOWN := {
	"switch":.14, "refuse":.55, "radio":.35, "bag":.22, "slide":.42, "dog_alert":.76,
	"socket":.09, "break":.125, "enemy_off":.125, "arc":.18, "alarm":.47, "pulse":.093, "swipe":.115,
	"weld":.35, "girder":.2, "stolen":.4, "low":1., "boss":.85, "charge":.4,
}
const VARIATION := [1., .967, 1.046, .989, 1.028, .948, 1.013]
const TONAL := ["cache","charge","stolen","sleep","low","dawn","aurora","beacon"]
const FIRED := ["swipe","pulse","falling","aurora"]
const POST := ["","arc","switch","alarm"]
const CITY := {"tower":"pulse","mortar":"blast","coil":"arc","flak":"shield"}
const FX := {"blast":"blast","slam":"girder","boss_warning":"alarm","rally":"boss",
	"jam":"jam","firefly":"cock","rush":"swipe"}

signal played(key: String)
var enabled := DisplayServer.get_name()!="headless"
var game
var y: Yard
var voices: Array[AudioStreamPlayer] = []
var motor := AudioStreamPlayer.new()
var drive := ""
var throttle := 0.
var beds := {}
var levels := {}
var clips := {}
var next_cue := {}
var variant := {}
var clock := 0.
var previous_time := -1.
var panel := ""
var foot := -1
var last_boot_stamp := -1.
var last_boot_at := Vector2.INF
var last_boot_space := -3
var boots := preload("res://scripts/boot_bank.gd").new()
var gates := -1
var winding := false
var previous_energy := -1
var foot_after := 0.
var previous_load := [-1,-1]
var dial := -1
var hopper := -1
var dump := 0.
var hook := 0.
var was_riding := false
var wave := 0
var boss := false
var lost := 0
var gaps := 0
var overheated := false
var last_fx := {}

func _ready() -> void:
	game = get_parent()
	y = game.state
	was_riding = y.driving
	add_child(motor)
	y.construction_changed.connect(_build)
	y.watch.fired.connect(_fired)
	y.watch.impact.connect(_impact)
	y.watch.reconstructed.connect(_night.bind(false))
	gaps = y.watch.gaps()

func can_play() -> bool:
	return enabled and game.biome_audio.unlocked and not y.muted and game.pause_reasons==0 and not is_instance_valid(game.opening_layer)

func hush() -> void:
	for voice in voices:
		voice.stop()
	next_cue.clear()
	motor.stop()
	_seed_vehicle_contacts()
	_stop_beds()
	game.pickup_foley.hush()
	game.biome_audio.hush()
	_quiet_world()
	previous_load.fill(-1)
	previous_time = -1.
	foot = -1
	last_boot_at = Vector2.INF
	last_boot_stamp = -1.
	gates = -1
	dial = -1
	previous_energy = -1
	winding = false

func _quiet_world() -> void:
	if game.world.machine.voice.playing:
		game.world.machine.voice.stop()
	if is_instance_valid(game.world.dog_bark) and game.world.dog_bark.playing:
		game.world.dog_bark.stop()

func _clip(key: String, loop := false) -> AudioStream:
	if not clips.has(key):
		var path := (OLD if key in LEGACY else ROOT)+key+(".ogg" if loop else ".wav")
		var sample: AudioStream = load(path)
		if loop:
			(sample as AudioStreamOggVorbis).loop = true
		clips[key] = sample
	return clips[key]

# Use a small pool, not one cut-off channel or one new player per hit.
# Pitch variation is local to each cue and never consumes gameplay RNG.
func cue(key: String, trim := 0., pitch := 1.) -> void:
	if not can_play() or clock < float(next_cue.get(key, -1.)):
		return
	var voice: AudioStreamPlayer
	for player in voices:
		if not player.playing:
			voice = player
			break
	if not voice:
		if voices.size()>=MAX_VOICES:
			voice = voices[0]
			for player in voices:
				if player.volume_db<voice.volume_db:
					voice = player
			if voice.volume_db>=float(LEGACY.get(key,-13.))+trim:
				return
		else:
			voice = AudioStreamPlayer.new()
			add_child(voice)
			voices.append(voice)
	var index := int(variant.get(key,0))
	if key.begins_with("foot_"):
		voice.stream = boots.take(key.trim_prefix("foot_"),_boot_room(),index)
		variant[key] = (index+1)%boots.ORDER.size()
	else:
		if key not in LEGACY and key not in TONAL:
			pitch *= VARIATION[index]
			variant[key] = (index+1)%VARIATION.size()
		voice.stream = _clip(key)
	voice.volume_db = float(LEGACY.get(key,-13.))+trim
	voice.pitch_scale = pitch
	voice.play()
	next_cue[key] = clock + float(COOLDOWN.get(key,.075))
	if key in ["land","park"]:
		foot_after = clock+.17
	played.emit(key)

func event(key: String) -> void:
	if key in ["fed","freight_waiting"] and "dynamo" in y and y.get("dynamo").gain>0:
		cue("charge",-3.)
	match key:
		"arc_fault": cue("switch",0.,.66)
		"pump_lift":
			cue("ram",-1.,.82)
			cue("splash",-3.,.78)
		"pump_balance":
			cue("hatch",-.5,.82)
			cue("steam",-6.,.74)
		"car_boarded","loader_boarded","car_exited","machine":
			# Repairs of a parked V03/V04 also emit "machine".
			cue(("board" if y.driving else "park") if was_riding!=y.driving else "wrench")
			was_riding = y.driving
			previous_energy = -1
		"scooped": cue("scoop",-7.)
		"extracting": cue("winch" if y.boat.occupied else "ram")
		"extracted": cue("hold" if y.boat.occupied else "drop")
		"dumping": cue("ram")
		"inventory_dropped": cue("drop")
		"stored": cue("weigh_sale")
		"inventory_moved","withdrawn": cue("socket",-2.,1.16 if y.event_part in [0,1] else .9)
		"collector_order": cue("radio")
		"worker_sale","worker_freight": cue("weigh_sale",-6.)
		"freight_waiting": cue("hatch",-3.)
		"fed":
			# The main press has its own intake and compression, synced to the jaws.
			if y.event_part!=Yard.Port.MAIN or y.active_machine()!=null:
				cue("drop",-3.)
		"barge_moored": cue("splash")
		"closed":
			last_fx.clear()
			previous_energy = -1
			gates = -1
			wave = 0
			boss = false
			overheated = false
			lost = 0
			gaps = y.watch.gaps()
			cue("blackout" if y.blackout_left>0. else "sleep")
		"dawn":
			if y.event_value>lost:
				cue("stolen")
			elif not y.merchant_day():
				cue("dawn",-2.)

func _build(_id: String, stage: int) -> void:
	# A skipped construction emits all remaining stages in one frame.
	if stage==0:
		cue("ram")
	elif y.construction>0.:
		cue("girder" if stage==1 else "weld",0.,1.-y.zone*.045)

func _fired(kind: int, tier: int, _a: Vector2, _b: Vector2) -> void:
	if kind>=0 and kind<FIRED.size():
		cue(FIRED[kind],-3. if kind==1 else 0.,1.-(tier-1)*.045)

func _impact(enemy: Dictionary, source: String, damage: int, killed: bool) -> void:
	if killed:
		cue("enemy_off",1. if enemy.has("boss") else -2.,.7 if enemy.has("boss") else 1.)
	elif damage==0:
		cue("shield",-2.)
	elif enemy.state=="breach" and source=="defense":
		cue("girder",-6.)
	elif source not in ["defense","missile"]:
		cue("socket",-5.,.85)

# Read the actual trails, not timers. A blast sounds on contact even on a miss,
# pauses with the game and stays aligned at 2x. Ignore redraws of the same FX.
func _effect(fx: Dictionary, key: String, trim: float, audible: bool) -> void:
	if key!="" and fx.end>float(last_fx.get(fx.kind,-1.)):
		last_fx[fx.kind] = fx.end
		if audible:
			cue(key,trim)

func _night(audible := true) -> void:
	var watch := y.watch
	for fx in watch.combat_fx:
		_effect(fx,FX.get(fx.kind,""),0.,audible)
	for shot in watch.shots:
		_effect(shot,POST[shot.kind],-4.,audible)
	for shot in watch.civic_shots:
		_effect(shot,CITY.get(shot.kind,""),-4.,audible)
	if audible and watch.wave>wave:
		cue("alarm",-4.,.78+.1*watch.wave)
	wave = watch.wave
	if not boss:
		for enemy in watch.enemies:
			if enemy.has("boss") and enemy.state not in ["waiting","done"]:
				boss = true
				if audible:
					cue("boss")
				break
	if audible and watch.lost>lost:
		cue("stolen")
	lost = watch.lost
	if audible and watch.gaps()>gaps:
		cue("break",1.,.72)
	gaps = watch.gaps()
	if audible and watch.overheated and not overheated:
		cue("steam",-3.)
	overheated = watch.overheated

# Only the foot has a room response. Keep exterior UI/music/alerts dry.
func _boot_room() -> int:
	if not y.indoors:
		return 0
	if y.in_siding and y.station==Yard.Siding.WEATHER and Yard.Siding.WeatherLayout.height(y.room_position)>=Yard.Siding.WeatherLayout.ROOF_Y:
		return 0 # Open roof above the instrument cabin.
	if y.in_pump or (y.in_siding and y.station in [Yard.Siding.GRID,Yard.Siding.STEAM,Yard.Siding.ORE]):
		return 2
	return 1

func _surface() -> String:
	if y.indoors:
		return "plate" if y.in_pump or (y.in_siding and y.station in [Yard.Siding.GRID,Yard.Siding.STEAM,Yard.Siding.ORE,Yard.Siding.WEATHER]) else "deck"
	var at := y.position
	if y.pump_stage==2 and Yard.Pump.lane(at):
		return "plate"
	if y.barge_state>0 and Yard.COAST.barge_lane(at.x) and at.y>=Yard.COAST.BARGE_END and at.y<=-41.:
		return "plate"
	for i in Yard.Road.LINKS.size():
		if Yard.Road.LINKS[i].has_point(at):
			return ["deck","plate","plate","stone","plate","deck"][i]
	# pier_at includes collision clearance for the BOAT. The robot's sole
	# should only sound like planks over the visible deck, not on the beach.
	for i in Yard.Arch.PORTS.size():
		var landing:Vector2 = Yard.Arch.PORTS[i][1]
		var offset := at-landing
		if offset.length_squared()>36.:
			continue
		var axis := landing.direction_to(Yard.Arch.PORTS[i][2])
		if absf(axis.cross(offset))<=Yard.Arch.PIER_HALF_WIDTH and offset.dot(axis)>=0. and offset.dot(axis)<=Yard.Arch.pier_length(i):
			return "deck"
	match Yard.Road.region(at):
		-1:
			match Yard.Arch.island_at(at):
				3: return "snow"
				Yard.Arch.MARSH: return "deck" if Yard.Arch.on_marsh_boards(at) else "slush"
				_: return "sand"
		1: return "slush" if y.in_mud(at) else "grit"
		2: return "stone"
		3: return "sand"
		4:
			# Tracks stay clear even when snow settles beside the road.
			return "snow" if float(game.world.shift_atmosphere.coating.get(4,0.))>.35 and not Yard.Road.reserved(at) else "grit"
	return "grit"

func _movement() -> void:
	var mover: AnimationPlayer = game.world.mover
	var at := y.room_position if y.indoors else y.position
	var space := (y.station+2 if y.in_siding else (1 if y.in_pump else 0)) if y.indoors else -1
	var delta := at.distance_squared_to(last_boot_at)
	var same_space := last_boot_space==space
	last_boot_space = space
	last_boot_at = at
	var gait = game.world.gait
	if same_space and delta>.000001 and delta<.55*.55 and not y.driving and y.jump_left<=0. and mover and mover.current_animation in ["walk","carry"]:
		# Normal motion plants a tread at d=-REACH, independently of the
		# source clip. Reduced motion uses the authored walk/carry instead.
		var side := int(mover.current_animation_position*2./maxf(.001,mover.current_animation_length))%2
		if gait.active:
			side = floori((gait.travel+gait.REACH)/gait.step)%2
		if foot>=0 and foot!=side and clock>=foot_after:
			# The short-legged bot can plant five times per second while
			# sprinting. Keep the offbeat a scuff instead of five equal hits.
			var interval := clock-last_boot_stamp
			var soft := (1.-smoothstep(.19,.28,interval))*7. if side==1 else 0.
			last_boot_stamp = clock
			cue("foot_"+_surface(),-8.-soft,.97 if y.kg()>0 else 1.)
		foot = side
	else:
		foot = -1
	if game.jump_armed and not winding:
		cue("cock",-3.)
	winding = game.jump_armed
	var mask := 0
	for id: int in Yard.CIVIC_AUTO_GATES:
		if y.automatic_gate_open(id):
			mask |= 1<<(id+3)
	if gates>=0 and gates!=mask and not y.indoors:
		cue("slide",-3.,1. if mask>gates else .82)
	gates = mask

# Ignore a contact that the vehicle clock reached without producing sound.
# Retain the current clock so the first future audible crossing still plays.
func _seed_vehicle_contacts() -> void:
	dump = y.shovel.dump_left if y.shovel.occupied else 0.
	var machine := y.active_machine()
	hook = machine.remaining if machine else 0.

func _vehicles(dt: float) -> void:
	if not y.driving:
		motor.stop()
		throttle = 0.
		dump = 0.
		hook = 0.
		return
	var machine := y.active_machine()
	var kind := "bike"
	var speed := absf(y.bike_speed)/Yard.CAR_SPEED
	if y.shovel.occupied:
		kind = "loader"
		speed = absf(y.shovel.speed)/5.85
		var tipped := Yard.Loader.DUMP_SECONDS*.42
		if dump>tipped and y.shovel.dump_left<=tipped:
			cue("drop",1.,.76)
		dump = y.shovel.dump_left
	elif machine:
		kind = "boat" if machine.marine else "digger"
		speed = machine.velocity.length()/(5. if machine.marine else 3.65)
		if hook>1. and machine.remaining<=1.:
			cue("splash" if machine.marine else "girder")
		hook = machine.remaining
	if kind!=drive:
		drive = kind
		motor.stream = _clip(kind,true)
		throttle = 0.
	throttle = lerpf(throttle,minf(1.,speed),1.-exp(-dt*7.5))
	motor.pitch_scale = .88 + throttle*(.76 if kind=="bike" else .48)
	motor.volume_db = -25.+8.*throttle
	if not motor.playing:
		motor.play()

func _bed(key: String, amount: float, dt: float) -> void:
	var level := lerpf(float(levels.get(key,0.)),amount,1.-exp(-5.*dt))
	if level<.002:
		if key in levels:
			beds[key].stop()
			levels.erase(key)
		return
	if not key in beds:
		var player := AudioStreamPlayer.new()
		player.stream = _clip(key,true)
		add_child(player)
		beds[key] = player
	levels[key] = level
	var voice: AudioStreamPlayer = beds[key]
	voice.volume_db = -20.+linear_to_db(level)
	if not voice.playing:
		voice.play(fposmod(game.world.ticker,voice.stream.get_length()))

func _stop_beds() -> void:
	for key in levels:
		beds[key].stop()
	levels.clear()

func _weather(dt: float) -> void:
	var sky = game.world.shift_atmosphere
	_bed("rain",sky.weather_weight if sky.weather_kind==sky.MAP_RAIN else 0.,dt)
	var wind := float(sky.weather_weight if sky.weather_kind==sky.MAP_SNOW else .35*sky.mist_weight)
	wind = maxf(wind,1.-smoothstep(4.,15.,y.position.distance_to(Vector2(-12.3,-73.25))))
	var t: float = game.world.ticker
	var mill := 1.-smoothstep(3.,13.,y.position.distance_to(Vector2(-39.75,-76.42)))
	if mill>0.:
		var sails := .12+t*.49-.063*sin(1.31*t)
		wind = maxf(wind,mill*(.61+.16*cos(sails*6.)))
	_bed("wind",wind,dt)
	var wheel := 1.-smoothstep(2.,11.,y.position.distance_to(Vector2(-21.7,30.9)))
	_bed("wheel",wheel*.8 if y.station_open(Yard.Siding.REED) else 0.,dt)
	var forge := 1.-smoothstep(4.,17.,y.position.distance_to(Vector2(30.,-50.1)))
	_bed("forge",forge,dt)
	# Diegetic accents on the same clock as the forge, steam jets and beacon.
	if previous_time>=0. and t-previous_time<.25:
		if forge>.1 and fposmod(t-.6,2.)<t-previous_time:
			cue("weld",-7.+linear_to_db(forge))
		if fposmod(t-.3,4.)<t-previous_time:
			var boiler := 1.-smoothstep(3.,14.,y.position.distance_to(Vector2(-45.,29.3)))
			if boiler>.1:
				cue("steam",-5.+linear_to_db(boiler))
		if fposmod(t,18.)<t-previous_time:
			var light := 1.-smoothstep(4.,21.,y.position.distance_to(Vector2(62.3,30.6)))
			if light>.1:
				cue("beacon",-8.+linear_to_db(light))
	previous_time = t

func _crew() -> void:
	# Two workers can pick up simultaneously. Use the individual rack, not
	# the shared latest event, so a distant worker cannot make a local sound.
	for i in mini(y.workers,game.world.staff.size()):
		var amount := y.worker_load_count(i==1)
		var at: Vector3 = game.world.staff[i].position
		if previous_load[i]>=0 and amount!=previous_load[i] and not y.indoors:
			if Vector2(at.x,at.z).distance_squared_to(y.position)<36.:
				cue("socket" if amount>previous_load[i] else "drop",-9.)
		previous_load[i] = amount

func _shift() -> void:
	# Display rounding can show 0% at 1/280. Only real depletion is empty.
	var energy := maxi(1,y.energy_percent()) if y.energy>0 else 0
	if y.shovel.occupied:
		energy = ceili(y.shovel.charge)
	if previous_energy>0 and (energy==0 or (previous_energy>15 and energy<=15)):
		cue("low")
	previous_energy = energy
	var step := floori(y.day_progress()*24.+.00001)
	if y.phase=="day" and dial>=0 and step>dial and step>20:
		cue("switch",-1.5 if step>=23 else -4.,.87+.09*(step-20))
	dial = step
	if y.freight.building>=0:
		var stage := int((1.-y.freight.build_left/Yard.Freight.BUILD_SECONDS)*5.)
		if stage!=hopper and stage>0 and (game.world.freight_shot>=0 or y.position.distance_to(Yard.Freight.STATIONS[y.freight.building])<9.):
			cue("girder" if stage in [1,4] else "weld",-3.)
		hopper = stage
	else:
		hopper = -1

func advance(dt: float) -> void:
	if not can_play():
		# Do not inherit a contact across browser mute, pause or a cutscene.
		foot = -1
		last_boot_at = Vector2.INF
		# The existing press and spatial dog voices live in the 3D viewport.
		_quiet_world()
		_seed_vehicle_contacts()
		if y.phase=="night":
			_night(false) # Discard muted trail edges; never replay them on resume.
		return
	clock += dt
	var menu: String = game.overlay_name
	if panel=="" and menu!="":
		if menu=="cargo":
			cue("bag",-2.)
		elif menu in ["vault","shop","machine","dynamo"]:
			cue("hatch",-2.)
		elif menu!="arms_port" or not y.merchant_present():
			cue("switch",-2.)
	elif panel!="" and menu=="":
		cue("switch",-4.,.81)
	panel = menu
	if menu=="" and y.phase=="day":
		_vehicles(dt)
		_movement()
		_crew()
		_shift()
	else:
		motor.stop()
		_seed_vehicle_contacts()
		foot = -1
		last_boot_at = Vector2.INF
		if menu=="" and y.phase=="night":
			_night()
	if y.phase=="day" and not y.indoors and menu in ["","arms_port"]:
		_weather(dt)
	elif y.in_pump and menu=="":
		# A jammed rake beats against the guide, then a soft running wheel.
		_bed("wind",0.,dt)
		_bed("rain",0.,dt)
		_bed("forge",.16 if y.pump_stage==0 else 0.,dt)
		_bed("wheel",.26 if y.pump_stage==0 else .58,dt)
		previous_time = -1.
	elif game._story_open() and menu=="" and game.tale_time<4.:
		# Rain on the roof in the first dream, before the fence actually breaks.
		_bed("wind",0.,dt)
		_bed("forge",0.,dt)
		_bed("wheel",0.,dt)
		_bed("rain",.72*(1.-smoothstep(3.,4.,game.tale_time)),dt)
	else:
		previous_time = -1.
		_stop_beds()
