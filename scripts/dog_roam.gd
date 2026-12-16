extends RefCounted

var at := Vector2.INF
var target := Vector2.ZERO
var action := "idle"
var left := 0.
var _rng := RandomNumberGenerator.new()
var _last_idle := ""

func _clear(y, p: Vector2, walls: Array[Rect2]) -> bool:
	if not y.land(p,false):
		return false
	for wall in walls:
		if wall.grow(.20).has_point(p):
			return false
	return true

func _choose(y, center: Vector2, walls: Array[Rect2]) -> bool:
	for i in 12:
		var candidate := center+Vector2.from_angle(_rng.randf_range(0.,TAU))*_rng.randf_range(2.0,4.6)
		var clear := _clear(y,candidate,walls)
		if clear and at.is_finite() and at.distance_to(center)<8.:
			for n in range(1,ceili(at.distance_to(candidate)/.3)):
				if not _clear(y,at.lerp(candidate,n*.3/at.distance_to(candidate)),walls):
					clear = false
					break
		if clear:
			target = candidate
			return true
	return false

func tick(y, dt: float, center: Vector2) -> void:
	var walls: Array[Rect2] = y.fence_walls().duplicate()
	for i in y.solids.size():
		if y.solid_active(i):
			walls.append(y.solids[i])
	var before := at.distance_to(center) if at.is_finite() else INF
	if before>9.:
		at = Vector2.INF
		at = target if _choose(y,center,walls) else center
		left = 0.
		action = "idle"
	if action=="trot":
		var step := at.move_toward(target,dt*(6.4 if before>5.5 else 3.25))
		if _clear(y,step,walls):
			at = step
		else:
			target = at
		if target.distance_squared_to(at)>.0064 and before<8.:
			return
		var acts := ["sniff","rest","bark","mark","idle","sniff","rest"]
		acts.erase(_last_idle)
		action = acts[_rng.randi_range(0,acts.size()-1)]
		_last_idle = action
		left = _rng.randf_range(2.8,5.1) if action=="rest" else _rng.randf_range(.9,2.1)
	else:
		left -= dt
	if (left<=0. or before>5.6 or before<1.6) and _choose(y,center,walls):
		action = "trot"
