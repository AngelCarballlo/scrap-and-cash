extends RefCounted

# A one-shot suggestion after closing the repaired dock. Never part of a save.
const Yard := preload("res://scripts/yard.gd")
const Route := preload("res://scripts/route.gd")

var left := 6.
var at := Vector2.INF
var glyph := ""
var source := -1
var slot := -1

func advance(y: Yard, dt: float) -> bool:
	left -= dt
	if left<=0.:
		return false
	if at==Vector2.INF and not _choose(y):
		return false
	if source>=0:
		return y.can_work(source,false) and (y.field.masks[source] & (1<<slot))!=0 and y.position.distance_to(at)>y.pickup_radius()
	if glyph=="repair":
		return not y.at_gate() and y.requirement("zone").is_empty()
	if glyph=="prybar":
		return y.tool==0 and not y.near(at) and y.requirement("tool").is_empty()
	return y.kg()>0 and y.mass_pending==0 and not y.near(at)

func _choose(y: Yard) -> bool:
	if y.tool==0 and y.requirement("tool").is_empty():
		glyph = "prybar"
		return _reachable(y,Yard.SHOP,Yard.REACH)
	if y.requirement("zone").is_empty():
		glyph = "repair"
		return _reachable(y,Yard.Road.GATES[0],1.95)
	var price := y.price("tool" if y.tool==0 else "zone")
	# The first tool costs coins. A batch already paid for by the current
	# press cycle is not a reason to send the player back for more metal.
	if y.mass_pending>0 and y.cash+y.money_pending>=price:
		return false
	var can_sell := y.mass_pending==0 and y.kg()>0
	if can_sell and (y.kg()>=y.capacity()-1 or y.cash+y._sale_amount(Yard.Port.MAIN)>=price):
		glyph = "press"
		return _reachable(y,Yard.SCALE,Yard.REACH)
	# Use only live, carryable pieces. Read masks without synchronising them
	# or changing the route the player has tapped.
	var pieces := []
	for i in y.field.points.size():
		if not y.can_work(i,false):
			continue
		for j in y.field.points[i].size():
			if y.field.masks[i] & (1<<j):
				pieces.append([y.position.distance_squared_to(y.field.points[i][j]),i,j])
	pieces.sort_custom(func(a,b): return a[0]<b[0])
	for piece in pieces.slice(0,4):
		if _reachable(y,y.field.points[piece[1]][piece[2]],y.pickup_radius()):
			source = piece[1]
			slot = piece[2]
			return true
	if can_sell:
		glyph = "press"
		return _reachable(y,Yard.SCALE,Yard.REACH)
	return false

func _reachable(y: Yard, point: Vector2, reach: float) -> bool:
	var probe := Route.new()
	probe.plan(y,point)
	if probe.path.is_empty() or probe.path[-1].distance_to(point)>reach:
		return false
	at = point
	return true
