extends RefCounted

# Coordinates follow the closed scrapyard perimeter; the north runs behind the workshops.
const PORTS := [Vector2(-14.45,5.65),Vector2(-14.45,9),Vector2(-7,12.72),Vector2(0,12.72),Vector2(8,12.72),Vector2(14.45,9),Vector2(14.45,5)]
const FENCE_HALF_SPAN := 1.2
const TORN_END := .39
const HOUSE_GATE := -3
const PRESS_GATE := 0
const NORTH_FENCE_Z := 1.45
const HOUSE_GATE_CENTER := Vector2(0.,NORTH_FENCE_Z)
const HOUSE_GATE_HALF := 1.65
const AUTO_GATES := [PRESS_GATE,HOUSE_GATE]

static func gate_center(index: int) -> Vector2:
	return HOUSE_GATE_CENTER if index==HOUSE_GATE else PORTS[PRESS_GATE]
static var _spans: Array[Array] = []

# Shared by the visible fence and movement. Non-negative IDs are repairable sections.
static func fence_spans() -> Array[Array]:
	if not _spans.is_empty():
		return _spans
	for i in PORTS.size():
		var p:Vector2 = PORTS[i]
		var along := Vector2.RIGHT if i in [2,3,4] else Vector2.DOWN
		_spans.append([p-along*FENCE_HALF_SPAN,p+along*FENCE_HALF_SPAN,i])
	for x:float in [-14.45,14.45]:
		var previous := NORTH_FENCE_Z
		for i:int in ([0,1] if x<0 else [6,5]):
			var p:Vector2 = PORTS[i]
			_spans.append([Vector2(x,previous),Vector2(x,p.y-FENCE_HALF_SPAN),-1])
			previous = p.y+FENCE_HALF_SPAN
		_spans.append([Vector2(x,previous),Vector2(x,12.72),-1])
	var left := -14.45
	for i in [2,3,4]:
		var x:float = PORTS[i].x
		_spans.append([Vector2(left,12.72),Vector2(x-FENCE_HALF_SPAN,12.72),-1])
		left = x+FENCE_HALF_SPAN
	_spans.append([Vector2(left,12.72),Vector2(14.45,12.72),-1])
	_spans.append([Vector2(-14.45,NORTH_FENCE_Z),HOUSE_GATE_CENTER-Vector2.RIGHT*HOUSE_GATE_HALF,-1])
	_spans.append([HOUSE_GATE_CENTER-Vector2.RIGHT*HOUSE_GATE_HALF,HOUSE_GATE_CENTER+Vector2.RIGHT*HOUSE_GATE_HALF,HOUSE_GATE])
	_spans.append([HOUSE_GATE_CENTER+Vector2.RIGHT*HOUSE_GATE_HALF,Vector2(14.45,NORTH_FENCE_Z),-1])
	return _spans

const NAMES := ["Oeste · naves","Oeste · barriles","Sur · caja","Sur · vías","Sur · tienda","Este · muelle","Este · camiones"]
# Only saved incursions can still use the five original posts. Their rail
# positions and combat rules are part of the fixed-step replay format.
const PADS := [Vector2(-5.05,12.72),Vector2(-14.45,7.325),Vector2(-3.5,12.72),Vector2(4,12.72),Vector2(14.45,7.)]
const OLD_PADS := [Vector2(-5.65,9.54),Vector2(-10.25,7.44),Vector2(-.96,10.96),Vector2(6.65,7.32),Vector2(11.9,6.45)]
const LEGACY_STARTER_COST := 90
const LEGACY_POST_COST := [0,320,180,255]
const RANGE := [0.,4.7,5.6,4.0]
const TINT := ["#8da0af","#53f3eb","#ffd077","#e5a2ff"]
const STEP := 1.0/30.0
const LIMIT := 42.
const ARM_NAMES := ["Cuchilla","Ametralladora","Misil"]
const ARM_PRICES := [[0,350,850],[1500,650,1450],[3500,1200,2400]]
const BOSS_NAMES := ["El Demoledor","La Araña","El Rey de la Chatarra"]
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
var legacy_posts_active := false
const SABOTAGE_SECONDS := 1.15
var disabled_posts := 0
var _dusk_disabled := 0
var _sabotage_rules := true
var initial: Array[int] = []
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var cooldown := PackedFloat32Array()
var dog_at := Vector2(-2,9.6)
var bite := 0.
var barks := 0
var lost := 0
var blocked_cash := 0
var last_block := -1.
var _dusk_cash := -1
var _defense_rules := true
# Refuerzo shipped before the wall update. An active raid may use the
# protected budget with the old field positions, waves and damage.
var _wall_rules := true
# The first wall release left only the starter in the yard. Keep that
# night's simulation until dawn, even if it is saved again mid-replay.
var _wall_starter := true
# Old dusk snapshots must reconstruct with the original defenses.
var _civic_jam_rules := false
var _late_watch := false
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
var arsenal: Array[int] = [1,0,0]
var actions: Array = []
signal impact(enemy: Dictionary,source: String,damage: int,killed: bool)
signal fired(kind: int,tier: int,origin: Vector2,target: Vector2)
signal reconstructed
var gesture := 0
var action_cursor := 0
var energy_max := 100.0
var reactor := 0
var armor := 0
var combat_energy := 100.0
var heat := 0.0
var overheated := false
var arm_wait: Array[float] = [0.,0.,0.]
# A touch with the blade selected draws power from the Central, not the shop.
const AURORA := 3
const AURORA_COST := 16.
const AURORA_WAIT := 2.4
const FIREFLY_WINDUP := 2.4
const SPIDER_JAM_RADIUS := 6.
const SPIDER_JAM_SECONDS := 2.8
const CIVIC_JAM_MOUNTS := ["tower","coil"]
var aurora_online := false
var aurora_wait := 0.
var firefly_index := -1
var _aurora_rules := true
var missiles: Array[Dictionary] = []
var combat_fx: Array[Dictionary] = []
var boss_rewards: Array[Dictionary] = []
var jammed: Array[float] = [0.,0.,0.,0.,0.]
var reinforcements: Array[Dictionary] = []

