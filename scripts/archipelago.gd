extends RefCounted

const Road := preload("res://scripts/road.gd")
const SEA := Rect2(-88.,-91.,176.,131.)
const WRECK := Rect2(-54.25,-62.3,12.5,3.8)
const DROWNED := Rect2(-66.6,-50.9,7.6,3.4)
const OUTLET := Rect2(-63.55,5.75,1.1,1.25)
# The barge only occupies water once moored. Keep it out of permanent obstacles.
const BARGE := Rect2(-4.3,-45.26,2.4,3.98)
const OBSTACLES := [WRECK,DROWNED,OUTLET]
# Name, landing, berth, land tier (-1 = offshore).
const PORTS := [
	["Desguace",Vector2(22,19),Vector2(23.4,23.1),0],
	["Vertedero",Vector2(-55,12.5),Vector2(-58.5,15.2),1],
	["Central",Vector2(66,4.8),Vector2(69.7,8.2),2],
	["Cementerio de barcos",Vector2(-9,-41),Vector2(-9,-43),3],
	["Montaña de hierro",Vector2(55,-66),Vector2(59.3,-68.5),4],
	["Islote del Ancla",Vector2(-10.18,-54.54),Vector2(-9.12,-54),-1],
	["Banco de las Calderas",Vector2(-43,25.9),Vector2(-43,22.2),-1],
	["Punta del Faro",Vector2(60,26.8),Vector2(60,23.3),-1],
	["Peñas del Norte",Vector2(-10,-69.15),Vector2(-9,-66.2),-1],
	["Salinas del Poniente",Vector2(-30,-67.95),Vector2(-30,-64.7),-1],
	["Marisma del Junco",Vector2(-15,25.9),Vector2(-15,22.95),-1],
]
const BASE := 3
const OLD_ISLAND := 5
const CENTERS := [Vector2(-11,-54),Vector2(-43,29.3),Vector2(60,30.5),Vector2(-11,-72.2),Vector2(-33,-74),Vector2(-16,30.3)]
# Keep the old coastlines exact. New shores share this outline for walking,
# route planning, surf, the chart and the cliff mesh. Points are X / Z.
const SALT := 4
const MARSH := 5
# Shared with the visible boards on Marisma. Width is the walkable timber,
# not the wider silt bank the planks are supported on.
const MARSH_BOARDS := [[-15,25.79],[-15.24,28.45],[-16.27,30.14],[-16,31.52],[-14.38,33.08],[-12.4,33.28],[-10.58,32.5]]
const MARSH_BOARD_WIDTH := 1.35

static func on_marsh_boards(at:Vector2) -> bool:
	for i in range(1,MARSH_BOARDS.size()):
		var a:=Vector2(MARSH_BOARDS[i-1][0],MARSH_BOARDS[i-1][1])
		var b:=Vector2(MARSH_BOARDS[i][0],MARSH_BOARDS[i][1])
		# The ends are cut square; projecting past the last plank lands on mud.
		if (i==1 and (at-a).dot(b-a)<0.) or (i==MARSH_BOARDS.size()-1 and (at-b).dot(b-a)>0.):
			continue
		var nearest:=Geometry2D.get_closest_point_to_segment(at,a,b)
		if at.distance_squared_to(nearest)<MARSH_BOARD_WIDTH*MARSH_BOARD_WIDTH*.25:
			return true
	return false

const SHORES := [
	[[-44.6,-77.2],[-43.2,-80.2],[-39.4,-81.3],[-36,-80.8],[-33.5,-82.7],[-28.9,-82.05],[-26.1,-80],[-24,-79.8],[-21.8,-77.6],[-22.6,-74.75],[-25,-74.6],[-25.4,-72.3],[-23.75,-70.2],[-26.6,-67.8],[-29.6,-67.2],[-32.3,-67.2],[-35.3,-68.4],[-37.5,-70],[-40.3,-69.6],[-43.8,-72],[-44.9,-73.8]],
	[[-26.4,29.3],[-24.6,26.8],[-21,25.25],[-18,25.7],[-16.5,25],[-13.4,25],[-10.6,26.85],[-7.6,27.05],[-5.65,29.6],[-6.3,31.7],[-8.15,32.5],[-8.1,34.65],[-10.9,36.1],[-13.8,35.6],[-15.7,37.3],[-19.2,36.65],[-21.25,34.7],[-24.25,34.4],[-25.3,32.65],[-24.15,31.2]]
]
const RADII := [Vector2(1.25,1.25),Vector2(5.2,4.15),Vector2(5.35,4.4),Vector2(4.05,3.8)]
static var _coast: Array[PackedVector2Array] = []
static var _bounds: Array[Rect2] = []
static var _bluffs: Array[PackedVector2Array] = []

static func island_polygon(i: int) -> PackedVector2Array:
	if _coast.is_empty():
		for n in CENTERS.size():
			var points := PackedVector2Array()
			if n>=SALT:
				for p in SHORES[n-SALT]:
					points.append(Vector2(p[0],p[1]))
			else:
				for j in 14:
					var p: Vector2 = Vector2.from_angle(TAU*j/14.)*RADII[n]
					var uneven := 1. if n==0 else .96+.09*cos(j*2.7+n)
					points.append(CENTERS[n]+p*uneven)
			_coast.append(points)
			var box := Rect2(points[0],Vector2.ZERO)
			for p in points:
				box = box.expand(p)
			_bounds.append(box.grow(.01))
	return _coast[i]

static func island_bounds(i: int) -> Rect2:
	if _bounds.is_empty():
		island_polygon(i)
	return _bounds[i]

static func island_at(p: Vector2) -> int:
	if _bounds.is_empty():
		island_polygon(0)
	for i in _bounds.size():
		if _bounds[i].has_point(p) and Geometry2D.is_point_in_polygon(p,_coast[i]):
			return i
	return -1

# Only points that used to be open sea qualify for the migration, including
# the boat's clearance ring. No other invalid save is moved to a free port.
static func former_water(p: Vector2) -> int:
	for offset in [Vector2.ZERO,Vector2(.37,0),Vector2(-.37,0),Vector2(0,.37),Vector2(0,-.37)]:
		var id := island_at(p+offset)
		if id>=SALT:
			return OLD_ISLAND+id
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

# Keep one fixed deck from the landing to a bow's length short of the berth.
# On the tiny Ancla only the last step fits between land and the moored stern.
const PIER_HALF_WIDTH := .85

static func pier_length(i: int) -> float:
	var land: Vector2 = PORTS[i][1]
	return maxf(.36,land.distance_to(PORTS[i][2])-1.40)

static func pier_blocks(i: int,point: Vector2,pad := 0.) -> bool:
	var land: Vector2 = PORTS[i][1]
	var berth: Vector2 = PORTS[i][2]
	var axis := land.direction_to(berth)
	var delta := point-land
	var length := pier_length(i)
	var along := delta.dot(axis)
	var across := delta.cross(axis)
	var closest := Vector2(clampf(across,-PIER_HALF_WIDTH,PIER_HALF_WIDTH),clampf(along,0.,length))
	# Leave a grid cell at the berth even when the island has room for only a step.
	var radius := minf(1.13+pad,land.distance_to(berth)-length-.16)
	return closest.distance_squared_to(Vector2(across,along))<radius*radius

static func pier_at(p: Vector2) -> int:
	for i in PORTS.size():
		if p.distance_squared_to(PORTS[i][1])<36. and pier_blocks(i,p):
			return i
	return -1

static func navigable(p: Vector2,barge := false) -> bool:
	if pier_at(p)>=0 or (barge and BARGE.grow(.55).has_point(p)):
		return false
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
