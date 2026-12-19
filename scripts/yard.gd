extends RefCounted

const Road := preload("res://scripts/road.gd")
const COAST := preload("res://scripts/coast.gd")
const Projects := preload("res://scripts/yard_projects.gd")
const Energy := preload("res://scripts/yard_energy.gd")
const Raids := preload("res://scripts/yard_raids.gd")
const Civic := preload("res://scripts/civic_progress.gd")
const CIVIC_PORTS := [Vector2(-18.3,6.35),Vector2(-18.3,10.75),Vector2(-7,15.25),Vector2(0,15.25),Vector2(9.2,15.25),Vector2(18.1,10.4),Vector2(18.1,4.6)]
const CIVIC_HOUSE_GATE := Vector2(0,-.15)
const CIVIC_AUTO_GATES := [0,4,Raids.HOUSE_GATE]
static var _civic_spans: Array[Array] = []
var civic := Civic.new()
const Dynamo := preload("res://scripts/dynamo.gd")
var dynamo := Dynamo.new()

const LEGACY_SCALE := Vector2(-2.8,8.0) # Preserve in-progress pre-layout shipments.
const PREVIOUS_PATIO_SCALE := Vector2(-5.65,7.23)
const SCALE := Vector2(-13.1,5.08)
const PRESS_BODY := SCALE+Vector2(-.02,-1.04)
const YARD_FORECOURT := [
	Vector2(-15.45,2.38),Vector2(-1.60,2.38),Vector2(-1.58,5.96),
	Vector2(-.2,6.20),Vector2(-.2,7.28),Vector2(-4.83,6.88),
	Vector2(-14.87,6.96),Vector2(-15.51,6.12),
]
const INTAKE_HALF := Vector2(.64,.66)
const STEP_INTAKE_RADIUS := .92
const SERVICE := SCALE+Vector2(1.38,.05)
const SHOP := Civic.SHOP
const STOCKROOM := Vector2(-9.73,5.23)
const DROP_LIMIT := 64
const DROP_STACK_LIMIT := 150
const GATE_POST_X := 2.3
const Freight := preload("res://scripts/freight.gd")
var freight := Freight.new()
enum Port { NONE = -1, MAIN, RELAY, CRANE }
enum Intro { PICK, SELL, BOOTS, DONE }
const INTRO_GOAL := 500

const STASH := Vector2(-3.4,4.2)
const INTRUDER := Vector2(2.6,6.6)
const VISITOR := Vector2(3.9,5.25)
const VISITOR_REWARD := 185
const VISITOR_NEEDS := {1:2,4:1}
const REST := Vector2(-3.06,5.44)
const REST_EXIT := REST+Vector2(0,1.37)
const VAULT := Vector2(-4.2,8.35)
const VAULT_CAPACITY := [1200,3800,9600,22000]
# Stand the dispenser fully in front of the service hut, facing the quay.
const VEND := Vector2(-4.74,4.90)
const VENDING_COST := 650
const DRINK_COST := 45
const DRINK_ENERGY := 35
const HOME := Vector2(0,8.7)
const REACH := 1.65
const VERSION := 6
const ARMS_PORT := Road.PORT
const ARMS_PORT_PRICE := 120
const CAR_HOME := Vector2(-39.,3.8)
const LEGACY_CAR_HOME := Vector2(-8.9,7.15)
const COST_VEHICLE_UPGRADE := 450
const VEHICLE_REPAIR_PARTS := {
	"car": {1:1,2:2},
	"loader": {2:1,3:1},
	"V03": {6:1,7:1},
	"V04": {6:1,9:1},
}
const CAR_SPEED := 10.0
const BARGE_REPAIR_COST := 350
const MISSIONS_ENABLED := false
const WORKSHOP_ORDER := {1:2,2:1}
const WORKSHOP_REWARD := 75
const JIG_PRICE := 75
const JIG_PARTS := {0:3,1:2}
const AREAS := ["Desguace","Vertedero","Central","Cementerio"]
const TOOLS := ["Sin palanca","Palanca N1","Palanca N2","Palanca N3"]
const MAGNETS := ["Sin imán","Imán N1","Imán N2","Imán N3"]
const PACKS := [8,13,21,30]
const TOOL_REACH := [.62,.94,1.26,1.58]
const TOOL_LOAD := [0,2,4,8]
# name, kilograms, cash, tool level, seconds; part indexes never change (saves).
const PARTS := [
	["Lata",1,4,0,.20], ["Cable",2,11,0,.32], ["Tubo",3,16,0,.44],
	["Radiador",5,40,1,.62], ["Filtro",4,32,1,.65], ["Llanta",6,45,1,.74],
	["Motor",7,68,2,.80], ["Alternador",8,80,2,.89], ["Placa",5,55,2,.73],
	["Compresor",10,107,3,.94], ["Bloque",12,131,3,1.05]
] + COAST.PARTS
const SITE_DATA := [
	[0,-4.2,6.4,9],[1,-.1,5.3,6],[2,4.4,6.0,6],[0,2.1,3.8,8],[3,4.6,4.4,4],[1,-1.7,3.8,6],
	[4,-4.5,1.45,7],[5,4.5,.68,6],[3,-3,-1.4,7],[4,2.5,-1.6,7],[2,-4,-4.7,7],[5,3.5,-4.7,6],
	[6,-3.9,-8.2,7],[7,4.5,-8.5,6],[8,-1.8,-11.2,9],[7,3.9,-11.6,7],[6,-4.2,-14.5,8],[8,3,-14.8,9],
	[9,-3.4,-18.0,8],[10,4.4,-17.2,8],[7,-3.8,-21.0,7],[9,4.25,-20.4,9],[10,-3.9,-24.3,8],[8,3.6,-24.0,8]
]
const JOBS := [
	[["Surtido de entrada",{0:3,1:1},43],["Canaleta limpia",{2:2,1:2},87],["Cable de taller",{1:4,0:4},100],["Cable de costa",{12:4,13:2},108]],
	[["Juego de filtros",{4:3,3:1},185],["Juego de ruedas",{5:3,2:2},220],["Lote de radiadores",{3:3,4:2},285],["Bancada de taller",{15:3,16:3},230]],
	[["Motores del muelle",{6:3,8:2},380],["Carga de alternadores",{7:3,6:1},410],["Palé electrónico",{8:4,7:2},470],["Repuestos del faro",{17:3,18:3,19:1},425]],
	[["Lote de compresores",{9:3,10:1},620],["Prensa nocturna",{10:3,7:2},710],["Rescate industrial",{9:3,10:2},785],["Rescate de cubierta",{20:2,21:2,22:2},990]]
]
const COST_TOOL := [0,86,365,1450]
const COST_PACK := [0,140,450,1250]
const COST_BOOTS := [0,INTRO_GOAL,950,1750]
const COST_BELT := [0,170,600]
# Construction order: bridge, floodgate, shipyard walkway, mountain pass.
const COST_ZONE := [0,215,1450,3600,7600]
const COST_EFFICIENCY := [0,160,540]
const BATTERY_CAPACITY := [100,140,200,280]
const COST_BATTERY := [0,0,570,1450]
# Three first upgrades have a material list instead of a coin price.
const PART_UPGRADES := {
	"battery": {1:4},
	"grip": {5:1,2:2},
	"press_intake": {6:1,8:1},
}
const COST_FENCE := [0,240,760]
const COST_WORKER := [0,420,1100]
const WORKER_KIT := 3
const WORKER_ORDER := 4
const WORKER_FOCUS := [-1,1,2,WORKER_KIT,WORKER_ORDER]
const WORKER_SUPPORT := -1
const SECOND_FOCUS := [WORKER_SUPPORT,1,2,WORKER_KIT,WORKER_ORDER]
# One freight trip serves the track-accessible pile for each heavy project part.
const FREIGHT_SITE := {7:13,8:14,9:18,10:19}
const FREIGHT_ALT_SITE := {9:21}
const Wrecks := preload("res://scripts/wrecks.gd")
var cleared := 0

func blocked(i: int) -> bool:
	return not (cleared & (1<<i))

func nearby_wreck() -> int:
	if indoors or phase!="day":
		return -1
	for i in Wrecks.CENTERS.size():
		if i==0 and (driving or jump_left>0.):
			continue
		if i==Wrecks.STORE and (position.y<Wrecks.CENTERS[i].y+.55 or absf(position.x-Wrecks.CENTERS[i].x)>Wrecks.HALF.x):
			continue
		if blocked(i) and area_at(Wrecks.CENTERS[i])<=zone and Wrecks.bounds(i).grow(1.04).has_point(position):
			return i
	return -1

func dismantle_wreck() -> bool:
	var i := nearby_wreck()
	if i<0 or energy<=0 or maul<Wrecks.LEVEL[i]:
		return false
	cleared |= 1<<i
	_emit("cleared",Wrecks.LEVEL[i],i)
	return true

var field := preload("res://scripts/scatter.gd").new()
func pickup_radius() -> float:
	return TOOL_REACH[magnet_level]+(.28 if has_cache(5) else 0.)+(.10 if has_cache(3) else 0.)

var pickup_points: Array[Vector2] = []

func piece_at(i: int) -> Vector2:
	if not field.points.is_empty() and stock[i]>0:
		field.sync(i,stock[i])
		var slot := field.closest(i,position)
		if slot>=0:
			return field.points[i][slot]
	return sites[i].at

var sites: Array[Dictionary] = []
var stock: Array[int] = []
var bag: Array[int] = []
var warehouse: Array[int] = []
var ground_drops: Array[Dictionary] = []
var orders: Array[int] = [0,0,0,0]
var cash := 0
var cash_claim := 0
var intro_step: int = Intro.DONE
# begin_intro() opts a fresh campaign into the first-sale awakening.
var central_awake := true
var zone := 0
var tool := 0
var magnet_level := 0
var pack := 0
var boots := 0
var maul := 0
var jump_boots := 0
const JUMP_TIME := .58
const JUMP_CHARGE_BASE := .85
const JUMP_CHARGE_PER_TIER := .15
# Clears even the 1.73 m posts without changing ground or raid collision.
const JUMP_FENCE_CLEARANCE := 1.79
signal jump_landed(at: Vector2, force: float)
var jump_left := 0.
var jump_top := 0.
var jump_vector := Vector2.ZERO
var jump_safe_at := Vector2.ZERO
var _jump_origin := Vector2.ZERO
var heading := Vector2.UP

func raised_level(at: Vector2) -> float:
	return COAST.PLATFORM_HEIGHT if COAST.JUMP_PLATFORM.has_point(at) else 0.

func can_jump() -> bool:
	return jump_boots>0 and not indoors and not driving and not on_island() and energy>0 and phase=="day" and jump_left<=0.

func jump_charge_rate() -> float:
	return 1.45 if has_cache(COAST.Cache.JUMP_COIL) else 1.

func jump_charge_cap() -> float:
	return JUMP_CHARGE_BASE+JUMP_CHARGE_PER_TIER*maxi(0,jump_boots-1)

func start_jump(direction: Vector2, charge: float, overcharge := 0.) -> bool:
	if not can_jump() or direction.length_squared()<.001:
		return false
	var strength := clampf(charge,0.,1.)
	# The old charge curve is unchanged; only deliberate extra hold can boost it.
	var reserve := clampf(overcharge,0.,jump_charge_cap()-JUMP_CHARGE_BASE)/JUMP_CHARGE_PER_TIER
	jump_vector = direction.normalized()*(lerpf(1.05,3.8,strength)+.22*reserve)
	jump_top = lerpf(.51,2.18,strength*strength)+.06*(jump_boots-1)+.10*reserve
	jump_safe_at = position
	_jump_origin = position
	jump_left = JUMP_TIME
	heading = direction.normalized()
	reset_work()
	return true

func jump_height() -> float:
	if jump_left<=0.:
		return raised_level(position)
	var t := jump_left/JUMP_TIME
	return maxf(raised_level(position),4.*t*(1.-t)*jump_top)

func _recover_jump_on_fence(fences: Array[Rect2]) -> void:
	if fences.any(func(wall: Rect2): return wall.has_point(position)) and not fences.any(func(wall: Rect2): return wall.has_point(jump_safe_at)):
		position = jump_safe_at

func _settle_dusk_jump() -> void:
	var fences := fence_walls()
	# _walk_axis allows exact contact with a face, not penetration.
	if not fences.any(func(wall: Rect2):
		return position.x>wall.position.x and position.x<wall.end.x and position.y>wall.position.y and position.y<wall.end.y):
		return
	_recover_jump_on_fence(fences)
	for wall in fences:
		if not wall.has_point(position):
			continue
		# A gate may close or a gap be repaired since the last free sample.
		# Exit across the thickness, on the approach side. A launch from
		# inside an open gate instead uses the nearest available face.
		var axis := 0 if wall.size.x<wall.size.y else 1
		var before := _jump_origin[axis]
		var inside := before>wall.position[axis] and before<wall.end[axis]
		var positive := before>=wall.end[axis] or (inside and position[axis]>=wall.get_center()[axis])
		for far: bool in ([positive,not positive] if inside else [positive]):
			var face := (wall.end[axis]+.002) if far else (wall.position[axis]-.002)
			var at := _walk_axis(position,axis,face-position[axis],parked_bounds())
			if land(at,false) and not fences.any(func(blocker: Rect2): return blocker.has_point(at)):
				position = at
				return

func _advance_jump(dt: float) -> void:
	if jump_left<=0.:
		return
	if driving or indoors or phase!="day":
		jump_left = 0.
		return
	var steps := maxi(1,ceili(minf(jump_left,dt)/.016))
	var step := minf(jump_left,dt)/steps
	for i in steps:
		var delta := jump_vector*step/JUMP_TIME
		jump_left = maxf(0.,jump_left-step)
		var barriers := parked_bounds()
		var fences := fence_walls()
		var clears := jump_height()>=JUMP_FENCE_CLEARANCE
		if not clears:
			# A grazing jump may still be over the span as its feet descend.
			# Put it on the last clear side rather than land inside a fence.
			_recover_jump_on_fence(fences)
			barriers.append_array(fences)
		for axis in 2:
			var candidate := _walk_axis(position,axis,delta[axis],barriers)
			if land(candidate,false):
				position = candidate
		if not fences.any(func(wall: Rect2): return wall.has_point(position)):
			jump_safe_at = position
	if jump_left<.00001:
		jump_left = 0.
		jump_landed.emit(position,clampf(inverse_lerp(1.05,3.8,jump_vector.length()),0.,1.))

var belt := 0
var watch := Raids.new()
var arms_port_day := 0
var merchant_intro_seen := false
var films_seen := {}
var watch_modules: Array[int] = [0,0,0]
var vibration := true
var show_blood := true
const NIGHT_LOOT_REACH := 1.25
const NIGHT_LOOT_MIN := Vector2(-14.,3.)
const NIGHT_LOOT_MAX := Vector2(14.,13.)
var night_loot: Array[Dictionary] = []
var night_loot_revision := 0
var _last_loot_scan := Vector2.INF
var _last_loot_scan_count := -1
var _last_loot_scan_revision := -1

func near_arms_port() -> bool:
	return phase=="day" and not indoors and not driving and position.distance_to(ARMS_PORT)<2.45

signal visor_changed(expression: String)
signal construction_changed(id: String,stage: int)
const WORKS := ["Puente","Compuerta","Pasarela","Derrumbe"]
const BUILD_SECONDS := 3.0
var ridge_open := false
var construction := 0.0
var visit_time := 0.0
var visor := "neutral"
var expression_left := 0.0

func merchant_day() -> bool:
	return day>=3 and day%2==1

func merchant_state() -> String:
	if not merchant_day():
		return "absent"
	if phase=="night":
		return "leaving" if night_clock<2. else "absent"
	if visit_time<2.:
		return "approaching"
	return "mooring" if visit_time<3. else "trading"

func merchant_present() -> bool:
	return merchant_state()=="trading"

func featured_arm() -> int:
	return int((day-3)/2.)%3 if merchant_present() else -1

func react(expression: String) -> void:
	visor = expression
	expression_left = .8 if expression!="neutral" else 0.
	visor_changed.emit(visor)

