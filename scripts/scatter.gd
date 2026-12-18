extends RefCounted

const CivicRoads := preload("res://scripts/civic_roads.gd")
const Wrecks := preload("res://scripts/wrecks.gd")
# Preserve original slot IDs: interpret the field with the old pallet in
# place, then move only the points that overlap the new approach or bay.
const LEGACY_PALLET := Vector2(-43,-5)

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
	_clear_paths(yard,func(at:Vector2):
		for id in 3:
			if yard.Siding.sealed_area(yard,id).grow(.16).has_point(at):
				return true
		return false)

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
				if not clear_of_props(p,yard,true):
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
				best = _fallback(center,site.zone,yard,occupied,true)
			occupied.append(best)
			slots.append(best)
		points.append(slots)
		var all := (1<<slots.size())-1
		masks.append(int(saved_masks[i]) if i<saved_masks.size() and yard._int(saved_masks[i],0,all) else all)
		sync(i,yard.stock[i])
	_clear_paths(yard,Wrecks.reserved)
	if yard.civic.enabled:
		# Replay the same post-pass on load, including after an expansion.
		_clear_paths(yard,CivicRoads.worksite)
	if yard.civic.has("expansion"):
		clear_civic_paths(yard)

func _fallback(center: Vector2,zone: int,yard,occupied: Array[Vector2], original := false) -> Vector2:
	# Keep displaced scrap near the same pile without lining objects up on
	# integer coordinates. The spiral does not advance the saved field RNG.
	if not original and Wrecks.reserved(center):
		for step in 90:
			var candidate := center+Vector2.from_angle(2.4*step)*(.56+.056*step)
			if yard.Road.region(candidate)!=zone or not clear_of_props(candidate,yard):
				continue
			var open := true
			for other in occupied:
				if candidate.distance_squared_to(other)<.53:
					open = false
					break
			if open:
				return candidate
	var best := Vector2.INF
	var nearest := INF
	yard.Road.contour(zone)
	var bounds: Rect2 = yard.Road.bounds[zone]
	for row in range(ceili(bounds.position.y),floori(bounds.end.y)+1):
		for col in range(ceili(bounds.position.x),floori(bounds.end.x)+1):
			var p := Vector2(col,row)
			var d := center.distance_squared_to(p)
			if d<nearest and yard.Road.region(p)==zone and clear_of_props(p,yard,original) and not occupied.has(p) and (original or not CivicRoads.reserved(p)):
				best = p
				nearest = d
	assert(best.is_finite())
	return best

func clear_of_props(p: Vector2,yard,original := false) -> bool:
	if preload("res://scripts/industrial_rows.gd").on_apron(p):
		return false
	if yard.Road.reserved(p) or yard.starter_paving_contains(p) or not Geometry2D.is_point_in_polygon(p,yard.Road.contour(yard.area_at(p))):
		return false
	if not original:
		for id in 3:
			if yard.Siding.sealed_area(yard,id).grow(.16).has_point(p):
				return false
	if not original and (Wrecks.reserved(p) or (yard.civic.enabled and CivicRoads.worksite(p))):
		return false
	for i in Wrecks.CENTERS.size():
		if i==0 and not original:
			continue
		var base := Rect2(LEGACY_PALLET-Wrecks.HALF,Wrecks.HALF*2) if i==0 else Wrecks.bounds(i)
		if base.grow(.36).has_point(p):
			return false
	for i in yard.solids.size():
		# Civic footprints are reserved after the original seeded field is decoded.
		if not yard.solids[i].grow(.16).has_point(p):
			continue
		if i<yard.solid_unlocks.size() and String(yard.solid_unlocks[i]).begins_with("civic_"):
			continue
		if original and (_service_rail(yard.solids[i]) or yard.solid_unlocks[i]==&"cache_closed_5"):
			continue
		return false
	# Keep the former loading apron reserved for deterministic v6 seeds.
	for station: Vector2 in [yard.HOME,yard.REST,yard.SCALE,yard.SERVICE,yard.STASH,yard.SHOP,yard.COAST.CRANE,Vector2(39.,-10.),yard.COAST.DISPATCH]:
		if station.distance_squared_to(p)<1.55:
			return false
	# Keep the old v6 random pass; the new enclosure is handled by the
	# stable relocation pass, not by drawing a different pile layout.
	if original and Rect2(Wrecks.OLD_LOCKER-Vector2(.54,.385),Vector2(1.08,.77)).grow(.18).grow(.16).has_point(p):
		return false
	for i in yard.COAST.CACHES.size():
		var at: Vector2 = Wrecks.OLD_LOCKER if original and i==Wrecks.STORE_CACHE else yard.COAST.CACHES[i][0]
		if p.distance_squared_to(at)<1.0:
			return false
	return true

func _service_rail(solid: Rect2) -> bool:
	for rail: Rect2 in Wrecks.BAY_RAILS+Wrecks.STORE_WALLS:
		if rail.grow(.18)==solid:
			return true
	return false

func clear_civic_paths(yard) -> void:
	_clear_paths(yard,CivicRoads.reserved)

func _clear_paths(yard,reserved: Callable) -> void:
	if points.is_empty():
		return
	var occupied: Array[Vector2] = []
	for slots in points:
		for p in slots:
			if not reserved.call(p):
				occupied.append(p)
	for i in points.size():
		var slots := points[i]
		for j in slots.size():
			var p := slots[j]
			if reserved.call(p):
				p = _fallback(p,int(yard.sites[i].zone),yard,occupied)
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
