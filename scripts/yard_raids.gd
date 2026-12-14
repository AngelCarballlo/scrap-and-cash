extends RefCounted

# Coordinates follow the south quay. The north is backed by the industrial seawall.
const PORTS := [Vector2(-14.45,5),Vector2(-14.45,9),Vector2(-7,12.72),Vector2(0,12.72),Vector2(8,12.72),Vector2(14.45,9),Vector2(14.45,5)]
const NAMES := ["Oeste · naves","Oeste · barriles","Sur · caja","Sur · vías","Sur · tienda","Este · muelle","Este · camiones"]
const PADS := [Vector2(-5.65,9.54),Vector2(-10.25,7.44),Vector2(-.96,10.96),Vector2(6.65,7.32),Vector2(11.9,6.45)]
const SITES := ["Caja","Oeste","Vías","Tienda","Este"]
const TYPES := ["Libre","Bobina","Foco","Sirena"]
const COST := [0,320,180,255]
const RANGE := [0.,4.7,5.6,4.0]
const TINT := ["#8da0af","#53f3eb","#ffd077","#e5a2ff"]
const STEP := 1.0/30.0
const LIMIT := 42.
const FENCE_HP := [3,6,10]
const FENCE_NAMES := ["Malla","Acero","Blindada"]
var fence_tier := 0
var panels: Array[int] = [3,3,3,3,3,3,3]

func fence_hp() -> int:
	return FENCE_HP[fence_tier]

func upgrade_fence() -> void:
	if fence_tier>=2:
		return
	var previous := fence_hp()
	fence_tier += 1
	for i in panels.size():
		panels[i] = ceili(float(panels[i])*fence_hp()/previous)
var towers: Array[int] = [0,0,0,0,0]
var initial: Array[int] = []
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var cooldown := PackedFloat32Array()
var dog_at := Vector2(-2,9.6)
var bite := 0.
var barks := 0
var lost := 0
var stopped := 0
var entered := 0
var time := 0.
var wave := 0
var lanes: Array[PackedVector2Array] = []
var grid := AStarGrid2D.new()
var planned := false
var told := false
var taps: Array = []
var replay_cursor := 0

func tap(index: int) -> bool:
	if not planned or index<0 or index>=enemies.size() or enemies[index].state in ["waiting","done"]:
		return false
	_hurt(enemies[index],1)
	taps.append([roundi(time/STEP),index])
	replay_cursor = taps.size()
	return true

var dog_path := PackedVector2Array()
var dog_goal := Vector2.INF

func gaps() -> int:
	return panels.count(0)

static func normal(i: int) -> Vector2:
	return Vector2.DOWN if i in [2,3,4] else Vector2(signf(PORTS[i].x),0)

func pack() -> Dictionary:
	# Restart the fixed-step simulation from dusk on load. Money changes only at dawn.
	return {"fence_tier":fence_tier,"told":told,"taps":taps.duplicate(true),"mesh":panels.duplicate() if initial.is_empty() else initial.duplicate(),"posts":towers.duplicate()}

func unpack(data: Dictionary) -> bool:
	var tier: Variant = data.get("fence_tier",0)
	if not (tier is int or tier is float) or not is_finite(tier) or tier<0 or tier>2 or int(tier)!=tier:
		return false
	fence_tier = int(tier)
	for key in ["mesh","posts"]:
		var values: Variant = data.get(key)
		if not values is Array or values.size()!=(PORTS.size() if key=="mesh" else PADS.size()):
			return false
		for n in values:
			if not (n is float or n is int) or not is_finite(n) or n<0 or n>(fence_hp() if key=="mesh" else 3) or int(n)!=n:
				return false
	if not data.get("told",false) is bool or not data.get("taps",[]) is Array or data.get("taps",[]).size()>400:
		return false
	told = data.get("told",false)
	for hit in data.get("taps",[]):
		if not hit is Array or hit.size()!=2:
			return false
		for number in hit:
			if not (number is int or number is float) or not is_finite(number) or number<0 or number>1260:
				return false
		taps.append([int(hit[0]),int(hit[1])])
	panels.assign(data.mesh)
	towers.assign(data.posts)
	return towers[0]<=1

