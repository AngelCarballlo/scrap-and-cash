extends RefCounted

const COAST := preload("res://scripts/coast.gd")
const Projects := preload("res://scripts/yard_projects.gd")
const Energy := preload("res://scripts/yard_energy.gd")
const Raids := preload("res://scripts/yard_raids.gd")

const SCALE := Vector2(-2.8,8.0)
const INTAKE_HALF := Vector2(.64,.66)
const STEP_INTAKE_RADIUS := .92
const SERVICE := SCALE+Vector2(1.38,.05)
const SHOP := Vector2(3.2,8.2)
const GATE_POST_X := 2.3
enum Port { NONE = -1, MAIN, RELAY, CRANE }
enum Intro { PICK, SELL, BOOTS, DONE }
enum TrapPlacement { SPLIT, VAULT, TILL }
const INTRO_GOAL := 500

const STASH := Vector2(-3.4,4.2)
const INTRUDER := Vector2(2.6,6.6)
const VISITOR := Vector2(3.9,5.25)
const VISITOR_REWARD := 185
const VISITOR_NEEDS := {1:2,4:1}
const REST := Vector2(2.75,11.02)
const VAULT := Vector2(-4.2,8.35)
const DAWN_SALVAGE := Vector2(-4.2,9.58)
const TILL_SALVAGE := Vector2(3.2,9.42)
const DAWN_STOCK_KG := 5
const VAULT_CAPACITY := [1200,3800,9600,22000]
# Stand the dispenser fully in front of the service hut, facing the quay.
const VEND := Vector2(4.93,10.90)
const VENDING_COST := 650
const DRINK_COST := 45
const DRINK_ENERGY := 35
const DISMANTLE_ENERGY := 6
const HOME := Vector2(0,8.7)
const REACH := 1.65
const VERSION := 2
const STRIKE_PLAYER := 1
const STRIKE_PRESS := 2
const DEFENSE_PRESS_USED := 16
const MISSIONS_ENABLED := false
const WORKSHOP_ORDER := {1:2,2:1}
const WORKSHOP_REWARD := 75
const JIG_PRICE := 75
const JIG_PARTS := {0:3,1:2}
const AREAS := ["Entrada","Taller","Muelle","Dársena"]
const TOOLS := ["Imán básico","Imán N1","Imán N2","Imán N3"]
const PACKS := [8,13,21,30]
const TOOL_REACH := [.62,.94,1.26,1.58]
const TOOL_LOAD := [0,2,4,8]
# name, kilograms, cash, tool level, seconds; part indexes never change (saves).
const PARTS := [
	["Lata",1,4,0,.20], ["Cable",2,11,0,.32], ["Tubo",3,16,0,.44],
	["Radiador",5,40,1,.62], ["Batería",4,32,1,.65], ["Llanta",6,45,1,.74],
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
	[["Banco de baterías",{4:3,3:1},185],["Juego de ruedas",{5:3,2:2},220],["Lote de radiadores",{3:3,4:2},285],["Bancada de taller",{15:3,16:3},230]],
	[["Motores del muelle",{6:3,8:2},380],["Carga de alternadores",{7:3,6:1},410],["Palé electrónico",{8:4,7:2},470],["Repuestos del faro",{17:3,18:3,19:1},425]],
	[["Lote de compresores",{9:3,10:1},620],["Prensa nocturna",{10:3,7:2},710],["Rescate industrial",{9:3,10:2},785],["Rescate de cubierta",{20:2,21:2,22:2},990]]
]
const COST_TOOL := [0,86,365,1450]
const COST_PACK := [0,140,450,1250]
const COST_BOOTS := [0,INTRO_GOAL,950,1750]
const COST_BELT := [0,170,600]
const COST_ZONE := [0,215,1450,7600]
const COST_EFFICIENCY := [0,160,540]
const COST_WORKER := [0,420,1100]
const WORKER_KIT := 3
const WORKER_ORDER := 4
const WORKER_FOCUS := [-1,1,2,WORKER_KIT,WORKER_ORDER]
const WORKER_SUPPORT := -1
const SECOND_FOCUS := [WORKER_SUPPORT,WORKER_KIT,WORKER_ORDER]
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
var magnet_time := 0.0
var magnet_cooldown := 0.0
var magnet_interval := 0.0

func pickup_radius() -> float:
	return TOOL_REACH[tool]+(2.15 if magnet_time>0 else 0.0)

func pulse_magnet() -> bool:
	if indoors or phase!="day" or energy<=0 or kg()>=capacity() or magnet_cooldown>0:
		return false
	magnet_time = 1.15+.15*tool
	magnet_cooldown = 6.0-tool
	magnet_interval = 0.0
	return true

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
var orders: Array[int] = [0,0,0,0]
var cash := 0
var cash_claim := 0
var intro_step: int = Intro.DONE
var zone := 0
var tool := 0
var pack := 0
var boots := 0
var maul := 0
var boost := 0
var boost_left := 0.0
var boost_wait := 0.0
var heading := Vector2.UP
var burst_dir := Vector2.UP

func propel() -> bool:
	if boost==0 or indoors or energy<=0 or phase!="day" or boost_wait>0:
		return false
	burst_dir = heading.normalized()
	boost_left = .20+.05*boost
	boost_wait = 6.-boost
	return true

func movement_speed() -> float:
	return 10.+2.*boost if boost_left>0 else speed()

var belt := 0
var lights := false
var fence := false
var alarm := false
var baton := false
var trap := false
var trap_placement := TrapPlacement.SPLIT
var foam := false
var turret := false
var fortified := false
var vending := false
var dog := false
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

func enter_cabin() -> void:
	indoors = true
	doorway_held = true
	position = REST
	room_position = Cabin.ENTRY
	magnet_time = 0
	boost_left = 0
	reset_work()

func leave_cabin() -> void:
	indoors = false
	position = REST+Vector2(0,-1.37)
	rest_seconds = 0.0

func walk_inside(direction: Vector2,dt: float) -> void:
	# Holding down while crossing the threshold must not immediately walk back out.
	if doorway_held and direction.y>.1:
		return
	doorway_held = false
	room_position = Cabin.walk(room_position,direction.limit_length()*dt*3.15)
	if room_position.y>=2.69 and absf(room_position.x)<.72 and direction.y>.1:
		leave_cabin()

