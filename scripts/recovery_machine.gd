extends RefCounted

const Arch := preload("res://scripts/archipelago.gd")
const MarineCache := preload("res://scripts/coast.gd").MarineCache
const WATER := Arch.SEA
const ISLAND := Vector2(-11.,-54.)
const PIER := Vector2(-9.,-41.)
const CHANNEL := Rect2(-14.,-51.,8.,3.)
const QUARRY := Rect2(5.5,-69.,55.,23.)
const SUBMERGED := [Vector2(-12.,-46.),Vector2(-8.,-50.),Vector2(-9.,-53.),
	Vector2(-48.7,23.),Vector2(54.3,23.8),Vector2(-14.35,-66.6),
	Vector2(-36.4,-65.7),Vector2(-8.9,23.55)]
const DEPOSITS := [Vector2(16.,-50.),Vector2(29.,-62.),Vector2(48.,-47.)]
const LIFT := ["lower","magnet","raise","release"]
const DIG := ["reach","grip","dismantle","release"]
var marine: bool
var at: Vector2
var heading := PI
var turret := 0.
var velocity := Vector2.ZERO
var repaired := false
var occupied := false
var extracted := 0
var upgraded := false
var cargo := 0
var target := -1
var remaining := 0.

func _init(boat: bool) -> void:
	marine = boat
	at = Vector2(-9.,-43.) if boat else Vector2(12.,-47.)

func id() -> String:
	return "V03" if marine else "V04"

func sources() -> Array:
	return SUBMERGED if marine else DEPOSITS

func capacity() -> int:
	return 3 if upgraded else 2

func part() -> int:
	return 21 if marine else 20

func state() -> String:
	if not repaired:
		return "broken"
	if target<0:
		return "moving" if velocity.length()>.05 else "idle"
	return (LIFT if marine else DIG)[clampi(int(4.-remaining*2.),0,3)]

func at_base() -> bool:
	return at.distance_to(Vector2(-9.,-43.) if marine else Vector2(12.,-47.))<=1.65

func dock_index(y) -> int:
	return Arch.dock_near(at,y) if marine else -1

func can_board(y) -> bool:
	if y.phase!="day" or y.driving or y.indoors or y.zone!=3:
		return false
	if marine:
		var dock := dock_index(y)
		return dock>=0 and y.position.distance_to(Arch.PORTS[dock][1])<1.95 and (repaired or dock==Arch.BASE)
	return y.ridge_open and y.position.distance_to(at)<2.4

func use(y) -> bool:
	if occupied:
		if target>=0 or y.phase!="day":
			return false
		if cargo>0 and at_base():
			if y.mass_pending>0:
				return false
			var item: Array = y.PARTS[part()]
			var mass: int = cargo*item[1]
			var value: int = y._sale_amount(y.Port.MAIN,cargo*item[2])
			if marine and y.has_cache(MarineCache.BEACON):
				value = roundi(value*1.12)
			cargo = 0
			y._begin_feed(y.Port.MAIN,mass,value,false,false)
			return true
		if marine:
			var dock := dock_index(y)
			if dock<0:
				return false
			at = Arch.PORTS[dock][2]
			var landing: Vector2 = Arch.PORTS[dock][1]
			var direction := at-landing
			heading = atan2(direction.x,direction.y)
			y.position = landing
		else:
			var exit: Vector2 = y.free_exit(at,true)
			if not exit.is_finite():
				return false
			y.position = exit
		occupied = false
		velocity = Vector2.ZERO
		y.driving = false
	elif can_board(y):
		if not repaired:
			return y.repair_vehicle(id())
		occupied = true
		y.driving = true
		y.position = at
		y.jump_left = 0.
		y.reset_work()
	else:
		return false
	y._emit("machine")
	return true

func begin(y,i: int) -> bool:
	if not occupied or y.phase!="day" or target>=0 or cargo>=capacity() or i<0 or i>=sources().size() or extracted & (1<<i):
		return false
	var delta: Vector2 = sources()[i]-at
	if delta.length()>2.35:
		return false
	target = i
	turret = atan2(delta.x,delta.y)-heading
	velocity = Vector2.ZERO
	remaining = 2.
	y._emit("extracting")
	return true

