extends RefCounted

# Exterior positions are always mainland coordinates. Inside, X grows east
# across the catwalk and Z grows towards the cutaway wall facing the ocean.
const DOOR := Vector2(-61.95,2.93)
const RETURN := Vector2(-61.35,4.2)
const THRESHOLD := Rect2(-62.43,2.75,3.32,2.29)
const CROSS := Rect2(-48.,-9.,6.7,2.3)
const SPUR := Rect2(-43.7,-6.7,2.2,3.7)
const ORIGIN := Vector3(137.,0.,0.)
const ENTRY := Vector2(3.2,2.25)
const EXIT := Vector2(3.2,3.)
const EAST := Vector2(3.21,1.05)
const WEST := Vector2(-2.61,1.26)
const FLOOR := Rect2(-5.8,-1.6,11.6,4.6)
# Inflated by the robot radius. Two open bays and one bridge over the sump.
const OBSTACLES := [
	Rect2(-5.8,-3.4,4.48,3.7),Rect2(1.32,-3.4,4.48,3.7),
	Rect2(-1.32,-3.4,2.64,4.),Rect2(-1.32,2.32,2.64,1.3),
]

static func lane(at:Vector2) -> bool:
	return CROSS.has_point(at) or SPUR.has_point(at)

static func reserved(at:Vector2) -> bool:
	return THRESHOLD.has_point(at) or lane(at) or at.distance_squared_to(Vector2(-42.5,-9.6))<1.6

static func walk(at:Vector2,step:Vector2) -> Vector2:
	for axis in 2:
		var next := at
		next[axis] += step[axis]
		next = next.clamp(FLOOR.position,FLOOR.end)
		if not OBSTACLES.any(func(r:Rect2):return r.has_point(next)):
			at = next
	return at

static func landing(y) -> Vector2:
	# A free point is not enough: test the entire exit lane onto the east
	# apron, including parked machines. Leave the west pipe and sea alone.
	var walls: Array[Rect2] = y.parked_bounds()
	for i in y.solids.size():
		if y.solid_active(i) and y.solids[i].intersects(THRESHOLD.grow(2.)):
			walls.append(y.solids[i])
	for at:Vector2 in [RETURN,Vector2(-60.95,3.98),Vector2(-61.95,3.55),
			Vector2(-59.6,4.2),Vector2(-59.3,3.32),Vector2(-59.2,5.3)]:
		if not y.land(at,false):
			continue
		for street:Vector2 in [Vector2(-57.8,4.2),Vector2(-57.8,5.4)]:
			var sweep := Rect2(at,street-at).abs().grow(.025)
			if walls.any(func(r:Rect2):return r.intersects(sweep)):
				continue
			var dry := true
			for i in range(1,11):
				if not y.land(at.lerp(street,i*.1),false):
					dry = false
					break
			if dry:
				return at
	return Vector2.INF
