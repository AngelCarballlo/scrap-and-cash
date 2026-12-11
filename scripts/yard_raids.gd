extends RefCounted

const END_TIME := 8.2
const SCAVENGER := "scavenger"
const RUNNER := "runner"
const SAPPER := "sapper"

static func _entry(kind: String, side: int, hit_at: float, intensity: int) -> Dictionary:
	var label := "Chatarrero"
	var base := 24
	var anticipates := 1.65
	match kind:
		RUNNER:
			label = "Corredor"
			base = 20
			anticipates = 1.42
		SAPPER:
			label = "Saboteador"
			base = 30
			anticipates = 1.58
	return {"kind":kind,"label":label,"side":side,"at":hit_at,"damage":base+intensity,"warning":hit_at-anticipates}

static func plan(day: int, zone: int) -> Array[Dictionary]:
	var n := maxi(day,1)
	var pressure := mini(n-1,12) + 2*clampi(zone,0,3)
	var side := 1 if n%2 else -1
	if n == 1:
		var first := _entry(SCAVENGER,side,5.1,pressure)
		first["warning"] = .9
		return [first]
	if n == 2:
		return [_entry(SCAVENGER,side,3.8,pressure),_entry(RUNNER,-side,7.1,pressure)]
	if n == 3:
		return [_entry(RUNNER,side,3.8,pressure),_entry(SAPPER,-side,7.1,pressure)]
	var first := RUNNER if n%3 == 0 else SCAVENGER
	var second := SCAVENGER if first == RUNNER else RUNNER
	return [_entry(first,side,3.15,pressure),_entry(second,-side,5.35,pressure),_entry(SAPPER,side if n%3 else -side,7.55,pressure)]

static func damage_for(wave: Dictionary, lights: bool, fence: bool, alarm: bool, fortified := false) -> int:
	var reduction := 7 if fortified else 0
	match wave.get("kind", SCAVENGER):
		RUNNER:
			reduction += (9 if lights else 0) + (4 if fence else 0) + (3 if alarm else 0)
		SAPPER:
			reduction += (3 if lights else 0) + (6 if fence else 0) + (12 if alarm else 0)
		_:
			reduction += (3 if lights else 0) + (11 if fence else 0) + (3 if alarm else 0)
	return maxi(0, int(wave.get("damage",0))-reduction)