const CIVIC_MOUNTS := {
	"tower":Vector2(-18.3,8.75),
	"mortar":Vector2(-19.06,13.05),
	"coil":Vector2(10.92,21.32),
	"flak":Vector2(18.1,7.50),
}
var is_expanded := false
var raid_ports: Array[Vector2] = []
var civic_shots: Array[Dictionary] = []
var _civic_mounts := {}
var _civic_ready := {}
var _civic_jammed_until := {}

func civic_jammed(kind: String) -> bool:
	return time<float(_civic_jammed_until.get(kind,0.))

# Include both outside approaches (-24.4 on foot, +23.6 in the air) and the water lane.
static func expanded_point(point: Vector2) -> Vector2:
	return point.clamp(Vector2(-25.,-1.),Vector2(25.,28.5))

func civic_origin(kind: String) -> Vector2:
	if not _wall_rules:
		if kind=="tower":
			return Vector2(-18.3,8.20)
		if kind=="flak":
			return Vector2(18.1,5.25)
	return CIVIC_MOUNTS.get(kind,Vector2.INF)

func post_at(index: int) -> Vector2:
	return PADS[index] if _wall_rules and (index!=0 or _wall_starter) else OLD_PADS[index]

func post_range(kind: int) -> float:
	return 4.75 if _wall_rules and kind==3 else RANGE[kind]

func tap(index: int) -> bool:
	if not planned or index<0 or index>=enemies.size() or enemies[index].state in ["waiting","done"]:
		return false
	_hurt(enemies[index],1)
	taps.append([roundi(time/STEP),index])
	replay_cursor = taps.size()
	return true

func arm_price(kind: int) -> int:
	if kind<0 or kind>=arsenal.size() or arsenal[kind]>=3:
		return -1
	return ARM_PRICES[kind][arsenal[kind]]

func start_swipe() -> void:
	gesture += 1

func fire(kind: int,a: Vector2,b: Vector2,continuous := false) -> bool:
	if not planned or actions.size()>=900 or not a.is_finite() or not b.is_finite():
		return false
	if kind==0 and not continuous:
		start_swipe()
	if not _fire(kind,a,b):
		return false
	actions.append([roundi(time/STEP),kind,a.x,a.y,b.x,b.y,gesture])
	action_cursor = actions.size()
	fired.emit(kind,arsenal[kind],a,b)
	return true

func _active(e: Dictionary) -> bool:
	return e.state not in ["waiting","done"]

func _fire(kind: int,a: Vector2,b: Vector2) -> bool:
	if kind<0 or kind>2 or arsenal[kind]==0 or arm_wait[kind]>.0001:
		return false
	var tier := arsenal[kind]
	match kind:
		0:
			var cost := (5.0-(tier-1))*(1.-.08*reactor)
			if a.distance_to(b)<.35 or combat_energy<cost:
				return false
			combat_energy -= cost
			arm_wait[0] = .10
			for e in enemies:
				if _active(e) and e.get("last_swipe",-1)!=gesture and Geometry2D.get_closest_point_to_segment(e.at,a,b).distance_to(e.at)<(.74+.13*tier+(0.45 if e.has("boss") else 0.)):
					e.last_swipe = gesture
					_hurt(e,1+tier,"blade")
			combat_fx.append({"kind":"blade","a":a,"b":b,"end":time+.18})
		1:
			if overheated or combat_energy<1.*(1.-.08*reactor):
				return false
			combat_energy -= 1.*(1.-.08*reactor)
			heat = minf(100.,heat+9.-tier)
			overheated = heat>=100.
			arm_wait[1] = .16-.018*tier
			var target: Dictionary = {}
			var distance := .90
			for e in enemies:
				if _active(e) and e.at.distance_to(b)-(0.35 if e.has("boss") else 0.)<distance:
					distance = e.at.distance_to(b)-(0.35 if e.has("boss") else 0.)
					target = e
			if not target.is_empty():
				_hurt(target,tier,"gun")
			combat_fx.append({"kind":"gun","b":b,"end":time+.10})
		2:
			if combat_energy<30.*(1.-.08*reactor):
				return false
			combat_energy -= 30.*(1.-.08*reactor)
			arm_wait[2] = 3.8-.4*tier
			missiles.append({"at":b,"impact":time+.55,"tier":tier})
			combat_fx.append({"kind":"warning","a":b,"b":b,"end":time+.55})
	return true

func charging_firefly() -> bool:
	return firefly_index>=0 and _active(enemies[firefly_index]) and enemies[firefly_index].get("charge",0.)>0.

func aurora(index: int) -> bool:
	if not planned or actions.size()>=900:
		return false
	var tier := _arc(index)
	if not tier:
		return false
	# The replay stores a stable enemy index, not a screen point or camera angle.
	actions.append([roundi(time/STEP),AURORA,index])
	action_cursor = actions.size()
	fired.emit(AURORA,tier,enemies[index].at,enemies[index].at)
	return true