var rest_seconds := 0.0
var energy := Energy.MAX_ENERGY
var efficiency := 0
var wave_cursor := 0
var raid_schedule: Array[Dictionary] = []
var day := 1
var phase := "day"
var night_clock := 0.0
var integrity := 100
var wear_kg := 0
var attacked := false
var deterred := false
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
var state_event := ""
var event_value := 0
var event_part := -1
var pickup_origin := Vector2.ZERO
var serial := 0
var damaged := 0
var night_theft := 0
var repelled_waves := 0
var last_shift: Dictionary = {}
# -1 = driven away; zero = reached the vault, without taking any cash.
var night_waves: Array[int] = []
var raid_salvage := false
var raid_salvage_till := false
var player_hp := 3
var raid_hp := 0
var hit_cooldown := 0.0
var defense_spent := 0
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
		sites.append({"part":d[0],"at":Vector2(d[1],d[2]),"limit":d[3],"zone":tier})
		stock.append(d[3])

func begin_intro() -> void:
	intro_step = Intro.PICK

func kg() -> int:
	return _mass(bag)
func stored() -> int:
	return _mass(warehouse)
func capacity() -> int:
	return PACKS[pack]+TOOL_LOAD[tool]
func storage_capacity() -> int:
	return 34 + 14*pack
func speed() -> float:
	return 4.25 + (1.22 if boots>0 else 0.0) + .68*maxi(0,boots-1) - .35*float(kg())/capacity()
func throughput(at_integrity := -1) -> float:
	var condition := integrity if at_integrity<0 else at_integrity
	return (3.15 + .85*belt + (Projects.SORTER_THROUGHPUT if projects["sorter"] else 0.0)) * (.44 + .56*condition/100.0)
func _batch_duration(mass: int,condition := -1) -> float:
	return maxf(.72,float(mass)/throughput(condition))

func repair_batch_time(gain: int) -> float:
	if mass_pending==0 or process_left<=.0001 or gain<=0:
		return process_left
	# Scale work still outstanding, never recalculate the already-processed portion.
	return process_left*_batch_duration(mass_pending,integrity+gain)/_batch_duration(mass_pending)


func gate_z() -> float:
	return -42.0 if zone == 3 else 3.0 - 9.5*zone
func at_gate() -> bool:
	return zone < 3 and absf(position.x)<=GATE_POST_X-.35 and position.y >= gate_z() and position.y <= gate_z()+1.48


func area_at(at: Vector2) -> int:
	return clampi(ceili((3.0-at.y)/9.5),0,3)
func near(target: Vector2) -> bool:
	return position.distance_to(target) <= REACH
func close_quota() -> int:
	return 20 + mini(21,day*3)
func can_close() -> bool:
	return phase == "day" and (energy <= 0 or day_mass >= close_quota()) and mass_pending == 0
func defense_rating() -> int:
	return (8 if lights else 0)+(17 if fence else 0)+(12 if alarm else 0)+(7 if fortified else 0)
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


func raid_current() -> Dictionary:
	return raid_schedule[wave_cursor] if wave_cursor < raid_schedule.size() else {}
func raid_side() -> int:
	return int(raid_current().get("side",1))
func raid_label() -> String:
	return str(raid_current().get("label","Patio despejado"))
func raid_kind() -> String:
	return str(raid_current().get("kind",""))
func raid_anchor() -> Vector2:
	return Vector2(INTRUDER.x*raid_side(),INTRUDER.y)
func warn_after() -> float:
	var early := (.42 if lights else 0.0)+(.32 if alarm else 0.0)+(.73 if dog else 0.0)
	return maxf(.2,float(raid_current().get("warning",Raids.END_TIME))-early)
func threat_at() -> float:
	return float(raid_current().get("at",Raids.END_TIME))
func raid_in_view() -> bool:
	return phase=="night" and not raid_current().is_empty() and not attacked and not deterred and raid_hp>0 and night_clock>=maxf(0.0,warn_after()-.90)

func is_warning() -> bool:
	return phase == "night" and not raid_current().is_empty() and night_clock >= warn_after() and not attacked and not deterred
func night_damage() -> int:
	return _passive_damage(raid_current())

func _passive_damage(wave: Dictionary, prospective := "") -> int:
	return maxi(0,Raids.damage_for(wave,lights or prospective=="lights",
		fence or prospective=="fence",alarm or prospective=="alarm",fortified or prospective=="fortified")
		-(Projects.REINFORCE_DAMAGE_BLOCK if projects["reinforce"] else 0))

# Compare passive protection on the same present balance. Fighting and devices
# that repel an intruder can make the eventual loss lower than this ceiling.
func passive_loss_quote(prospective := "") -> int:
	return cash-_cash_after_raids(cash,prospective)

func remaining_after_passive_night(purchase := "") -> int:
	if purchase.is_empty():
		return _cash_after_raids(cash,"")
	if purchase not in ["lights","fence","alarm","fortified"] or not requirement(purchase).is_empty():
		return -1
	return _cash_after_raids(cash-price(purchase),purchase)

func _cash_after_raids(starting_balance: int,prospective:String) -> int:
	var balance := starting_balance
	for wave in Raids.plan(day,zone):
		balance -= _loss_for(balance,_passive_damage(wave,prospective))
	return balance

func raid_max_hp() -> int:
	if raid_current().is_empty():
		return 0
	var hp := 2 if day < 3 else 3
	if raid_kind() == Raids.SAPPER:
		hp += 1
	return hp

func has_raid_till() -> bool:
	return zone==3 and day>=6

func raid_target(offset := 0) -> Vector2:
	# The remote yard has enough trade to maintain a second till.
	var index := wave_cursor+offset
	if has_raid_till() and index>=0 and index<raid_schedule.size() and raid_schedule[index].kind==Raids.RUNNER:
		return SHOP
	return VAULT

func previews_next_raid_target() -> bool:
	return has_raid_till() and phase=="night" and deterred and wave_cursor+1<raid_schedule.size()

func raid_position() -> Vector2:
	var start := Vector2(6.75*raid_side(),INTRUDER.y)
	var appearing := maxf(0,warn_after()-.52)
	var progress := clampf((night_clock-appearing)/maxf(.1,threat_at()-appearing),0,1)
	var target := raid_target()
	if target!=SHOP or raid_side()>0:
		return start.lerp(target,progress)
	# Opposite-side runners skirt the vault and press along the open front aisle.
	var west := Vector2(start.x,9.52)
	var east := Vector2(.1,west.y)
	var entry := start.distance_to(west)
	var crossing := west.distance_to(east)
	var exit := east.distance_to(target)
	var moved := (entry+crossing+exit)*progress
	if moved<entry:
		return start.lerp(west,moved/entry)
	if moved<entry+crossing:
		return west.lerp(east,(moved-entry)/crossing)
	return east.lerp(target,(moved-entry-crossing)/exit)

func can_reach_raid() -> bool:
	return is_warning() and player_hp>0 and raid_hp>0 and position.distance_squared_to(raid_position()) <= 1.53*1.53