func update_visor(dt: float) -> void:
	if expression_left>0.:
		expression_left -= dt
		if expression_left<=0.:
			react("neutral")

func begin_work() -> bool:
	if construction>0. or driving or indoors or phase!="day" or energy<=0 or not at_gate() or not requirement("zone").is_empty():
		return false
	cash -= price("zone")
	construction = BUILD_SECONDS
	construction_changed.emit(WORKS[zone],0)
	_emit("construction")
	return true

func advance_work(dt: float) -> bool:
	if construction<=0. or dt<=0. or not is_finite(dt) or phase!="day":
		return false
	var previous := ceili(construction)
	construction = maxf(0.,construction-dt)
	# A sub-frame remainder at sunset must not hold an elapsed build all night.
	if is_zero_approx(construction):
		construction = 0.
	for step in range(previous-1,ceili(construction)-1,-1):
		construction_changed.emit(WORKS[zone],3-step)
	if construction==0.:
		if zone==3:
			ridge_open = true
		else:
			zone += 1
		_emit("gate",zone)
	return true

func repair_arms_port() -> bool:
	if day<2 or intro_step!=Intro.DONE or not near_arms_port() or arms_port_day>0 or cash<ARMS_PORT_PRICE:
		return false
	cash -= ARMS_PORT_PRICE
	arms_port_day = day
	_emit("upgrade")
	return true

func buy_weapon(kind: int,expected_level := -1) -> bool:
	var cost := watch.arm_price(kind)
	if not near_arms_port() or not merchant_present() or cost<0 or cash<cost or (expected_level>=0 and watch.arsenal[kind]!=expected_level):
		if near_arms_port() and merchant_present():
			react("angry")
		return false
	react("happy")
	cash -= cost
	watch.arsenal[kind] += 1
	_emit("upgrade")
	return true

func collect_night_loot() -> void:
	if phase!="day" or indoors or driving or night_loot.is_empty():
		return
	var edge := position.clamp(NIGHT_LOOT_MIN,NIGHT_LOOT_MAX)
	if position.distance_to(edge)>NIGHT_LOOT_REACH or (position==_last_loot_scan and night_loot.size()==_last_loot_scan_count and night_loot_revision==_last_loot_scan_revision):
		return
	var previous_size := night_loot.size()
	for i in range(previous_size-1,-1,-1):
		var item: Dictionary = night_loot[i]
		if position.distance_to(Vector2(item.x,item.z))>NIGHT_LOOT_REACH:
			continue
		var kind: int = item.kind
		if kind<3:
			watch_modules[kind] = mini(3,watch_modules[kind]+1)
		var earned := _credit(int(item.cash))
		night_loot.remove_at(i)
		_emit("salvage",earned)
	if night_loot.size()!=previous_size:
		night_loot_revision += 1
	_last_loot_scan = position
	_last_loot_scan_count = night_loot.size()
	_last_loot_scan_revision = night_loot_revision

var vending := false
var dog := false
const CollectorOrder := preload("res://scripts/collector_order.gd")
var collectors: Array[CollectorOrder] = [CollectorOrder.new(),CollectorOrder.new()]
var collector_distance := [0.,0.]
var worker_cargo: Array[int] = [-1,-1]
var worker_paths := [PackedVector2Array(),PackedVector2Array()]
var route_keys := ["",""]
var workers := 0
var worker_clock := 0.0
var worker_freight := -1
var worker_freight_site := -1
var worker_freight_second := false
var worker_focus := -1
var second_focus := WORKER_SUPPORT
var second_clock := 0.0
var visitor_done := false
var workshop_order_done := false
var service_jig := false
const Cabin := preload("res://scripts/cabin.gd")
var indoors := false
var doorway_held := false
var room_position := Cabin.ENTRY

const Pump := preload("res://scripts/pump_station.gd")
var in_pump := false
var pump_stage := 0
var pump_notch := 0

const Siding := preload("res://scripts/siding.gd")
var in_siding := false

var station := -1
var circuits := [0,0,0,0,0,0,0,0]
var arc_cooldown := 0.
var loft_pull := 0.

func station_open(id:int) -> bool:
	return circuits[id]==Siding.COMPLETE or has_cache(Siding.CACHES[id])

func operate_station(slot:int) -> bool:
	if not in_siding or phase!="day" or slot<0 or slot>=3 or station_open(station):
		return false
	if room_position.distance_to(Siding.controls(station)[slot])>1.1:
		return false
	var next := Siding.adjust(station,circuits[station],slot)
	if next==circuits[station]:
		return false
	circuits[station] = next
	return true

func enter_siding(id:int) -> bool:
	if not Siding.at_door(self,id):
		return false
	# position stays on the actual apron, including during a save or blackout.
	indoors = true
	in_siding = true
	station = id
	doorway_held = true
	room_position = Siding.room_entry(id)
	if id==Siding.LOFT:
		# A legacy lift at its final notch still has a short pull to finish.
		loft_pull = minf(.84,Siding.digit(circuits[id],1)/3.)
	reset_work()
	return true

func leave_siding() -> void:
	in_siding = false
	station = -1
	indoors = false
	doorway_held = false

func room_origin() -> Vector3:
	if in_siding:
		return Siding.ORIGIN
	return Pump.ORIGIN if in_pump else Cabin.ORIGIN

func in_mud(at:Vector2) -> bool:
	return Loader.MUD.has_point(at) and not (pump_stage==2 and Pump.lane(at))

func can_enter_pump() -> bool:
	return zone>=1 and phase=="day" and not indoors and not driving and jump_left<=0.

func enter_pump() -> bool:
	if not can_enter_pump() or not near(Pump.DOOR):
		return false
	var landing := Pump.landing(self)
	if not landing.is_finite():
		return false
	# Keep the validated return in world space throughout the visit, including
	# autosaves. No parked machine can move while its owner is on foot.
	position = landing
	indoors = true
	in_pump = true
	doorway_held = true
	room_position = Pump.ENTRY
	reset_work()
	return true

func leave_pump() -> void:
	indoors = false
	in_pump = false
	doorway_held = false
	pump_notch = 0

func pump_control() -> String:
	if in_pump and phase=="day":
		if pump_stage==0 and room_position.distance_to(Pump.EAST)<1.02:
			return "pump_rake"
		if pump_stage==1 and room_position.distance_to(Pump.WEST)<1.02:
			return "pump_wheel"
		if room_position.distance_to(Pump.EXIT)<1.18:
			return "pump_exit"
	return ""

func operate_pump(key:String,turns := 1) -> bool:
	if key=="" or key!=pump_control():
		return false
	if key=="pump_exit":
		leave_pump()
	elif key=="pump_rake":
		pump_stage = 1
		_emit("pump_lift")
	else:
		pump_notch = mini(3,pump_notch+clampi(turns,1,3))
		if pump_notch==3:
			pump_stage = 2
			_emit("pump_balance")
	return true

func enter_cabin() -> void:
	indoors = true
	doorway_held = true
	position = REST
	room_position = Cabin.ENTRY
	jump_left = 0
	reset_work()

func leave_cabin() -> void:
	indoors = false
	position = REST_EXIT
	rest_seconds = 0.0

func walk_inside(direction: Vector2,dt: float) -> void:
	# Holding down while crossing the threshold must not immediately walk back out.
	if doorway_held and direction.y>.1:
		return
	doorway_held = false
	if in_siding:
		var before := room_position
		room_position = Siding.walk(station,room_position,direction.limit_length()*dt*3.15)
		if station==Siding.LIGHT and phase=="day" and not station_open(station) and not before.is_equal_approx(room_position):
			# Sweep the movement so an uneven frame cannot miss the sightline.
			var closest:=Geometry2D.get_closest_point_to_segment(Siding.OPTICS_MARK,before,room_position)
			if closest.distance_to(Siding.OPTICS_MARK)<=Siding.OPTICS_RADIUS:
				circuits[station]=Siding.COMPLETE
		if station==Siding.LOFT and phase=="day" and not station_open(station) and Siding.digit(circuits[station],0)==1:
			var step_right:=Siding.loft_pull_distance(before,room_position)
			if step_right>0.:
				var track:=Siding.LOFT_STOP-Siding.LOFT_HOOK.x
				loft_pull=minf(1.,loft_pull+step_right/track)
				if is_equal_approx(loft_pull,1.):
					circuits[station]=Siding.COMPLETE
				else:
					var held:=Siding.digit(circuits[station],1)
					circuits[station]+=maxi(0,floori(loft_pull*3.)-held)*10
		var threshold:=Siding.room_exit(station)
		if room_position.y>=threshold.y-.09 and absf(room_position.x-threshold.x)<.89 and direction.y>.1:
			leave_siding()
		return
	if in_pump:
		room_position = Pump.walk(room_position,direction.limit_length()*dt*3.15)
		if room_position.y>=2.89 and absf(room_position.x-Pump.EXIT.x)<.84 and direction.y>.1:
			leave_pump()
		return
	room_position = Cabin.walk(room_position,direction.limit_length()*dt*3.15)
	if room_position.y>=2.69 and absf(room_position.x)<.72 and direction.y>.1:
		leave_cabin()

var rest_seconds := 0.0
var battery_tier := 0
var energy := Energy.MAX_ENERGY

func max_energy() -> int:
	return BATTERY_CAPACITY[battery_tier]

func energy_percent() -> int:
	return roundi(100.0*energy/max_energy())
var efficiency := 0
var day := 1
var phase := "day"
const DAY_LIMIT := 420.0
const BLACKOUT_SECONDS := 1.65
var day_clock := 0.0
var night_clock := 0.0
var passive_watch := false
var blackout_left := 0.0

func day_progress() -> float:
	return clampf(day_clock/DAY_LIMIT,0.,1.)
var car_repaired := false
const LegacyTransit = preload("res://scripts/conveyor.gd")
const Recovery = preload("res://scripts/recovery_machine.gd")
const Arch := Recovery.Arch
var boat := Recovery.new(true)
var digger := Recovery.new(false)

func active_machine() -> Recovery:
	return boat if boat.occupied else (digger if digger.occupied else null)

func on_bike() -> bool:
	return driving and not shovel.occupied and active_machine()==null

func on_island() -> bool:
	return not driving and boat.repaired and Arch.island_at(position)>=0

const Loader = preload("res://scripts/loader.gd")
var shovel := Loader.new(PARTS.size())
var driving := false
var car_position := CAR_HOME
var car_heading := -.28
var bike_grip := false
var bike_speed := 0.0
var steering := 0.0
var integrity := 100
var wear_kg := 0
var elapsed := 0.0
var position := HOME
# Static scene footprints are attached after a load, never serialized.
var solids: Array[Rect2] = []
var solid_unlocks: Array[StringName] = []
var mass_total := 0
var day_mass := 0
var mass_pending := 0
var batch_port: int = Port.NONE
var money_pending := 0
var process_left := 0.0
var jobs_done := 0
var focus_site := -1
var work_elapsed := 0.0
signal action_started(action: String)
signal action_finished(action: String)
var robot_action := "idle"
var reaction_left := 0.

func _action(next: String) -> void:
	if next==robot_action:
		return
	action_finished.emit(robot_action)
	robot_action = next
	action_started.emit(robot_action)

func update_action(moving: bool,dt: float) -> void:
	reaction_left = maxf(0.,reaction_left-dt)
	if phase=="night":
		_action("sleep")
	elif reaction_left>0.:
		return
	elif driving:
		_action("ride")
	elif kg()>0:
		_action("carry" if moving else "carry_idle")
	else:
		_action("walk" if moving else "idle")

var state_event := ""
var event_value := 0
var event_part := -1
var pickup_origin := Vector2.ZERO
var serial := 0
var damaged := 0
var last_shift: Dictionary = {}
var projects: Dictionary = {"sorter":false,"reinforce":false,"dispatch":false}
var reduced := false
var fast_render := false
var muted := false
var music_muted := false
var salvage := 0
var crane := false
var crane_repair_hold := false
var barge_state := 0 # Unmoored, moored with spares, moored and empty.

func _init() -> void:
	for i in range(PARTS.size()):
		bag.append(0)
		warehouse.append(0)
	var catalog := SITE_DATA + COAST.SITES
	for i in range(catalog.size()):
		var d: Array = catalog[i]
		@warning_ignore("integer_division")
		var tier: int = d[4] if d.size()>4 else i/6
		sites.append({"part":d[0],"at":Road.anchor(Vector2(d[1],d[2]),tier,i),"limit":d[3],"zone":tier})
		stock.append(d[3])

func begin_intro() -> void:
	civic.start_new()
	_register_civic_solids()
	intro_step = Intro.PICK
	central_awake = false

func kg() -> int:
	return _mass(bag)
func stored() -> int:
	return _mass(warehouse)
func capacity() -> int:
	return PACKS[pack]+TOOL_LOAD[tool]
func storage_capacity() -> int:
	return 34 + 14*pack
func motorcycle_speed() -> float:
	return CAR_SPEED*(1.2 if has_cache(COAST.Cache.MOTOR_GEAR) else 1.)

func speed() -> float:
	if driving:
		return motorcycle_speed() if on_bike() else CAR_SPEED
	var weight_penalty := (.09 if has_cache(0) else .35)*float(kg())/capacity()
	return 4.25 + (1.22 if boots>0 else 0.0) + .68*maxi(0,boots-1) - weight_penalty+(.60 if has_cache(4) else 0.)+(.15 if has_cache(0) else 0.)
func throughput(_at_integrity := -1) -> float:
	return (3.15 + .85*belt + (Projects.SORTER_THROUGHPUT if projects["sorter"] else 0.0))*(1.10 if has_cache(1) else 1.)
func _batch_duration(mass: int,condition := -1) -> float:
	return maxf(.72,float(mass)/throughput(condition))

func repair_batch_time(gain: int) -> float:
	if mass_pending==0 or process_left<=.0001 or gain<=0:
		return process_left
	# Scale work still outstanding, never recalculate the already-processed portion.
	return process_left*_batch_duration(mass_pending,integrity+gain)/_batch_duration(mass_pending)


func gate_z() -> float:
	return Road.GATES[zone].y

func at_gate() -> bool:
	return not ridge_open and position.distance_to(Road.GATES[zone])<=1.95

func area_at(at: Vector2) -> int:
	return clampi(Road.region(at),0,3)

func land(at: Vector2, deck_allowed := true) -> bool:
	for id in Siding.CACHES.size():
		if Siding.sealed_area(self,id).has_point(at) and not station_open(id):
			return false
	if pump_stage<2 and Pump.lane(at):
		return false
	if deck_allowed and barge_state>0 and COAST.barge_lane(at.x) and at.y>=COAST.BARGE_END and at.y<=-41.:
		return true
	return Road.open(at,4 if ridge_open else zone) or (not driving and boat.repaired and Arch.island_at(at)>=0)

func near(target: Vector2) -> bool:
	return position.distance_to(target) <= REACH
func close_quota() -> int:
	return 20 + mini(21,day*3)
func can_close(voluntary := false) -> bool:
	return not driving and phase == "day" and mass_pending == 0 and (voluntary or energy <= 0 or day_mass >= close_quota())
func vault_capacity() -> int:
	return VAULT_CAPACITY[zone]

func _credit(value: int) -> int:
	var credited := mini(value,maxi(0,vault_capacity()-cash))
	cash += credited
	cash_claim += value-credited
	return credited

func settle_cash_claim(announce := true) -> void:
	var moved := mini(cash_claim,maxi(0,vault_capacity()-cash))
	if moved > 0:
		cash += moved
		cash_claim -= moved
		if announce:
			_emit("cash_arrived",moved)


func nearby_panel() -> int:
	if phase!="day" or indoors:
		return -1
	for i in Raids.PORTS.size():
		if watch.panels[i]<watch.fence_hp() and position.distance_to(civic_ports()[i])<1.88:
			return i
	return -1

func fence_repair_cost(i: int) -> int:
	if i<0 or i>=watch.panels.size():
		return 0
	return (watch.fence_hp()-watch.panels[i])*[12,22,35][watch.fence_tier]

func can_mend(i := -1) -> bool:
	var index := nearby_panel() if i<0 else i
	return index>=0 and fence_repair_cost(index)>0 and cash>=fence_repair_cost(index)

