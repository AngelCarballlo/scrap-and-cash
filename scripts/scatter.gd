extends RefCounted

const CivicRoads := preload("res://scripts/civic_roads.gd")

# Inventory stays indexed by material source for crew, economy and old saves.
# Each set bit represents one physical piece at a stable slot.
var points: Array[PackedVector2Array] = []
var masks := PackedInt32Array()
var seed_value := randi_range(1,2147483646)
var saved_masks: Array = []
var layout_revision := 0

func build(yard) -> void:
	_seed(yard)
	_clear_pump(yard)

func _seed(yard) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var occupied: Array[Vector2] = []
	for i in yard.sites.size():
		var site: Dictionary = yard.sites[i]
		var slots := PackedVector2Array()
		var center: Vector2 = site.at
		var drift := Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(.15,1.35)
		for j in int(site.limit):
			var best := center
			var clearance := -1.0
			for attempt in 128:
				if attempt>=48 and clearance>=0:
					break
				var spread := rng.randf_range(.2,2.4 if attempt<25 else (4.2 if attempt<64 else 9.))
				var p := center+drift+Vector2.RIGHT.rotated(rng.randf()*TAU)*spread
				if yard.Road.region(p)!=site.zone:
					continue
				if not clear_of_props(p,yard):
					continue
				var distance := 1.0
				for other in occupied:
					distance = minf(distance,other.distance_squared_to(p))
					if distance<clearance:
						break
				if distance>clearance:
					best = p
					clearance = distance
				if clearance>.55:
					break
			# Never fall back to a source anchor on a road, even for old seeds.
			if clearance<0:
				best = _fallback(center,site.zone,yard,occupied)
			occupied.append(best)
			slots.append(best)
		points.append(slots)
		var all := (1<<slots.size())-1
		masks.append(int(saved_masks[i]) if i<saved_masks.size() and yard._int(saved_masks[i],0,all) else all)
		sync(i,yard.stock[i])
	if yard.civic.has("expansion"):
		clear_civic_paths(yard)

func _fallback(center: Vector2,zone: int,yard,occupied: Array[Vector2], civic_roads := false) -> Vector2:
	var best := Vector2.INF
	var nearest := INF
	yard.Road.contour(zone)
	var bounds: Rect2 = yard.Road.bounds[zone]
	for row in range(ceili(bounds.position.y),floori(bounds.end.y)+1):
		for col in range(ceili(bounds.position.x),floori(bounds.end.x)+1):
			var p := Vector2(col,row)
			var d := center.distance_squared_to(p)
			if d<nearest and yard.Road.region(p)==zone and clear_of_props(p,yard) and not occupied.has(p) and (not civic_roads or not CivicRoads.reserved(p)):
				best = p
				nearest = d
	assert(best.is_finite())
	return best

func clear_of_props(p: Vector2,yard) -> bool:
	if preload("res://scripts/industrial_rows.gd").on_apron(p):
		return false
	if yard.Road.reserved(p) or yard.starter_paving_contains(p) or not Geometry2D.is_point_in_polygon(p,yard.Road.contour(yard.area_at(p))):
		return false
	for i in yard.Wrecks.CENTERS.size():
		if yard.Wrecks.bounds(i).grow(.36).has_point(p):
			return false
	for i in yard.solids.size():
		# Civic footprints are reserved after the original seeded field is decoded.
		if (i>=yard.solid_unlocks.size() or not String(yard.solid_unlocks[i]).begins_with("civic_")) and yard.solids[i].grow(.16).has_point(p):
			return false
	for station: Vector2 in [yard.HOME,yard.REST,yard.SCALE,yard.SERVICE,yard.STASH,yard.SHOP,yard.COAST.CRANE,yard.COAST.RELAY,yard.COAST.DISPATCH]:
		if station.distance_squared_to(p)<1.55:
			return false
	for entry: Array in yard.COAST.CACHES:
		if p.distance_squared_to(entry[0])<1.0:
			return false
	return true

func clear_civic_paths(yard) -> void:
	if points.is_empty():
		return
	var occupied: Array[Vector2] = []
	for slots in points:
		for p in slots:
			if not CivicRoads.reserved(p):
				occupied.append(p)
	for i in points.size():
		var slots := points[i]
		for j in slots.size():
			var p := slots[j]
			if CivicRoads.reserved(p):
				p = _fallback(p,int(yard.sites[i].zone),yard,occupied,true)
				slots[j] = p
				occupied.append(p)
		points[i] = slots
	layout_revision += 1

func sync(i: int, amount: int) -> void:
	var mask := masks[i]
	var count := 0
	var bits := mask
	while bits:
		bits &= bits-1
		count += 1
	if count==amount:
		return
	for j in points[i].size():
		var flag := 1<<j
		if count>amount and mask & flag:
			mask &= ~flag
			count -= 1
		elif count<amount and not (mask & flag):
			mask |= flag
			count += 1
		if count==amount:
			break
	masks[i] = mask

func closest(i: int, origin: Vector2) -> int:
	var distance := INF
	var slot := -1
	var slots := points[i]
	for j in slots.size():
		if masks[i] & (1<<j):
			var d := slots[j].distance_squared_to(origin)
			if d<distance:
				distance = d
				slot = j
	return slot

func _clear_pump(yard) -> void:
	# Separate post-pass: never alter the field RNG, slot order or masks,
	# even for a collected piece or before the player reaches the district.
	const Pump := preload("res://scripts/pump_station.gd")
	var occupied: Array[Vector2] = []
	for i in points.size():
		if yard.sites[i].zone==1:
			for at in points[i]:
				if not Pump.reserved(at):
					occupied.append(at)
	for i in points.size():
		if yard.sites[i].zone!=1:
			continue
		var slots := points[i]
		for j in slots.size():
			var center := slots[j]
			if not Pump.reserved(center):
				continue
			for k in 290:
				var p := center+Vector2.from_angle(2.4*k)*(.55+.051*k)
				if Pump.reserved(p) or yard.Road.region(p)!=1 or not clear_of_props(p,yard):
					continue
				if occupied.any(func(at:Vector2):return at.distance_squared_to(p)<.53):
					continue
				slots[j] = p
				occupied.append(p)
				break
		points[i] = slots