func can_strike() -> bool:
	return hit_cooldown<=0.0 and can_reach_raid()

func strike() -> bool:
	if not can_strike():
		return false
	hit_cooldown = .28
	_hit_raid(2 if baton else 1,STRIKE_PLAYER)
	return true

func can_press_pulse() -> bool:
	if day<4 or zone<1 or bag[2]<1 or player_hp<=0 or not at_service() or (defense_spent & DEFENSE_PRESS_USED)!=0 or not is_warning() or not raid_in_view() or raid_target()!=VAULT or can_reach_raid():
		return false
	var intruder := raid_position()
	# Only the open approach in front of this mat, never through the press.
	return intruder.x>=SERVICE.x and intruder.distance_squared_to(SERVICE)<=3.1*3.1

func press_pulse() -> bool:
	if not can_press_pulse():
		return false
	bag[2] -= 1
	defense_spent |= DEFENSE_PRESS_USED
	_hit_raid(1,STRIKE_PRESS)
	return true

func _hit_raid(amount: int,source := -1) -> void:
	if deterred or raid_hp <= 0:
		return
	raid_hp = maxi(0,raid_hp-amount)
	deterred = raid_hp == 0
	_emit("raid_hit",raid_hp,source)

func can_place_traps() -> bool:
	return trap and has_raid_till() and phase=="day" and energy>0 and near(SHOP)

func place_traps(layout: int) -> bool:
	if not can_place_traps() or layout<TrapPlacement.SPLIT or layout>TrapPlacement.TILL or layout==trap_placement:
		return false
	trap_placement = layout
	return true

func trap_plates(till: bool) -> int:
	if not trap or (till and not has_raid_till()):
		return 0
	if not has_raid_till() or trap_placement==TrapPlacement.SPLIT:
		return 1
	return 2 if (trap_placement==TrapPlacement.TILL)==till else 0

func _defend_raid() -> void:
	if not is_warning() or raid_hp <= 0:
		return
	var target := raid_target()
	var remaining := raid_position().distance_to(target)
	var plates := trap_plates(target==SHOP)
	if plates>0 and not (defense_spent & 1) and remaining <= 4.65:
		defense_spent |= 1
		_hit_raid(plates)
	if foam and not deterred and not (defense_spent & 2) and remaining <= 2.85:
		defense_spent |= 2
		_hit_raid(2)
	if turret and not deterred and not (defense_spent & 4) and remaining <= 2.05:
		defense_spent |= 4
		_hit_raid(2)
	if not deterred and not (defense_spent & 8) and player_hp>0 and night_clock >= warn_after()+1.0 and position.distance_squared_to(raid_position()) < .9*.9:
		defense_spent |= 8
		player_hp -= 1
		_emit("player_hit",player_hp)
		if player_hp == 0:
			position = REST

func _loss_for(balance: int,risk: int) -> int:
	if risk <= 0:
		return 0
	return mini(balance,mini(58+22*zone+mini(day,10)*8,maxi(5,ceili(float(balance)*risk/100.0))))

func vault_exposure() -> int:
	return _loss_for(cash,night_damage())

func _rob_vault() -> int:
	var loss := vault_exposure()
	cash -= loss
	night_theft += loss
	return loss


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

func at_dismantle() -> bool:
	return intro_step==Intro.DONE and zone>=2 and tool>=2 and phase=="day" and position.distance_squared_to(COAST.DISMANTLE)<=.76*.76

func can_dismantle_motor() -> bool:
	return at_dismantle() and energy>=DISMANTLE_ENERGY and bag[6]>0

func dismantle_motor() -> bool:
	if not can_dismantle_motor():
		return false
	bag[6] -= 1
	bag[1] += 1
	bag[2] += 1
	energy -= DISMANTLE_ENERGY
	_emit("dismantled")
	return true

func at_service() -> bool:
	return position.distance_squared_to(SERVICE)<=.71*.71

func can_repair(mode := "quick") -> bool:
	if phase!="day" or energy<=0 or not at_service() or integrity>=100:
		return false
	if mode=="quick":
		return repair_piece()>=0
	return mode=="service" and bag[1]+warehouse[1]>0 and bag[2]+warehouse[2]>0

func add_solid(footprint: Rect2, unlock: StringName = &"") -> void:
	solids.append(footprint.grow(.18))
	solid_unlocks.append(unlock)

func _walk_axis(origin: Vector2, axis: int, step: float) -> Vector2:
	if is_zero_approx(step):
		return origin
	var next := origin
	next[axis] += step
	var cross := 1-axis
	for i in Wrecks.CENTERS.size():
		if not blocked(i):
			continue
		var wall := Wrecks.bounds(i).grow(.18)
		if origin[cross]<=wall.position[cross] or origin[cross]>=wall.end[cross]:
			continue
		if step>0 and origin[axis]<=wall.position[axis]:
			next[axis] = minf(next[axis],wall.position[axis])
		elif step<0 and origin[axis]>=wall.end[axis]:
			next[axis] = maxf(next[axis],wall.end[axis])
	for i in range(solids.size()):
		var gate := solid_unlocks[i]
		var solid := solids[i]
		if origin[cross]<=solid.position[cross] or origin[cross]>=solid.end[cross]:
			continue
		if not gate.is_empty() and not bool(get(gate)):
			continue
		if step > 0 and origin[axis]<=solid.position[axis] and next[axis]>solid.position[axis]:
			next[axis] = solid.position[axis]
		elif step < 0 and origin[axis]>=solid.end[axis] and next[axis]<solid.end[axis]:
			next[axis] = solid.end[axis]
		# When importing a save already inside a new footprint, let the player leave.
	return next

func walk(direction: Vector2,dt: float) -> void:
	if not direction.is_finite() or not is_finite(dt) or dt <= 0.0 or direction.is_zero_approx():
		return
	var travel := direction.limit_length() * movement_speed() * minf(dt,.25)
	# Sweep each axis in short steps so diagonals slide without cutting across corners.
	var steps := maxi(1,ceili(travel.length()/.20))
	var step := travel/float(steps)
	var mainland := gate_z()+.35
	for i in range(steps):
		var on_deck := barge_state>0 and COAST.barge_lane(position.x) and position.y<mainland
		position = _walk_axis(position,0,step.x)
		position = _walk_axis(position,1,step.y)
		position.x = clampf(position.x,-COAST.WIDTH,COAST.WIDTH)
		if on_deck and position.y<mainland:
			position.x = clampf(position.x,COAST.BARGE_MOOR.x-COAST.BARGE_HALF_WIDTH,COAST.BARGE_MOOR.x+COAST.BARGE_HALF_WIDTH)
		var lower: float = COAST.BARGE_END if barge_state>0 and COAST.barge_lane(position.x) else mainland
		position.y = clampf(position.y,lower,COAST.SOUTH)

