extends RefCounted

# Per-robot persistent work order. Routes are rebuilt from map geometry on load.
const RECIPES := {
	"shovel": [{2:2,5:1}],
	"speed": [{1:2,5:1},{7:1,5:2}],
	"battery": [{3:1,1:2},{7:1,8:1}],
	"load": [{2:2,4:1},{6:1,9:1}],
}
enum Leg { OUT, PICK, BACK }
var area := -1
var filter := -1
var next_area := -1
var next_filter := -1
var levels := {"shovel":0,"speed":0,"battery":0,"load":0}
var job := -1
var count := 0
var leg := Leg.OUT
var progress := 0.0
var pickup_left := 0.0
var trips := 0
var charging := 0.0
var retry := 0.0
var route_blocked := false

func recipe(id: String) -> Dictionary:
	if not RECIPES.has(id) or levels[id]>=RECIPES[id].size():
		return {}
	return RECIPES[id][levels[id]].duplicate()

func capacity() -> int:
	return [12,22,34][levels.load]

func depot(y) -> Vector2:
	if filter>=0:
		return y.STOCKROOM
	return y.SCALE if area<=0 else y.Freight.STATIONS[area-1]

func _claimed_site(y) -> int:
	# A pile is free again as soon as the other robot turns back.
	for other in y.collectors:
		if other!=self and other.leg!=Leg.BACK:
			return other.job
	return -1

func _room(y) -> int:
	if filter<0:
		return capacity()
	var free_kg: int = y.storage_capacity()-y.stored()
	# Reserve one piece on departure, then only actual cargo. Derive this
	# from current orders so a reload or reassignment never leaves a lock.
	for other in y.collectors:
		if other==self or other.filter<0 or other.job<0:
			continue
		var pieces: int = other.count
		if other.leg!=Leg.BACK and y.stock[other.job]>0:
			pieces = maxi(1,pieces)
		free_kg -= pieces*int(y.PARTS[other.filter][1])
	return clampi(free_kg,0,capacity())

func choose(y,skipped: Array) -> int:
	if filter<0 and area>0 and not y.freight.repaired(area-1):
		return -1
	var room := _room(y)
	var chosen := -1
	var claimed := _claimed_site(y)
	var nearest := INF
	var origin := depot(y)
	for i in y.sites.size():
		var site: Dictionary = y.sites[i]
		var part: int = site.part
		# Do not send early helpers past the player's tool progression.
		if i==claimed or i in skipped or site.zone!=area or y.stock[i]<=0 or (filter>=0 and part!=filter):
			continue
		if y.PARTS[part][3]>y.tool or y.PARTS[part][1]>room:
			continue
		var distance := origin.distance_squared_to(site.at)
		if distance<nearest:
			nearest = distance
			chosen = i
	return chosen

func visual_progress() -> float:
	match leg:
		Leg.OUT: return progress*.5
		Leg.PICK: return .5
		Leg.BACK: return .5+progress*.5
	return 0.

func status(y) -> String:
	if charging>0.:
		return "Cargando batería"
	if area<0:
		return "Sin orden asignada"
	if filter<0 and area>0 and not y.freight.repaired(area-1):
		return "Tolva por reparar"
	if leg==Leg.BACK and progress>=1.:
		return "Haz sitio en el almacén" if filter>=0 else "Esperando descarga"
	if next_area>=0:
		return "Nueva orden tras descargar"
	if leg==Leg.BACK:
		if count==0:
			return "Volviendo sin carga"
		return "De vuelta con chatarra"
	if leg==Leg.PICK:
		return "Recogiendo"
	if job>=0:
		return "De camino"
	if filter>=0 and y.PARTS[filter][3]>y.tool:
		return "Necesitas palanca N%d" % y.PARTS[filter][3]
	if filter>=0 and _room(y)<y.PARTS[filter][1]:
		return "Haz sitio en el almacén"
	if choose(y,[])>=0:
		return "Ruta bloqueada · cambia de bioma" if route_blocked else "Buscando ruta"
	var claimed := _claimed_site(y)
	if claimed>=0 and y.stock[claimed]>0 and y.sites[claimed].zone==area and (filter<0 or y.sites[claimed].part==filter):
		return "Otro robot va a recogerlo"
	return "Sin piezas · cambia la orden"

func reset_trip() -> void:
	job = -1
	route_blocked = false
	count = 0
	leg = Leg.OUT
	progress = 0.
	pickup_left = 0.