func mend(i: int) -> bool:
	if i<0 or i>=watch.panels.size() or phase!="day" or indoors or not can_mend(i):
		return false
	if position.distance_to(civic_ports()[i])>=1.88 and not near(SHOP):
		return false
	cash -= fence_repair_cost(i)
	watch.panels[i] = watch.fence_hp()
	_emit("mended",i)
	return true

func repair_piece() -> int:
	for i in range(3):
		if bag[i]+warehouse[i]>0:
			return i
	return -1

func repair_gain(mode: String) -> int:
	var gain := 38 if mode=="service" else (23 if service_jig else 15)
	return mini(100-integrity,gain+(Projects.REINFORCE_REPAIR_BONUS if projects["reinforce"] else 0))

func jig_repair_edge() -> int:
	if service_jig:
		return 0
	var bonus := Projects.REINFORCE_REPAIR_BONUS if projects["reinforce"] else 0
	return mini(100-integrity,23+bonus)-repair_gain("quick")

func at_service() -> bool:
	return false

func can_repair(_mode := "quick") -> bool:
	return false

func add_solid(footprint: Rect2, unlock: StringName = &"") -> void:
	solids.append(footprint.grow(.18))
	solid_unlocks.append(unlock)

func solid_active(i: int) -> bool:
	if String(solid_unlocks[i]).begins_with("civic_"):
		return civic.enabled
	var key := String(solid_unlocks[i])
	if key.begins_with("cache_closed_"):
		return not has_cache(int(key.trim_prefix("cache_closed_")))
	return key.is_empty() or key=="jump_platform" or bool(get(key))

func car_bounds() -> Rect2:
	return Rect2(car_position-Vector2(.94,.94),Vector2(1.88,1.88))

func _crosses_maintenance_wall(from:Vector2,to:Vector2) -> bool:
	return Wrecks.crosses_bay(from,to,blocked(0)) or Wrecks.crosses_store(from,to,blocked(Wrecks.STORE))

func near_car() -> bool:
	return (car_repaired or zone>=1) and phase=="day" and not indoors and not driving and position.distance_to(car_position)<=2.65 and not _crosses_maintenance_wall(position,car_position)

func can_repair_vehicle(id: String) -> bool:
	if intro_step!=Intro.DONE or not VEHICLE_REPAIR_PARTS.has(id):
		return false
	match id:
		"car":
			if car_repaired or not near_car(): return false
		"loader":
			if shovel.repaired or not near_loader(): return false
		"V03":
			if boat.repaired or not boat.can_board(self): return false
		"V04":
			if digger.repaired or not digger.can_board(self): return false
	var recipe: Dictionary = VEHICLE_REPAIR_PARTS[id]
	for part: int in recipe:
		if parts_available(part)<recipe[part]:
			return false
	return true

func repair_vehicle(id: String) -> bool:
	if not can_repair_vehicle(id):
		return false
	var recipe: Dictionary = VEHICLE_REPAIR_PARTS[id]
	for part: int in recipe:
		var required: int = recipe[part]
		var from_storage := mini(warehouse[part],required)
		warehouse[part] -= from_storage
		bag[part] -= required-from_storage
	match id:
		"car":
			car_repaired = true
			_emit("car_repaired")
		"loader":
			shovel.repaired = true
			_emit("upgrade")
		"V03":
			boat.repaired = true
			_emit("machine")
		"V04":
			digger.repaired = true
			_emit("machine")
	return true

func repair_car() -> bool:
	return repair_vehicle("car")

func near_loader() -> bool:
	return (shovel.repaired or zone>=2) and phase=="day" and not indoors and not driving and position.distance_to(shovel.at)<=2.6 and not _crosses_maintenance_wall(position,shovel.at)

func use_loader() -> bool:
	if not near_loader() or intro_step!=Intro.DONE:
		return false
	if not shovel.repaired:
		return repair_vehicle("loader")
	driving = true
	shovel.occupied = true
	position = shovel.at
	jump_left = 0.
	reset_work()
	_emit("loader_boarded")
	return true

func board_car() -> bool:
	if not near_car() or not car_repaired:
		return false
	position = car_position
	driving = true
	jump_left = 0.
	reset_work()
	_emit("car_boarded")
	return true

func _quarry_exit_crosses(origin: Vector2, at: Vector2, wall: Rect2) -> bool:
	if wall.has_point(origin):
		return false # A legacy pose already inside may still get out.
	var slab := AABB(Vector3(wall.position.x,-1.,wall.position.y),Vector3(wall.size.x,2.,wall.size.y))
	return slab.intersects_segment(Vector3(origin.x,0.,origin.y),Vector3(at.x,0.,at.y))!=null

func free_exit(origin: Vector2, quarry := false) -> Vector2:
	var parked := parked_bounds(quarry,quarry)
	if shovel.occupied and not quarry:
		parked.append_array(shovel.parked_bucket())
	for radius in [1.78,2.1,2.45]:
		for direction in [0,4,2,6,1,5,3,7]:
			var at: Vector2 = origin+Vector2.RIGHT.rotated(direction*PI/4)*radius
			if not land(at,false) or parked.any(func(rect: Rect2): return rect.has_point(at) or (quarry and _quarry_exit_crosses(origin,at,rect))):
				continue
			if _crosses_maintenance_wall(origin,at):
				continue
			var blocked_exit := false
			for i in solids.size():
				if not solid_active(i):
					continue
				var wall := solids[i].grow(.2)
				if wall.has_point(at) or (quarry and _quarry_exit_crosses(origin,at,wall)):
					blocked_exit = true
			for i in Wrecks.CENTERS.size():
				if not blocked(i):
					continue
				var wall := Wrecks.bounds(i).grow(.4)
				if wall.has_point(at) or (quarry and _quarry_exit_crosses(origin,at,wall)):
					blocked_exit = true
			for fence in fence_walls():
				if fence.has_point(origin):
					continue # An old save inside a fence can still get out.
				for step in range(1,11):
					if fence.has_point(origin.lerp(at,step/10.)):
						blocked_exit = true
						break
			if not blocked_exit and land(origin.lerp(at,.5),false):
				return at
	return Vector2.INF

func exit_car() -> bool:
	if phase!="day" or not driving or shovel.dump_left>0. or active_machine()!=null:
		return false
	var at := free_exit(position)
	if not at.is_finite():
		return false
	driving = false
	shovel.occupied = false
	shovel.speed = 0.
	bike_speed = 0.
	position = at
	reset_work()
	_emit("car_exited")
	return true

func parked_bounds(helper := false, omit_digger := false) -> Array[Rect2]:
	var obstacles: Array[Rect2] = []
	if (car_repaired or zone>=1) and (helper or not driving or shovel.occupied):
		obstacles.append(car_bounds().grow(.18))
	if (shovel.repaired or zone>=2) and (helper or not shovel.occupied):
		obstacles.append(Rect2(shovel.at-Vector2.ONE,Vector2.ONE*2.))
		obstacles.append_array(shovel.parked_bucket())
	if not omit_digger and ridge_open and (helper or not digger.occupied):
		obstacles.append(Rect2(digger.at-Vector2.ONE,Vector2.ONE*2.))
	return obstacles

var _fence_mask := -1
var _fence_walls: Array[Rect2] = []

func civic_ports() -> Array:
	return CIVIC_PORTS if civic.has("expansion") else Raids.PORTS

func civic_gate_center(index: int) -> Vector2:
	if not civic.has("expansion"):
		return Raids.gate_center(index)
	return CIVIC_HOUSE_GATE if index==Raids.HOUSE_GATE else CIVIC_PORTS[index]

func civic_fence_spans() -> Array[Array]:
	if not civic.has("expansion"):
		return Raids.fence_spans()
	if not _civic_spans.is_empty():
		return _civic_spans
	_civic_add_side(Vector2(-18.3,-.15),Vector2(-18.3,15.25),[0,1])
	_civic_add_side(Vector2(-18.3,15.25),Vector2(18.1,15.25),[2,3,4])
	_civic_add_side(Vector2(18.1,-.15),Vector2(18.1,15.25),[6,5])
	_civic_add_side(Vector2(-18.3,-.15),Vector2(18.1,-.15),[Raids.HOUSE_GATE])
	return _civic_spans

func _civic_add_side(start: Vector2,finish: Vector2,posts: Array) -> void:
	var along := start.direction_to(finish)
	var a := start
	for id: int in posts:
		var mid: Vector2 = CIVIC_HOUSE_GATE if id==Raids.HOUSE_GATE else CIVIC_PORTS[id]
		var span := 1.6 if id in CIVIC_AUTO_GATES else Raids.FENCE_HALF_SPAN
		var b := mid-along*span
		_civic_spans.append([a,b,-1])
		a = mid+along*span
		_civic_spans.append([b,a,id])
	_civic_spans.append([a,finish,-1])

func automatic_gate_open(index: int, planning := false) -> bool:
	var gates := CIVIC_AUTO_GATES if civic.has("expansion") else Raids.AUTO_GATES
	if phase!="day" or index not in gates:
		return false
	if planning:
		return true
	return not indoors and position.distance_squared_to(civic_gate_center(index))<=3.65*3.65

func fence_walls(planning := false) -> Array[Rect2]:
	var mask := 1<<14 if civic.has("expansion") else 0
	if automatic_gate_open(Raids.PRESS_GATE,planning):
		mask |= 1<<(Raids.PORTS.size()+1)
	if automatic_gate_open(Raids.HOUSE_GATE,planning):
		mask |= 1<<(Raids.PORTS.size()+2)
	if civic.has("expansion") and automatic_gate_open(4,planning):
		mask |= 1<<(Raids.PORTS.size()+3)
	for i in watch.panels.size():
		if watch.panels[i]>0:
			mask |= 1<<i
	if _fence_mask==mask:
		return _fence_walls
	_fence_mask = mask
	_fence_walls.clear()
	for span in civic_fence_spans():
		var a:Vector2 = span[0]
		var b:Vector2 = span[1]
		var index:int = span[2]
		if automatic_gate_open(index,planning):
			continue
		if index>=0 and watch.panels[index]==0:
			var end := (b-a).normalized()*Raids.TORN_END
			_fence_walls.append(Rect2(a,end).grow(.19))
			_fence_walls.append(Rect2(b-end,end).grow(.19))
		else:
			_fence_walls.append(Rect2(a,b-a).grow(.19))
	return _fence_walls

func _register_civic_solids() -> void:
	# Ruins and working shops share foundations. The slip stays flush with the beach.
	if not civic.enabled:
		return
	if &"civic_dynamo" not in solid_unlocks:
		add_solid(Rect2(Dynamo.FRONT-Vector2(1.09,3.25),Vector2(2.18,2.50)),&"civic_dynamo")
	for id: String in ["foundry","robotics"]:
		var tag := StringName("civic_"+id)
		if tag not in solid_unlocks:
			add_solid(Rect2(Civic.site(id)-Civic.DOOR_OFFSET-Civic.WORKSHOP_HALF,Civic.WORKSHOP_HALF*2.),tag)

func _walk_axis(origin: Vector2, axis: int, step: float, barriers: Array[Rect2]) -> Vector2:
	if is_zero_approx(step):
		return origin
	var next := origin
	next[axis] += step
	var cross := 1-axis
	for i in Wrecks.CENTERS.size():
		if not blocked(i):
			continue
		var wall := Wrecks.bounds(i).grow(.58 if driving else .18)
		if origin[cross]<=wall.position[cross] or origin[cross]>=wall.end[cross]:
			continue
		if step>0 and origin[axis]<=wall.position[axis]:
			next[axis] = minf(next[axis],wall.position[axis])
		elif step<0 and origin[axis]>=wall.end[axis]:
			next[axis] = maxf(next[axis],wall.end[axis])
	for i in range(solids.size()):
		if not solid_active(i):
			continue
		var solid := solids[i].grow(.42) if driving else solids[i]
		if solid_unlocks[i]==&"jump_platform" and jump_left>0. and jump_height()>=COAST.PLATFORM_HEIGHT:
			continue
		if origin[cross]<=solid.position[cross] or origin[cross]>=solid.end[cross]:
			continue
		if step > 0 and origin[axis]<=solid.position[axis] and next[axis]>solid.position[axis]:
			next[axis] = solid.position[axis]
		elif step < 0 and origin[axis]>=solid.end[axis] and next[axis]<solid.end[axis]:
			next[axis] = solid.end[axis]
		# When importing a save already inside a new footprint, let the player leave.
	for wall in barriers:
		if origin[cross]>wall.position[cross] and origin[cross]<wall.end[cross]:
			if step>0 and origin[axis]<=wall.position[axis]:
				next[axis] = minf(next[axis],wall.position[axis])
			elif step<0 and origin[axis]>=wall.end[axis]:
				next[axis] = maxf(next[axis],wall.end[axis])
	return next

func quarry_contains(at: Vector2) -> bool:
	return Recovery.QUARRY.grow(.001).has_point(at) and Road.region(at)==4

func _quarry_barriers() -> Array[Rect2]:
	var barriers := parked_bounds(true,true)
	for wall in fence_walls():
		barriers.append(wall.grow(.35))
	return barriers

func sweep_quarry(from: Vector2, to: Vector2) -> Vector2:
	if from==to:
		return from
	var steps := maxi(1,ceili(from.distance_to(to)/.20))
	var step := (to-from)/float(steps)
	var at := from
	var barriers := _quarry_barriers()
	for i in steps:
		for axis in 2:
			var next := _walk_axis(at,axis,step[axis],barriers)
			if quarry_contains(next):
				at = next
	return at

func rescue_legacy_digger() -> void:
	if not ridge_open or not digger.repaired:
		return
	var walls := _quarry_barriers()
	for i in solids.size():
		if solid_active(i):
			walls.append(solids[i].grow(.42))
	for i in Wrecks.CENTERS.size():
		if blocked(i):
			walls.append(Wrecks.bounds(i).grow(.58))
	var from := digger.at
	# Match _walk_axis exactly: the edge is legal, any penetration is not.
	# A tolerance here lets a save just inside a wall drive through it.
	if quarry_contains(from) and not walls.any(func(wall: Rect2):
		return from.x>wall.position.x and from.x<wall.end.x and from.y>wall.position.y and from.y<wall.end.y):
		return
	var reach := Vector2.INF if digger.target<0 else Vector2(Recovery.DEPOSITS[digger.target])
	var best := Vector2.INF
	var distance := INF
	for ring in range(1,37):
		for dx in range(-ring,ring+1):
			for dz in range(-ring,ring+1):
				if maxi(absi(dx),absi(dz))!=ring:
					continue
				var at := from+Vector2(dx,dz)*.20
				var d := from.distance_squared_to(at)
				if d>=distance or (reach.is_finite() and at.distance_to(reach)>2.35) or not quarry_contains(at):
					continue
				if walls.any(func(wall: Rect2): return wall.grow(.01).has_point(at)):
					continue
				best = at
				distance = d
		if distance<=pow(ring*.20,2.):
			break
	if best.is_finite():
		digger.at = best
		digger.velocity = Vector2.ZERO
		if digger.occupied:
			position = best

func _ride(input: Vector2,dt: float) -> Vector2:
	if shovel.occupied:
		return shovel.move(input,dt,self)
	# Match walking: screen-relative movement with no steering inertia or reverse mode.
	var target := input.limit_length()
	var top_speed := motorcycle_speed()
	bike_speed = top_speed*target.length()
	steering = 0.
	if not target.is_zero_approx():
		var new_heading := atan2(target.x,target.y)
		steering = clampf(angle_difference(car_heading,new_heading),-.75,.75)
		car_heading = new_heading
	var traction := minf(1.,(.95 if bike_grip else .82)+(.08 if has_cache(10) else 0.)) if in_mud(position) else 1.
	return target*top_speed*dt*traction