# First contact is immediate. Remaining batches run at the ordinary tool cadence,
# regardless of whether the joystick is still held.
func walk_and_collect(direction: Vector2,dt: float) -> void:
	if not direction.is_finite() or not is_finite(dt) or dt <= 0.0:
		return
	walk(direction,dt)
	if recover_raid_stock() or recover_barge_spares() or recover() >= 0:
		return
	if magnet_time>0.0 and magnet_interval>0:
		return
	var index := nearest_site()
	if index < 0:
		reset_work()
		return
	if focus_site != index:
		focus_site = index
		work_elapsed = work_duration(index)
	if magnet_time>0:
		work_elapsed = work_duration(index)
		magnet_interval = .135
	work(index,dt,tool+1)

func dawn_parcel_at() -> Vector2:
	return TILL_SALVAGE if raid_salvage_till else DAWN_SALVAGE

func recover_raid_stock() -> bool:
	if not raid_salvage or phase!="day" or energy<=0 or capacity()-kg()<DAWN_STOCK_KG:
		return false
	if position.distance_squared_to(dawn_parcel_at())>.72*.72:
		return false
	bag[1] += 1
	bag[2] += 1
	raid_salvage = false
	raid_salvage_till = false
	reset_work()
	if intro_step == Intro.PICK:
		intro_step = Intro.SELL
	_emit("raid_recovered",DAWN_STOCK_KG)
	return true

func recover() -> int:
	if phase != "day" or energy <= 0:
		return -1
	for i in range(COAST.CACHES.size()):
		var cache: Array = COAST.CACHES[i]
		var bit := 1 << i
		if salvage & bit or cache[1] > zone or position.distance_squared_to(cache[0]) > 1.0:
			continue
		salvage |= bit
		var credited := _credit(int(cache[2]))
		_emit("salvage",credited,i)
		return i
	return -1

func crew_parts() -> int:
	var count := 0
	for i in range(4):
		if salvage & (1 << i):
			count += 1
	return count

func relay_open() -> bool:
	return zone >= 2 and bool(salvage & (1 << COAST.RELAY_COMPONENT))

func can_take_crane_return() -> bool:
	return crane and zone==3 and phase=="day" and energy>0 and near(COAST.CRANE) and kg()==0

func at_barge_moor() -> bool:
	return crane and barge_state==0 and intro_step==Intro.DONE and zone==3 and tool==3 and phase=="day" and energy>0 and position.distance_squared_to(COAST.BARGE_MOOR)<=.78*.78

func can_moor_barge() -> bool:
	return at_barge_moor() and bag[COAST.BARGE_ANCHOR]>0

func moor_barge() -> bool:
	if not can_moor_barge():
		return false
	bag[COAST.BARGE_ANCHOR] -= 1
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
	if relay_open() and position.distance_squared_to(COAST.RELAY) <= radius_sq:
		return Port.RELAY
	if crane and not crane_repair_hold and _crane_intake(radius):
		return Port.CRANE
	return Port.NONE

func start_crane() -> bool:
	if crane or zone != 3 or energy <= 0 or phase != "day" or tool < 3 or not near(COAST.CRANE) or crew_parts() != 4:
		return false
	crane = true
	# Repairing the crane underfoot is not an instruction to sell this sack.
	crane_repair_hold = kg()>0 and _crane_intake()
	_emit("crane")
	return true

func tick(dt: float) -> void:
	if dt>0 and is_finite(dt):
		boost_left = maxf(0,boost_left-dt) if phase=="day" else 0.0
		boost_wait = maxf(0,boost_wait-dt)
		magnet_time = maxf(0,magnet_time-dt) if phase=="day" else 0.0
		magnet_interval = maxf(0,magnet_interval-dt)
		magnet_cooldown = maxf(0,magnet_cooldown-dt)
	if not is_finite(dt) or dt <= 0:
		return
	elapsed += dt
	hit_cooldown = maxf(0,hit_cooldown-dt)
	if phase == "day" and cash_claim > 0:
		settle_cash_claim()
	if phase == "day" and energy > 0 and kg() == 0 and mass_pending == 0 and best_site() < 0:
		stock[0] = 3
	if phase == "day" and workers > 0:
		_worker_tick(minf(dt,.25))
		if workers==2 and (second_focus!=WORKER_SUPPORT or worker_has_freight(true)):
			_worker_tick(minf(dt,.25),true)
	_tick_press(dt)
	if phase == "night":
		var previous := night_clock
		night_clock = minf(Raids.END_TIME,night_clock+dt)
		while wave_cursor < raid_schedule.size():
			if previous < warn_after() and night_clock >= warn_after() and not deterred:
				_emit("warning",night_damage())
			_defend_raid()
			if night_clock < threat_at():
				break
			var stopped := deterred
			repelled_waves += int(stopped)
			var stolen := 0 if stopped else _rob_vault()
			# Resuming an older night can never reconstruct already resolved waves.
			if night_waves.size()==wave_cursor:
				night_waves.append(-1 if stopped else stolen)
			# One pending parcel, never a pile of rewards from repeated waves.
			if stopped and not raid_salvage:
				raid_salvage = true
				raid_salvage_till = raid_target()==SHOP
			_emit("theft",stolen,1 if stopped else 0)
			wave_cursor += 1
			attacked = wave_cursor == raid_schedule.size()
			deterred = false
			raid_hp = raid_max_hp()
			defense_spent = 0
		if night_clock >= Raids.END_TIME:
			last_shift = {"shift":day,"kg":day_mass,"stolen":night_theft,"repelled":repelled_waves}
			if night_waves.size()==raid_schedule.size() and not night_waves.is_empty():
				last_shift["waves"] = night_waves.duplicate()
				for i in range(raid_schedule.size()):
					if raid_target(i-wave_cursor)==SHOP:
						last_shift["till_wave"] = i
						break
			night_waves.clear()
			repelled_waves = 0
			phase = "day"
			day += 1
			night_clock = 0
			day_mass = 0
			energy = Energy.MAX_ENERGY
			wave_cursor = 0
			raid_schedule.clear()
			attacked = false
			raid_hp = 0
			player_hp = 3
			defense_spent = 0
			_restock_at_dawn()
			_emit("dawn",night_theft)

# An already-fed relay load keeps its own clock while the player visits the shop.
# No other part of the day advances in that modal.
func tick_relay_at_shop(dt: float) -> bool:
	if phase!="day" or batch_port!=Port.RELAY or mass_pending<=0 or not near(SHOP) or not is_finite(dt) or dt<=0:
		return false
	_tick_press(dt)
	return mass_pending==0

