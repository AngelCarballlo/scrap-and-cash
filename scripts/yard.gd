extends RefCounted

const COAST := preload("res://scripts/coast.gd")
const Projects := preload("res://scripts/yard_projects.gd")
const Energy := preload("res://scripts/yard_energy.gd")
const Raids := preload("res://scripts/yard_raids.gd")

const SCALE := Vector2(-2.8,8.0)
const SHOP := Vector2(3.2,8.2)
enum Port { NONE = -1, MAIN, RELAY, CRANE }
enum Intro { PICK, SELL, BOOTS, DONE }
const INTRO_GOAL := 500

const STASH := Vector2(-3.4,4.2)
const INTRUDER := Vector2(2.6,6.6)
const VISITOR := Vector2(3.9,5.25)
const VISITOR_REWARD := 185
const VISITOR_NEEDS := {1:2,4:1}
const HOME := Vector2(0,8.7)
const REACH := 1.65
const VERSION := 2
const AREAS := ["Entrada","Taller","Muelle","Dársena"]
const TOOLS := ["Manos","Palanca","Cizalla","Pinza hidráulica"]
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
	[0,-4.2,6.4,9],[1,-.1,5.3,6],[2,4.4,6.0,6],[0,2.1,3.8,8],[3,4.6,3.7,4],[1,-1.7,3.8,6],
	[4,-4.5,1.45,7],[5,4.5,1.0,6],[3,-3,-1.4,7],[4,2.5,-1.6,7],[2,-4,-4.7,7],[5,3.5,-4.7,6],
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
const COST_BOOTS := [0,INTRO_GOAL,950]
const COST_BELT := [0,170,600]
const COST_ZONE := [0,215,1450,7600]
const COST_EFFICIENCY := [0,160,540]
const COST_WORKER := [0,420,1100]
var sites: Array[Dictionary] = []
var stock: Array[int] = []
var bag: Array[int] = []
var warehouse: Array[int] = []
var orders: Array[int] = [0,0,0,0]
var cash := 0
var intro_step: int = Intro.DONE
var zone := 0
var tool := 0
var pack := 0
var boots := 0
var belt := 0
var lights := false
var fence := false
var alarm := false
var fortified := false
var dog := false
var workers := 0
var worker_clock := 0.0
var visitor_done := false
var energy := Energy.MAX_ENERGY
var efficiency := 0
var wave_cursor := 0
var raid_schedule: Array[Dictionary] = []
var day := 1
var phase := "day"
var night_clock := 0.0
var integrity := 100
var attacked := false
var deterred := false
var elapsed := 0.0
var position := HOME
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
var projects: Dictionary = {"sorter":false,"reinforce":false,"dispatch":false}
var reduced := false
var muted := false
var music_muted := false
var salvage := 0
var crane := false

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
	return 4.25 + (1.22 if boots>0 else 0.0) + (.68 if boots>1 else 0.0) - .35*float(kg())/capacity()
func throughput() -> float:
	return (3.15 + .85*belt + (Projects.SORTER_THROUGHPUT if projects["sorter"] else 0.0)) * (.44 + .56*integrity/100.0)
func gate_z() -> float:
	return -42.0 if zone == 3 else 3.0 - 9.5*zone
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
func is_warning() -> bool:
	return phase == "night" and not raid_current().is_empty() and night_clock >= warn_after() and not attacked and not deterred
func night_damage() -> int:
	return maxi(0,Raids.damage_for(raid_current(),lights,fence,alarm,fortified)-(Projects.REINFORCE_DAMAGE_BLOCK if projects["reinforce"] else 0))
func can_repair() -> bool:
	return phase == "day" and near(SCALE) and integrity < 100 and (bag[0] > 0 or bag[1] > 0 or bag[2] > 0)

