extends RefCounted

# World X/Z coordinates shared by the road mesh, chart, stock placement and tests.
const SPINE := [
	Vector2(0,10.5),Vector2(0,3),Vector2(0,1.3),Vector2(1.6,-1.7),
	Vector2(1.4,-3.3),Vector2(0,-5.7),Vector2(0,-6.5),Vector2(.23,-9.6),
	Vector2(1.45,-12.1),Vector2(0,-15.6),Vector2(0,-17.8),
	Vector2(-2.8,-21.6),Vector2(-2.9,-24.4),Vector2(.6,-28.3),
	Vector2(2.2,-31.6),Vector2(2.2,-34.2),Vector2(3.9,-36.4),
	Vector2(6.7,-38.5),Vector2(7.25,-41.65),Vector2(6.65,-44.3),
	Vector2(7.2,-46.5),Vector2(9.8,-48.9),Vector2(9.65,-51.8),Vector2(8,-55.4)]
const PIER := [Vector2(3.9,-36.4),Vector2(-3.3,-36.4),Vector2(-6.5,-36.6),Vector2(-9.45,-38.2),Vector2(-9.45,-41)]
const WIDTH := 3.4
# Bucket swept radius 2.04 m, magnet 1.74 m. Include the driveable shoulder.
const CLEARANCE := 3.8
const CHANNELS := [3.,-16.]
const SPAN := 1.8
const SHORTCUT := -9.6

static func reserved(p: Vector2) -> bool:
	for line in [SPINE,PIER]:
		for i in range(1,line.size()):
			var a: Vector2 = line[i-1]
			var b: Vector2 = line[i]
			if p.y>a.y+CLEARANCE or p.y<b.y-CLEARANCE:
				continue
			if Geometry2D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)<CLEARANCE*CLEARANCE:
				return true
	return false

static func channel_banks() -> Array[Rect2]:
	var walls: Array[Rect2] = []
	for z in CHANNELS:
		for edges in [Vector2(-14.6,SHORTCUT-1.24),Vector2(SHORTCUT+1.24,-2.36),Vector2(2.36,14.6)]:
			walls.append(Rect2(edges.x,z-SPAN,edges.y-edges.x,SPAN))
	return walls