func _tick_press(dt: float) -> void:
	if mass_pending > 0:
		process_left = maxf(0.0,process_left-dt)
		if process_left <= .0001:
			var earned := money_pending
			mass_total += mass_pending
			day_mass += mass_pending
			wear_kg += mass_pending
			@warning_ignore("integer_division")
			var worn: int = wear_kg/18
			integrity = maxi(35,integrity-worn)
			wear_kg %= 18
			var credited := _credit(earned)
			var origin := batch_port
			mass_pending = 0
			money_pending = 0
			batch_port = Port.NONE
			if intro_step < Intro.BOOTS:
				intro_step = Intro.BOOTS
			_emit("sold",credited,origin)

func can_assign_worker(part: int, second := false) -> bool:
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
	if not can_dispatch_worker() or (second and workers!=2) or worker_freight>=0 or not freight_problem(part).is_empty():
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
	if not can_dispatch_worker() or worker_freight<0:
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
	return int(PARTS[part][1])+stored()<=storage_capacity()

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
		return "Sin espacio en almacén"
	return ""

func _freight_site(part: int) -> int:
	return freight_source(part) if freight_problem(part).is_empty() else -1

static func freight_route(source: int) -> PackedVector2Array:
	var site: Array = SITE_DATA[source]
	var pile := Vector2(site[1],site[2])
	return PackedVector2Array([STASH,Vector2(-.15,4.2),Vector2(-.15,pile.y),pile.move_toward(Vector2(-.15,pile.y),.72)])

static func freight_duration(source: int) -> float:
	var route := freight_route(source)
	var distance := 0.0
	for i in range(1,route.size()):
		distance += route[i-1].distance_to(route[i])
	return maxf(14.0,2.0*distance/3.0)

func worker_interval(second := false) -> float:
	if worker_has_freight(second):
		return freight_duration(freight_source(worker_freight))
	return 8.5 if not second and workers==2 and second_focus==WORKER_SUPPORT and not worker_has_freight(true) else 14.0

func worker_site(second := false) -> int:
	if phase!="day" or workers<(2 if second else 1):
		return -1
	if worker_has_freight(second):
		return _freight_site(worker_freight)
	if second and second_focus==WORKER_SUPPORT:
		return -1
	var focus := second_focus if second else worker_focus
	var room := storage_capacity()-stored()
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
	var interval := worker_interval(second)
	var freighting := worker_has_freight(second)
	if freighting and _freight_site(worker_freight)<0:
		# A stocked shipment can wait where it is; it reserves neither space nor stock.
		if freight_waits_for_space(second):
			return
		if second:
			second_clock = 0.0
		else:
			worker_clock = 0.0
		return
	var clock := minf(interval,(second_clock if second else worker_clock)+dt)
	if clock>=interval:
		# The second trip is resolved after the first against remaining stock and space.
		var index := worker_site(second)
		if index>=0:
			stock[index] -= 1
			warehouse[sites[index].part] += 1
			clock = 0.0
			if freighting:
				var delivered := worker_freight
				_clear_worker_freight()
				_emit("worker_freight",delivered)
	if second:
		second_clock = clock
	else:
		worker_clock = clock

func can_work(index: int, reach_check := true) -> bool:
	if phase != "day" or energy <= 0 or index < 0 or index >= sites.size() or stock[index] <= 0:
		return false
	var d: Dictionary = sites[index]
	var item: Array = PARTS[d["part"]]
	return d["zone"] <= zone and item[3] <= tool and item[1]+kg() <= capacity() and (not reach_check or position.distance_to(piece_at(index))<=maxf(REACH,pickup_radius()))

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
	var found := -1
	var distance: float = pickup_radius()
	for i in range(sites.size()):
		if not can_work(i,false):
			continue
		var candidate: float = position.distance_to(piece_at(i))
		if candidate <= distance:
			distance = candidate
			found = i
	return found

func best_site(kind := -1) -> int:
	var found := -1
	var score := 0.0
	for i in range(sites.size()):
		if not can_work(i,false):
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
	return Energy.seconds(float(PARTS[kind][4]),tool,energy,efficiency,kind)

func reset_work() -> void:
	focus_site = -1
	work_elapsed = 0

func unload_if_ready() -> int:
	# Leave room beside the machine to open maintenance without selling repair stock.
	if crane_repair_hold and not _crane_intake():
		crane_repair_hold = false
	return feed(STEP_INTAKE_RADIUS)

func feed(radius := REACH) -> int:
	var port := _port_at(radius)
	if phase != "day" or energy <= 0 or port == Port.NONE or mass_pending > 0:
		return 0
	var mass := kg()
	return 0 if mass==0 else _begin_feed(port,mass,_sale_amount(port))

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

func _begin_feed(port: int,mass: int,value: int,keep_kit := false) -> int:
	if mass<=0:
		return 0
	mass_pending = mass
	batch_port = port
	money_pending = value
	process_left = _batch_duration(mass)
	bag.fill(0)
	if keep_kit:
		bag[1] = 1
		bag[2] = 1
	_emit("fed",mass,port)
	return mass

func nearby_sale_quote() -> Dictionary:
	if phase!="day" or energy<=0 or mass_pending>0 or kg()==0:
		return {}
	var port := Port.NONE
	var radius_sq := 2.10*2.10
	if position.distance_squared_to(SCALE)<=radius_sq:
		port = Port.MAIN
	elif relay_open() and position.distance_squared_to(COAST.RELAY)<=radius_sq:
		port = Port.RELAY
	elif crane and position.distance_squared_to(COAST.CRANE)<=radius_sq:
		port = Port.CRANE
	if port==Port.NONE:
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
	return Cabin.beside_cot(room_position) if indoors else position.distance_squared_to(REST) <= .74*.74

func rest_if_ready(dt: float) -> bool:
	if not can_close() or not at_bed():
		rest_seconds = 0
		return false
	rest_seconds += minf(.25,maxf(0,dt))
	if rest_seconds < .34:
		return false
	return close_shift()

func close_shift() -> bool:
	if not can_close() or not at_bed():
		return false
	rest_seconds = 0
	if indoors:
		leave_cabin()
	phase = "night"
	night_clock = 0
	raid_schedule = Raids.plan(day,zone)
	night_waves.clear()
	wave_cursor = 0
	damaged = 0
	night_theft = 0
	repelled_waves = 0
	player_hp = 3
	raid_hp = raid_max_hp()
	defense_spent = 0
	hit_cooldown = 0
	attacked = false
	deterred = false
	reset_work()
	_emit("closed",day)
	return true

