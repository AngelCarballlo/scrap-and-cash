extends RefCounted

const HOME := Vector2(-39.,-5.)
var upgraded := false

func capacity() -> int:
	return 60 if upgraded else 48
const MUD := Rect2(-48.,-9.,11.,6.)
const DUMP_SECONDS := 1.2
var repaired := false
var occupied := false
var at := HOME
var heading := 0.
var joint := 0.
var speed := 0.
var cargo: Array[int] = []
var dump_left := 0.
var pickup_wait := 0.

func _init(parts: int) -> void:
	cargo.resize(parts)
	cargo.fill(0)

func bucket(y) -> String:
	if dump_left>0.:
		return "dumping"
	if pickup_wait>0.:
		return "scooping"
	return "carrying" if y._mass(cargo)>0 else "low"

func move(input: Vector2,dt: float,y) -> Vector2:
	if dump_left>0.:
		return Vector2.ZERO
	var weight: float = y._mass(cargo)/float(capacity())
	var traction := .84 if MUD.has_point(at) else 1.
	var desired := input.limit_length()
	var angle := angle_difference(heading,atan2(input.x,input.y)) if desired.length()>.01 else 0.
	joint = move_toward(joint,clampf(angle,-.56,.56),dt*4.8)
	var turn := (7.5-weight)*dt
	heading = wrapf(heading+clampf(angle,-turn,turn),-PI,PI)
	var target := 5.85*desired.length()*maxf(.22,cos(angle))*traction*(1.-.19*weight)
	speed = move_toward(speed,target,dt*(17.-3.*weight if target>speed else 38.))
	var forward := Vector2(sin(heading),cos(heading))
	var travel := desired.normalized().lerp(forward,.22).normalized() if desired.length()>.01 else forward
	return travel*speed*dt

func scoop(y) -> bool:
	if not occupied or dump_left>0. or pickup_wait>0. or speed<=0. or y.phase!="day":
		return false
	var front := Vector2(sin(heading+joint),cos(heading+joint))
	for i in y.sites.size():
		var site: Dictionary = y.sites[i]
		var part: int = site.part
		var item: Array = y.PARTS[part]
		if y.stock[i]<=0 or site.zone>y.zone or item[3]>y.tool or item[1]+y._mass(cargo)>capacity():
			continue
		var delta: Vector2 = y.piece_at(i)-at
		if delta.dot(front)<.35 or delta.dot(front)>1.85 or absf(delta.cross(front))>.85:
			continue
		if not y.field.points.is_empty():
			var slot: int = y.field.closest(i,at)
			if slot<0:
				continue
			y.field.masks[i] &= ~(1<<slot)
		y.stock[i] -= 1
		cargo[part] += 1
		pickup_wait = .45
		y._emit("scooped",item[1],part)
		return true
	return false

func _can_dump_at(y,scale: Vector2) -> bool:
	return occupied and y.phase=="day" and at.distance_to(scale)<=2.1 and y.mass_pending==0 and y._mass(cargo)>0

func can_dump(y) -> bool:
	return _can_dump_at(y,y.SCALE)

func start_dump(y) -> bool:
	if dump_left>0. or not can_dump(y):
		return false
	speed = 0.
	dump_left = DUMP_SECONDS
	y._emit("dumping")
	return true

func tick(y,dt: float) -> void:
	pickup_wait = maxf(0.,pickup_wait-dt)
	if dump_left<=0.:
		return
	dump_left = maxf(0.,dump_left-dt)
	# Only a dump already in progress may settle at the previous intake.
	if dump_left==0. and (can_dump(y) or _can_dump_at(y,y.LEGACY_SCALE) or _can_dump_at(y,y.PREVIOUS_PATIO_SCALE)):
		var mass: int = y._mass(cargo)
		var value: int = y._sale_amount(y.Port.MAIN,y._value(cargo))
		cargo.fill(0)
		y._begin_feed(y.Port.MAIN,mass,value,false,false)

func pack() -> Dictionary:
	return {"upgraded":upgraded,"repaired":repaired,"occupied":occupied,"x":at.x,"z":at.y,"heading":heading,"cargo":cargo.duplicate(),"dump":dump_left,"wait":pickup_wait}

func unpack(data: Variant,y,save: Dictionary) -> bool:
	if not data is Dictionary or not data.get("repaired") is bool or not data.get("occupied") is bool:
		return false
	if not data.get("upgraded",false) is bool:
		return false
	upgraded = data.get("upgraded",false)
	if upgraded and (not data.repaired or not (int(save.get("salvage",0)) & (1<<8))):
		return false
	for key in ["x","z","heading","dump","wait"]:
		if not y._finite(data.get(key)):
			return false
	if not data.get("cargo") is Array or data.cargo.size()!=cargo.size():
		return false
	for n in data.cargo:
		if not y._int(n,0,capacity()):
			return false
	if y._mass(data.cargo)>capacity() or data.dump<0 or data.dump>DUMP_SECONDS or data.wait<0 or data.wait>.45:
		return false
	if not y.Road.open(Vector2(data.x,data.z),4 if save.get("ridge",false) else maxi(1,int(save.zone))):
		return false
	if data.repaired and save.zone<1 or not data.repaired and (data.occupied or y._mass(data.cargo)>0):
		return false
	if data.occupied and (save.phase!="day" or save.get("driving",false) or not Vector2(data.x,data.z).is_equal_approx(Vector2(save.x,save.z))):
		return false
	if data.dump>0 and (not data.occupied or y._mass(data.cargo)==0 or save.mass_pending>0 or minf(Vector2(data.x,data.z).distance_to(y.PREVIOUS_PATIO_SCALE),minf(Vector2(data.x,data.z).distance_to(y.SCALE),Vector2(data.x,data.z).distance_to(y.LEGACY_SCALE)))>2.1):
		return false
	at = Vector2(data.x,data.z)
	repaired = data.repaired
	occupied = data.occupied
	heading = data.heading
	cargo.assign(data.cargo)
	dump_left = data.dump
	pickup_wait = data.wait
	return true