func tick(y,input: Vector2,dt: float) -> void:
	if not occupied or y.phase!="day":
		return
	if target>=0:
		remaining = maxf(0.,remaining-dt*(1.15 if y.has_cache(9 if marine else 11) else 1.))
		if remaining==0.:
			extracted |= 1<<target
			cargo += 1
			target = -1
			if not marine:
				y.rescue_legacy_digger()
			y._emit("extracted",cargo,part())
		return
	var desired := input.limit_length()
	var turn := 6.4 if marine else 5.6
	var acceleration := 15. if marine else 19.
	var cruise := 5.0 if marine else 3.65
	var drag := .08
	if marine:
		if y.has_cache(MarineCache.GOVERNOR): acceleration *= 1.20
		if y.has_cache(MarineCache.VANE): turn *= 1.20
		if y.has_cache(MarineCache.KEEL): drag *= .5
		if y.has_cache(MarineCache.FILTER): cruise *= 1.10
	if desired.length()>.01:
		heading = rotate_toward(heading,atan2(input.x,input.y),dt*turn)
	var forward := Vector2(sin(heading),cos(heading))
	var speed := cruise/(1.+drag*cargo)
	var travel := desired.normalized().lerp(forward,.19).normalized()
	velocity = velocity.move_toward(travel*speed*desired.length(),dt*acceleration)
	var flow := Vector2.RIGHT*.44*desired.length() if marine and CHANNEL.has_point(at) else Vector2.ZERO
	var area := WATER if marine else QUARRY
	var next := (at+(velocity+flow)*dt).clamp(area.position,area.end)
	# Saves made inside the old, permeable barge can sail clear without a reset.
	var barge: bool = marine and y.barge_state>0 and not Arch.BARGE.grow(.55).has_point(at)
	if marine and not Arch.navigable(next,barge):
		var x := Vector2(next.x,at.y)
		var z := Vector2(at.x,next.y)
		next = x if Arch.navigable(x,barge) else (z if Arch.navigable(z,barge) else at)
	if marine:
		# Current moves the hull, not the motor. Only cancel thrust on a blocked axis.
		if next.x==at.x:
			velocity.x = 0.
		if next.y==at.y:
			velocity.y = 0.
	else:
		next = y.sweep_quarry(at,next)
		velocity = (next-at)/maxf(.001,dt)
	at = next
	y.position = at

func pack() -> Dictionary:
	return {"chart":2,"upgraded":upgraded,"x":at.x,"z":at.y,"heading":heading,"turret":turret,"repaired":repaired,"occupied":occupied,"extracted":extracted,"cargo":cargo,"target":target,"remaining":remaining}

func unpack(y,d: Variant,save: Dictionary) -> bool:
	if not d is Dictionary or not d.get("occupied") is bool or not d.get("repaired") is bool:
		return false
	for key in ["x","z","heading","turret","remaining"]:
		if not y._finite(d.get(key)):
			return false
	if not d.get("upgraded",false) is bool:
		return false
	upgraded = d.get("upgraded",false)
	if upgraded and (not d.repaired or not (int(save.get("salvage",0))&(1<<(9 if marine else 11)))):
		return false
	var count := sources().size()
	if not y._int(d.get("extracted"),0,(1<<count)-1) or not y._int(d.get("cargo"),0,capacity()) or not y._int(d.get("target"),-1,count-1):
		return false
	if d.repaired and (save.zone!=3 or (not marine and not save.get("ridge",false))):
		return false
	if not d.repaired and (d.occupied or d.extracted!=0):
		return false
	at = Vector2(d.x,d.z)
	if d.occupied and not at.is_equal_approx(Vector2(save.x,save.z)):
		return false
	if marine and d.occupied and not d.has("chart"):
		var berth := Arch.former_water(at)
		if berth>=0:
			at = Arch.PORTS[berth][2]
	if (marine and not Arch.water_at(at)) or (not marine and not QUARRY.grow(.001).has_point(at)):
		return false
	extracted = int(d.extracted)
	var recovered := 0
	for i in count:
		if extracted&(1<<i):
			recovered += 1
	if d.cargo>recovered:
		return false
	target = int(d.target)
	if d.remaining<0. or d.remaining>2. or (target>=0)!=(d.remaining>0.):
		return false
	if target>=0 and (not d.occupied or d.cargo>=capacity() or extracted & (1<<target) or at.distance_to(sources()[target])>2.351):
		return false
	# A boat saved above an old hinged gangway must resume in open water.
	if marine and d.occupied:
		var pier := Arch.pier_at(at)
		if pier>=0:
			at = Arch.PORTS[pier][2]
	remaining = d.remaining
	repaired = d.repaired
	occupied = d.occupied
	cargo = int(d.cargo)
	heading = d.heading
	turret = d.turret
	return true