func _take_repair_piece(i: int) -> void:
	if warehouse[i]>0:
		warehouse[i] -= 1
	else:
		bag[i] -= 1

func repair(mode := "quick") -> bool:
	if not can_repair(mode):
		return false
	var gain := repair_gain(mode)
	if mode=="service":
		_take_repair_piece(1)
		_take_repair_piece(2)
	else:
		_take_repair_piece(repair_piece())
	process_left = repair_batch_time(gain)
	integrity += gain
	_emit("repaired",gain)
	return true

func price(command: String) -> int:
	match command:
		"tool": return COST_TOOL[tool+1] if tool < 3 else -1
		"pack": return COST_PACK[pack+1] if pack < 3 else -1
		"boots": return COST_BOOTS[boots+1] if boots < 3 else -1
		"maul": return [125,440,1200][maul] if maul<3 else -1
		"boost": return [190,620,1350][boost] if boost<3 else -1
		"belt": return COST_BELT[belt+1] if belt < 2 else -1
		"zone": return COST_ZONE[zone+1] if zone < 3 else -1
		"lights": return -1 if lights else 120
		"fence": return -1 if fence else 390
		"alarm": return -1 if alarm else 780
		"fortified": return -1 if fortified else 920
		"efficiency": return COST_EFFICIENCY[efficiency+1] if efficiency < 2 else -1
		"dog": return -1 if dog else 280
		"worker": return COST_WORKER[workers+1] if workers < 2 else -1
		"vending": return -1 if vending else VENDING_COST
		"baton": return -1 if baton else 380
		"trap": return -1 if trap else 520
		"foam": return -1 if foam else 780
		"turret": return -1 if turret else 1450
		_: return -1

func requirement(command: String) -> String:
	if intro_step < Intro.DONE and command != "boots":
		return "Primero, las botas"
	if intro_step < Intro.BOOTS:
		return "Haz tu primera venta"
	var p := price(command)
	if p < 0:
		return "Completado"
	if command == "vending" and (zone < 1 or day < 3):
		return "Taller abierto · Turno 3"
	if command == "baton" and day < 2:
		return "Turno 2"
	if command == "trap" and (zone < 1 or day < 3):
		return "Taller abierto · Turno 3"
	if command == "foam" and (zone < 2 or day < 4):
		return "Muelle abierto · Turno 4"
	if command == "turret" and (zone < 2 or day < 5):
		return "Muelle abierto · Turno 5"
	if command == "tool" and tool > zone:
		return "Abre primero " + AREAS[tool]
	if command == "zone":
		if tool < zone+1:
			return "Necesitas " + TOOLS[zone+1]
		if zone == 0 and mass_total < 20:
			return "Procesa %d kg más" % (20-mass_total)
		if zone == 1 and mass_total < 100:
			return "Taller: 100 kg procesados"
		if zone == 2 and (mass_total < 445 or day < 4):
			return "Muelle: 445 kg y día 4"
	if command == "alarm" and not lights:
		return "Instala el foco primero"
	if command == "fortified" and (not fence or zone < 2):
		return "Instala vallas y abre el Muelle"
	if command == "worker":
		if zone < workers+1:
			return "Abre " + AREAS[workers+1]
		if day < 2:
			return "Completa la primera noche"
	if cash < p:
		return "Faltan $%d" % (p-cash)
	return ""

func buy(command: String) -> bool:
	if phase != "day" or energy <= 0 or not requirement(command).is_empty():
		return false
	if not (at_gate() if command=="zone" else near(SHOP)):
		return false
	cash -= price(command)
	match command:
		"maul": maul += 1
		"boost": boost += 1
		"tool": tool += 1
		"pack": pack += 1
		"boots":
			boots += 1
			intro_step = Intro.DONE
		"belt": belt += 1
		"lights": lights = true
		"fence": fence = true
		"alarm": alarm = true
		"fortified": fortified = true
		"efficiency": efficiency += 1
		"dog": dog = true
		"worker": workers += 1
		"vending": vending = true
		"baton": baton = true
		"trap": trap = true
		"foam": foam = true
		"turret": turret = true
		"zone": zone += 1
	_emit("gate" if command == "zone" else "upgrade",zone if command == "zone" else 0)
	return true

func near_vending() -> bool:
	return vending and position.distance_squared_to(VEND) <= 1.10*1.10

func can_drink() -> bool:
	return phase == "day" and near_vending() and energy < Energy.MAX_ENERGY and cash >= DRINK_COST

func drink() -> bool:
	if not can_drink():
		return false
	var gain := mini(DRINK_ENERGY,Energy.MAX_ENERGY-energy)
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
	return phase=="day" and energy>0 and near(STASH)

func at_dispatch() -> bool:
	return zone==3 and projects["dispatch"] and phase=="day" and energy>0 and near(COAST.DISPATCH)

func can_move_warehouse_piece(part: int, into_storage: bool) -> bool:
	if part<0 or part>=bag.size() or not (_can_use_warehouse() or (into_storage and at_dispatch())):
		return false
	var source: Array[int] = bag if into_storage else warehouse
	var space := storage_capacity()-stored() if into_storage else capacity()-kg()
	return source[part]>0 and space>=int(PARTS[part][1])

func move_warehouse_piece(part: int, into_storage: bool) -> bool:
	if not can_move_warehouse_piece(part,into_storage):
		return false
	if into_storage:
		bag[part] -= 1
		warehouse[part] += 1
	else:
		warehouse[part] -= 1
		bag[part] += 1
	_emit("stored" if into_storage else "withdrawn",1,part)
	return true

func _stash_plan() -> Dictionary:
	var plan := {}
	if not (_can_use_warehouse() or at_dispatch()):
		return plan
	var available := storage_capacity()-stored()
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
		warehouse[part] += accepted
		moved += accepted
	if moved:
		_emit("stored",moved)
	return moved

func can_keep_review_kit() -> bool:
	return service_jig or (workers>0 and worker_focus==WORKER_KIT) or (workers==2 and second_focus==WORKER_KIT)

