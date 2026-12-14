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
				var spread := rng.randf_range(.2,2.4 if attempt<25 else 3.6)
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
			# Preserve the seeded stream for existing saves. Move only obstructed slots.
			var visible := best
			for obstacle in yard.Wrecks.CENTERS.size():
				var wall: Rect2 = yard.Wrecks.bounds(obstacle).grow(.35)
				if wall.has_point(best):
					visible.y = wall.end.y if best.y>=wall.get_center().y else wall.position.y
					if not clear_of_props(visible,yard):
						visible.y = wall.end.y if visible.y==wall.position.y else wall.position.y
			occupied.append(best)
			slots.append(visible)
		points.append(slots)
		var all := (1<<slots.size())-1
		masks.append(int(saved_masks[i]) if i<saved_masks.size() and yard._int(saved_masks[i],0,all) else all)
		sync(i,yard.stock[i])

func clear_of_props(p: Vector2,yard) -> bool:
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