func walk(direction: Vector2,dt: float) -> void:
	if not direction.is_finite() or not is_finite(dt) or dt <= 0.0:
		return
	position += direction.limit_length() * speed() * minf(dt,.25)
	position.x = clampf(position.x,-COAST.WIDTH,COAST.WIDTH)
	position.y = clampf(position.y, gate_z()+.35,COAST.SOUTH)

# Game input calls this on each moving step. A fresh pass takes scrap immediately.
func walk_and_collect(direction: Vector2,dt: float) -> void:
	var previous := position
	walk(direction,dt)
	if position.is_equal_approx(previous):
		return
	if recover() >= 0:
		return
	var index := nearest_site()
	if index < 0:
		reset_work()
		return
	if focus_site != index:
		focus_site = index
		work_elapsed = work_duration(index)
	work(index,dt,tool+1)

func recover() -> int:
	if phase != "day":
		return -1
	for i in range(COAST.CACHES.size()):
		var cache: Array = COAST.CACHES[i]
		var bit := 1 << i
		if salvage & bit or cache[1] > zone or position.distance_squared_to(cache[0]) > 1.0:
			continue
		salvage |= bit
		cash += int(cache[2])
		_emit("salvage",int(cache[2]),i)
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

func _port_at(radius: float) -> int:
	var radius_sq := radius*radius
	if position.distance_squared_to(SCALE) <= radius_sq:
		return Port.MAIN
	if relay_open() and position.distance_squared_to(COAST.RELAY) <= radius_sq:
		return Port.RELAY
	if crane and position.distance_squared_to(COAST.CRANE) <= radius_sq:
		return Port.CRANE
	return Port.NONE

func start_crane() -> bool:
	if crane or zone != 3 or phase != "day" or tool < 3 or not near(COAST.CRANE) or crew_parts() != 4:
		return false
	crane = true
	_emit("crane")
	return true

func tick(dt: float) -> void:
	if not is_finite(dt) or dt <= 0:
		return
	elapsed += dt
	if phase == "day" and kg() == 0 and mass_pending == 0 and best_site() < 0:
		stock[0] = 3
	if phase == "day" and workers > 0:
		_worker_tick(minf(dt,.25))
	if mass_pending > 0:
		process_left = maxf(0.0,process_left-dt)
		if process_left <= .0001:
			var earned := money_pending
			mass_total += mass_pending
			day_mass += mass_pending
			cash += earned
			var origin := batch_port
			mass_pending = 0
			money_pending = 0
			batch_port = Port.NONE
			if intro_step < Intro.BOOTS:
				intro_step = Intro.BOOTS
			_emit("sold",earned,origin)
	if phase == "night":
		var previous := night_clock
		night_clock = minf(Raids.END_TIME,night_clock+dt)
		while wave_cursor < raid_schedule.size():
			if previous < warn_after() and night_clock >= warn_after() and not deterred:
				_emit("warning",night_damage())
			if night_clock < threat_at():
				break
			var prior := integrity
			if not deterred:
				integrity = maxi(35,integrity-night_damage())
			var suffered := prior-integrity
			damaged += suffered
			_emit("attack",suffered)
			wave_cursor += 1
			attacked = wave_cursor == raid_schedule.size()
			deterred = false
		if night_clock >= Raids.END_TIME:
			phase = "day"
			day += 1
			night_clock = 0
			day_mass = 0
			energy = Energy.MAX_ENERGY
			wave_cursor = 0
			raid_schedule.clear()
			attacked = false
			_restock_at_dawn()
			_emit("dawn",damaged)

func _worker_tick(dt: float) -> void:
	var interval := 14.0 if workers == 1 else 8.5
	worker_clock = minf(interval,worker_clock + dt)
	if worker_clock < interval:
		return
	var room := storage_capacity()-stored()
	for i in range(6):
		var part: int = sites[i]["part"]
		if part < 3 and stock[i] > 0 and int(PARTS[part][1]) <= room:
			stock[i] -= 1
			warehouse[part] += 1
			worker_clock = 0.0
			return