func _withdraw_plan(keep_review_kit: bool) -> Dictionary:
	var plan := {}
	if not _can_use_warehouse() or (keep_review_kit and not can_keep_review_kit()):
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
	if not near(STASH) or not order_available():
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
		"cleared":cleared,"maul":maul,"boost":boost,"boost_wait":boost_wait,
		"cabin":[room_position.x,room_position.y] if indoors else [],
		"magnet_cooldown":magnet_cooldown,"field_seed":field.seed_value,"field_masks":field.saved_masks if field.points.is_empty() else Array(field.masks),
		"version":VERSION,"stock":stock.duplicate(),"bag":bag.duplicate(),"warehouse":warehouse.duplicate(),"orders":orders.duplicate(),
		"cash":cash,"cash_claim":cash_claim,"intro_step":intro_step,"zone":zone,"tool":tool,"pack":pack,"boots":boots,"belt":belt,"lights":lights,"fence":fence,"alarm":alarm,
		"day":day,"phase":phase,"night":night_clock,"raid_hp":raid_hp,"player_hp":player_hp,"defense_spent":defense_spent,"night_theft":night_theft,"repelled_waves":repelled_waves,"last_shift":last_shift.duplicate(true),"night_waves":night_waves.duplicate(),"raid_salvage":raid_salvage,"raid_salvage_till":raid_salvage_till,"hit_cooldown":hit_cooldown,"integrity":integrity,"wear_kg":wear_kg,"attacked":attacked,"deterred":deterred,"elapsed":elapsed,
		"x":position.x,"z":position.y,"mass_total":mass_total,"day_mass":day_mass,"mass_pending":mass_pending,
		"money_pending":money_pending,"batch_port":batch_port,"process_left":process_left,"jobs_done":jobs_done,"damaged":damaged,"reduced":reduced,"muted":muted,"projects":projects.duplicate(),
		"energy":energy,"efficiency":efficiency,"dog":dog,"vending":vending,"baton":baton,"trap":trap,"trap_placement":trap_placement,"foam":foam,"turret":turret,"workers":workers,"fortified":fortified,
		"worker_clock":worker_clock,"worker_freight":worker_freight,"worker_freight_site":worker_freight_site,"worker_freight_second":worker_freight_second,"worker_focus":worker_focus,"second_focus":second_focus,"second_clock":second_clock,"visitor_done":visitor_done,"service_jig":service_jig,"workshop_order_done":workshop_order_done,"wave_cursor":wave_cursor,"salvage":salvage,"crane":crane,"crane_repair_hold":crane_repair_hold,"barge_state":barge_state,"music_muted":music_muted,"fast_render":fast_render,
	}

