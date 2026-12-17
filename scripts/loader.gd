extends RefCounted

const HOME := Vector2(46.,3.8)
const Wrecks := preload("res://scripts/wrecks.gd")
const VERTEDERO_CELL := 1
# One service battery per district, replenished at dawn.
const CELLS := [Vector2(-17.,-2.6),Wrecks.CHARGER,Vector2(35.,-6.6),Vector2(-11.,-29.6),Vector2(20.,-52.5)]
const CELL_CHARGE := 40.
const SCOOP_TIME := .24
const SCOOP_LIMIT := 8
const VISIBLE_DROP_PIECES := 5
var charge := 100.
var used_cells := 0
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
var scoop_visuals: Array[Dictionary] = []

func _init(parts: int) -> void:
	cargo.resize(parts)
	cargo.fill(0)

func bucket(y) -> String:
	if dump_left>0.:
		return "dumping"
	if pickup_wait>0.:
		return "scooping"
	return "carrying" if y._mass(cargo)>0 else "low"

# The parked front straightens to the saved heading. Narrow strips follow
# the cutting edge on diagonals instead of blocking an empty square around it.
func parked_bucket() -> Array[Rect2]:
	var forward := Vector2(sin(heading),cos(heading))
	var across := forward.orthogonal()
	var half := forward.abs()*.46+across.abs()*.22+Vector2.ONE*.22
	var strips: Array[Rect2] = []
	for i in 4:
		var middle := at+forward*1.48+across*((i-1.5)*.44)
		strips.append(Rect2(middle-half,half*2.))
	return strips

func move(input: Vector2,dt: float,y) -> Vector2:
	if dump_left>0.:
		return Vector2.ZERO
	var weight: float = y._mass(cargo)/float(capacity())
	var traction := .84 if y.in_mud(at) else 1.
	var desired := input.limit_length()
	var angle := angle_difference(heading,atan2(input.x,input.y)) if desired.length()>.01 else 0.
	joint = move_toward(joint,clampf(angle,-.56,.56),dt*4.8)
	var turn := lerpf(9.5,6.8,speed/6.)*dt
	heading = wrapf(heading+clampf(angle,-turn,turn),-PI,PI)
	var limit := 5.85 if charge>0. else 1.65
	var target := limit*desired.length()*maxf(.12,cos(angle))*traction*(1.-.12*weight)
	speed = move_toward(speed,target,dt*(20.-3.*weight if target>speed else 46.))
	var forward := Vector2(sin(heading),cos(heading))
	var travel := desired.normalized().lerp(forward,.22).normalized() if desired.length()>.01 else forward
	return travel*speed*dt

func cell_present(y,i: int) -> bool:
	return (repaired or i==VERTEDERO_CELL) and y.phase=="day" and not y.indoors and not (used_cells & (1<<i)) and (y.ridge_open if i==4 else i<=y.zone)

func cell_available(y,i: int) -> bool:
	return repaired and cell_present(y,i) and (i!=VERTEDERO_CELL or not y.blocked(0))

func travel_power(y,distance: float) -> void:
	charge = maxf(0.,charge-distance*.24*(.85 if y.has_cache(8) else 1.))
	if charge>90.:
		return
	for i in CELLS.size():
		if cell_available(y,i) and at.distance_squared_to(CELLS[i])<=1.55*1.55:
			used_cells |= 1<<i
			var previous := charge
			charge = minf(100.,charge+CELL_CHARGE)
			y._emit("loader_charged",roundi(charge-previous))
			return

static func drop_point(at_: Vector2,index: int) -> Vector2:
	if index==0:
		return at_
	var angle := index*2.39996
	return at_+Vector2(cos(angle),sin(angle))*(.21+.047*index)

func _inside_bucket(point: Vector2,front: Vector2) -> bool:
	var delta := point-at
	var depth := delta.dot(front)
	return depth>=.15 and depth<=2.05 and absf(delta.cross(front))<=1.02

func _load_piece(y,part: int,point: Vector2,site := -1,slot := -1) -> int:
	scoop_visuals.append({"part":part,"index":cargo[part],"point":point,"site":site,"slot":slot})
	cargo[part] += 1
	charge = maxf(0.,charge-1.5*(.85 if y.has_cache(8) else 1.))
	return y.PARTS[part][1]