func can_work(index: int, reach_check := true) -> bool:
	if phase != "day" or index < 0 or index >= sites.size() or stock[index] <= 0:
		return false
	var d: Dictionary = sites[index]
	var item: Array = PARTS[d["part"]]
	return d["zone"] <= zone and item[3] <= tool and item[1]+kg() <= capacity() and (not reach_check or near(d["at"]))

func nearest_site() -> int:
	var found := -1
	var distance: float = TOOL_REACH[tool]
	for i in range(sites.size()):
		if not can_work(i,false):
			continue
		var candidate: float = position.distance_to(sites[i]["at"])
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
	bag[kind] += count
	energy = maxi(0,energy-count*Energy.cost(kind,efficiency))
	stock[index] -= count
	work_elapsed = 0
	pickup_origin = sites[index]["at"]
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
	return feed(.92)

func feed(radius := REACH) -> int:
	var port := _port_at(radius)
	if phase != "day" or port == Port.NONE or mass_pending > 0:
		return 0
	var m := kg()
	if m == 0:
		return 0
	mass_pending = m
	batch_port = port
	money_pending = (_value(bag)*(100+6*belt+(25 if port == Port.CRANE else 0)+(Projects.SORTER_SALE_BONUS if projects["sorter"] else 0)))/100
	# Starter commission is included in the invoice; it ends at the boots target.
	if intro_step < Intro.DONE and cash < INTRO_GOAL:
		var premium := 190 if intro_step < Intro.BOOTS else money_pending*2
		money_pending += mini(premium,maxi(0,INTRO_GOAL-cash-money_pending))
	process_left = maxf(.72,float(m)/throughput())
	bag.fill(0)
	_emit("fed",m,port)
	return m

func close_shift(from_hud := false) -> bool:
	if not can_close() or (not from_hud and not near(SCALE)):
		return false
	if from_hud and not near(SCALE):
		position = SCALE
	phase = "night"
	night_clock = 0
	raid_schedule = Raids.plan(day,zone)
	wave_cursor = 0
	damaged = 0
	attacked = false
	deterred = false
	reset_work()
	_emit("closed",day)
	return true

func deter() -> bool:
	if not is_warning() or not near(raid_anchor()):
		return false
	deterred = true
	_emit("deterred")
	return true

func repair() -> bool:
	if not can_repair():
		return false
	for i in range(3):
		if bag[i] > 0:
			bag[i] -= 1
			var previous := integrity
			integrity = mini(100,integrity + 31 + (Projects.REINFORCE_REPAIR_BONUS if projects["reinforce"] else 0))
			_emit("repaired",integrity-previous)
			return true
	return false

func price(command: String) -> int:
	match command:
		"tool": return COST_TOOL[tool+1] if tool < 3 else -1
		"pack": return COST_PACK[pack+1] if pack < 3 else -1
		"boots": return COST_BOOTS[boots+1] if boots < 2 else -1
		"belt": return COST_BELT[belt+1] if belt < 2 else -1
		"zone": return COST_ZONE[zone+1] if zone < 3 else -1
		"lights": return -1 if lights else 120
		"fence": return -1 if fence else 390
		"alarm": return -1 if alarm else 780
		"fortified": return -1 if fortified else 920
		"efficiency": return COST_EFFICIENCY[efficiency+1] if efficiency < 2 else -1
		"dog": return -1 if dog else 280
		"worker": return COST_WORKER[workers+1] if workers < 2 else -1
		_: return -1