func walk(direction: Vector2,dt: float) -> void:
	if phase=="night":
		return
	if not direction.is_finite() or not is_finite(dt) or dt <= 0.0 or (not driving and direction.is_zero_approx()):
		return
	if active_machine()!=null:
		active_machine().tick(self,direction,minf(dt,.25))
		return
	# Islands use the same short, solid-aware steps as the mainland. land()
	# already requires a repaired boat and never accepts open water on foot.
	var old_position := position
	var travel := _ride(direction,minf(dt,.25)) if driving else direction.limit_length() * speed() * minf(dt,.25)
	# Sweep each axis in short steps so diagonals slide without cutting across corners.
	if not driving and in_mud(position):
		travel *= .75
	var steps := maxi(1,ceili(travel.length()/.20))
	var step := travel/float(steps)
	var barriers := parked_bounds()
	for wall in fence_walls():
		barriers.append(wall.grow(.35) if driving else wall)
	for i in range(steps):
		for axis in 2:
			var candidate := _walk_axis(position,axis,step[axis],barriers)
			if land(candidate,not driving):
				position = candidate
	if shovel.occupied:
		shovel.at = position
		shovel.travel_power(self,position.distance_to(old_position))
		if position.is_equal_approx(old_position):
			shovel.speed = 0.
	elif driving:
		car_position = position
		if position.is_equal_approx(old_position):
			bike_speed = 0.

# First contact is immediate. Remaining batches run at the ordinary tool cadence,
# regardless of whether the joystick is still held.
func walk_and_collect(direction: Vector2,dt: float) -> void:
	if not direction.is_finite() or not is_finite(dt) or dt <= 0.0:
		return
	if jump_left>0.:
		return
	walk(direction,dt)
	if shovel.occupied:
		shovel.scoop(self)
	if driving and not on_bike():
		reset_work()
		return
	if recover_barge_spares():
		return
	var index := nearest_site()
	if index < 0:
		reset_work()
		return
	if focus_site != index:
		focus_site = index
		work_elapsed = work_duration(index)
	work(index,dt,tool+1)

func has_cache(i: int) -> bool:
	return i>=0 and i<COAST.CACHES.size() and bool(salvage & (1 << i))

func nearby_cache() -> int:
	if phase!="day" or indoors or driving or energy<=0:
		return -1
	var closest := 1.65
	var chosen := -1
	for i in COAST.CACHES.size():
		var entry: Array = COAST.CACHES[i]
		var distance := position.distance_to(entry[0])
		var id := Siding.CACHES.find(i)
		if id>=0 and not station_open(id):
			continue
		if distance>closest or entry[1]>zone or has_cache(i):
			continue
		if i==Wrecks.STORE_CACHE and blocked(Wrecks.STORE):
			continue
		if tool<COAST.CACHE_TOOL[i] or (i in [8,11] and not ridge_open):
			continue
		if i==9 or i>=COAST.MarineCache.GOVERNOR:
			if not on_island() or Arch.island_at(position)!=Arch.island_at(entry[0]):
				continue
		elif i>=COAST.FIRST_JUMP_CACHE:
			if jump_left>0. or not (COAST.CORRAL if i==COAST.FIRST_JUMP_CACHE else COAST.JUMP_PLATFORM).has_point(position):
				continue
		chosen = i
		closest = distance
	return chosen

func recover() -> int:
	var i := nearby_cache()
	if i<0:
		return -1
	# The discovery bit is the upgrade. No item to overflow the bag and
	# no secondary payout to repeat on legacy saves.
	salvage |= 1 << i
	_emit("cache_opened",0,i)
	return i

func crew_parts() -> int:
	var count := 0
	for i in range(4):
		if salvage & (1 << i):
			count += 1
	return count

func can_take_crane_return() -> bool:
	return crane and zone==3 and phase=="day" and energy>0 and near(COAST.CRANE) and kg()==0

func at_barge_moor() -> bool:
	return crane and barge_state==0 and intro_step==Intro.DONE and zone==3 and tool==3 and phase=="day" and energy>0 and position.distance_squared_to(COAST.BARGE_MOOR)<=.78*.78

func can_moor_barge() -> bool:
	return at_barge_moor() and cash>=BARGE_REPAIR_COST

func moor_barge() -> bool:
	if not can_moor_barge():
		return false
	cash -= BARGE_REPAIR_COST
	barge_state = 1
	reset_work()
	_emit("barge_moored")
	return true

func near_barge_spares() -> bool:
	return barge_state==1 and phase=="day" and position.distance_squared_to(COAST.BARGE_LOCKER)<=.64*.64

func recover_barge_spares() -> bool:
	if not near_barge_spares() or energy<=0 or capacity()-kg()<COAST.BARGE_SPARES_KG:
		return false
	bag[8] += 1
	bag[9] += 1
	barge_state = 2
	reset_work()
	_emit("barge_recovered",COAST.BARGE_SPARES_KG)
	return true

func take_crane_return() -> bool:
	if not can_take_crane_return():
		return false
	position = COAST.CRANE_RETURN
	reset_work()
	return true

func _crane_intake(radius := STEP_INTAKE_RADIUS) -> bool:
	return position.distance_squared_to(COAST.CRANE)<=radius*radius

func _port_at(radius: float) -> int:
	var radius_sq := radius*radius
	var intake_offset := (position-SCALE).abs()
	if intake_offset.x<=INTAKE_HALF.x and intake_offset.y<=INTAKE_HALF.y:
		return Port.MAIN
	if crane and not crane_repair_hold and _crane_intake(radius):
		return Port.CRANE
	return Port.NONE

func start_crane() -> bool:
	if crane or zone != 3 or energy <= 0 or phase != "day" or tool < 3 or not near(COAST.CRANE) or driving or indoors or crew_parts()!=4:
		return false
	crane = true
	# Repairing the crane underfoot is not an instruction to sell this sack.
	crane_repair_hold = kg()>0 and _crane_intake()
	_emit("crane")
	return true

func tick(dt: float) -> void:
	if not is_finite(dt) or dt <= 0:
		return
	_advance_jump(dt)
	elapsed += dt
	update_visor(dt)
	if phase == "day":
		arc_cooldown = maxf(0.,arc_cooldown-dt)
		if not indoors and not driving and not station_open(Siding.GRID) and Siding.FAULT.has_point(position) and arc_cooldown<=0. and energy>1:
			energy = maxi(1,energy-3)
			arc_cooldown = 2.5
			_emit("arc_fault")
		advance_work(dt)
		if merchant_state() in ["approaching","mooring"]:
			visit_time = minf(3.,visit_time+dt)
		collect_night_loot()
	if phase == "day" and cash_claim > 0:
		settle_cash_claim()
	if phase == "day" and not driving and not indoors and energy > 0 and kg() == 0 and mass_pending == 0 and best_site() < 0:
		stock[0] = 3
	if phase == "day" and workers > 0:
		_worker_tick(minf(dt,.25))
		if workers==2 and (collectors[1].area>=0 or second_focus!=WORKER_SUPPORT or worker_has_freight(true)):
			_worker_tick(minf(dt,.25),true)
	var press_was_busy := mass_pending>0
	_tick_press(dt)
	if phase=="day":
		shovel.tick(self,dt)
	if phase=="day":
		freight.tick(self,dt,press_was_busy and mass_pending==0)
	if phase == "day" and intro_step==Intro.DONE:
		day_clock = minf(DAY_LIMIT,day_clock+dt)
		if day_clock>=DAY_LIMIT:
			_open_night(not at_bed())
			return
	if phase == "night":
		if blackout_left>0.:
			blackout_left = maxf(0.,blackout_left-dt)
			return
		var previous_clock := night_clock
		night_clock = minf(Raids.LIMIT,night_clock+dt)
		if watch.advance(self,night_clock,previous_clock):
			cash -= watch.lost
			_credit(watch.retire_posts())
			for reward: Dictionary in watch.boss_rewards:
				var item := reward.duplicate()
				item.x = clampf(item.x,-12.8,12.8)
				item.z = clampf(item.z,4.2,11.8)
				night_loot.append(item)
			if not watch.boss_rewards.is_empty():
				night_loot_revision += 1
			last_shift = {"shift":day,"kg":day_mass,"stolen":watch.lost,"repelled":watch.stopped,"gaps":watch.gaps(),"crossed":watch.entered}
			if watch.blocked_cash>0:
				last_shift.protected = watch.blocked_cash
			phase = "day"
			day += 1
			visit_time = 0.
			night_clock = 0.
			day_clock = 0.
			passive_watch = false
			blackout_left = 0.
			day_mass = 0
			energy = max_energy()
			_restock_at_dawn()
			_emit("dawn",watch.lost)

func _tick_press(dt: float) -> void:
	if mass_pending > 0:
		process_left = maxf(0.0,process_left-dt)
		if process_left <= .0001:
			var earned := money_pending
			mass_total += mass_pending
			day_mass += mass_pending
			var credited := _credit(earned)
			var origin := batch_port
			mass_pending = 0
			money_pending = 0
			batch_port = Port.NONE
			freight.active_origin = -1
			if intro_step < Intro.BOOTS:
				intro_step = Intro.BOOTS
			if origin==Port.MAIN and credited>0:
				central_awake = true
			_emit("sold",credited,origin)

func can_assign_worker(part: int, second := false) -> bool:
	if collectors[int(second)].area>=0 or worker_cargo[int(second)]>=0 or part not in [-1,1,2]:
		return false
	if workers<(2 if second else 1) or phase!="day" or energy<=0 or not near(SHOP):
		return false
	if part not in (SECOND_FOCUS if second else WORKER_FOCUS):
		return false
	if part!=WORKER_SUPPORT and part==(worker_focus if second else second_focus):
		return false
	return part!=WORKER_ORDER or workshop_order_open()

func set_worker_focus(part: int, second := false) -> bool:
	if not can_assign_worker(part,second) or part==(second_focus if second else worker_focus):
		return false
	if second:
		var old_interval := worker_interval()
		second_focus = part
		if not worker_has_freight(true):
			second_clock = 0.0
		worker_clock *= worker_interval()/old_interval
	else:
		worker_focus = part
		if not worker_has_freight():
			worker_clock = 0.0
	return true

func can_dispatch_worker() -> bool:
	return zone==3 and tool==3 and projects["dispatch"] and workers>0 and phase=="day" and energy>0 and near(SHOP)

func worker_has_freight(second := false) -> bool:
	return worker_freight>=0 and worker_freight_second==second

func request_worker_freight(part: int, second := false) -> bool:
	if collectors[int(second)].area>=0 or worker_cargo[int(second)]>=0 or not can_dispatch_worker() or (second and workers!=2) or worker_freight>=0 or not freight_problem(part).is_empty():
		return false
	var old_interval := worker_interval()
	worker_freight_site = freight_source(part)
	worker_freight = part
	worker_freight_second = second
	if second:
		second_clock = 0.0
		worker_clock *= worker_interval()/old_interval
	else:
		worker_clock = 0.0
	return true

func cancel_worker_freight() -> bool:
	if not can_dispatch_worker() or worker_freight<0 or worker_cargo[int(worker_freight_second)]>=0:
		return false
	_clear_worker_freight()
	return true

func _clear_worker_freight() -> void:
	var second := worker_freight_second
	var old_interval := worker_interval()
	worker_freight = -1
	worker_freight_site = -1
	worker_freight_second = false
	if second:
		second_clock = 0.0
		worker_clock *= worker_interval()/old_interval
	else:
		worker_clock = 0.0

func freight_source(part: int) -> int:
	# A live route never changes its target; cancelling and reordering is explicit.
	if part==worker_freight and worker_freight_site>=0:
		return worker_freight_site
	var primary: int = FREIGHT_SITE.get(part,-1)
	var alternate: int = FREIGHT_ALT_SITE.get(part,-1)
	if primary>=0 and stock[primary]<=0 and alternate>=0 and stock[alternate]>0:
		return alternate
	return primary

func freight_source_name(part: int) -> String:
	var source := freight_source(part)
	if source<0:
		return ""
	return "%s · %s" % [AREAS[sites[source].zone],"Este" if sites[source].at.x>0 else "Oeste"]

func _freight_has_room(part: int) -> bool:
	return part>=0 and part<PARTS.size()

func freight_waits_for_space(second := false) -> bool:
	if not worker_has_freight(second):
		return false
	var source := freight_source(worker_freight)
	return source>=0 and stock[source]>0 and not _freight_has_room(worker_freight)

func freight_problem(part: int) -> String:
	var i := freight_source(part)
	if i<0 or stock[i]<=0:
		return "Pila agotada"
	if not _freight_has_room(part):
		return "Sin espacio de carga"
	return ""

func _freight_site(part: int) -> int:
	return freight_source(part) if freight_problem(part).is_empty() else -1

static var _starter_paving: Array[PackedVector2Array] = [
	PackedVector2Array(YARD_FORECOURT),
]

static func starter_paving_contains(at: Vector2) -> bool:
	for precinct in _starter_paving:
		if Geometry2D.is_point_in_polygon(at,precinct):
			return true
	return false

static func freight_route(source: int) -> PackedVector2Array:
	var site: Array = SITE_DATA[source]
	var pile := Vector2(site[1],site[2])
	return PackedVector2Array([SCALE,Vector2(SCALE.x,5.91),Vector2(-1.80,5.91),Vector2(-.15,5.93),Vector2(-.15,4.2),Vector2(-.15,pile.y),pile.move_toward(Vector2(-.15,pile.y),.72)])

static func freight_duration(source: int) -> float:
	# Keep the original route budget for scheduling/saved clocks; the display
	# route follows the rebuilt loading turn without rebalancing dispatch.
	var site: Array = SITE_DATA[source]
	var pile := Vector2(site[1],site[2])
	var approach := Vector2(-.15,pile.y)
	var distance := LEGACY_SCALE.distance_to(Vector2(-.15,4.2)) + absf(pile.y-4.2) + minf(.72,pile.distance_to(approach))
	return maxf(14.0,2.0*distance/3.0)

func worker_zone(second := false) -> int:
	var order := collectors[int(second)]
	return order.next_area if order.next_area>=0 else order.area

func worker_filter(second := false) -> int:
	var order := collectors[int(second)]
	return order.next_filter if order.next_area>=0 else order.filter

func can_order_worker(area: int,part: int,second := false) -> bool:
	var slot := int(second)
	if slot>=workers or phase!="day" or indoors or driving or area<0 or area>zone or part< -1 or part>=PARTS.size():
		return false
	if worker_cargo[slot]>=0 or worker_has_freight(second):
		return false
	return part<0 or sites.any(func(site): return site.zone==area and site.part==part)

func order_worker(area: int,part: int,second := false) -> bool:
	if not can_order_worker(area,part,second):
		return false
	var slot := int(second)
	var order := collectors[slot]
	if worker_zone(second)==area and worker_filter(second)==part:
		return false
	if order.count>0:
		order.next_area = -1 if order.area==area and order.filter==part else area
		order.next_filter = -1 if order.next_area<0 else part
		_emit("collector_order")
		return true
	order.area = area
	order.filter = part
	order.reset_trip()
	order.retry = 0.
	worker_paths[slot] = PackedVector2Array()
	route_keys[slot] = ""
	if second:
		second_focus = WORKER_SUPPORT
		second_clock = 0.
	else:
		worker_focus = -1
		worker_clock = 0.
	_emit("collector_order")
	return true

func worker_order_status(second := false) -> String:
	var order := collectors[int(second)]
	if worker_has_freight(second):
		return "Termina el encargo actual"
	return order.status(self)

func worker_upgrade_level(id: String,second := false) -> int:
	return collectors[int(second)].levels.get(id,0)

func worker_upgrade_recipe(id: String,second := false) -> Dictionary:
	return collectors[int(second)].recipe(id)

func can_upgrade_worker(id: String,second := false) -> bool:
	if workers<=int(second) or phase!="day" or indoors or driving:
		return false
	if civic.enabled and (not civic.has("robotics") or not near(Civic.ROBOTICS)) or not civic.enabled and not near(SHOP):
		return false
	var recipe := worker_upgrade_recipe(id,second)
	return not recipe.is_empty() and recipe.keys().all(func(part): return parts_available(part)>=recipe[part])

func upgrade_worker(id: String,second := false) -> bool:
	if not can_upgrade_worker(id,second):
		return false
	var recipe := worker_upgrade_recipe(id,second)
	for part: int in recipe:
		var stored_parts := mini(warehouse[part],recipe[part])
		warehouse[part] -= stored_parts
		bag[part] -= recipe[part]-stored_parts
	collectors[int(second)].levels[id] += 1
	_emit("upgrade")
	return true