func _arc(index: int) -> int:
	if not aurora_online or index<0 or index>=enemies.size() or not _active(enemies[index]):
		return 0
	var reverse := index==firefly_index and charging_firefly()
	if not reverse:
		if aurora_wait>.0001 or combat_energy<AURORA_COST:
			return 0
		combat_energy -= AURORA_COST
	aurora_wait = AURORA_WAIT
	var path := [index]
	if reverse:
		# An exposed core pays for its own counter and reaches all live links.
		for i in enemies.size():
			if i!=index and _active(enemies[i]):
				path.append(i)
	else:
		for hop in 2:
			var nearest := -1
			var best := 8.5*8.5
			for i in enemies.size():
				if i in path or not _active(enemies[i]):
					continue
				var distance: float = enemies[path.back()].at.distance_squared_to(enemies[i].at)
				if distance<best:
					best = distance
					nearest = i
			if nearest<0:
				break
			path.append(nearest)
	for i in path.size():
		var unit := enemies[path[i]]
		var source := enemies[path[0 if reverse or i==0 else i-1]]
		var power := (int(unit.hp) if i==0 else 6) if reverse else 5-i
		_hurt(unit,power,"aurora")
		if _active(unit):
			var duration := .17 if unit.has("boss") else (1.35 if reverse else .45)
			unit.stun = maxf(unit.get("stun",0.),duration)
		combat_fx.append({"kind":"aurora","a":source.at,"b":unit.at,"first":i==0,"reverse":reverse,
			"from_height":source.get("height",0.),"height":unit.get("height",0.),"end":time+.42})
	return 2 if reverse else 1

func _arm_tick(y) -> void:
	aurora_wait = maxf(0.,aurora_wait-STEP)
	combat_energy = minf(energy_max,combat_energy+STEP*(12.0+2.0*int(y.watch_modules[1])+(2. if y.has_cache(6) else 0.)))
	heat = maxf(0.,heat-STEP*22.)
	if heat<35.:
		overheated = false
	for i in 3:
		arm_wait[i] = maxf(0.,arm_wait[i]-STEP)
	for i in range(missiles.size()-1,-1,-1):
		var missile: Dictionary = missiles[i]
		if missile.impact>time:
			continue
		var point: Vector2 = missile.at
		var tier: int = missile.tier
		for e in enemies:
			if not _active(e) or e.at.distance_to(point)>2.0+.45*tier:
				continue
			_hurt(e,4+2*tier,"missile")
			if _active(e):
				e.stun = 1.0+.25*tier
				var direction: Vector2 = (e.at-point).normalized()
				if direction.is_zero_approx():
					direction = Vector2.RIGHT
				e.knock = direction*(3.+tier)*(0.55 if e.has("boss") else 1.)
		combat_fx.append({"kind":"blast","a":point,"b":point,"end":time+.33})
		missiles.remove_at(i)
	for i in range(combat_fx.size()-1,-1,-1):
		if combat_fx[i].end<time:
			combat_fx.remove_at(i)

var dog_path := PackedVector2Array()
var dog_goal := Vector2.INF

func gaps() -> int:
	return panels.count(0)

static func normal(i: int) -> Vector2:
	return Vector2.DOWN if i in [2,3,4] else Vector2(signf(PORTS[i].x),0)

func post_disabled(index: int) -> bool:
	return index>=0 and index<towers.size() and (disabled_posts & (1<<index))!=0

func retire_posts() -> int:
	# Ownership, including a sabotaged post, is the sole proof of payment.
	# Consuming the slots makes a new snapshot safe to load repeatedly.
	var refund := LEGACY_STARTER_COST if towers[0]>0 else 0
	for i in range(1,towers.size()):
		refund += LEGACY_POST_COST[towers[i]]
	towers.fill(0)
	disabled_posts = 0
	_dusk_disabled = 0
	legacy_posts_active = false
	shots.clear()
	return refund

func pack() -> Dictionary:
	# Restart the fixed-step simulation from dusk on load. Money changes only at dawn.
	var data := {
		"fence_tier":fence_tier,"told":told,"taps":taps.duplicate(true),
		"arsenal":arsenal.duplicate(),"actions":actions.duplicate(true),
		"mesh":panels.duplicate() if initial.is_empty() else initial.duplicate(),
		"posts":towers.duplicate(),"disabled_posts":_dusk_disabled if planned else disabled_posts,
		"sabotage_rules":_sabotage_rules,"aurora_rules":_aurora_rules,"defense_rules":_defense_rules,
		"wall_rules":_wall_rules,"wall_starter":_wall_starter,"civic_jam_rules":_civic_jam_rules,
	}
	if _defense_rules and _dusk_cash>=0:
		data.dusk_cash = _dusk_cash
	return data