func requirement(command: String) -> String:
	if intro_step < Intro.DONE and command != "boots":
		return "Primero, las botas"
	if intro_step < Intro.BOOTS:
		return "Haz tu primera venta"
	var p := price(command)
	if p < 0:
		return "Completado"
	if command == "tool" and tool > zone:
		return "Abre primero " + AREAS[tool]
	if command == "zone":
		if tool < zone+1:
			return "Necesitas " + TOOLS[zone+1]
		if zone == 0 and mass_total < 20:
			return "Procesa %d kg más" % (20-mass_total)
		if zone == 1 and (orders[1] < 2 or mass_total < 100):
			return "Taller: 2 pedidos y 100 kg procesados"
		if zone == 2 and (orders[2] < 3 or mass_total < 445 or day < 4):
			return "Muelle: 3 pedidos, 445 kg y día 4"
	if command == "alarm" and not lights:
		return "Instala el foco primero"
	if command == "fortified" and (not fence or zone < 2):
		return "Instala vallas y abre el Muelle"
	if command == "worker" and (zone < workers+1 or day < 2):
		return "Abre " + AREAS[workers+1] + " y completa 1 noche"
	if cash < p:
		return "Faltan $%d" % (p-cash)
	return ""

func buy(command: String) -> bool:
	if not near(SHOP) or phase != "day" or not requirement(command).is_empty():
		return false
	cash -= price(command)
	match command:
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
		"zone": zone += 1
	_emit("gate" if command == "zone" else "upgrade",zone if command == "zone" else 0)
	return true

func install_project(id: String) -> bool:
	if not near(SHOP) or phase != "day" or not Projects.install(id,self):
		return false
	_emit("upgrade")
	return true

func order_payout() -> int:
	return (int(order()[2])*(100+(Projects.DISPATCH_ORDER_BONUS if projects["dispatch"] and zone==3 else 0)))/100

func stash_all() -> int:
	if phase != "day" or not near(STASH):
		return 0
	var available := storage_capacity()-stored()
	var moved := 0
	for i in range(bag.size()):
		@warning_ignore("integer_division")
		var accepted := mini(bag[i],available/int(PARTS[i][1]))
		if accepted:
			bag[i] -= accepted
			warehouse[i] += accepted
			available -= accepted*int(PARTS[i][1])
			moved += accepted
	if moved:
		_emit("stored",moved)
	return moved

func withdraw() -> int:
	if phase != "day" or not near(STASH):
		return 0
	var available := capacity()-kg()
	var moved := 0
	for i in range(warehouse.size()-1,-1,-1):
		@warning_ignore("integer_division")
		var accepted := mini(warehouse[i],available/int(PARTS[i][1]))
		if accepted:
			warehouse[i] -= accepted
			bag[i] += accepted
			available -= accepted*int(PARTS[i][1])
			moved += accepted
	if moved:
		_emit("withdrawn",moved)
	return moved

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
	return phase == "day"
func order_available() -> bool:
	return phase == "day" and order_missing().is_empty()
func deliver() -> bool:
	if not near(STASH) or not order_available():
		return false
	var quote := order()
	for i: int in quote[1]:
		var remaining: int = quote[1][i]
		var used := mini(remaining,warehouse[i])
		warehouse[i] -= used
		bag[i] -= remaining - used
	var earned: int = (int(quote[2])*(100+(Projects.DISPATCH_ORDER_BONUS if projects["dispatch"] and zone==3 else 0)))/100
	cash += earned
	jobs_done += 1
	orders[zone] += 1
	_emit("order",earned)
	return true

func visitor_available() -> bool:
	return phase == "day" and day >= 2 and zone >= 1 and not visitor_done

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
	cash += VISITOR_REWARD
	visitor_done = true
	_emit("visitor",VISITOR_REWARD)
	return true