func worker_load_count(second := false) -> int:
	var order := collectors[int(second)]
	return order.count if order.area>=0 else int(worker_cargo[int(second)]>=0)

func worker_is_charging(second := false) -> bool:
	return collectors[int(second)].charging>0.

func worker_returning(second := false) -> bool:
	var order := collectors[int(second)]
	return order.leg==CollectorOrder.Leg.BACK if order.area>=0 else worker_cargo[int(second)]>=0

func worker_progress(second := false) -> float:
	var order := collectors[int(second)]
	return order.visual_progress() if order.area>=0 else clampf((second_clock if second else worker_clock)/worker_interval(second),0.,1.)

func worker_depot(second := false) -> Vector2:
	var order := collectors[int(second)]
	return order.depot(self) if order.area>=0 else SCALE+Vector2(.58,.55)*int(second)

func worker_interval(second := false) -> float:
	if worker_has_freight(second):
		return freight_duration(freight_source(worker_freight))
	return 8.5 if not second and workers==2 and collectors[1].area<0 and second_focus==WORKER_SUPPORT and not worker_has_freight(true) else 14.0

func worker_site(second := false) -> int:
	if phase!="day" or workers<(2 if second else 1):
		return -1
	if collectors[int(second)].area>=0:
		return collectors[int(second)].job
	if worker_cargo[int(second)]>=0:
		return worker_cargo[int(second)]
	if worker_has_freight(second):
		return _freight_site(worker_freight)
	if second and second_focus==WORKER_SUPPORT:
		return -1
	var focus := second_focus if second else worker_focus
	var room := 999
	var needed: Dictionary = {}
	if focus==WORKER_ORDER:
		if not workshop_order_open():
			return -1
		needed = workshop_order_missing()
	for i in range(6):
		var part: int = sites[i].part
		var requested := focus==-1 or part==focus
		if focus==WORKER_KIT:
			requested = part in [1,2] and warehouse[part]==0
		elif focus==WORKER_ORDER:
			requested = needed.has(part)
		if part<3 and requested and stock[i]>0 and int(PARTS[part][1])<=room:
			return i
	return -1

func _worker_tick(dt: float, second := false) -> void:
	var slot := int(second)
	if collectors[slot].area>=0:
		collectors[slot].tick(self,slot,dt)
		return
	var interval := worker_interval(second)
	var job := worker_site(second)
	var clock := second_clock if second else worker_clock
	if job<0:
		clock = 0.
		worker_paths[slot] = PackedVector2Array()
		route_keys[slot] = ""
	else:
		var key := str([job,zone,cleared,car_position.snapped(Vector2.ONE),shovel.at.snapped(Vector2.ONE),solids.size()])
		if route_keys[slot]!=key:
			var route = load("res://scripts/route.gd").new()
			route.plan(self,sites[job].at,SCALE)
			route_keys[slot] = key
			worker_paths[slot] = route.path
		var path: PackedVector2Array = worker_paths[slot]
		if path.is_empty() or path[-1].distance_to(sites[job].at)>1.35:
			return
		clock = minf(interval,clock+dt)
		if clock>=interval*.5 and worker_cargo[slot]<0:
			stock[job] -= 1
			worker_cargo[slot] = job
		if clock>=interval and worker_cargo[slot]>=0:
			var part: int = sites[worker_cargo[slot]].part
			worker_cargo[slot] = -1
			var revenue := _credit(int(PARTS[part][2]))
			mass_total += int(PARTS[part][1])
			day_mass += int(PARTS[part][1])
			clock = 0.0
			if worker_has_freight(second):
				_clear_worker_freight()
			_emit("worker_sale",revenue,part)
	if second:
		second_clock = clock
	else:
		worker_clock = clock

func _can_scan_pickups() -> bool:
	return (not driving or on_bike()) and phase == "day" and energy > 0

func _eligible_pickup_mass(index: int) -> int:
	if stock[index] <= 0:
		return 0
	var d: Dictionary = sites[index]
	var item: Array = PARTS[d["part"]]
	return int(item[1]) if d["zone"] <= zone and item[3] <= tool else 0

func can_work(index: int, reach_check := true) -> bool:
	if not _can_scan_pickups() or index < 0 or index >= sites.size():
		return false
	var mass := _eligible_pickup_mass(index)
	return mass > 0 and mass+kg() <= capacity() and (not reach_check or position.distance_to(piece_at(index))<=maxf(REACH,pickup_radius()))

func prybar_blocked_site() -> int:
	# A nearby pile needs the first tool, not more energy or carrying room.
	if phase!="day" or energy<=0 or intro_step!=Intro.DONE or zone!=0 or tool!=0:
		return -1
	var closest := TOOL_REACH[1]*TOOL_REACH[1]
	var room := capacity()-kg()
	var found := -1
	for i in range(sites.size()):
		var spot: Dictionary = sites[i]
		var item: Array = PARTS[spot.part]
		if spot.zone!=0 or stock[i]<=0 or int(item[3])!=1 or int(item[1])>room:
			continue
		var distance := position.distance_squared_to(piece_at(i))
		if distance<closest:
			closest=distance
			found=i
	return found

func nearest_site() -> int:
	if not _can_scan_pickups():
		return -1
	var room := -1
	var found := -1
	var distance: float = pickup_radius()
	for i in range(sites.size()):
		var mass := _eligible_pickup_mass(i)
		if mass == 0:
			continue
		if room < 0:
			room = capacity()-kg()
			if room <= 0:
				return -1
		if mass > room:
			continue
		var candidate: float = position.distance_to(piece_at(i))
		if candidate <= distance:
			distance = candidate
			found = i
	return found

func best_site(kind := -1) -> int:
	if not _can_scan_pickups():
		return -1
	var room := -1
	var found := -1
	var score := 0.0
	for i in range(sites.size()):
		var mass := _eligible_pickup_mass(i)
		if mass == 0:
			continue
		if room < 0:
			room = capacity()-kg()
			if room <= 0:
				return -1
		if mass > room:
			continue
		if kind != -1 and sites[i]["part"] != kind:
			continue
		var part: Array = PARTS[sites[i]["part"]]
		var efficiency: float = (float(part[2])/part[1]) / (1.0+.045*position.distance_to(sites[i]["at"]))
		if kind >= 0:
			efficiency = 1.0/(1.0+position.distance_to(sites[i]["at"]))
		if efficiency > score:
			score = efficiency
			found = i
	return found

func work(index: int, dt: float, batch := 1) -> bool:
	if not can_work(index) or not is_finite(dt) or dt <= 0.0:
		reset_work()
		return false
	if focus_site != index:
		focus_site = index
		work_elapsed = 0
	work_elapsed += minf(.25,dt)
	if work_elapsed+.0001 < work_duration(index):
		return false
	var kind: int = sites[index]["part"]
	var unit: int = PARTS[kind][1]
	@warning_ignore("integer_division")
	var count := mini(batch,mini(stock[index],(capacity()-kg())/unit))
	var cost := Energy.cost(kind,efficiency)
	count = mini(count,ceili(float(energy)/maxi(1,cost)))
	pickup_points.clear()
	if not field.points.is_empty():
		field.sync(index,stock[index])
		for n in count:
			var slot := field.closest(index,position)
			if slot<0:
				break
			var point := field.points[index][slot]
			if n>0 and position.distance_to(point)>pickup_radius():
				break
			pickup_points.append(point)
			field.masks[index] &= ~(1<<slot)
		count = pickup_points.size()
	bag[kind] += count
	energy = maxi(0,energy-count*cost)
	stock[index] -= count
	work_elapsed = 0
	pickup_origin = sites[index]["at"] if pickup_points.is_empty() else pickup_points[0]
	if intro_step == Intro.PICK:
		intro_step = Intro.SELL
	_emit("picked",unit*count,kind)
	return true

func work_duration(i: int) -> float:
	var kind: int = sites[i]["part"]
	return Energy.seconds(float(PARTS[kind][4]),tool,energy,efficiency,kind)*(.90 if has_cache(2) else 1.)

func reset_work() -> void:
	focus_site = -1
	work_elapsed = 0

func near_freight() -> int:
	if phase!="day" or indoors or (driving and not shovel.occupied):
		return -1
	var reach := 2.45 if shovel.occupied else REACH
	for i in Freight.STATIONS.size():
		if (i==3 and not ridge_open) or (i<3 and zone<=i):
			continue
		if position.distance_to(Freight.STATIONS[i])<=reach:
			return i
	return -1

func begin_freight_repair(index: int) -> bool:
	if index<0 or near_freight()!=index or driving or intro_step!=Intro.DONE or freight.repaired(index) or freight.building>=0 or cash<Freight.COSTS[index]:
		return false
	cash -= Freight.COSTS[index]
	freight.start_repair(index)
	_emit("freight_started",index)
	return true

func freight_load() -> int:
	return _mass(shovel.cargo) if shovel.occupied else kg()

func dispatch_freight(index: int) -> bool:
	if index<0 or near_freight()!=index or not freight.repaired(index) or freight.station_busy(index) or (shovel.occupied and shovel.dump_left>0.):
		return false
	var items: Array = shovel.cargo if shovel.occupied else bag
	var mass := _mass(items)
	if mass<=0:
		return false
	freight.dispatch(index,mass,_sale_amount(Port.MAIN,_value(items)))
	items.fill(0)
	_emit("freight_sent",mass,index)
	return true

func buy_press_upgrade() -> bool:
	return buy("press_intake")

func _accepts_feed(port: int) -> bool:
	return freight.waiting.is_empty() and (mass_pending==0 or (port==Port.MAIN and freight.press_upgraded))

func _feed_sack(port: int) -> int:
	if not _accepts_feed(port):
		return 0
	var mass := kg()
	var total := _sale_amount(port)
	if mass_pending==0:
		return _begin_feed(port,mass,total)
	freight.waiting = {"mass":mass,"value":total}
	bag.fill(0)
	# Charge once on handoff, never when the queue later feeds the press.
	dynamo.recover(self,mass)
	_emit("freight_waiting",mass)
	return mass

func unload_if_ready() -> int:
	# Leave room beside the machine to open maintenance without selling repair stock.
	if crane_repair_hold and not _crane_intake():
		crane_repair_hold = false
	return feed(STEP_INTAKE_RADIUS)

func feed(radius := REACH) -> int:
	var port := _port_at(radius)
	if driving or phase != "day" or indoors or port == Port.NONE or kg()==0:
		return 0
	return _feed_sack(port)

# A direct touch on the machine can sell from the indicated interaction range.
# Walking onto the intake retains the original narrower automatic trigger.
func feed_touched(port: int) -> int:
	if driving or phase!="day" or indoors or kg()==0:
		return 0
	if port==Port.MAIN and near(SCALE) and not at_service():
		return _feed_sack(port)
	return 0

func service_surplus_quote() -> Dictionary:
	if intro_step!=Intro.DONE or zone<1 or phase!="day" or energy<=0 or not at_service() or mass_pending>0 or bag[1]<1 or bag[2]<1:
		return {}
	var mass := kg()-int(PARTS[1][1])-int(PARTS[2][1])
	if mass<=0:
		return {}
	var value := _value(bag)-int(PARTS[1][2])-int(PARTS[2][2])
	return {"kg":mass,"total":_sale_amount(Port.MAIN,value)}

func feed_service_surplus() -> int:
	var quote := service_surplus_quote()
	if quote.is_empty():
		return 0
	return _begin_feed(Port.MAIN,int(quote.kg),int(quote.total),true)

func _begin_feed(port: int,mass: int,value: int,keep_kit := false,from_bag := true) -> int:
	if mass<=0:
		return 0
	freight.active_origin = -1
	mass_pending = mass
	batch_port = port
	money_pending = value
	process_left = _batch_duration(mass)
	if from_bag:
		bag.fill(0)
	if keep_kit:
		bag[1] = 1
		bag[2] = 1
	dynamo.recover(self,mass if from_bag else 0,port==Port.MAIN)
	_emit("fed",mass,port)
	return mass

func nearby_sale_quote() -> Dictionary:
	if driving or phase!="day" or indoors or kg()==0:
		return {}
	var port := Port.NONE
	var radius_sq := 2.10*2.10
	if position.distance_squared_to(SCALE)<=radius_sq:
		port = Port.MAIN
	elif crane and position.distance_squared_to(COAST.CRANE)<=radius_sq:
		port = Port.CRANE
	if port==Port.NONE or not _accepts_feed(port):
		return {}
	return {"port":port,"kg":kg(),"total":_sale_amount(port)}

func boots_funded_by_sale() -> bool:
	if intro_step!=Intro.BOOTS or cash>=INTRO_GOAL:
		return false
	var sale := money_pending if mass_pending>0 else _sale_amount(Port.MAIN)
	return cash+sale>=INTRO_GOAL

func _sale_amount(port: int,base := -1) -> int:
	if base<0:
		base = _value(bag)
	var amount: int = (base*(100+6*belt+(25 if port == Port.CRANE else 0)+(Projects.SORTER_SALE_BONUS if projects["sorter"] else 0)))/100
	# Starter commission is included in the invoice; it ends at the boots target.
	if intro_step < Intro.DONE and cash < INTRO_GOAL:
		var premium := 190 if intro_step < Intro.BOOTS else amount*2
		amount += mini(premium,maxi(0,INTRO_GOAL-cash-amount))
	return amount

func at_bed() -> bool:
	if driving or in_pump or in_siding:
		return false
	return Cabin.beside_cot(room_position) if indoors else position.distance_squared_to(REST) <= .74*.74

func rest_if_ready(dt: float) -> bool:
	if not can_close() or not at_bed():
		rest_seconds = 0
		return false
	rest_seconds += minf(.25,maxf(0,dt))
	if rest_seconds < .34:
		return false
	return close_shift()

func close_shift(voluntary := false) -> bool:
	if not can_close(voluntary) or not at_bed() or (voluntary and not indoors):
		return false
	_open_night(false)
	return true

func _open_night(missed_bed: bool) -> void:
	rest_seconds = 0
	passive_watch = missed_bed
	blackout_left = BLACKOUT_SECONDS if missed_bed and not reduced else 0.
	if in_siding:
		leave_siding()
	elif in_pump:
		leave_pump()
	elif indoors and not missed_bed:
		leave_cabin()
	phase = "night"
	night_clock = 0.
	watch.begin(self)
	if missed_bed:
		energy = 0
		watch.told = true
	damaged = 0
	if jump_left>0.:
		jump_left = 0.
		_settle_dusk_jump()
	bike_speed = 0.
	steering = 0.
	reset_work()
	_emit("closed",day)

func _take_repair_piece(i: int) -> void:
	if warehouse[i]>0:
		warehouse[i] -= 1
	else:
		bag[i] -= 1

func repair(_mode := "quick") -> bool:
	return false

func price(command: String) -> int:
	match command:
		"press_intake": return 0 if not freight.press_upgraded else -1
		"tool": return COST_TOOL[tool+1] if tool < 3 else -1
		"magnet": return COST_TOOL[magnet_level+1] if magnet_level < 3 else -1
		"pack": return COST_PACK[pack+1] if pack < 3 else -1
		"boots": return COST_BOOTS[boots+1] if boots < 3 else -1
		"maul": return [125,440,1200][maul] if maul<3 else -1
		"jump_boots": return [190,620,1350][jump_boots] if jump_boots<3 else -1
		"belt": return COST_BELT[belt+1] if belt < 2 else -1
		"grip": return 0 if not bike_grip else -1
		"hold": return COST_VEHICLE_UPGRADE if not boat.upgraded else -1
		"grab": return COST_VEHICLE_UPGRADE if not digger.upgraded else -1
		"bucket": return COST_VEHICLE_UPGRADE if not shovel.upgraded else -1
		"zone": return COST_ZONE[zone+1] if not ridge_open else -1
		"efficiency": return COST_EFFICIENCY[efficiency+1] if efficiency < 2 else -1
		"battery": return COST_BATTERY[battery_tier+1] if battery_tier<3 else -1
		"fence": return COST_FENCE[watch.fence_tier+1] if watch.fence_tier<2 else -1
		"dog": return -1 if dog else 280
		"worker": return COST_WORKER[workers+1] if workers < 2 else -1
		"vending": return -1 if vending else VENDING_COST
		_: return -1