func _path(a: Vector2,b: Vector2) -> PackedVector2Array:
	var start := Vector2i((a*4).round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	var end := Vector2i((b*4).round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	return grid.get_point_path(start,end,true)

func begin(y) -> void:
	# The opening story creates these breaches; they are also applied when skipped.
	if y.day==1 and not told:
		panels[1] = 0
		panels[4] = 0
	initial = panels.duplicate()
	planned = true
	replay_cursor = 0
	time = 0.
	wave = 0
	lost = 0
	stopped = 0
	entered = 0
	bite = 0.
	barks = 0
	dog_at = Vector2(-2,9.6)
	dog_goal = Vector2.INF
	dog_path.clear()
	enemies.clear()
	shots.clear()
	lanes.clear()
	cooldown.resize(PADS.size())
	cooldown.fill(0.)
	grid.region = Rect2i(-56,14,113,36)
	grid.cell_size = Vector2.ONE*.25
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for rect: Rect2 in y.solids:
		var start := Vector2i((rect.position*4.).ceil())
		var finish := Vector2i((rect.end*4.).floor())
		var area := Rect2i(start,finish-start+Vector2i.ONE).intersection(grid.region)
		if area.has_area():
			grid.fill_solid_region(area,true)
	for i in PORTS.size():
		var entry: Vector2 = PORTS[i]-normal(i)*.52
		lanes.append(_path(entry,y.VAULT+Vector2(0,.91)))
	var count := 5+mini(7,y.day-1+y.zone)
	for i in count:
		var group := mini(2,floori(i*3./count))
		var tough := i==count-1 or (group==2 and i%3==0)
		var kind := "brute" if tough else "runner"
		if y.day>=2 and not tough and i%3==1:
			kind = "dasher"
		if y.day>=3 and not tough and i%4==2:
			kind = "sapper"
		if y.day>=4 and not tough and i%5==3:
			kind = "shield"
		var hp := (5 if tough else 3)+mini(9,int((y.day-1)*.86))+(3 if kind=="shield" else 0)
		enemies.append({"spawn":1.+group*5.7+(i-ceili(group*count/3.))*(1.85 if y.day<=3 else .96),
			"wave":group+1,"hp":hp,"max":hp,"big":tough,"kind":kind,"dash_clock":0.,"dash":0.,"shield":2 if kind=="shield" else 0,"panel":-1,"at":Vector2.ZERO,
			"state":"waiting","next":0,"delay":0.,"flash":0.,"slow":0.,"speed":(1.95 if tough else 2.4) if y.day<=3 else (2.35 if tough else 3.2)})

func _spawn(e: Dictionary,i: int,day: int) -> void:
	var choices: Array[int] = []
	for k in panels.size():
		if panels[k]==0:
			choices.append(k)
	if choices.is_empty():
		choices.assign(range(PORTS.size()))
	var id: int = choices[(day+i*11+int(e.wave))%choices.size()]
	e.panel = id
	e.at = PORTS[id]+normal(id)*2.65
	e.state = "approach"
	wave = e.wave

func _hurt(e: Dictionary,power: int) -> void:
	if e.hp<=0:
		return
	if int(e.get("shield",0))>0:
		var blocked := mini(power,int(e.shield))
		e.shield -= blocked
		power -= blocked
	e.hp -= power
	e.flash = .16
	if e.hp<=0:
		e.state = "done"
		stopped += 1

func _advance(e: Dictionary,y) -> void:
	e.flash = maxf(0,e.flash-STEP)
	e.slow = maxf(0,e.slow-STEP)
	e.delay -= STEP
	var id: int = e.panel
	e.dash = maxf(0.,e.dash-STEP)
	e.dash_clock -= STEP
	if e.kind=="dasher" and e.dash_clock<=0 and e.state in ["approach","cross","inside"]:
		e.dash = .42
		e.dash_clock = 2.4
	var speed: float = e.speed*STEP*(.38 if e.slow>0 else 1.)*(2.5 if e.dash>0 else (.84 if e.kind=="shield" else 1.))
	var at: Vector2 = e.at
	if e.state=="approach":
		var gate: Vector2 = PORTS[id]+normal(id)*.39
		e.at = at.move_toward(gate,speed)
		if at.distance_to(gate)<.08:
			e.state = "breach"
			e.delay = .48
	elif e.state=="breach":
		if panels[id]<=0:
			e.state = "cross"
		elif e.delay<=0:
			panels[id] = maxi(0,panels[id]-(3 if e.kind=="sapper" else (2 if e.big else 1)))
			e.delay = 1.05 if e.kind=="sapper" else .78
			_hurt(e,1)
			if panels[id]==0:
				_hurt(e,2)
				e.slow = 2.
	elif e.state=="cross":
		var inside: Vector2 = PORTS[id]-normal(id)*.52
		e.at = at.move_toward(inside,speed)
		if at.distance_to(inside)<.07:
			e.state = "inside"
			entered += 1
	elif e.state=="inside":
		var path := lanes[id]
		if e.next<path.size():
			var goal: Vector2 = path[e.next]
			e.at = at.move_toward(goal,speed)
			if e.at.distance_squared_to(goal)<.0001:
				e.next += 1
		else:
			e.state = "done"
			lost += mini(maxi(0,y.cash-lost),26+4*y.day+(22 if e.big else 0))

func _defend(dog: bool) -> void:
	for i in towers.size():
		var kind := towers[i]
		cooldown[i] -= STEP
		if kind==0 or cooldown[i]>0:
			continue
		var closest := INF
		var target := {}
		for e in enemies:
			if e.state in ["waiting","done"] or (kind==2 and e.slow>.4):
				continue
			if PADS[i].distance_to(e.at)>RANGE[kind]:
				continue
			var d: float = e.at.distance_to(Vector2(-4.2,8.35))
			if d<closest:
				closest = d
				target = e
		if target.is_empty():
			continue
		cooldown[i] = [0.,.79,.44,1.52][kind]
		shots.append({"post":i,"at":target.at,"end":time+.24,"kind":kind})
		match kind:
			1: _hurt(target,2)
			2: target.slow = 2.45
			3:
				for e in enemies:
					if e.state not in ["waiting","done"] and PADS[i].distance_to(e.at)<RANGE[kind]:
						_hurt(e,2)
	if not dog:
		return
	bite = maxf(0,bite-STEP)
	var nearest := INF
	var prey := {}
	for e in enemies:
		if e.state=="inside" and dog_at.distance_to(e.at)<nearest:
			nearest = dog_at.distance_to(e.at)
			prey = e
	if nearest<1.08 and bite<=0:
		_hurt(prey,1)
		bite = .72
		barks += 1
	elif nearest>=1.08:
		var goal: Vector2 = prey.at if not prey.is_empty() else Vector2(-2+3*sin(time*.94),9.62)
		if goal.distance_to(dog_goal)>.53:
			dog_goal = goal
			dog_path = _path(dog_at,goal)
		while not dog_path.is_empty() and dog_at.distance_to(dog_path[0])<.09:
			dog_path.remove_at(0)
		if not dog_path.is_empty():
			dog_at = dog_at.move_toward(dog_path[0],STEP*(2.5 if prey.is_empty() else 6.7))

func advance(y,clock: float) -> bool:
	if not planned:
		begin(y)
	while time+STEP<=clock+.00001:
		time += STEP
		while not shots.is_empty() and shots[0].end<time:
			shots.pop_front()
		for i in enemies.size():
			var e := enemies[i]
			if e.state=="waiting" and time>=e.spawn:
				_spawn(e,i,y.day)
			if e.state not in ["waiting","done"]:
				_advance(e,y)
		_defend(y.dog)
		while replay_cursor<taps.size() and taps[replay_cursor][0]<=roundi(time/STEP):
			var index: int = taps[replay_cursor][1]
			if index<enemies.size() and enemies[index].state not in ["waiting","done"]:
				_hurt(enemies[index],1)
			replay_cursor += 1
		if enemies.all(func(e): return e.state=="done") or time>=LIMIT-.001:
			planned = false
			initial.clear()
			taps.clear()
			return true
	return false