func snapshot() -> Dictionary:
	return {
		"version":VERSION,"stock":stock.duplicate(),"bag":bag.duplicate(),"warehouse":warehouse.duplicate(),"orders":orders.duplicate(),
		"cash":cash,"intro_step":intro_step,"zone":zone,"tool":tool,"pack":pack,"boots":boots,"belt":belt,"lights":lights,"fence":fence,"alarm":alarm,
		"day":day,"phase":phase,"night":night_clock,"integrity":integrity,"attacked":attacked,"deterred":deterred,"elapsed":elapsed,
		"x":position.x,"z":position.y,"mass_total":mass_total,"day_mass":day_mass,"mass_pending":mass_pending,
		"money_pending":money_pending,"batch_port":batch_port,"process_left":process_left,"jobs_done":jobs_done,"damaged":damaged,"reduced":reduced,"muted":muted,"projects":projects.duplicate(),
		"energy":energy,"efficiency":efficiency,"dog":dog,"workers":workers,"fortified":fortified,
		"worker_clock":worker_clock,"visitor_done":visitor_done,"wave_cursor":wave_cursor,"salvage":salvage,"crane":crane,"music_muted":music_muted,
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
	if data["zone"] > 3 or data["tool"] > 3 or data["pack"] > 3 or data["boots"] > 2 or data["belt"] > 2:
		return false
	if data["night"] < 0 or data["night"] > 8.2 or data["process_left"] < 0 or data["elapsed"] < 0:
		return false
	if absf(data["x"]) > COAST.WIDTH or data["z"] < (-42.0 if data["zone"] == 3 else 3.0 - 9.5*data["zone"]) or data["z"] > COAST.SOUTH:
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
	if not _int(saved_energy,0,Energy.MAX_ENERGY) or not _int(saved_efficiency,0,2) or not _int(saved_workers,0,2) or not _finite(saved_worker_clock) or saved_worker_clock < 0 or saved_worker_clock > 14:
		return false
	for key in ["dog","fortified","visitor_done","music_muted"]:
		if not data.get(key,false) is bool:
			return false
	var schedule: Array[Dictionary] = []
	if data["phase"] == "night":
		schedule = Raids.plan(int(data["day"]),int(data["zone"]))
	var legacy_cursor := 0
	for wave in schedule:
		if float(wave["at"]) <= float(data["night"]):
			legacy_cursor += 1
	var saved_cursor = data.get("wave_cursor",legacy_cursor)
	if not _int(saved_cursor,0,schedule.size()) or int(saved_cursor) != legacy_cursor:
		return false
	salvage = int(saved_salvage)
	crane = saved_crane
	energy = int(saved_energy)
	efficiency = int(saved_efficiency)
	dog = data.get("dog",false)
	workers = int(saved_workers)
	worker_clock = float(saved_worker_clock)
	fortified = data.get("fortified",false)
	visitor_done = data.get("visitor_done",false)
	raid_schedule = schedule
	wave_cursor = int(saved_cursor)
	projects = saved_projects.duplicate()
	stock.assign(data["stock"])
	bag.assign(data["bag"])
	warehouse.assign(data["warehouse"])
	orders.assign(data["orders"])
	cash = int(data["cash"])
	intro_step = int(saved_intro)
	zone = int(data["zone"])
	tool = int(data["tool"])
	pack = int(data["pack"])
	boots = int(data["boots"])
	belt = int(data["belt"])
	lights = data["lights"]
	fence = data["fence"]
	alarm = data["alarm"]
	day = int(data["day"])
	phase = data["phase"]
	night_clock = float(data["night"])
	integrity = int(data["integrity"])
	attacked = not raid_schedule.is_empty() and wave_cursor >= raid_schedule.size()
	deterred = data["deterred"] if wave_cursor == 0 or data.has("wave_cursor") else false
	elapsed = float(data["elapsed"])
	position = Vector2(data["x"],data["z"])
	mass_total = int(data["mass_total"])
	day_mass = int(data["day_mass"])
	mass_pending = int(data["mass_pending"])
	batch_port = int(saved_port)
	money_pending = int(data["money_pending"])
	process_left = float(data["process_left"])
	jobs_done = int(data["jobs_done"])
	damaged = int(data["damaged"])
	reduced = data["reduced"]
	muted = data["muted"]
	music_muted = data.get("music_muted",false)
	reset_work()
	return true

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