func unpack(data: Dictionary, balance := 1000000000) -> bool:
	if not data.get("defense_rules",false) is bool or not data.get("wall_rules",false) is bool:
		return false
	if not data.get("wall_starter",false) is bool or not data.get("civic_jam_rules",false) is bool:
		return false
	_wall_starter = data.get("wall_starter",false)
	_civic_jam_rules = data.get("civic_jam_rules",false)
	_defense_rules = data.get("defense_rules",false)
	_wall_rules = _defense_rules and data.get("wall_rules",false)
	_dusk_cash = -1
	if data.has("dusk_cash"):
		var amount: Variant = data.dusk_cash
		if not (amount is int or amount is float) or not is_finite(amount) or amount<0 or amount>balance or int(amount)!=amount:
			return false
		_dusk_cash = int(amount)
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
	var levels: Variant = data.get("arsenal",[1,0,0])
	if not levels is Array or levels.size()!=3:
		return false
	for i in 3:
		if not (levels[i] is int or levels[i] is float) or levels[i]!=int(levels[i]) or levels[i]<(1 if i==0 else 0) or levels[i]>3:
			return false
	arsenal.assign(levels)
	if not data.get("aurora_rules",false) is bool:
		return false
	_aurora_rules = data.get("aurora_rules",false)
	var saved_actions: Variant = data.get("actions",[])
	if not saved_actions is Array or saved_actions.size()>900:
		return false
	for hit in saved_actions:
		if not hit is Array or hit.size() not in [3,6,7]:
			return false
		for n in hit:
			if not (n is int or n is float) or not is_finite(n):
				return false
		if hit[0]<0 or hit[0]>1260 or hit[0]!=int(hit[0]):
			return false
		if hit.size()==3:
			if not _aurora_rules or hit[1]!=AURORA or hit[2]<0 or hit[2]>=24 or hit[2]!=int(hit[2]):
				return false
			actions.append(hit.duplicate())
			continue
		if hit[1]<0 or hit[1]>2 or hit[1]!=int(hit[1]):
			return false
		for i in range(2,6):
			if absf(hit[i])>50.:
				return false
		if hit.size()==7 and (hit[6]<0 or hit[6]>2147483647 or hit[6]!=int(hit[6])):
			return false
		actions.append(hit.duplicate())
	for hit in data.get("taps",[]):
		if not hit is Array or hit.size()!=2:
			return false
		for number in hit:
			if not (number is int or number is float) or not is_finite(number) or number<0 or number>1260:
				return false
		taps.append([int(hit[0]),int(hit[1])])
	var disabled: Variant = data.get("disabled_posts",0)
	if not (disabled is int or disabled is float) or not is_finite(disabled) or disabled<0 or disabled>=(1<<PADS.size()) or int(disabled)!=disabled:
		return false
	if not data.get("sabotage_rules",false) is bool:
		return false
	for i in PADS.size():
		if (int(disabled)&(1<<i))!=0 and data.posts[i]==0:
			return false
	panels.assign(data.mesh)
	towers.assign(data.posts)
	disabled_posts = int(disabled)
	_sabotage_rules = data.get("sabotage_rules",false)
	return towers[0]<=1