func tick(y,slot: int,dt: float) -> void:
	if retry>0.:
		retry = maxf(0.,retry-dt)
		return
	if charging>0.:
		charging = maxf(0.,charging-dt)
		return
	if job<0:
		var skipped: Array[int] = []
		while true:
			job = choose(y,skipped)
			if job<0:
				route_blocked = not skipped.is_empty()
				retry = 1.
				return
			if _route(y,slot):
				break
			skipped.append(job)
	elif y.worker_paths[slot].is_empty() and not _route(y,slot):
		if count==0:
			reset_trip()
			return
		# Preserve a saved load even if a parked vehicle temporarily blocks its former route.
		leg = Leg.BACK
		progress = 1.
	if leg==Leg.OUT and y.stock[job]==0:
		# Reverse on the same path without teleporting or counting an empty trip.
		leg = Leg.BACK
		progress = 1.-progress
	if leg==Leg.OUT or leg==Leg.BACK:
		var length: float = y.collector_distance[slot]
		var speed: float = 3.65 + float(levels.speed)*1.20
		progress = minf(1.,progress+dt*speed/maxf(length,.5))
		if progress<1.:
			return
		if leg==Leg.OUT:
			progress = 0.
			leg = Leg.PICK
			pickup_left = .40
			return
		if not _unload(y):
			return
		var unloaded_count := count
		reset_trip()
		if next_area>=0:
			area = next_area
			filter = next_filter
			next_area = -1
			next_filter = -1
		y.worker_paths[slot] = PackedVector2Array()
		if unloaded_count>0:
			trips += 1
			if trips>=2+int(levels.battery):
				trips = 0
				charging = 5.
		return
	pickup_left = maxf(0.,pickup_left-dt)
	if pickup_left>0.:
		return
	var part: int = y.sites[job].part
	@warning_ignore("integer_division")
	var limit: int = _room(y)/int(y.PARTS[part][1])
	var grabbed: int = mini(maxi(0,limit-count),mini(y.stock[job],3 if levels.shovel else 1))
	if grabbed>0:
		y.stock[job] -= grabbed
		count += grabbed
		if not y.field.points.is_empty():
			y.field.sync(job,y.stock[job])
	if grabbed==0 or count>=limit or y.stock[job]==0:
		leg = Leg.BACK
		progress = 0.
	else:
		pickup_left = .40
	if grabbed>0:
		y._emit("collector_load",grabbed,part)

func _route(y,slot: int) -> bool:
	var destination: Vector2 = y.sites[job].at
	var route = load("res://scripts/route.gd").new()
	route.plan(y,destination,depot(y))
	var path: PackedVector2Array = route.path
	if path.is_empty() or path[-1].distance_to(destination)>1.35:
		return false
	var length := 0.
	for i in range(1,path.size()):
		length += path[i-1].distance_to(path[i])
	y.worker_paths[slot] = path
	y.collector_distance[slot] = length
	return true

func _unload(y) -> bool:
	if count==0:
		return true
	var part: int = y.sites[job].part
	var mass: int = count*y.PARTS[part][1]
	if filter>=0:
		if y.stored()+mass>y.storage_capacity():
			return false
		y.warehouse[part] += count
	elif area>0:
		if y.freight.station_busy(area-1) or not y.freight.repaired(area-1):
			return false
		y.freight.dispatch(area-1,mass,y._sale_amount(y.Port.MAIN,count*int(y.PARTS[part][2])))
	else:
		if not y._accepts_feed(y.Port.MAIN) or (y.mass_pending>0 and mass>38):
			return false
		var value: int = y._sale_amount(y.Port.MAIN,count*int(y.PARTS[part][2]))
		if y.mass_pending>0:
			y.freight.waiting = {"mass":mass,"value":value}
		else:
			y._begin_feed(y.Port.MAIN,mass,value,false,false)
	y._emit("collector_delivery",count,part)
	return true

func pack() -> Dictionary:
	return {
		"area":area,"filter":filter,"levels":levels.duplicate(),"job":job,"count":count,
		"leg":int(leg),"progress":progress,"pickup":pickup_left,"trips":trips,"charging":charging,
		"next_area":next_area,"next_filter":next_filter,
	}

func unpack(y,row: Variant,last_area: int,owned: bool) -> bool:
	if not row is Dictionary:
		return false
	for key in ["area","next_area"]:
		if not y._int(row.get(key,-1),-1,last_area):
			return false
	for key in ["filter","next_filter"]:
		if not y._int(row.get(key,-1),-1,y.PARTS.size()-1):
			return false
	if not row.get("levels") is Dictionary:
		return false
	for id in RECIPES:
		if not y._int(row.levels.get(id),0,RECIPES[id].size()) or (not owned and row.levels[id]!=0):
			return false
		levels[id] = int(row.levels[id])
	if not y._int(row.get("leg"),0,2) or not y._int(row.get("job"),-1,y.sites.size()-1) or not y._int(row.get("count"),0,34):
		return false
	if not y._int(row.get("trips"),0,1+int(levels.battery)):
		return false
	for pair in [["progress",1.],["pickup",.40],["charging",5.]]:
		if not y._finite(row.get(pair[0])) or row[pair[0]]<0. or row[pair[0]]>pair[1]:
			return false
	if (not owned and row.area!=-1) or (row.area==-1 and row.filter!=-1):
		return false
	var pending_area: int = row.get("next_area",-1)
	var pending_filter: int = row.get("next_filter",-1)
	if (pending_area>=0 and row.count==0) or (pending_area<0 and pending_filter>=0):
		return false
	if pending_area>=0 and pending_filter>=0 and not y.sites.any(func(site): return site.zone==pending_area and site.part==pending_filter):
		return false
	if row.job<0 and (row.count>0 or row.leg!=Leg.OUT or row.progress!=0.):
		return false
	if row.job>=0:
		var site: Dictionary = y.sites[int(row.job)]
		if site.zone!=row.area or (row.filter>=0 and site.part!=row.filter) or row.count*y.PARTS[site.part][1]>capacity():
			return false
		if row.leg==Leg.OUT and row.count!=0:
			return false
	area=int(row.area)
	filter=int(row.filter)
	next_area=pending_area
	next_filter=pending_filter
	job=int(row.job)
	count=int(row.count)
	leg=int(row.leg) as Leg
	progress=float(row.progress)
	pickup_left=float(row.pickup)
	trips=int(row.trips)
	charging=float(row.charging)
	return true