func parts_recipe(command: String) -> Dictionary:
	if (command=="battery" and battery_tier>0) or (command=="grip" and bike_grip) or (command=="press_intake" and freight.press_upgraded):
		return {}
	return PART_UPGRADES.get(command,{})

func parts_available(part: int) -> int:
	return bag[part]+warehouse[part] if part>=0 and part<bag.size() else 0

func requirement(command: String) -> String:
	if intro_step < Intro.DONE and command != "boots":
		return "Primero, las botas"
	if intro_step < Intro.BOOTS:
		return "Haz tu primera venta"
	if command=="jump_boots" and boots==0:
		return "Necesitas unas botas"
	var p := price(command)
	if p < 0:
		return "Completado"
	if command=="press_intake" and zone<1:
		return "Abre primero el Vertedero"
	if command=="grip" and (not has_cache(10) or not car_repaired):
		return "Necesitas el plano y la moto reparada"
	if command=="hold" and (not has_cache(9) or not boat.repaired):
		return "Necesitas el plano y el barco reparado"
	if command=="grab" and (not has_cache(11) or not digger.repaired):
		return "Necesitas el plano y la excavadora reparada"
	if command=="bucket" and (not has_cache(8) or not shovel.repaired):
		return "Necesitas el plano y la pala reparada"
	if command == "vending" and (zone < 1 or day < 3):
		return "Taller abierto · Turno 3"
	if command == "magnet" and magnet_level > zone:
		return "Abre primero " + AREAS[magnet_level]
	if command == "tool" and tool > zone:
		return "Abre primero " + AREAS[tool]
	if command == "zone":
		if zone==0 and arms_port_day==0:
			return "Repara primero el puerto"
		if zone==3 and tool<3:
			return "Necesitas "+TOOLS[3]
		if zone<3 and tool < zone+1:
			return "Necesitas " + TOOLS[zone+1]
		if zone == 0 and mass_total < 20:
			return "Procesa %d kg más" % (20-mass_total)
		if zone == 1 and mass_total < 100:
			return "Taller: 100 kg procesados"
		if zone == 2 and (mass_total < 445 or day < 4):
			return "Muelle: 445 kg y día 4"
	if command in ["dog","fence"] and day<2:
		return "Completa la primera noche"
	if command == "worker":
		if zone < workers+1:
			return "Abre " + AREAS[workers+1]
		if day < 2:
			return "Completa la primera noche"
	var recipe := parts_recipe(command)
	for part: int in recipe:
		if parts_available(part)<recipe[part]:
			return "Faltan piezas"
	if cash < p:
		return "Faltan "+money(p-cash)
	return ""

func buy(command: String) -> bool:
	if command=="zone":
		return begin_work() and advance_work(BUILD_SECONDS)
	if phase != "day" or energy <= 0 or not requirement(command).is_empty():
		return false
	if not near(SHOP):
		return false
	var recipe := parts_recipe(command)
	if recipe.is_empty():
		cash -= price(command)
	else:
		# requirement() has checked all parts before either inventory is changed.
		for part: int in recipe:
			var required: int = recipe[part]
			var from_storage := mini(warehouse[part],required)
			warehouse[part] -= from_storage
			bag[part] -= required-from_storage
	match command:
		"press_intake": freight.press_upgraded = true
		"bucket": shovel.upgraded = true
		"grip": bike_grip = true
		"hold": boat.upgraded = true
		"grab": digger.upgraded = true
		"maul": maul += 1
		"jump_boots": jump_boots += 1
		"tool": tool += 1
		"magnet": magnet_level += 1
		"pack": pack += 1
		"boots":
			boots += 1
			intro_step = Intro.DONE
		"belt": belt += 1
		"efficiency": efficiency += 1
		"battery":
			var previous_max := max_energy()
			battery_tier += 1
			energy += max_energy()-previous_max
		"fence": watch.upgrade_fence()
		"dog": dog = true
		"worker": workers += 1
		"vending": vending = true
	_emit("upgrade")
	return true

func near_vending() -> bool:
	return vending and position.distance_squared_to(VEND) <= 1.10*1.10

func can_drink() -> bool:
	return phase == "day" and near_vending() and energy < max_energy() and cash >= DRINK_COST

func drink() -> bool:
	if not can_drink():
		return false
	var gain := mini(DRINK_ENERGY,max_energy()-energy)
	cash -= DRINK_COST
	energy += gain
	_emit("drink",gain)
	return true

func install_project(id: String) -> bool:
	if not near(SHOP) or phase != "day" or energy <= 0 or not Projects.install(id,self):
		return false
	_emit("upgrade")
	return true

func order_payout() -> int:
	return int(order()[2])

func _can_use_warehouse() -> bool:
	return (not civic.enabled or civic.has("warehouse")) and phase=="day" and energy>0 and near(SHOP)

func at_dispatch() -> bool:
	return zone==3 and projects["dispatch"] and phase=="day" and energy>0 and near(COAST.DISPATCH)

func near_stockroom() -> bool:
	return phase=="day" and not indoors and not driving and near(STOCKROOM)

func can_move_warehouse_piece(part: int, into_storage: bool) -> bool:
	if not near_stockroom() or (civic.enabled and not civic.has("warehouse")) or part<0 or part>=PARTS.size():
		return false
	var weight: int = PARTS[part][1]
	return (bag[part]>0 and stored()+weight<=storage_capacity()) if into_storage else (warehouse[part]>0 and kg()+weight<=capacity())

func move_warehouse_piece(part: int, into_storage: bool) -> bool:
	if not can_move_warehouse_piece(part,into_storage):
		return false
	var amount := 1 if into_storage else -1
	bag[part] -= amount
	warehouse[part] += amount
	_emit("inventory_moved",1,part)
	return true

func _drop_spot() -> Vector2:
	# Leave the piece where it can be reached: never through a fence, stack or collision.
	var walls := parked_bounds()
	walls.append_array(fence_walls())
	var base := heading if heading.length_squared()>.1 else Vector2.UP
	for turn in [0,1,-1,2,-2,3,-3,4]:
		var aim := base.rotated(turn*PI/4.).normalized()*.88
		var point := position+aim
		if not land(point,false) or not land(position+aim*.5,false):
			continue
		var along_x := _walk_axis(position,0,aim.x,walls)
		var reached := _walk_axis(along_x,1,aim.y,walls)
		if reached.distance_squared_to(point)<.0025:
			return point
	return Vector2.INF

func drop_piece(part: int) -> bool:
	if phase!="day" or indoors or driving or part<0 or part>=PARTS.size() or bag[part]<=0:
		return false
	var point := _drop_spot()
	if not point.is_finite():
		return false
	for drop in ground_drops:
		if drop.part==part and drop.count<DROP_STACK_LIMIT and Vector2(drop.at).distance_squared_to(point)<.25:
			drop.count += 1
			bag[part] -= 1
			_emit("inventory_dropped",1,part)
			return true
	if ground_drops.size()>=DROP_LIMIT:
		return false
	bag[part] -= 1
	ground_drops.append({"part":part,"count":1,"at":point})
	_emit("inventory_dropped",1,part)
	return true

func nearby_drop_indices() -> Array[int]:
	var result: Array[int] = []
	if phase!="day" or indoors or (driving and not on_bike()):
		return result
	for i in ground_drops.size():
		if position.distance_squared_to(ground_drops[i].at)<=REACH*REACH:
			result.append(i)
	return result

func pickup_drop(index: int) -> bool:
	if index not in nearby_drop_indices():
		return false
	var drop := ground_drops[index]
	var part: int = drop.part
	if kg()+int(PARTS[part][1])>capacity():
		return false
	# A loose piece leaves its own stack, not the previous harvest site.
	pickup_points.clear()
	pickup_origin = Loader.drop_point(drop.at,mini(drop.count,Loader.VISIBLE_DROP_PIECES)-1)
	bag[part] += 1
	drop.count -= 1
	if drop.count==0:
		ground_drops.remove_at(index)
	_emit("picked",int(PARTS[part][1]),part)
	return true

func _pack_drops() -> Array:
	var result := []
	for drop in ground_drops:
		result.append([drop.part,drop.count,drop.at.x,drop.at.y])
	return result

func _stash_plan() -> Dictionary:
	var plan := {}
	if not at_dispatch():
		return plan
	var available := kg()
	for i in range(bag.size()):
		@warning_ignore("integer_division")
		var accepted := mini(bag[i],available/int(PARTS[i][1]))
		if accepted:
			plan[i] = accepted
			available -= accepted*int(PARTS[i][1])
	return plan

func dispatch_load_kg() -> int:
	if not at_dispatch():
		return 0
	var plan := _stash_plan()
	var mass := 0
	for part: int in plan:
		mass += int(PARTS[part][1])*int(plan[part])
	return mass

func stash_all() -> int:
	var plan := _stash_plan()
	var moved := 0
	for part: int in plan:
		var accepted: int = plan[part]
		bag[part] -= accepted
		_credit(int(PARTS[part][2])*accepted)
		mass_total += int(PARTS[part][1])*accepted
		day_mass += int(PARTS[part][1])*accepted
		moved += accepted
	if moved:
		_emit("stored",moved)
	return moved

func can_keep_review_kit() -> bool:
	return service_jig or (workers>0 and worker_focus==WORKER_KIT) or (workers==2 and second_focus==WORKER_KIT)

func _withdraw_plan(keep_review_kit: bool) -> Dictionary:
	var plan := {}
	if stored()==0 or not _can_use_warehouse() or (keep_review_kit and not can_keep_review_kit()):
		return plan
	var available := capacity()-kg()
	for part in range(warehouse.size()-1,-1,-1):
		var reserved := 1 if keep_review_kit and part in [1,2] else 0
		var mass := int(PARTS[part][1])
		@warning_ignore("integer_division")
		var accepted := mini(maxi(0,warehouse[part]-reserved),available/mass)
		if accepted:
			plan[part] = accepted
			available -= accepted*mass
	return plan

func surplus_load_kg() -> int:
	var plan := _withdraw_plan(true)
	var mass := 0
	for part: int in plan:
		mass += int(PARTS[part][1])*int(plan[part])
	return mass

func withdraw_surplus() -> int:
	return withdraw(true)

func withdraw(keep_review_kit := false) -> int:
	var plan := _withdraw_plan(keep_review_kit)
	var moved := 0
	for part: int in plan:
		var accepted: int = plan[part]
		warehouse[part] -= accepted
		bag[part] += accepted
		moved += accepted
	if moved:
		_emit("withdrawn",moved)
	return moved

func workshop_order_open() -> bool:
	return boots>0 and intro_step==Intro.DONE and not workshop_order_done

func workshop_kit_reserved() -> bool:
	return workers==2 and ((worker_focus==WORKER_KIT and second_focus==WORKER_ORDER) or (worker_focus==WORKER_ORDER and second_focus==WORKER_KIT))

func workshop_order_stock(part: int) -> int:
	var reserve: int = 1 if workshop_kit_reserved() and part in [1,2] else 0
	return bag[part]+maxi(0,warehouse[part]-reserve)

func workshop_order_missing() -> Dictionary:
	var missing := {}
	for part in WORKSHOP_ORDER:
		var deficit: int = WORKSHOP_ORDER[part]-workshop_order_stock(part)
		if deficit>0:
			missing[part] = deficit
	return missing

func can_deliver_workshop_order() -> bool:
	return workshop_order_open() and _can_use_warehouse() and workshop_order_missing().is_empty()

func deliver_workshop_order() -> bool:
	if not can_deliver_workshop_order():
		return false
	for part: int in WORKSHOP_ORDER:
		var needed: int = WORKSHOP_ORDER[part]
		var reserve := 1 if workshop_kit_reserved() else 0
		var stored_parts := mini(needed,maxi(0,warehouse[part]-reserve))
		warehouse[part] -= stored_parts
		bag[part] -= needed-stored_parts
	workshop_order_done = true
	_emit("order",_credit(WORKSHOP_REWARD))
	return true

func can_fit_service_jig() -> bool:
	return false

func _obsolete_service_jig() -> bool:
	if not workshop_order_done or service_jig or not _can_use_warehouse() or cash<JIG_PRICE:
		return false
	for part: int in JIG_PARTS:
		if warehouse[part]+bag[part]<JIG_PARTS[part]:
			return false
	return true

func fit_service_jig() -> bool:
	if not can_fit_service_jig():
		return false
	for part: int in JIG_PARTS:
		var from_storage := mini(warehouse[part],JIG_PARTS[part])
		warehouse[part] -= from_storage
		bag[part] -= JIG_PARTS[part]-from_storage
	cash -= JIG_PRICE
	service_jig = true
	_emit("service_jig")
	return true

func order() -> Array:
	return JOBS[zone][orders[zone]%JOBS[zone].size()]
func order_missing() -> Dictionary:
	var missing := {}
	var needs: Dictionary = order()[1]
	for i: int in needs:
		var deficit: int = needs[i]-bag[i]-warehouse[i]
		if deficit > 0:
			missing[i] = deficit
	return missing
func offer_valid() -> bool:
	return MISSIONS_ENABLED and phase == "day" and energy > 0
func order_available() -> bool:
	return offer_valid() and order_missing().is_empty()
func deliver() -> bool:
	if not near(SHOP) or not order_available():
		return false
	var quote := order()
	for i: int in quote[1]:
		var remaining: int = quote[1][i]
		var used := mini(remaining,warehouse[i])
		warehouse[i] -= used
		bag[i] -= remaining - used
	var earned: int = int(quote[2])
	var credited := _credit(earned)
	jobs_done += 1
	orders[zone] += 1
	_emit("order",credited)
	return true

func visitor_available() -> bool:
	return MISSIONS_ENABLED and phase == "day" and energy > 0 and day >= 2 and zone >= 1 and not visitor_done

func visitor_ready() -> bool:
	if not visitor_available():
		return false
	for part: int in VISITOR_NEEDS:
		if bag[part] + warehouse[part] < VISITOR_NEEDS[part]:
			return false
	return true

func complete_visitor() -> bool:
	if not near(VISITOR) or not visitor_ready():
		return false
	for part: int in VISITOR_NEEDS:
		var taken := mini(warehouse[part],int(VISITOR_NEEDS[part]))
		warehouse[part] -= taken
		bag[part] -= int(VISITOR_NEEDS[part])-taken
	var credited := _credit(VISITOR_REWARD)
	visitor_done = true
	_emit("visitor",credited)
	return true

