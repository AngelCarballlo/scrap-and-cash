extends RefCounted

# A marker stands for crates whose footprints overlap; it never changes the
# pickup positions or entitlements stored by Yard. Nearby markers outrank distant ones.
const CELL_SIZE := .6
const VISIBLE_LIMIT := 64
const VIEW_RADIUS := 24.
var points := PackedVector2Array()
var _groups := {}
var _active: Array[Vector2i] = []
var _owner := 0
var _revision := -1
var _count := -1
var _focus := Vector2i.MAX
var _last_position := Vector2.INF

static func cell(at: Vector2) -> Vector2i:
	return Vector2i((at/CELL_SIZE).floor())

static func _mid(key: Vector2i) -> Vector2:
	return (Vector2(key)+Vector2(.5,.5))*CELL_SIZE

func refresh(yard, at: Vector2) -> bool:
	var owner: int = yard.get_instance_id()
	var revision: int = yard.night_loot_revision
	var count: int = yard.night_loot.size()
	var dirty := owner!=_owner or revision!=_revision or count!=_count
	if not dirty and at==_last_position:
		return false
	_last_position = at
	if dirty:
		_owner = owner
		_revision = revision
		_count = count
		_groups.clear()
		for reward: Dictionary in yard.night_loot:
			var where := Vector2(reward.x,reward.z)
			var key := cell(where)
			if not _groups.has(key):
				_groups[key] = {}
			_groups[key][where] = true # Exact duplicates cannot require another model.
	var focus := cell(at)
	if dirty or focus!=_focus:
		_focus = focus
		var anchor := _mid(focus)
		_active.clear()
		for key: Vector2i in _groups:
			if anchor.distance_squared_to(_mid(key))<=VIEW_RADIUS*VIEW_RADIUS:
				_active.append(key)
		_active.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
			var da := anchor.distance_squared_to(_mid(a))
			var db := anchor.distance_squared_to(_mid(b))
			return (a.y<b.y if a.x==b.x else a.x<b.x) if da==db else da<db)
		if _active.size()>VISIBLE_LIMIT:
			_active.resize(VISIBLE_LIMIT)
	var next := PackedVector2Array()
	for key in _active:
		next.append(_point_in_group(key,at,yard.NIGHT_LOOT_REACH))
	if next==points:
		return false
	points = next
	return true

func _point_in_group(key: Vector2i, at: Vector2, reach: float) -> Vector2:
	var group: Dictionary = _groups[key]
	var first: Vector2 = group.find_key(true)
	var reach_sq := reach*reach
	var low := Vector2(key)*CELL_SIZE
	var closest_on_cell := at.clamp(low,low+Vector2.ONE*CELL_SIZE)
	# If the original marker is outside of pickup range, look only in a tile
	# intersecting the pickup circle. Use an actual reachable record if one exists.
	if group.size()==1 or at.distance_squared_to(first)<=reach_sq or at.distance_squared_to(closest_on_cell)>reach_sq:
		return first
	var best := first
	var best_dist := at.distance_squared_to(first)
	for p: Vector2 in group:
		var dist := at.distance_squared_to(p)
		if dist<best_dist:
			best = p
			best_dist = dist
	return best
