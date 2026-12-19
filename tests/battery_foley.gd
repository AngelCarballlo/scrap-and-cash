extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failed := false

class Recorder:
	extends "res://scripts/soundstage.gd"
	var alerts := 0

	func cue(key: String, _trim := 0., _pitch := 1.) -> void:
		if key=="low":
			alerts += 1

func _initialize() -> void:
	var f := Recorder.new()
	f.y = Yard.new()
	for tier in Yard.BATTERY_CAPACITY.size():
		f.y.battery_tier = tier
		var above := _raw_for(f,16)
		var below := _raw_for(f,15)
		f.previous_energy = -1
		f.alerts = 0

		_step(f,above,0)
		_step(f,below,1) # The original 15% warning.
		_step(f,above,1) # Recharged above the threshold.
		_step(f,below,2) # Crossing again arms the same warning.
		_step(f,2,2)
		_step(f,1,2) # N4 reads 0% on HUD, but has one usable unit.
		_step(f,0,3)
		_step(f,0,3) # Same sample never repeats the cue.

		# A fresh sampler (initial load/hush reset) seeds without a false edge.
		f.previous_energy = -1
		_step(f,0,3)
		f.previous_energy = -1
		_step(f,1,3)
		_step(f,0,4)
		_step(f,0,4)

	# Real source changes call these soundstage event branches before sampling.
	f.previous_energy = -1
	f.alerts = 0
	_step(f,80,0)
	f.y.driving = true
	f.y.shovel.occupied = true
	f.y.shovel.charge = 0.
	f.event("loader_boarded")
	_step(f,80,0) # Initial empty shovel is not a transition.
	f.y.shovel.charge = 20.
	_step(f,0,0) # Robot power is ignored while operating the shovel.
	f.y.shovel.charge = .25
	_step(f,0,1)
	f.y.shovel.charge = 0.
	_step(f,0,2)
	_step(f,0,2)
	f.y.shovel.charge = 80.
	_step(f,0,2)
	f.y.driving = false
	f.y.shovel.occupied = false
	f.event("car_exited")
	_step(f,1,2) # Low robot battery after dismount is not a fresh crossing.
	_step(f,0,3) # The following actual depletion still fires.
	f.motor.free()
	f.free()
	if not failed:
		print("Battery foley: all four tiers, recharge, reseed, no repeats, shovel swap PASS")
	quit(1 if failed else 0)

func _raw_for(f: Recorder, percent: int) -> int:
	for raw in range(f.y.max_energy()+1):
		f.y.energy = raw
		if f.y.energy_percent()==percent:
			return raw
	failed = true
	printerr("No raw battery for %d%%" % percent)
	return 0

func _step(f: Recorder, raw: int, expected: int) -> void:
	f.y.energy = raw
	f._shift()
	if f.alerts!=expected:
		failed = true
		printerr("tier=%d, energy=%d, expected=%d, received=%d" % [f.y.battery_tier,raw,expected,f.alerts])