func snapshot() -> Dictionary:
	for i in field.points.size():
		field.sync(i,stock[i])
	return {
		"films_seen":films_seen.duplicate(),
		"island_layout":1,"ridge":ridge_open,
		"construction":construction,"visit_time":visit_time,
		"arms_port_day":arms_port_day,"merchant_intro_seen":merchant_intro_seen,"vibration":vibration,"show_blood":show_blood,"watch_modules":watch_modules.duplicate(),"night_loot":night_loot.duplicate(true),
		"freight":freight.pack(),
		"V03":boat.pack(),"V04":digger.pack(),
		"loader":shovel.pack(),
		"bike_grip":bike_grip,"vehicle_id":"V01","car_repaired":car_repaired,"driving":driving and not shovel.occupied and active_machine()==null,"car_x":car_position.x,"car_z":car_position.y,"car_heading":car_heading,
		"cleared":cleared,"maul":maul,"jump_boots":jump_boots,
		"cabin":[room_position.x,room_position.y] if indoors and not in_pump and not in_siding else [],
		"pump_stage":pump_stage,"installations":{"version":2,"circuits":circuits.duplicate()},
		"field_seed":field.seed_value,"field_masks":field.saved_masks if field.points.is_empty() else Array(field.masks),
		"version":VERSION,"storage_layout":1,"ground_drops":_pack_drops(),"stock":stock.duplicate(),"bag":bag.duplicate(),"warehouse":warehouse.duplicate(),"orders":orders.duplicate(),
		"cash":cash,"cash_claim":cash_claim,"intro_step":intro_step,"central_awake":central_awake,"zone":zone,"tool":tool,"magnet_level":magnet_level,"pack":pack,"boots":boots,"belt":belt,
		"dog":dog,"watch":watch.pack(),"day":day,"phase":phase,"night":night_clock,"day_clock":day_clock,"passive_watch":passive_watch,"blackout_left":blackout_left,"last_shift":last_shift.duplicate(),"integrity":integrity,"wear_kg":wear_kg,"elapsed":elapsed,
		"x":position.x,"z":position.y,"mass_total":mass_total,"day_mass":day_mass,"mass_pending":mass_pending,
		"money_pending":money_pending,"batch_port":batch_port,"process_left":process_left,"jobs_done":jobs_done,"damaged":damaged,"reduced":reduced,"muted":muted,"projects":projects.duplicate(),
		"energy":energy,"battery_tier":battery_tier,"efficiency":efficiency,"vending":vending,"workers":workers,"civic":civic.pack(),"dynamo":dynamo.pack(),
		"collector_orders":[collectors[0].pack(),collectors[1].pack()],
		"worker_cargo":worker_cargo.duplicate(),"worker_clock":worker_clock,"worker_freight":worker_freight,"worker_freight_site":worker_freight_site,"worker_freight_second":worker_freight_second,"worker_focus":worker_focus,"second_focus":second_focus,"second_clock":second_clock,"visitor_done":visitor_done,"service_jig":service_jig,"workshop_order_done":workshop_order_done,"salvage":salvage,"crane":crane,"crane_repair_hold":crane_repair_hold,"barge_state":barge_state,"music_muted":music_muted,"fast_render":fast_render,
	}

func restore(data: Dictionary) -> bool:
	if not _int(data.get("version"),1,VERSION) or data.get("phase") not in ["day","night"]:
		return false
	if not data.has("island_layout") and _int(data.get("zone"),0,3):
		data = data.duplicate(true)
		# Old saves keep inventory, payments, slot masks and all vehicle jobs.
		for id in ["loader","V04"]:
			if not data.get(id) is Dictionary or not _finite(data[id].get("x")) or not _finite(data[id].get("z")):
				continue
			var v: Dictionary = data[id]
			var pos := Vector2(v.x,v.z)
			if id=="loader" and (not v.get("repaired",false) or not Road.open(pos,4 if data.get("ridge",false) else int(data.zone))):
				pos = Loader.HOME
			if id=="V04":
				var slot: int = int(v.get("target",-1))
				pos = Recovery.DEPOSITS[slot]+Vector2.DOWN if slot>=0 and slot<3 else Vector2(12,-47)
			v.x=pos.x
			v.z=pos.y
			if v.get("occupied",false):
				data.x=pos.x
				data.z=pos.y
	var old: bool = data["version"] == 1
	if old:
		data = data.duplicate(true)
		# Extend only exact historical vectors; malformed saves still go to the backup.
		for key in ["stock","bag","warehouse"]:
			var extra: Array = []
			if key == "stock":
				for i in range(SITE_DATA.size(),sites.size()):
					extra.append(sites[i]["limit"])
			else:
				extra.resize(COAST.PARTS.size())
				extra.fill(0)
			var original: Variant = data.get(key)
			if not original is Array or original.size() != (24 if key == "stock" else 11):
				return false
			data[key] = original + extra
	elif not data.has("dynamo") and data.get("stock") is Array and data.stock.size()==76:
		# Exact pre-dynamo vectors only: retain all 76 source IDs and 23 item IDs.
		# Never append to the caller's payload or silently pad a torn save.
		data=data.duplicate(true)
		for key in ["bag","warehouse"]:
			if not data.get(key) is Array or data[key].size()!=23:
				return false
			data[key].append_array([0,0])
		if data.has("loader"):
			if not data.loader is Dictionary or not data.loader.get("cargo") is Array or data.loader.cargo.size()!=23:
				return false
			data.loader.cargo.append_array([0,0])
		var keep_masks: bool = data.get("field_masks") is Array and data.field_masks.size()==76
		for i in range(76,sites.size()):
			var amount: int = sites[i].limit
			data.stock.append(amount)
			if keep_masks:
				data.field_masks.append((1<<amount)-1)
	var ridge: Variant = data.get("ridge",false)
	if not ridge is bool or (ridge and data.get("zone")!=3):
		return false
	var saved_car: Variant = data.get("car_repaired",false)
	var saved_driving: Variant = data.get("driving",false)
	var saved_car_x: Variant = data.get("car_x",LEGACY_CAR_HOME.x)
	var saved_car_z: Variant = data.get("car_z",LEGACY_CAR_HOME.y)
	var saved_car_heading: Variant = data.get("car_heading",-.28)
	if not saved_car is bool or not saved_driving is bool or (saved_driving and not saved_car):
		return false
	if not _finite(saved_car_x) or not _finite(saved_car_z) or not _finite(saved_car_heading):
		return false
	var saved_intro: Variant = data.get("intro_step",Intro.DONE)
	if not _int(saved_intro,Intro.PICK,Intro.DONE):
		return false
	var saved_central: Variant = data.get("central_awake",saved_intro>=Intro.BOOTS or (data.get("phase")=="night" and _finite(data.get("night")) and data.night>0.))
	if not saved_central is bool:
		return false
	var saved_salvage: Variant = data.get("salvage",0)
	var saved_crane: Variant = data.get("crane",false)
	var saved_crane_hold: Variant = data.get("crane_repair_hold",false)
	if not saved_crane_hold is bool:
		return false
	var saved_barge: Variant = data.get("barge_state",0)
	if not _int(saved_barge,0,2) or (int(saved_barge)>0 and not saved_crane):
		return false
	if not _int(saved_salvage,0,(1 << COAST.CACHES.size())-1) or not saved_crane is bool:
		return false
	for key in ["stock","bag","warehouse","orders"]:
		if not data.get(key) is Array:
			return false
		var row: Array = data[key]
		var size_: int = stock.size() if key == "stock" else (4 if key == "orders" else bag.size())
		if row.size() != size_:
			return false
		for i in range(row.size()):
			var hi: int = sites[i]["limit"] if key == "stock" else (999999 if key=="orders" else 150)
			if not _int(row[i],0,hi):
				return false
	for key in ["cash","day","mass_total","day_mass","mass_pending","money_pending","jobs_done","zone","tool","pack","boots","belt","integrity","damaged"]:
		if not _int(data.get(key),0,1000000000):
			return false
	for key in ["reduced","muted"]:
		if not data.get(key) is bool:
			return false
	for key in ["night","elapsed","x","z","process_left"]:
		if not _finite(data.get(key)):
			return false
	if data["integrity"] < 35 or data["integrity"] > 100 or data["day"] < 1:
		return false
	if not _int(data.get("magnet_level",data["tool"]),0,3):
		return false
	if data["zone"] > 3 or data["tool"] > 3 or data["pack"] > 3 or data["boots"] > 3 or data["belt"] > 2:
		return false
	if data["night"] < 0 or data["night"] > Raids.LIMIT or data["process_left"] < 0 or data["elapsed"] < 0:
		return false
	var saved_day_clock: Variant = data.get("day_clock",0.)
	var saved_passive: Variant = data.get("passive_watch",false)
	var saved_blackout: Variant = data.get("blackout_left",0.)
	if not _finite(saved_day_clock) or saved_day_clock<0. or saved_day_clock>DAY_LIMIT:
		return false
	if not saved_passive is bool or (saved_passive and data.phase!="night"):
		return false
	if not _finite(saved_blackout) or saved_blackout<0. or saved_blackout>BLACKOUT_SECONDS or (saved_blackout>0. and (not saved_passive or data.night>0.)):
		return false
	var grip: Variant = data.get("bike_grip",false)
	if not grip is bool or (grip and (not saved_car or not (int(saved_salvage)&(1<<10)))):
		return false
	var saved_boat := Recovery.new(true)
	var saved_digger := Recovery.new(false)
	for machine in [saved_boat,saved_digger]:
		if data.has(machine.id()) and not machine.unpack(self,data[machine.id()],data):
			return false
	var outdoor_at := Vector2(data.x,data.z)
	var tier := 4 if ridge else int(data.zone)
	var inventory_layout: Variant = data.get("storage_layout",0)
	if not _int(inventory_layout,0,1):
		return false
	var saved_drops: Variant = data.get("ground_drops",[])
	if not saved_drops is Array or saved_drops.size()>DROP_LIMIT or (inventory_layout==0 and not saved_drops.is_empty()):
		return false
	var restored_drops: Array[Dictionary] = []
	for row in saved_drops:
		if not row is Array or row.size()!=4 or not _int(row[0],0,PARTS.size()-1) or not _int(row[1],1,DROP_STACK_LIMIT) or not _finite(row[2]) or not _finite(row[3]):
			return false
		var point := Vector2(row[2],row[3])
		if not Road.open(point,tier) and not (saved_boat.repaired and Arch.island_at(point)>=0):
			return false
		restored_drops.append({"part":int(row[0]),"count":int(row[1]),"at":point})
	var deck: bool = int(saved_barge)>0 and COAST.barge_lane(outdoor_at.x) and outdoor_at.y>=COAST.BARGE_END and outdoor_at.y<=-41.
	var afloat: bool = saved_boat.occupied or (saved_boat.repaired and Arch.island_at(outdoor_at)>=0)
	if not (deck or afloat or Road.open(outdoor_at,tier)):
		if data.has("island_layout") or absf(outdoor_at.x)>14.2 or outdoor_at.y< -57. or outdoor_at.y>12.25:
			return false
		data=data.duplicate(true)
		data.x=HOME.x
		data.z=HOME.y
	if saved_car and not Road.open(Vector2(saved_car_x,saved_car_z),tier):
		if data.has("island_layout"):
			return false
		saved_car_x=LEGACY_CAR_HOME.x
		saved_car_z=LEGACY_CAR_HOME.y
	if saved_crane and (data["zone"] != 3 or data["tool"] != 3):
		return false
	if _mass(data["bag"]) > PACKS[int(data["pack"])]+TOOL_LOAD[int(data["tool"])] or _mass(data["warehouse"]) > 34+14*int(data["pack"]):
		return false
	if data["mass_pending"] > 76 or data["day_mass"] > data["mass_total"] or (data["mass_pending"] == 0 and data["money_pending"] != 0):
		return false
	var saved_port: Variant = data.get("batch_port",Port.MAIN if data["mass_pending"] > 0 else Port.NONE)
	if not _int(saved_port,Port.NONE,Port.CRANE) or (data["mass_pending"] == 0) != (saved_port == Port.NONE):
		return false
	if saved_port == Port.RELAY and (data["zone"] < 2 or not (int(saved_salvage) & (1 << COAST.RELAY_COMPONENT))):
		return false
	if saved_port == Port.CRANE and not saved_crane:
		return false
	var saved_projects: Variant = data.get("projects",{"sorter":false,"reinforce":false,"dispatch":false})
	if not saved_projects is Dictionary or saved_projects.size() != Projects.IDS.size():
		return false
	for key in Projects.IDS:
		if not saved_projects.get(key) is bool or (data["zone"] < 3 and saved_projects[key]):
			return false
	var saved_battery: Variant = data.get("battery_tier",0)
	if not _int(saved_battery,0,3):
		return false
	var saved_energy = data.get("energy",BATTERY_CAPACITY[int(saved_battery)])
	var saved_efficiency = data.get("efficiency",0)
	var saved_workers = data.get("workers",0)
	var saved_worker_clock = data.get("worker_clock",0.0)
	var saved_focus: Variant = data.get("worker_focus",-1)
	if not _int(saved_focus,-1,WORKER_ORDER) or int(saved_focus) not in WORKER_FOCUS or (saved_workers==0 and int(saved_focus)!=-1):
		return false
	var saved_freight: Variant = data.get("worker_freight",-1)
	if not _int(saved_freight,-1,10) or (int(saved_freight)>=0 and (not FREIGHT_SITE.has(int(saved_freight)) or data["zone"]!=3 or data["tool"]!=3 or not saved_projects["dispatch"] or saved_workers==0)):
		return false
	var legacy_source: int = FREIGHT_SITE.get(int(saved_freight),-1)
	var saved_source: Variant = data.get("worker_freight_site",legacy_source)
	if not _int(saved_source,-1,SITE_DATA.size()-1):
		return false
	if int(saved_source)!=legacy_source and (int(saved_freight)<0 or int(saved_source)!=FREIGHT_ALT_SITE.get(int(saved_freight),-1)):
		return false
	if int(saved_freight)>=0 and int(saved_source)<0:
		return false
	var saved_freight_second: Variant = data.get("worker_freight_second",false)
	if not saved_freight_second is bool or (saved_freight_second and (int(saved_freight)<0 or saved_workers!=2)):
		return false
	var freight_clock := freight_duration(int(saved_source)) if int(saved_source)>=0 else 14.0
	var max_worker_clock := 14.0 if saved_freight_second else freight_clock
	if not _int(saved_energy,0,BATTERY_CAPACITY[int(saved_battery)]) or not _int(saved_efficiency,0,2) or not _int(saved_workers,0,2) or not _finite(saved_worker_clock) or saved_worker_clock < 0 or saved_worker_clock > max_worker_clock:
		return false
	var saved_civic := Civic.new()
	if not saved_civic.unpack(self,data.get("civic"),int(saved_workers),int(data.day),int(data.zone)):
		return false
	if saved_civic.enabled and not saved_civic.has("warehouse") and _mass(data.warehouse)>0:
		return false
	var saved_dynamo := Dynamo.new()
	if not saved_dynamo.unpack(self,data.get("dynamo"),int(data.zone),saved_civic.has("expansion")):
		return false
	var saved_second: Variant = data.get("second_focus",WORKER_SUPPORT)
	var saved_second_clock: Variant = data.get("second_clock",0.0)
	if not _int(saved_second,WORKER_SUPPORT,WORKER_ORDER) or int(saved_second) not in SECOND_FOCUS or not _finite(saved_second_clock) or saved_second_clock<0 or saved_second_clock>(freight_clock if saved_freight_second else 14.0):
		return false
	if (saved_second!=WORKER_SUPPORT and (saved_workers!=2 or saved_second==saved_focus)) or (saved_second==WORKER_SUPPORT and not saved_freight_second and saved_second_clock!=0):
		return false
	for key in ["vibration","dog","visitor_done","service_jig","workshop_order_done","music_muted","fast_render","vending"]:
		if not data.get(key,false) is bool:
			return false
	if data.get("service_jig",false) and not data.get("workshop_order_done",false):
		return false
	var carried: Variant = data.get("worker_cargo",[-1,-1])
	if not carried is Array or carried.size()!=2:
		return false
	for i in 2:
		if not _int(carried[i],-1,SITE_DATA.size()-1):
			return false
		if carried[i]>=0:
			var hauling: bool = saved_freight>=0 and saved_freight_second==bool(i)
			if i>=saved_workers or (carried[i]!=saved_source if hauling else carried[i]>=6) or (i==1 and not hauling and saved_second==WORKER_SUPPORT):
				return false
	var saved_collectors: Array[CollectorOrder] = [CollectorOrder.new(),CollectorOrder.new()]
	if data.has("collector_orders"):
		var rows: Variant = data["collector_orders"]
		if not rows is Array or rows.size()!=2:
			return false
		for i in 2:
			if not saved_collectors[i].unpack(self,rows[i],int(data["zone"]),i<saved_workers):
				return false
			if saved_collectors[i].area>=0 and (carried[i]>=0 or (saved_freight>=0 and saved_freight_second==bool(i))):
				return false
	var record:Variant = data.get("installations",{"version":1,"circuits":[0,0,0,0,0,0,0,0]})
	if not record is Dictionary or (record.get("version")!=1 and record.get("version")!=2) or not record.get("circuits") is Array or record.circuits.size()!=Siding.DOORS.size():
		return false
	for value in record.circuits:
		if not _int(value,0,Siding.COMPLETE):
			return false
		if value!=Siding.COMPLETE:
			for k in 3:
				if Siding.digit(int(value),k)>3:
					return false
	var reserve: Variant = data.get("belt_reserve",-1)
	if not _int(reserve,-1,8) or (reserve!=-1 and (reserve<6 or data.zone<2 or data.belt==0)):
		return false
	var line := LegacyTransit.new()
	if data.has("conveyor") and not line.unpack(self,data.conveyor,data):
		return false
	var loaded := Loader.new(PARTS.size())
	if data.has("loader") and not loaded.unpack(data.loader,self,data):
		return false
	# Missing bedtime freezes the rider in place; only a manual watch requires dismounting.
	var mounts := int(saved_boat.occupied)+int(saved_digger.occupied)+int(loaded.occupied)+int(saved_driving)
	if mounts>1 or (mounts>0 and data.phase=="night" and not saved_passive):
		return false
	if saved_driving and saved_passive and (data.get("vehicle_id")!="V01" or not outdoor_at.is_equal_approx(Vector2(saved_car_x,saved_car_z))):
		return false
	var build: Variant = data.get("construction",0.)
	var visit: Variant = data.get("visit_time",0.)
	if not _finite(build) or build<0 or build>BUILD_SECONDS or (build>0 and ridge):
		return false
	if not _finite(visit) or visit<0 or visit>3.:
		return false
	var saved_port_day: Variant = data.get("arms_port_day",0)
	var seen_merchant: Variant = data.get("merchant_intro_seen",false)
	if not seen_merchant is bool:
		return false
	var saved_modules: Variant = data.get("watch_modules",[0,0,0])
	var saved_loot: Variant = data.get("night_loot",[])
	if not _int(saved_port_day,0,int(data.day)) or not saved_modules is Array or saved_modules.size()!=3 or not saved_loot is Array: # Legitimate unclaimed drops are limited by the save envelope, not by an arbitrary count.
		return false
	for n in saved_modules:
		if not _int(n,0,3):
			return false
	for item in saved_loot:
		if not item is Dictionary or not _int(item.get("kind"),0,3) or not _int(item.get("cash"),0,10000) or not _finite(item.get("x")) or not _finite(item.get("z")) or item.x<NIGHT_LOOT_MIN.x or item.x>NIGHT_LOOT_MAX.x or item.z<NIGHT_LOOT_MIN.y or item.z>NIGHT_LOOT_MAX.y:
			return false
	var saved_watch := Raids.new()
	if data.has("watch") and (not data.watch is Dictionary or not saved_watch.unpack(data.watch,int(data.cash))):
		return false
	var saved_report: Variant = data.get("last_shift",{})
	if not saved_report is Dictionary:
		return false
	if not saved_report.is_empty():
		for key in ["shift","kg","stolen","repelled"]:
			if not _int(saved_report.get(key),0,1000000000):
				return false
		if saved_report.has("protected"):
			var retained: Variant = saved_report.protected
			if not saved_projects.reinforce or not _int(retained,0,VAULT_CAPACITY[-1]) or retained<int(saved_report.stolen) or retained>int(saved_report.stolen)+1:
				return false
		if saved_report.shift<1 or saved_report.shift>=data.day:
			return false
		# Before expansion, twelve regulars can be joined by a boss and the King's two pairs.
		var shift := int(saved_report.shift)
		var max_crossed := 12 + (1 if shift%5==0 else 0) + (4 if shift%15==0 else 0)
		if saved_civic.has("expansion"):
			max_crossed = 24
		if not _int(saved_report.get("crossed",0),0,max_crossed) or not _int(saved_report.get("gaps",0),0,12):
			return false
	for entry: Array in [["cash_claim",0,1000000000],["wear_kg",0,17]]:
		if not _int(data.get(entry[0],entry[1]),0,entry[2]):
			return false
	var saved_freight_network := Freight.new()
	if data.has("freight") and not saved_freight_network.unpack(self,data.freight,tier,saved_port==Port.MAIN and data["mass_pending"]>0):
		return false
	freight = saved_freight_network
	salvage = int(saved_salvage)
	crane = saved_crane
	barge_state = int(saved_barge)
	watch = saved_watch
	civic = saved_civic
	dynamo = saved_dynamo
	_register_civic_solids()
	_fence_mask = -1
	ridge_open = ridge
	construction = float(build)
	visit_time = float(visit)
	visor = "neutral"
	expression_left = 0.
	arms_port_day = int(saved_port_day)
	merchant_intro_seen = seen_merchant
	films_seen = data.films_seen.duplicate() if data.get("films_seen") is Dictionary else {}
	show_blood = data.get("show_blood",true) if data.get("show_blood",true) is bool else true
	watch_modules.assign(saved_modules)
	night_loot.assign(saved_loot)
	night_loot_revision += 1
	vibration = data.get("vibration",true)
	dog = data.get("dog",false)
	battery_tier = int(saved_battery)
	energy = int(saved_energy)
	efficiency = int(saved_efficiency)
	vending = data.get("vending",false)
	collectors.assign(saved_collectors)
	worker_paths = [PackedVector2Array(),PackedVector2Array()]
	collector_distance = [0.,0.]
	worker_cargo.assign(carried)
	route_keys.fill("")
	workers = int(saved_workers)
	worker_clock = float(saved_worker_clock)
	worker_freight = int(saved_freight)
	worker_freight_site = int(saved_source)
	worker_freight_second = saved_freight_second
	worker_focus = int(saved_focus) if int(saved_focus) in [-1,1,2] else -1
	second_focus = int(saved_second) if int(saved_second) in [-1,1,2] else WORKER_SUPPORT
	second_clock = float(saved_second_clock) if saved_freight_second or second_focus!=WORKER_SUPPORT else 0.0
	visitor_done = data.get("visitor_done",false)
	workshop_order_done = data.get("workshop_order_done",false)
	service_jig = false
	projects = saved_projects.duplicate()
	stock.assign(data["stock"])
	# v6 removed a piece from the field before it reached the press.
	# Restore its slot once. If dawn filled it already, pay its sale value.
	if line.source>=0 and stock[line.source]<sites[line.source].limit:
		stock[line.source] += 1
		line.source = -1
	bag.assign(data["bag"])
	warehouse.assign(data["warehouse"])
	ground_drops = restored_drops
	orders.assign(data["orders"])
	cash = mini(int(data["cash"]),VAULT_CAPACITY[int(data["zone"])])
	cash_claim = int(data.get("cash_claim",0))+int(data["cash"])-cash
	# Only legacy shipments used warehouse as a transient balance to refund.
	if inventory_layout==0:
		cash_claim += _value(warehouse)
		warehouse.fill(0)
	intro_step = int(saved_intro)
	central_awake = saved_central
	zone = int(data["zone"])
	tool = int(data["tool"])
	magnet_level = int(data.get("magnet_level",tool))
	pack = int(data["pack"])
	boots = int(data["boots"])
	maul = int(data.maul) if _int(data.get("maul"),0,3) else 0
	var saved_jump: Variant = data.get("jump_boots",data.get("boost",0))
	jump_boots = int(saved_jump) if _int(saved_jump,0,3) else 0
	jump_left = 0.
	belt = int(data["belt"])
	if line.source>=0:
		_credit(_sale_amount(Port.MAIN,PARTS[sites[line.source].part][2]))
	day = int(data["day"])
	phase = data["phase"]
	# A night save replays from dusk. Preserve its paid posts and theft budget
	# until dawn, then refund once from the same slots as a daytime migration.
	if phase=="day":
		_credit(watch.retire_posts())
	night_clock = float(data["night"]) if data.has("watch") else 0.
	day_clock = float(saved_day_clock)
	passive_watch = saved_passive
	blackout_left = float(saved_blackout) if not data.reduced else 0.
	integrity = 100
	wear_kg = 0
	elapsed = float(data["elapsed"])
	position = Vector2(data["x"],data["z"])
	bike_grip = grip
	car_repaired = saved_car
	driving = saved_driving and data.get("vehicle_id","")=="V01"
	bike_speed = 0.
	steering = 0.
	if saved_driving and not driving:
		position = Vector2(saved_car_x,saved_car_z)+Vector2(1.65,0)
	car_position = (position if driving else Vector2(saved_car_x,saved_car_z)) if car_repaired else CAR_HOME
	car_heading = float(saved_car_heading)
	shovel = loaded
	boat = saved_boat
	if boat.occupied:
		position = boat.at # unpack() may have moved an old crossing to the nearest island berth.
	# Move legacy saves clear of newly placed scenery before the first sailing step.
	for obstacle:Rect2 in Arch.OBSTACLES:
		if obstacle.grow(.37).has_point(boat.at):
			boat.at.y = obstacle.end.y+1. if obstacle==Arch.OUTLET else obstacle.position.y-1.
			if boat.occupied:
				position = boat.at
	digger = saved_digger
	driving = driving or shovel.occupied or active_machine()!=null
	crane_repair_hold = saved_crane_hold and crane and kg()>0 and _crane_intake()
	mass_total = int(data["mass_total"])
	day_mass = int(data["day_mass"])
	mass_pending = int(data["mass_pending"])
	batch_port = Port.MAIN if saved_port==Port.RELAY else int(saved_port)
	money_pending = int(data["money_pending"])
	process_left = float(data["process_left"])
	jobs_done = int(data["jobs_done"])
	damaged = int(data["damaged"])
	last_shift.clear()
	for key in ["shift","kg","stolen","repelled","gaps","crossed","protected"]:
		if saved_report.has(key):
			last_shift[key] = int(saved_report[key])
	reduced = data["reduced"]
	fast_render = data.get("fast_render",false)
	muted = data["muted"]
	music_muted = data.get("music_muted",false)
	cleared = int(data.cleared) if _int(data.get("cleared"),0,(1<<Wrecks.CENTERS.size())-1) else 0
	for id in circuits.size():
		var saved_code:int=int(record.circuits[id])
		# V1 numeric combinations cannot be mapped to the new physical actions.
		# Keep completed stations (and cache bits); only reset unfinished work.
		circuits[id] = saved_code if record.version==2 or saved_code==Siding.COMPLETE else 0
	arc_cooldown = 0.
	pump_stage = int(data.pump_stage) if _int(data.get("pump_stage"),0,2) else 0
	in_pump = false
	in_siding = false
	station = -1
	pump_notch = 0
	var room: Variant = data.get("cabin",[])
	indoors = false
	if not driving and (phase=="day" or passive_watch) and room is Array and room.size()==2 and _finite(room[0]) and _finite(room[1]):
		var saved_at := Vector2(room[0],room[1])
		enter_cabin()
		if Cabin.valid_position(saved_at):
			room_position = saved_at
	if _int(data.get("field_seed"),1,2147483646):
		field.seed_value = int(data.field_seed)
		if data.get("field_masks") is Array and data.field_masks.size()==sites.size():
			field.saved_masks = data.field_masks.duplicate()
	_repark_before_closed_bay()
	_repark_before_closed_store()
	_recover_store_drops()
	car_position = _dry_position(car_position)
	shovel.at = _dry_position(shovel.at)
	if active_machine()==null and not indoors:
		position = (shovel.at if shovel.occupied else car_position) if driving else _dry_position(position)
	reset_work()
	return true