func restore(data: Dictionary) -> bool:
	if not _int(data.get("version"),1,VERSION) or data.get("phase") not in ["day","night"]:
		return false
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
	var saved_intro: Variant = data.get("intro_step",Intro.DONE)
	if not _int(saved_intro,Intro.PICK,Intro.DONE):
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
	if saved_crane and (int(saved_salvage) & 15) != 15:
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
	for key in ["lights","fence","alarm","attacked","deterred","reduced","muted"]:
		if not data.get(key) is bool:
			return false
	for key in ["night","elapsed","x","z","process_left"]:
		if not _finite(data.get(key)):
			return false
	if data["integrity"] < 35 or data["integrity"] > 100 or data["day"] < 1:
		return false
	if data["zone"] > 3 or data["tool"] > 3 or data["pack"] > 3 or data["boots"] > 3 or data["belt"] > 2:
		return false
	if data["night"] < 0 or data["night"] > 8.2 or data["process_left"] < 0 or data["elapsed"] < 0:
		return false
	var legal_deck: bool = data["zone"]==3 and int(saved_barge)>0 and COAST.barge_lane(float(data["x"]))
	var lower: float = COAST.BARGE_END if legal_deck else (-42.0 if data["zone"]==3 else 3.0-9.5*int(data["zone"]))
	if absf(data["x"])>COAST.WIDTH or data["z"]<lower or data["z"]>COAST.SOUTH:
		return false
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
	var saved_energy = data.get("energy",Energy.MAX_ENERGY)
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
	if not _int(saved_energy,0,Energy.MAX_ENERGY) or not _int(saved_efficiency,0,2) or not _int(saved_workers,0,2) or not _finite(saved_worker_clock) or saved_worker_clock < 0 or saved_worker_clock > max_worker_clock:
		return false
	var saved_second: Variant = data.get("second_focus",WORKER_SUPPORT)
	var saved_second_clock: Variant = data.get("second_clock",0.0)
	if not _int(saved_second,WORKER_SUPPORT,WORKER_ORDER) or int(saved_second) not in SECOND_FOCUS or not _finite(saved_second_clock) or saved_second_clock<0 or saved_second_clock>(freight_clock if saved_freight_second else 14.0):
		return false
	if (saved_second!=WORKER_SUPPORT and (saved_workers!=2 or saved_second==saved_focus)) or (saved_second==WORKER_SUPPORT and not saved_freight_second and saved_second_clock!=0):
		return false
	for key in ["dog","fortified","raid_salvage","raid_salvage_till","visitor_done","service_jig","workshop_order_done","music_muted","fast_render","vending","baton","trap","foam","turret"]:
		if not data.get(key,false) is bool:
			return false
	var saved_placement: Variant = data.get("trap_placement",TrapPlacement.SPLIT)
	if not _int(saved_placement,TrapPlacement.SPLIT,TrapPlacement.TILL):
		return false
	if int(saved_placement)!=TrapPlacement.SPLIT and (not data.get("trap",false) or data["zone"]!=3 or data["day"]<6):
		return false
	if data.get("raid_salvage_till",false) and (not data.get("raid_salvage",false) or data["zone"]!=3 or data["day"]<6):
		return false
	if data.get("service_jig",false) and not data.get("workshop_order_done",false):
		return false
	var schedule: Array[Dictionary] = []
	if data["phase"] == "night":
		schedule = Raids.plan(int(data["day"]),int(data["zone"]))
	var legacy_cursor := 0
	for wave in schedule:
		if float(wave["at"]) <= float(data["night"]):
			legacy_cursor += 1
	var saved_report: Variant = data.get("last_shift",{})
	if not saved_report is Dictionary:
		return false
	if not saved_report.is_empty() and (saved_report.size()!=(4+int(saved_report.has("waves"))+int(saved_report.has("till_wave"))) or
		not _int(saved_report.get("shift"),1,int(data["day"])-1) or
		not _int(saved_report.get("kg"),0,1000000000) or
		not _int(saved_report.get("stolen"),0,1000000000) or
		not _int(saved_report.get("repelled"),0,8)):
		return false
	if saved_report.has("waves") and not _wave_totals(saved_report["waves"],
			Raids.plan(int(saved_report["shift"]),0).size(),int(saved_report["stolen"]),int(saved_report["repelled"])):
		return false
	if saved_report.has("till_wave"):
		var sequence := Raids.plan(int(saved_report["shift"]),0)
		var till: Variant = saved_report["till_wave"]
		if data["zone"]!=3 or int(saved_report["shift"])<6 or not saved_report.has("waves") or not _int(till,0,sequence.size()-1) or sequence[int(till)].kind!=Raids.RUNNER:
			return false
	var defeated: Variant = data.get("repelled_waves",0)
	if not _int(defeated,0,legacy_cursor):
		return false
	var saved_cursor = data.get("wave_cursor",legacy_cursor)
	if not _int(saved_cursor,0,schedule.size()) or int(saved_cursor) != legacy_cursor:
		return false
	var saved_waves: Variant = data.get("night_waves",[])
	if not saved_waves is Array or (not saved_waves.is_empty() and
			not _wave_totals(saved_waves,int(saved_cursor),data.get("night_theft",0),int(defeated))):
		return false
	salvage = int(saved_salvage)
	crane = saved_crane
	barge_state = int(saved_barge)
	for entry: Array in [["cash_claim",0,1000000000],["wear_kg",0,17],["raid_hp",0,4],["player_hp",3,3],["defense_spent",0,31],["night_theft",0,1000000000]]:
		if not _int(data.get(entry[0],entry[1]),0,entry[2]):
			return false
	var saved_hit: Variant = data.get("hit_cooldown",0)
	if not _finite(saved_hit) or saved_hit<0 or saved_hit>.28:
		return false
	energy = int(saved_energy)
	efficiency = int(saved_efficiency)
	dog = data.get("dog",false)
	vending = data.get("vending",false)
	baton = data.get("baton",false)
	trap = data.get("trap",false)
	trap_placement = int(saved_placement)
	foam = data.get("foam",false)
	turret = data.get("turret",false)
	player_hp = int(data.get("player_hp",3))
	defense_spent = int(data.get("defense_spent",0))
	night_theft = int(data.get("night_theft",0))
	raid_salvage = data.get("raid_salvage",false)
	raid_salvage_till = data.get("raid_salvage_till",false)
	hit_cooldown = float(saved_hit)
	workers = int(saved_workers)
	worker_clock = float(saved_worker_clock)
	worker_freight = int(saved_freight)
	worker_freight_site = int(saved_source)
	worker_freight_second = saved_freight_second
	worker_focus = int(saved_focus)
	second_focus = int(saved_second)
	second_clock = float(saved_second_clock)
	fortified = data.get("fortified",false)
	visitor_done = data.get("visitor_done",false)
	workshop_order_done = data.get("workshop_order_done",false)
	service_jig = data.get("service_jig",false)
	raid_schedule = schedule
	wave_cursor = int(saved_cursor)
	projects = saved_projects.duplicate()
	stock.assign(data["stock"])
	bag.assign(data["bag"])
	warehouse.assign(data["warehouse"])
	orders.assign(data["orders"])
	cash = mini(int(data["cash"]),VAULT_CAPACITY[int(data["zone"])])
	cash_claim = int(data.get("cash_claim",0))+int(data["cash"])-cash
	intro_step = int(saved_intro)
	zone = int(data["zone"])
	tool = int(data["tool"])
	pack = int(data["pack"])
	boots = int(data["boots"])
	maul = int(data.maul) if _int(data.get("maul"),0,3) else 0
	boost = int(data.boost) if _int(data.get("boost"),0,3) else 0
	boost_wait = clampf(data.boost_wait,0,5) if _finite(data.get("boost_wait")) else 0.
	boost_left = 0.
	belt = int(data["belt"])
	lights = data["lights"]
	fence = data["fence"]
	alarm = data["alarm"]
	day = int(data["day"])
	phase = data["phase"]
	night_clock = float(data["night"])
	integrity = int(data["integrity"])
	wear_kg = int(data.get("wear_kg",0))
	attacked = not raid_schedule.is_empty() and wave_cursor >= raid_schedule.size()
	deterred = data["deterred"] if wave_cursor == 0 or data.has("wave_cursor") else false
	raid_hp = 0 if phase=="day" or deterred else clampi(int(data.get("raid_hp",raid_max_hp())),0,raid_max_hp())
	elapsed = float(data["elapsed"])
	position = Vector2(data["x"],data["z"])
	crane_repair_hold = saved_crane_hold and crane and kg()>0 and _crane_intake()
	mass_total = int(data["mass_total"])
	day_mass = int(data["day_mass"])
	mass_pending = int(data["mass_pending"])
	batch_port = int(saved_port)
	money_pending = int(data["money_pending"])
	process_left = float(data["process_left"])
	jobs_done = int(data["jobs_done"])
	damaged = int(data["damaged"])
	last_shift.clear()
	for key: String in saved_report:
		if key != "waves":
			last_shift[key] = int(saved_report[key])
	if saved_report.has("waves"):
		var wave_amounts: Array[int] = []
		for value: Variant in saved_report["waves"]:
			wave_amounts.append(int(value))
		last_shift["waves"] = wave_amounts
	night_waves.clear()
	for value: Variant in saved_waves:
		night_waves.append(int(value))
	repelled_waves = int(defeated)
	reduced = data["reduced"]
	fast_render = data.get("fast_render",false)
	muted = data["muted"]
	music_muted = data.get("music_muted",false)
	cleared = int(data.cleared) if _int(data.get("cleared"),0,(1<<Wrecks.CENTERS.size())-1) else 0
	var room: Variant = data.get("cabin",[])
	indoors = false
	if phase=="day" and room is Array and room.size()==2 and _finite(room[0]) and _finite(room[1]):
		var saved_at := Vector2(room[0],room[1])
		enter_cabin()
		if Cabin.valid_position(saved_at):
			room_position = saved_at
	if _finite(data.get("magnet_cooldown")):
		magnet_cooldown = clampf(data.magnet_cooldown,0,6)
	if _int(data.get("field_seed"),1,2147483646):
		field.seed_value = int(data.field_seed)
		if data.get("field_masks") is Array and data.field_masks.size()==sites.size():
			field.saved_masks = data.field_masks.duplicate()
	reset_work()
	return true

func _wave_totals(values: Variant,count: int,stolen: Variant,repelled: int) -> bool:
	if not values is Array or values.size()!=count or not _int(stolen,0,1000000000):
		return false
	var debit := 0
	var stopped := 0
	for v: Variant in values:
		if not _int(v,-1,1000000000):
			return false
		debit += maxi(0,int(v))
		stopped += int(v==-1)
	return debit==int(stolen) and stopped==repelled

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
	for i in range(stock.size()):
		if sites[i]["zone"] <= zone:
			var limit: int = sites[i]["limit"]
			stock[i] = mini(limit,stock[i]+ceili(limit*.5))
func _emit(event: String,value := 0,part := -1) -> void:
	serial += 1
	state_event = event
	event_value = value
	event_part = part