func _path(a: Vector2,b: Vector2) -> PackedVector2Array:
	var start := Vector2i((a*4).round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	var end := Vector2i((b*4).round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	return grid.get_point_path(start,end,true)

func begin(y, replaying := false) -> void:
	# A resumed night keeps its own rules, even during the blackout at t=0.
	if not replaying:
		_defense_rules = true
		_wall_rules = true
		_wall_starter = true
		_civic_jam_rules = true
	if not replaying or _dusk_cash<0:
		_dusk_cash = y.cash
	_late_watch = _wall_rules and y.day>=4
	blocked_cash = 0
	last_block = -1.
	is_expanded = y.civic.has("expansion")
	legacy_posts_active = replaying and not is_expanded and towers.count(0)<towers.size()
	raid_ports.assign(y.civic_ports() if is_expanded else PORTS)
	_civic_mounts.clear()
	_civic_ready.clear()
	_civic_jammed_until.clear()
	civic_shots.clear()
	if is_expanded:
		for kind: String in CIVIC_MOUNTS:
			if y.civic.has(kind):
				_civic_mounts[kind] = civic_origin(kind)
				_civic_ready[kind] = 0.
	# The opening story creates these breaches; they are also applied when skipped.
	if y.central_awake and y.day==1 and not told:
		panels[1] = 0
		panels[4] = 0
	initial = panels.duplicate()
	_dusk_disabled = disabled_posts
	# Old saves already in a raid replay under their original routing rules.
	if y.night_clock<=0.:
		_sabotage_rules = true
		_aurora_rules = true
	aurora_online = _aurora_rules and y.central_awake and y.zone>=2 and y.day>=3
	aurora_wait = 0.
	firefly_index = -1
	planned = true
	replay_cursor = 0
	action_cursor = 0
	gesture = 0
	energy_max = float(y.max_energy())
	reactor = int(y.watch_modules[2])+(1 if y.has_cache(7) else 0)
	armor = int(y.watch_modules[0])
	combat_energy = energy_max
	heat = 0.
	overheated = false
	arm_wait.fill(0.)
	missiles.clear()
	combat_fx.clear()
	boss_rewards.clear()
	jammed.fill(0.)
	reinforcements.clear()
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
	if not y.central_awake:
		return
	grid.region = Rect2i(-76,-2,152,66) if is_expanded else Rect2i(-56,14,113,36)
	grid.cell_size = Vector2.ONE*.25
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for i in y.solids.size():
		if not y.solid_active(i):
			continue
		var rect: Rect2 = y.solids[i]
		var start := Vector2i((rect.position*4.).ceil())
		var finish := Vector2i((rect.end*4.).floor())
		var area := Rect2i(start,finish-start+Vector2i.ONE).intersection(grid.region)
		if area.has_area():
			grid.fill_solid_region(area,true)
	for i in PORTS.size():
		var entry: Vector2 = raid_ports[i]-normal(i)*.52
		lanes.append(_path(entry,y.VAULT+Vector2(0,.91)))
	var count := 5+mini(7,y.day-1+y.zone)
	if is_expanded:
		count = 10+mini(2,y.zone)
	var assigned_sapper := false
	for i in count:
		var group := mini(2,floori(i*3./count))
		var tough := i==count-1 or (group==2 and i%3==0)
		var kind := "brute" if tough else "runner"
		if (y.zone>=1 if is_expanded else y.day>=2) and not tough and i%3==1:
			kind = "dasher"
		if (y.zone>=2 if is_expanded else y.day>=3) and not tough and i%4==2:
			kind = "sapper"
		if (y.zone>=3 if is_expanded else y.day>=4) and not tough and i%5==3:
			kind = "shield"
		if aurora_online and i==5:
			kind = "firefly"
			firefly_index = i
		var hp := (5 if tough else 3)+mini(9,int((y.day-1)*.86))+(3 if kind=="shield" else 0)
		enemies.append({"spawn":1.+group*5.7+(i-ceili(group*count/3.))*(.67 if is_expanded else (1.85 if y.day<=3 else .96)),
			"wave":group+1,"hp":hp,"max":hp,"big":tough,"kind":kind,"dash_clock":0.,"dash":0.,"shield":2 if kind=="shield" else 0,"panel":-1,"at":Vector2.ZERO,
			"state":"waiting","next":0,"delay":0.,"flash":0.,"slow":0.,"speed":(1.95 if tough else 2.4) if y.day<=3 else (2.35 if tough else 3.2)})
		# After reaching the shipyard two shield escorts peel off onto the
		# lower west approach. No new bodies, boss slots or resource drops.
		if _late_watch and is_expanded and y.zone>=3 and i in [2,3,8,9]:
			enemies.back().flank = true
		if legacy_posts_active and kind=="sapper" and _sabotage_rules and not assigned_sapper:
			enemies.back().can_sabotage = true
			assigned_sapper = true
	if y.day%5==0:
		var boss: int = (int(y.day/5)-1)%3
		var life: int = 20+mini(30,y.day)
		enemies.append({"spawn":16.,"wave":3,"hp":life,"max":life,"big":true,"kind":["boss_hammer","boss_spider","boss_king"][boss],"boss":boss,"dash_clock":0.,"dash":0.,"shield":6 if boss==2 else 0,"panel":-1,"at":Vector2.ZERO,"state":"waiting","next":0,"delay":0.,"flash":0.,"slow":0.,"speed":[1.45,3.8,1.9][boss]})

	if is_expanded and y.zone>=1 and y.civic.has("ramp"):
		for i in 3:
			var hp: int = 6+mini(7,y.zone*2)
			# One tide per wave, rather than announcing wave three at t=5.49.
			var interval := 5.7 if _late_watch else .72
			enemies.append({"spawn":4.05+i*interval,"wave":i+1,"hp":hp,"max":hp,
				"big":false,"kind":"amphibian","marine":true,"on_water":true,"approach_next":0,
				"dash_clock":0.,"dash":0.,"shield":0,"panel":-1,"at":Vector2.ZERO,"state":"waiting",
				"next":0,"delay":0.,"flash":0.,"slow":0.,"speed":2.65})

	if is_expanded and y.zone>=2:
		for i in 2:
			var hp: int = 6+y.zone
			enemies.append({"spawn":8.4+5.1*i,"wave":i+2,"hp":hp,"max":hp,
				"big":false,"kind":"skimmer","height":2.8,"shield":0,"panel":-1,"at":Vector2.ZERO,
				"state":"waiting","next":0,"delay":0.,"flash":0.,"slow":0.,"speed":3.55})

func _spawn(e: Dictionary,i: int,day: int) -> void:
	if is_expanded:
		if e.kind=="skimmer":
			e.at = Vector2(23.6,2.4+8.1*(e.wave-2) if _late_watch else 2.4+i%2*4.2)
			e.panel = 6
			e.state = "approach"
			wave = maxi(wave,e.wave)
			return
		var aquatic: bool = e.get("marine",false)
		var id := 4 if aquatic else (0 if e.wave<=2 or i%3!=0 else 1)
		if e.get("flank",false):
			id = 1
		var port: Vector2 = raid_ports[id]
		e.panel = id
		e.approach_next = 0
		if aquatic:
			e.at = Vector2(port.x+((i%3)-1)*1.45,27.7)
			e.approach = PackedVector2Array([Vector2(port.x-.6,24.),Vector2(port.x,19.5),port+Vector2.DOWN*.39])
		elif e.get("flank",false):
			e.at = Vector2(-24.4,12.25+(i%2)*.55)
			e.approach = PackedVector2Array([Vector2(-22.2,11.3),port+Vector2(-2.6,.30),port+normal(id)*.39])
		else:
			e.at = Vector2(-24.4,float(1.+((i%3)-1)*.52))
			var outer_z := port.y-.62 if id==0 else port.y-1.1
			e.approach = PackedVector2Array([Vector2(-22.2,3.8),Vector2(port.x-2.6,outer_z),port+normal(id)*.39])
		e.state = "approach"
		wave = maxi(wave,e.wave)
		return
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

func _hurt(e: Dictionary,power: int,weapon := "defense") -> void:
	if e.hp<=0:
		return
	if int(e.get("shield",0))>0:
		var blocked := mini(power,int(e.shield))
		e.shield -= blocked
		power -= blocked
	var damage := mini(int(e.hp),power)
	e.hp -= power
	e.flash = .16
	if e.hp<=0:
		e.state = "done"
		e.death = weapon
		e.death_time = time
		stopped += 1
		if e.has("boss"):
			boss_rewards.append({"kind":int(e.boss),"x":e.at.x,"z":e.at.y,"cash":400+100*int(e.boss)})
		elif e.kind in ["brute","sapper"] and (int(e.spawn*10.)+e.panel*3)%5==0:
			boss_rewards.append({"kind":3,"x":e.at.x,"z":e.at.y,"cash":75})

	impact.emit(e,weapon,damage,e.hp<=0)

func _boss_ability(e: Dictionary) -> void:
	if not e.has("boss"):
		return
	var kind: int = e.boss
	e.ability_wait = maxf(0.,float(e.get("ability_wait",1.3))-STEP)
	e.windup = maxf(0.,float(e.get("windup",0.))-STEP)
	if kind==0:
		if e.state!="breach":
			e.slam_pending = false
			return
		if e.get("slam_pending",false) and e.windup<=.0001:
			e.slam_pending = false
			e.ability_wait = 3.8
			var panel: int = e.panel
			panels[panel] = maxi(0,panels[panel]-maxi(1,5-armor))
			for neighbor in [(panel+PORTS.size()-1)%PORTS.size(),(panel+1)%PORTS.size()]:
				panels[neighbor] = maxi(0,panels[neighbor]-maxi(1,2-armor))
			combat_fx.append({"kind":"slam","a":e.at,"b":e.at,"end":time+.48})
		elif e.ability_wait<=.0001 and not e.get("slam_pending",false):
			e.slam_pending = true
			e.windup = .8
			combat_fx.append({"kind":"boss_warning","a":e.at,"b":e.at,"end":time+.8})
	elif kind==1:
		if e.ability_wait<=.0001:
			e.ability_wait = 5.
			for i in towers.size():
				if towers[i] in [1,3] and post_at(i).distance_to(e.at)<SPIDER_JAM_RADIUS:
					jammed[i] = SPIDER_JAM_SECONDS
			if _civic_jam_rules:
				# The modern equivalents of the legacy sentry and coil share their vulnerability.
				for mount: String in CIVIC_JAM_MOUNTS:
					if _civic_mounts.has(mount) and e.at.distance_to(_civic_mounts[mount])<SPIDER_JAM_RADIUS:
						_civic_jammed_until[mount] = time+SPIDER_JAM_SECONDS
			combat_fx.append({"kind":"jam","a":e.at,"b":e.at,"end":time+.55})
	else:
		var ratio: float = float(e.hp)/e.max
		var stage_: int = 2 if ratio<=.30 else (1 if ratio<=.65 else 0)
		var prev: int = e.get("boss_stage",0)
		if stage_>prev:
			e.boss_stage = stage_
			e.shield = maxi(int(e.shield),3)
			for i in 2*(stage_-prev):
				var at: Vector2 = e.at+Vector2(-.8 if i%2==0 else .8,.65)
				reinforcements.append({"spawn":time,"wave":3,"hp":5,"max":5,"big":false,"kind":"runner","dash_clock":0.,"dash":0.,"shield":0,"panel":e.panel,"at":at,"state":e.state if e.state!="breach" else "cross","next":e.next,"delay":0.,"flash":0.,"slow":0.,"speed":2.7})
			combat_fx.append({"kind":"rally","a":e.at,"b":e.at,"end":time+.6})
		if e.ability_wait<=.0001 and e.state in ["approach","cross","inside"]:
			e.ability_wait = 4.5
			e.dash = .55
			combat_fx.append({"kind":"rally","a":e.at,"b":e.at,"end":time+.55})

func _sabotage_route(e: Dictionary) -> void:
	if not e.get("can_sabotage",false):
		return
	var best := INF
	var at: Vector2 = e.at
	for i in PADS.size():
		if towers[i]==0 or post_disabled(i):
			continue
		var goal: Vector2 = post_at(i)
		var path := _path(at,goal)
		if path.is_empty() or path[-1].distance_squared_to(goal)>.42:
			continue # A partial path must never count as a successful approach.
		var score := 0.
		var previous := at
		for point in path:
			score += previous.distance_to(point)
			previous = point
		if score>=best:
			continue
		best = score
		e.sabotage_at = i
		e.custom_path = path

func _attempt_sabotage(e: Dictionary,goal: Vector2) -> void:
	var site: int = e.sabotage_at
	var at: Vector2 = post_at(site)
	if e.at.distance_squared_to(at)>.42:
		# A knockback can interrupt a windup; the raider must get back to the post.
		e.erase("sabotage_until")
		e.custom_path = _path(e.at,at)
		e.next = 0
		return
	if not e.has("sabotage_until"):
		e.sabotage_until = time+SABOTAGE_SECONDS
		combat_fx.append({"kind":"jam","a":at,"b":at,"end":time+SABOTAGE_SECONDS})
		return
	if time<e.sabotage_until:
		return
	disabled_posts |= 1<<site
	e.erase("sabotage_at")
	e.erase("sabotage_until")
	e.custom_path = _path(e.at,goal)
	e.next = 0

# Once inside the perimeter the wings split open. One uninterrupted charge
# accelerates the second wave; while the wings are open a tap reverses the link.
func _firefly_charge(e: Dictionary) -> bool:
	if not e.has("charge"):
		if e.at.distance_squared_to(raid_ports[e.panel])<2.5*2.5:
			return false # The covers must clear the gate lintel before spreading.
		e.charge = FIREFLY_WINDUP
		combat_fx.append({"kind":"firefly","b":e.at,"end":time+FIREFLY_WINDUP})
	if e.charge<=0.:
		return false
	e.charge = maxf(0.,e.charge-STEP)
	if e.charge>0.:
		return true
	for ally in enemies:
		if _active(ally) and ally.wave==e.wave and ally.has("dash"):
			ally.dash = maxf(ally.dash,.65)
	combat_fx.append({"kind":"rush","b":e.at,"end":time+.52})
	return false

func _advance(e: Dictionary,y) -> void:
	e.flash = maxf(0,e.flash-STEP)
	e.slow = maxf(0,e.slow-STEP)
	if e.get("stun",0.)>0.:
		e.stun = maxf(0.,float(e.stun)-STEP)
		var knock: Vector2 = e.get("knock",Vector2.ZERO)
		e.at += knock*STEP
		if is_expanded and _aurora_rules:
			e.at = expanded_point(e.at)
		elif is_expanded:
			# A pre-Aurora replay must land the same recorded follow-up hits.
			e.at = Vector2(clampf(e.at.x,-25.,22.),clampf(e.at.y,-1.,28.5))
		else:
			e.at = Vector2(clampf(e.at.x,-17.5,17.5),clampf(e.at.y,3.3,15.5))
		e.knock = knock.move_toward(Vector2.ZERO,STEP*12.)
		return
	if e.kind=="skimmer":
		var vault: Vector2 = y.VAULT+Vector2(0,.91)
		var dist: float = e.at.distance_to(vault)
		if dist<.16:
			e.state = "done"
			_steal(y,40+4*y.day)
			return
		if e.state=="approach" and e.at.x<18.1:
			e.state = "inside"
			entered += 1
		e.height = lerpf(.55,2.8,clampf(dist/3.5,0.,1.))
		e.at = e.at.move_toward(vault,e.speed*STEP)
		return
	if e.kind=="firefly" and e.state=="inside" and _firefly_charge(e):
		return
	_boss_ability(e)
	e.delay -= STEP
	var id: int = e.panel
	e.dash = maxf(0.,e.dash-STEP)
	e.dash_clock -= STEP
	if e.kind in ["dasher","boss_spider"] and e.dash_clock<=0 and e.state in ["approach","cross","inside"]:
		e.dash = .42
		e.dash_clock = 2.4
	var speed: float = e.speed*STEP*(.38 if e.slow>0 else 1.)*(2.5 if e.dash>0 else (.84 if e.kind=="shield" else 1.))
	var at: Vector2 = e.at
	if e.state=="approach":
		var approach: PackedVector2Array = e.get("approach",PackedVector2Array())
		if is_expanded and int(e.get("approach_next",0))<approach.size()-1:
			var approach_goal: Vector2 = approach[e.approach_next]
			e.at = at.move_toward(approach_goal,speed)
			if Vector2(e.at).distance_to(approach_goal)<.035:
				e.approach_next += 1
			return
		var gate: Vector2 = raid_ports[id]+normal(id)*.39
		if e.get("marine",false):
			e.on_water = false
		e.at = at.move_toward(gate,speed)
		if at.distance_to(gate)<.08:
			e.state = "cross" if e.kind=="boss_spider" else "breach"
			e.delay = .48
	elif e.state=="breach":
		if panels[id]<=0:
			e.state = "cross"
		elif e.delay<=0 and not e.get("slam_pending",false):
			panels[id] = maxi(0,panels[id]-maxi(1,(4 if e.kind=="boss_hammer" else (3 if e.kind=="sapper" else (2 if e.big else 1)))-armor))
			e.delay = 1.05 if e.kind=="sapper" else .78
			_hurt(e,1)
			if panels[id]==0:
				_hurt(e,2)
				e.slow = 2.
	elif e.state=="cross":
		var inside: Vector2 = raid_ports[id]-normal(id)*.52
		e.at = at.move_toward(inside,speed)
		if at.distance_to(inside)<.07:
			e.state = "inside"
			entered += 1
			_sabotage_route(e)
	elif e.state=="inside":
		var path: PackedVector2Array = e.get("custom_path",lanes[id])
		if e.next<path.size():
			var goal: Vector2 = path[e.next]
			e.at = at.move_toward(goal,speed)
			if e.at.distance_squared_to(goal)<.0001:
				e.next += 1
		elif e.has("sabotage_at"):
			_attempt_sabotage(e,y.VAULT+Vector2(0,.91))
		else:
			e.state = "done"
			_steal(y,26+4*y.day+(22 if e.big else 0)+(90 if e.has("boss") else 0))

func _steal(y, demand: int) -> void:
	# The press can finish during a blackout. New deposits are outside the
	# dusk budget, and a coin already locked away cannot be targeted twice.
	var budget: int = mini(_dusk_cash,y.cash) if _defense_rules else y.cash
	var exposed := mini(demand,maxi(0,budget-lost-blocked_cash))
	if _defense_rules and y.projects.reinforce and exposed>0:
		var retained := ceili(exposed*.5)
		blocked_cash += retained
		exposed -= retained
		last_block = time
	lost += exposed

func _defend_legacy_posts() -> void:
	for i in towers.size():
		var kind := towers[i]
		cooldown[i] -= STEP
		jammed[i] = maxf(0.,jammed[i]-STEP)
		if kind==0 or cooldown[i]>0 or jammed[i]>0 or post_disabled(i):
			continue
		var origin := post_at(i)
		var radius := post_range(kind)
		var closest := INF
		var target := {}
		for e in enemies:
			if e.state in ["waiting","done"] or (kind==2 and e.slow>.4):
				continue
			if origin.distance_to(e.at)>radius:
				continue
			var d: float = e.at.distance_to(Vector2(-4.2,8.35))
			if d<closest:
				closest = d
				target = e
		if target.is_empty():
			continue
		cooldown[i] = [0.,.79,.44,1.52][kind]
		shots.append({"post":i,"at":target.at,"end":time+.24,"kind":kind,"radius":radius})
		match kind:
			1: _hurt(target,3 if _late_watch and i==0 else 2)
			2:
				target.slow = 2.45
				if _wall_rules and target.kind=="shield" and target.shield>0:
					_hurt(target,target.shield)
			3:
				for e in enemies:
					if e.state not in ["waiting","done"] and origin.distance_to(e.at)<radius:
						_hurt(e,2)

func _defend_dog() -> void:
	bite = maxf(0,bite-STEP)
	var nearest := INF
	var prey := {}
	for e in enemies:
		if e.state=="inside" and e.kind!="skimmer" and dog_at.distance_to(e.at)<nearest:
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

func _defend_civic() -> void:
	for kind: String in _civic_mounts:
		if time<_civic_ready[kind] or civic_jammed(kind):
			continue
		var origin: Vector2 = _civic_mounts[kind]
		var candidates: Array[Dictionary] = []
		for unit: Dictionary in enemies:
			if not _active(unit) or unit.hp<=0:
				continue
			var distance := origin.distance_to(Vector2(unit.at))
			var marine: bool = unit.get("marine",false)
			var flying: bool = unit.kind=="skimmer"
			match kind:
				"tower":
					if not marine and not flying and unit.state in ["approach","breach"] and unit.at.x<=raid_ports[0].x+.45 and distance<=8.4:
						candidates.append(unit)
				"mortar":
					if not marine and not flying and unit.state=="approach" and unit.at.x<=raid_ports[0].x-.2 and distance>=(3. if _late_watch else 5.) and distance<=19.:
						candidates.append(unit)
				"coil":
					if marine and unit.state=="approach" and distance<=5.4:
						candidates.append(unit)
				"flak":
					if flying and distance<=10.5:
						candidates.append(unit)
		if candidates.is_empty():
			continue
		var target := candidates[0]
		var cluster: Array[Dictionary] = []
		if kind=="mortar":
			for candidate: Dictionary in candidates:
				var neighbors: Array[Dictionary] = []
				for unit: Dictionary in candidates:
					if Vector2(unit.at).distance_to(candidate.at)<=3.2:
						neighbors.append(unit)
				if neighbors.size()>cluster.size():
					cluster = neighbors
					target = candidate
			if cluster.size()<2:
				continue
		var point: Vector2 = target.at
		match kind:
			"tower":
				_hurt(target,4 if _late_watch and target.slow>0. else 3,"tower")
				_civic_ready[kind] = time+.66
			"mortar":
				for unit in cluster:
					if _late_watch:
						unit.slow = maxf(unit.slow,1.25)
					_hurt(unit,4 if _late_watch else 3,"mortar")
				_civic_ready[kind] = time+2.25
			"coil":
				for unit in candidates:
					unit.slow = maxf(unit.slow,1.42)
					_hurt(unit,3 if _late_watch else 2,"coil")
				_civic_ready[kind] = time+1.65
			"flak":
				_hurt(target,3,"flak")
				_civic_ready[kind] = time+.92
		civic_shots.append({"kind":kind,"from":origin,"to":point,"height":target.get("height",0.),"end":time+(.65 if kind=="mortar" else .28)})

func advance(y,clock: float,previous_clock := 0.) -> bool:
	if not planned:
		begin(y,true)
		if previous_clock>0.:
			# Restore the saved fixed steps silently. Then process the current
			# frame separately so new impacts can still be heard immediately.
			var blocked := is_blocking_signals()
			set_block_signals(true)
			var finished := _simulate(y,previous_clock)
			set_block_signals(blocked)
			reconstructed.emit()
			if finished:
				return true
	return _simulate(y,clock)

func _simulate(y,clock: float) -> bool:
	if not y.central_awake:
		return true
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
		if not reinforcements.is_empty():
			enemies.append_array(reinforcements)
			reinforcements.clear()
		if legacy_posts_active:
			_defend_legacy_posts()
		if y.dog:
			_defend_dog()
		if is_expanded:
			for i in range(civic_shots.size()-1,-1,-1):
				if civic_shots[i].end<time:
					civic_shots.remove_at(i)
			_defend_civic()
		_arm_tick(y)
		while action_cursor<actions.size() and actions[action_cursor][0]<=roundi(time/STEP):
			var hit: Array = actions[action_cursor]
			if hit[1]==AURORA:
				_arc(int(hit[2]))
			else:
				gesture = int(hit[6]) if hit.size()==7 else action_cursor+1
				_fire(int(hit[1]),Vector2(hit[2],hit[3]),Vector2(hit[4],hit[5]))
			action_cursor += 1
		while replay_cursor<taps.size() and taps[replay_cursor][0]<=roundi(time/STEP):
			var index: int = taps[replay_cursor][1]
			if index<enemies.size() and enemies[index].state not in ["waiting","done"]:
				_hurt(enemies[index],1)
			replay_cursor += 1
		var settled := enemies.all(func(e): return e.state=="done" and time-float(e.get("death_time",-10.))>=.65)
		if settled or time>=LIMIT-.001:
			planned = false
			_dusk_cash = -1
			_sabotage_rules = true
			_defense_rules = true
			_wall_rules = true
			_wall_starter = true
			initial.clear()
			taps.clear()
			actions.clear()
			return true
	return false
