extends RefCounted

const Road := preload("res://scripts/road.gd")
const SEA := Rect2(-88.,-91.,176.,131.)
const WRECK := Rect2(-54.25,-62.3,12.5,3.8)
const DROWNED := Rect2(-66.6,-50.9,7.6,3.4)
const OUTLET := Rect2(-63.55,5.75,1.1,1.25)
const OBSTACLES := [WRECK,DROWNED,OUTLET]
# Name, landing, berth, land tier (-1 = offshore).
const PORTS := [
	["Desguace",Vector2(22,19),Vector2(23.4,23.1),0],
	["Vertedero",Vector2(-55,12.5),Vector2(-58.5,15.2),1],
	["Central",Vector2(66,4.8),Vector2(69.7,8.2),2],
	["Cementerio de barcos",Vector2(-9,-41),Vector2(-9,-43),3],
	["Montaña de hierro",Vector2(55,-66),Vector2(59.3,-68.5),4],
	["Islote del Ancla",Vector2(-11,-54),Vector2(-9.12,-54),-1],
	["Banco de las Calderas",Vector2(-43,25.9),Vector2(-43,22.2),-1],
	["Punta del Faro",Vector2(60,26.8),Vector2(60,23.3),-1],
	["Peñas del Norte",Vector2(-10,-69.15),Vector2(-9,-66.2),-1],
]
const BASE := 3
const OLD_ISLAND := 5
const CENTERS := [Vector2(-11,-54),Vector2(-43,29.3),Vector2(60,30.5),Vector2(-11,-72.2)]
const RADII := [Vector2(1.25,1.25),Vector2(5.2,4.15),Vector2(5.35,4.4),Vector2(4.05,3.8)]
static var _coast: Array[PackedVector2Array] = []
static var _bluffs: Array[PackedVector2Array] = []

static func island_polygon(i: int) -> PackedVector2Array:
	if _coast.is_empty():
		for n in CENTERS.size():
			var points := PackedVector2Array()
			for j in 14:
				var p: Vector2 = Vector2.from_angle(TAU*j/14.)*RADII[n]
				var uneven := 1. if n==0 else .96+.09*cos(j*2.7+n)
				points.append(CENTERS[n]+p*uneven)
			_coast.append(points)
	return _coast[i]

static func island_at(p: Vector2) -> int:
	for i in CENTERS.size():
		if p.distance_squared_to(CENTERS[i])<36. and Geometry2D.is_point_in_polygon(p,island_polygon(i)):
			return i
	return -1

static func water_at(p: Vector2) -> bool:
	if not SEA.has_point(p) or Road.region(p)>=0 or island_at(p)>=0:
		return false
	if _bluffs.is_empty():
		for i in Road.BLUFFS.size():
			_bluffs.append(Road.bluff(i))
	for bluff in _bluffs:
		if Geometry2D.is_point_in_polygon(p,bluff):
			return false
	return true

static func navigable(p: Vector2) -> bool:
	for obstacle:Rect2 in OBSTACLES:
		if obstacle.grow(.37).has_point(p):
			return false
	for offset in [Vector2.ZERO,Vector2(.37,0),Vector2(-.37,0),Vector2(0,.37),Vector2(0,-.37)]:
		if not water_at(p+offset):
			return false
	return true

static func available(i: int,y) -> bool:
	var tier: int = PORTS[i][3]
	return tier <= (4 if y.ridge_open else y.zone)

static func dock_near(p: Vector2,y) -> int:
	var best := -1
	var closest := 2.25*2.25
	for i in PORTS.size():
		var d := p.distance_squared_to(PORTS[i][2])
		if d<closest and available(i,y):
			closest = d
			best = i
	if best<0 and p.distance_to(CENTERS[0])<2.0:
		return OLD_ISLAND # Keep boarding at the other side of the legacy islet.
	return best

static func berth_target(point: Vector2,y) -> Vector2:
	for i in PORTS.size():
		if available(i,y) and point.distance_to(PORTS[i][1])<2.65:
			return PORTS[i][2]
	return point
