extends RefCounted

# Inventory stays indexed by material source for crew, economy and old saves.
# Each set bit represents one physical piece at a stable slot.
var points: Array[PackedVector2Array] = []
var masks := PackedInt32Array()
var seed_value := randi_range(1,2147483646)
var saved_masks: Array = []

func build(yard) -> void:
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
				if absf(p.x)>13.75 or p.y>11.94 or p.y< -41.46 or yard.area_at(p)!=site.zone:
					continue
				if site.zone<3 and p.y<3.6-9.5*site.zone:
					continue
				if site.zone>0 and p.y>2.56-9.5*(site.zone-1):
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

func _fallback(center: Vector2,zone: int,yard,occupied: Array[Vector2]) -> Vector2:
	var best := Vector2.INF
	var nearest := INF
	var north := -41. if zone==3 else 3.6-9.5*zone
	var south := 11.9 if zone==0 else 2.56-9.5*(zone-1)
	for row in range(ceili(north*2),floori(south*2)+1):
		for col in range(-27,28):
			var p := Vector2(col,row)*.5
			var d := center.distance_squared_to(p)
			if d<nearest and clear_of_props(p,yard) and not occupied.has(p):
				best = p
				nearest = d
	assert(best.is_finite())
	return best

func clear_of_props(p: Vector2,yard) -> bool:
	if yard.Road.reserved(p):
		return false
	for i in yard.Wrecks.CENTERS.size():
		if yard.Wrecks.bounds(i).grow(.36).has_point(p):
			return false
	for rect: Rect2 in yard.solids:
		if rect.grow(.16).has_point(p):
			return false
	for station: Vector2 in [yard.HOME,yard.REST,yard.SCALE,yard.SERVICE,yard.STASH,yard.SHOP,yard.COAST.CRANE,yard.COAST.RELAY,yard.COAST.DISPATCH]:
		if station.distance_squared_to(p)<1.55:
			return false
	for entry: Array in yard.COAST.CACHES:
		if p.distance_squared_to(entry[0])<1.0:
			return false
	return true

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