# Only legacy poses in the two drained arms need moving. Search from
# the saved point outwards, including the footprints of parked machines.
func _dry_position(at: Vector2) -> Vector2:
	var trapped := pump_stage<2 and Pump.lane(at)
	for id in Siding.CACHES.size():
		if not station_open(id) and Siding.sealed_area(self,id).has_point(at):
			trapped = true
	if not trapped:
		return at
	var walls := parked_bounds()
	for i in solids.size():
		if solid_active(i):
			walls.append(solids[i].grow(.43))
	for i in Wrecks.CENTERS.size():
		if blocked(i):
			walls.append(Wrecks.bounds(i).grow(.59))
	for ring in range(1,33):
		for step in 24:
			var point := at + Vector2.UP.rotated(step*TAU/24.)*ring*.25
			if land(point,false) and not walls.any(func(r:Rect2): return r.has_point(point)):
				return point
	return Pump.RETURN

# Old saves may be sitting where the protected charger bay was built. As
# with the breakable bits, unopened stays unopened; only trapped poses move.
func _repark_before_closed_bay() -> void:
	if not blocked(0):
		return
	if Wrecks.needs_bay_repark(shovel.at,true):
		shovel.at = Wrecks.CHARGER_EXIT
		if shovel.occupied:
			position = shovel.at
	if Wrecks.needs_bay_repark(car_position,true):
		car_position = Wrecks.BIKE_EXIT
		if driving and not shovel.occupied and active_machine()==null:
			position = car_position
	if not driving and not indoors and Wrecks.needs_bay_repark(position,false):
		position = Wrecks.WALK_EXIT

# Retain the reward, inventory and opened bit in old v6 snapshots.
func _repark_before_closed_store() -> void:
	if not blocked(Wrecks.STORE):
		return
	if Wrecks.needs_store_repark(shovel.at,true):
		shovel.at = Wrecks.STORE_EXIT
		if shovel.occupied:
			position = shovel.at
	if Wrecks.needs_store_repark(car_position,true):
		car_position = Wrecks.STORE_EXIT+Vector2.RIGHT*1.6
		if driving and not shovel.occupied and active_machine()==null:
			position = car_position
	if not driving and not indoors and Wrecks.needs_store_repark(position,false):
		position = Wrecks.STORE_EXIT+Vector2.DOWN*1.18

# Legacy loose stacks can be trapped by the new cage even if the player
# was already on the public side. Only move anchors inside the new obstruction.
func _recover_store_drops() -> void:
	var shut := blocked(Wrecks.STORE)
	var slot := 0
	for drop in ground_drops:
		var old: Vector2 = drop.at
		var trapped := shut and Wrecks.needs_store_repark(old,false)
		if not trapped:
			trapped = Wrecks.STORE_WALLS.any(func(wall:Rect2): return wall.grow(.18).has_point(old))
		if not trapped:
			continue
		# 72 dry slots on the public apron for at most 64 saved stacks.
		# An existing anchor can exclude only one slot; never join stacks.
		while slot<72:
			var at := Wrecks.STORE_EXIT+Vector2(.29*(slot%9-4),1.+.29*floorf(slot/9.))
			slot += 1
			if ground_drops.any(func(other:Dictionary): return at.distance_squared_to(other.at)<.13*.13):
				continue
			drop.at = at
			break

func _int(n: Variant,lo: int,hi: int) -> bool:
	return _finite(n) and n >= lo and n <= hi and float(int(n))==float(n)
func _finite(n: Variant) -> bool:
	return (n is int or n is float) and is_finite(float(n))
func _mass(items: Array) -> int:
	var sum := 0
	for i in range(items.size()):
		sum += int(items[i])*int(PARTS[i][1])
	return sum
func _value(items: Array) -> int:
	var sum := 0
	for i in range(items.size()):
		sum += int(items[i])*int(PARTS[i][2])
	return sum
func _restock_at_dawn() -> void:
	shovel.charge = 100.
	shovel.used_cells = 0
	dynamo.reset_day()
	for i in range(stock.size()):
		if sites[i]["zone"] <= zone:
			var limit: int = sites[i]["limit"]
			stock[i] = mini(limit,stock[i]+ceili(limit*.5))
func _emit(event: String,value := 0,part := -1) -> void:
	if event=="civic_built":
		if Civic.IDS[value]=="expansion":
			_credit(watch.retire_posts())
			watch.panels.fill(watch.fence_hp())
			field.clear_civic_paths(self)
		_register_civic_solids()
	match event:
		"picked","cache_opened","fed","car_boarded","loader_boarded","car_exited","machine":
			reaction_left = .24
			match event:
				"picked","cache_opened": _action("pickup")
				"fed": _action("unload")
				"machine": _action("mount" if driving else "idle")
				"car_exited": _action("dismount")
				_: _action("mount")
		"closed": _action("sleep")
		"dawn": _action("idle")
	serial += 1
	state_event = event
	event_value = value
	event_part = part

static func money(n: int) -> String:
	var raw := str(n)
	var offset := raw.length()-3
	while offset>0:
		raw = raw.insert(offset,".")
		offset -= 3
	return "● "+raw