func scoop(y) -> bool:
	if not occupied or charge<=0. or dump_left>0. or pickup_wait>0. or speed<=0. or y.phase!="day":
		return false
	var front := Vector2(sin(heading+joint),cos(heading+joint))
	var room: int = capacity()-y._mass(cargo)
	if room<=0:
		return false
	var collected := 0
	var last_part := -1
	var mass := 0
	for i in range(y.ground_drops.size()-1,-1,-1):
		var drop: Dictionary = y.ground_drops[i]
		var part: int = drop.part
		var point := drop_point(drop.at,mini(drop.count,VISIBLE_DROP_PIECES)-1)
		while charge>0. and collected<SCOOP_LIMIT and y.PARTS[part][1]<=room and _inside_bucket(point,front):
			var weight := _load_piece(y,part,point)
			mass += weight
			room -= weight
			collected += 1
			last_part = part
			drop.count -= 1
			if drop.count==0:
				y.ground_drops.remove_at(i)
				break
			point = drop_point(drop.at,mini(drop.count,VISIBLE_DROP_PIECES)-1)
		if collected>=SCOOP_LIMIT or room<=0 or charge<=0.:
			break
	for i in y.sites.size():
		if collected>=SCOOP_LIMIT or room<=0 or charge<=0.:
			break
		var site: Dictionary = y.sites[i]
		var part: int = site.part
		var item: Array = y.PARTS[part]
		if y.stock[i]<=0 or site.zone>y.zone or item[3]>y.tool or item[1]>room:
			continue
		if y.field.points.is_empty():
			if _inside_bucket(site.at,front):
				var weight := _load_piece(y,part,site.at)
				mass += weight
				room -= weight
				collected += 1
				last_part = part
				y.stock[i] -= 1
			continue
		y.field.sync(i,y.stock[i])
		for j in y.field.points[i].size():
			if collected>=SCOOP_LIMIT or item[1]>room or charge<=0.:
				break
			var point: Vector2 = y.field.points[i][j]
			if not (y.field.masks[i] & (1<<j)) or not _inside_bucket(point,front):
				continue
			y.field.masks[i] &= ~(1<<j)
			y.stock[i] -= 1
			var weight := _load_piece(y,part,point,i,j)
			mass += weight
			room -= weight
			collected += 1
			last_part = part
	if collected==0:
		return false
	pickup_wait = SCOOP_TIME
	y._emit("scooped",mass,last_part)
	return true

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
	return {"charge":charge,"used_cells":used_cells,"upgraded":upgraded,"repaired":repaired,"occupied":occupied,"x":at.x,"z":at.y,"heading":heading,"cargo":cargo.duplicate(),"dump":dump_left,"wait":pickup_wait}

func unpack(data: Variant,y,save: Dictionary) -> bool:
	if not data is Dictionary or not data.get("repaired") is bool or not data.get("occupied") is bool:
		return false
	if not data.get("upgraded",false) is bool:
		return false
	if not y._finite(data.get("charge",100.)) or data.get("charge",100.)<0. or data.get("charge",100.)>100.:
		return false
	if not y._int(data.get("used_cells",0),0,(1<<CELLS.size())-1):
		return false
	charge = data.get("charge",100.)
	used_cells = int(data.get("used_cells",0))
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
	if data.repaired and not y.Road.open(Vector2(data.x,data.z),4 if save.get("ridge",false) else int(save.zone)):
		return false
	if data.repaired and save.zone<1 or not data.repaired and (data.occupied or y._mass(data.cargo)>0):
		return false
	if data.occupied and not Vector2(data.x,data.z).is_equal_approx(Vector2(save.x,save.z)):
		return false
	if data.dump>0 and (not data.occupied or y._mass(data.cargo)==0 or save.mass_pending>0 or minf(Vector2(data.x,data.z).distance_to(y.PREVIOUS_PATIO_SCALE),minf(Vector2(data.x,data.z).distance_to(y.SCALE),Vector2(data.x,data.z).distance_to(y.LEGACY_SCALE)))>2.1):
		return false
	at = Vector2(data.x,data.z) if data.repaired else HOME
	repaired = data.repaired
	occupied = data.occupied
	heading = data.heading
	cargo.assign(data.cargo)
	dump_left = data.dump
	pickup_wait = data.wait
	return true
