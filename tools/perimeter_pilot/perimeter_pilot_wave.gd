extends RefCounted

signal fire(kind: String, origin: Vector2, target: Vector2)
signal removed(id: int, at: Vector2)

const WAVE := [
	[.25,"raider","land"],[.46,"raider","land"],[.67,"raider","land"],[.88,"ram","land"],
	[2.05,"amphibian","water"],[2.28,"amphibian","water"],[2.52,"amphibian","water"],
	[4.65,"raider","land"],[4.88,"raider","land"],[5.13,"ram","land"],
	[6.1,"amphibian","water"],[6.37,"amphibian","water"],[6.61,"amphibian","water"],
	[8.3,"ram","land"],[8.5,"raider","land"],[8.7,"raider","land"],
]
const STATS := {"raider":Vector2(12.,.145),"ram":Vector2(32.,.132),"amphibian":Vector2(14.,.153)}
var units: Array[Dictionary] = []
var time := 0.
var repelled := 0
var breaches := 0
var deployed := 0
var active := false
var lanes := {}
var mounts := {}
var lengths := {}
var next_fire := {}
var tap_wait := 0.

func configure(land: PackedVector2Array,water: PackedVector2Array,defenses: Dictionary) -> void:
	lanes = {"land":land,"water":water}
	mounts = defenses.duplicate()
	lengths.clear()
	for lane: String in lanes:
		var length := 0.
		var path: PackedVector2Array = lanes[lane]
		for i in range(1,path.size()):
			length += path[i-1].distance_to(path[i])
		lengths[lane] = length
	units.clear()
	time = 0.
	deployed = 0
	repelled = 0
	breaches = 0
	tap_wait = 0.
	next_fire = {"tower":.35,"mortar":.75,"coil":.5}
	active = float(lengths.land)>0. and float(lengths.water)>0.

func tick(dt: float) -> void:
	if not active or not is_finite(dt) or dt<=0.:
		return
	var steps := ceili(minf(dt,1.)/.05)
	var step := minf(dt,1.)/steps
	for i in steps:
		_step(step)
		if not active:
			break

func _step(dt: float) -> void:
	time += dt
	tap_wait = maxf(0.,tap_wait-dt)
	while deployed<WAVE.size() and time>=WAVE[deployed][0]:
		var entry: Array = WAVE[deployed]
		var hp: float = STATS[entry[1]].x
		units.append({"id":deployed,"kind":entry[1],"lane":entry[2],"pos":lanes[entry[2]][0],"hp":hp,"max_hp":hp,"slow":0.,"progress":0.,"stalled":false})
		deployed += 1
	for mount: String in ["tower","mortar","coil"]:
		if mounts.has(mount) and time>=next_fire[mount] and _shoot(mount):
			next_fire[mount] = time+float({"tower":.51,"mortar":1.95,"coil":1.35}[mount])
	for i in range(units.size()-1,-1,-1):
		var unit := units[i]
		var at: Vector2 = unit.pos
		if unit.hp<=0.:
			repelled += 1
			units.remove_at(i)
			removed.emit(unit.id,at)
			continue
		unit.slow = maxf(0.,unit.slow-dt)
		var progress: float = unit.progress
		unit.stalled = unit.slow>0.
		var speed: float = STATS[unit.kind].y
		unit.progress = progress+speed*dt*(.34 if unit.stalled else 1.)
		unit.pos = _at(unit.lane,unit.progress)
		if unit.progress>=1. or time>=16.:
			breaches += 1
			units.remove_at(i)
			removed.emit(unit.id,unit.pos)
	active = deployed<WAVE.size() or not units.is_empty()

func _at(lane: String, progress: float) -> Vector2:
	var path: PackedVector2Array = lanes[lane]
	var remaining := clampf(progress,0.,1.)*float(lengths[lane])
	for i in range(1,path.size()):
		var span := path[i-1].distance_to(path[i])
		if span<=.0001:
			continue
		if remaining<=span:
			return path[i-1].lerp(path[i],remaining/span)
		remaining -= span
	return path[path.size()-1]

func _shoot(kind: String) -> bool:
	var start: Vector2 = mounts[kind]
	var reach := minf(18.,maxf(5.,float(lengths.land)*.52))
	var targets: Array[Dictionary] = []
	for unit in units:
		if unit.hp<=0.:
			continue
		var distance := start.distance_to(unit.pos)
		match kind:
			"tower":
				if (unit.lane=="land" and distance<=reach) or (unit.lane=="water" and unit.progress>=.64 and distance<=4.2):
					targets.append(unit)
			"mortar":
				if unit.lane=="land" and distance>=reach*.29 and distance<=reach*1.65:
					targets.append(unit)
			"coil":
				if unit.lane=="water" and distance<=clampf(float(lengths.water)*.43,4.,10.):
					targets.append(unit)
	if targets.is_empty():
		return false
	var victim: Dictionary = targets[0]
	var hit_count := 0
	var splash := clampf(float(lengths.land)*.13,1.8,5.)
	for unit in targets:
		if kind=="mortar":
			var count := 0
			for buddy in targets:
				if Vector2(unit.pos).distance_to(buddy.pos)<=splash:
					count += 1
			if count>hit_count:
				victim = unit
				hit_count = count
		elif unit.progress>victim.progress:
			victim = unit
	if kind=="mortar" and hit_count<2:
		return false
	if kind=="tower":
		victim.hp -= 7.
	else:
		for unit in targets:
			if kind=="mortar" and Vector2(victim.pos).distance_to(unit.pos)<=splash:
				unit.hp -= 8.
			elif kind=="coil":
				unit.hp -= 3.
				unit.slow = maxf(unit.slow,1.1)
	fire.emit(kind,start,victim.pos)
	return true

func tap(at: Vector2) -> bool:
	if not active or tap_wait>0.:
		return false
	var closest: Dictionary = {}
	var distance := 1.65
	for unit in units:
		var gap := at.distance_to(unit.pos)
		if unit.hp>0. and gap<distance:
			closest = unit
			distance = gap
	if closest.is_empty():
		return false
	closest.hp -= 6.
	tap_wait = .26
	fire.emit("tap",at,closest.pos)
	return true
