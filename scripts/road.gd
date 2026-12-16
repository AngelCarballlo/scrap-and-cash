extends RefCounted

# A single coastline for terrain, the chart, walkability and resource placement.
# X east, Z south. Contours follow the coast clockwise, with gaps at the inlets.
const SHAPES := [
	[[-24,-4],[-20,-6],[-18,-11],[-12,-13],[-9,-10],[-5,-11],[-3,-14],[3,-14],[7,-11],[13,-14],[18,-12],[20,-8],[24,-8],[24,-2],[20,1],[22,5],[19,10],[17,12],[22,14],[25.15,15.4],[25.10,18.55],[22,21],[14,20],[9,20],[6,22],[1,21],[-4,20],[-12,20],[-17,19],[-21,20],[-26,14],[-26,9],[-21,6],[-24,2]],
	[[-31,2],[-31,-4],[-34,-7],[-31,-11],[-36,-17],[-36,-23],[-42,-23],[-46,-19],[-53,-20],[-63,-17],[-64,-13],[-69,-12],[-74,-6],[-73,0],[-68,5],[-63,6],[-57,10],[-55,14],[-48,17],[-43,11],[-43,7],[-38,9],[-34,6]],
	[[30,-8],[33,-13],[31,-17],[36,-22],[41,-24],[47,-24],[53,-20],[59,-19],[68,-17],[71,-13],[74,-7],[73,0],[69,5],[64,7],[59,9],[55,8],[51,14],[45,16],[38,13],[36,6],[32,5],[30,-2]],
	[[-3,-21],[3,-21],[9,-19],[14,-22],[17,-27],[14,-31],[17,-37],[13,-42],[5,-42],[2,-39],[-2,-42],[-14,-42],[-17,-45],[-19,-54],[-24,-59],[-31,-58],[-34,-52],[-38,-50],[-45,-52],[-53,-49],[-58,-44],[-56,-38],[-51,-34],[-47,-34],[-42,-33],[-42,-29],[-36,-29],[-32,-32],[-28,-27],[-23,-24],[-17,-26],[-12,-21],[-7,-24]],
	[[5,-46],[5,-57],[11,-62],[17,-61],[22,-74],[29,-80],[36,-79],[42,-77],[48,-76],[56,-69],[62,-62],[67,-57],[65,-51],[58,-48],[59,-43],[54,-36],[47,-32],[41,-32],[36,-35],[32,-31],[25,-34],[22,-41],[17,-44],[12,-46]]
]
# Impassable watershed. Its spurs join the terraces above tidal, navigable inlets.
const BLUFFS := [
	[[-56,-17],[-52,-23],[-53,-28],[-49,-36],[-42,-34],[-43,-29],[-45,-25],[-42,-21],[-48,-17]],
	[[-36,-30],[-29,-34],[-17,-32],[-8,-24],[-3,-22],[-7,-18],[-5,-11],[-14,-9],[-22,-7],[-25,-10],[-29,-9],[-34,-6],[-37,-15],[-35,-21],[-32,-22],[-35,-26]],
	[[6,-24],[13,-36],[12,-42],[17,-49],[25,-48],[34,-39],[38,-33],[34,-30],[38,-24],[35,-15],[32,-10],[28,-11],[23,-9],[17,-10],[10,-12],[12,-18]],
	[[49,-36],[56,-41],[60,-34],[58,-30],[63,-25],[61,-16],[51,-20],[48,-25],[52,-28]],
	[[17,6],[24,3],[28,4],[33,0],[39,5],[41,11],[35,14],[30,11],[27,14],[21,11],[17,12]]
]

static func bluff(id: int) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for p in BLUFFS[id]:
		ring.append(Vector2(p[0],p[1]))
	return ring

const NAMES := ["Desguace","Vertedero inundado","Central eléctrica","Cementerio de barcos","Montaña de hierro"]
const GATES := [Vector2(-24,-1),Vector2(24,-5),Vector2(0,-14),Vector2(8,-42)]
const OUT := [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.UP]
const LENGTH := [7.,6.,7.,4.]
const WIDTH := 3.6
const CLEARANCE := 3.85
const SPINE := [
	Vector2(0,8.7),Vector2(0,3),Vector2(0,-1),Vector2(.6,-5),
	Vector2(0,-10),Vector2(0,-14),Vector2(0,-21),Vector2(-1,-24),
	Vector2(.6,-28.3),Vector2(2.2,-31.6),Vector2(2.2,-34.2),Vector2(3.9,-36.4),
	Vector2(6.7,-38.5),Vector2(7.7,-42),Vector2(7.7,-46),Vector2(9.8,-49),
	Vector2(10.3,-52),Vector2(14,-55),Vector2(21,-54),Vector2(28,-58),
	Vector2(36,-58),Vector2(43,-54),Vector2(44,-48),Vector2(41,-43),Vector2(44,-37),Vector2(44,-32)]
const WEST := [Vector2(0,-1),Vector2(-6,-1),Vector2(-12,1),Vector2(-18,-1),Vector2(-24,-1),Vector2(-31,-1),Vector2(-37,-1),Vector2(-41,1),Vector2(-47,1),Vector2(-50,-4),Vector2(-48,-10),Vector2(-42,-13),Vector2(-39,-17),Vector2(-39,-23)]
const EAST := [Vector2(.6,-5),Vector2(6,-6),Vector2(13,-4),Vector2(18,-5),Vector2(24,-5),Vector2(30,-5),Vector2(35,-5),Vector2(42,-3),Vector2(48,-6),Vector2(50,-10),Vector2(47,-15),Vector2(44,-18),Vector2(44,-24)]
const PIER := [Vector2(3.9,-36.4),Vector2(-3.3,-36.4),Vector2(-6.5,-36.6),Vector2(-9.45,-38.2),Vector2(-9.45,-41)]
const COVE := [Vector2(.6,-28.3),Vector2(-4,-30),Vector2(-11,-28),Vector2(-17,-31),Vector2(-23,-34),Vector2(-28,-37),Vector2(-34,-37),Vector2(-39,-34),Vector2(-39,-29)]
const PORT := Vector2(18.9,19.5)
const ROUTES := [SPINE,WEST,EAST,PIER,COVE,
	[Vector2(0,-1),Vector2(10,-1),Vector2(15,-.5),Vector2(15.7,9),Vector2(16.1,13.7),Vector2(20,16.3),Vector2(22,19)],
	[Vector2(20,16.3),PORT],
	[Vector2(16.1,13.7),Vector2(11,15.7),Vector2(0,16.7),Vector2(-7,17),Vector2(-18,17)],
	[Vector2(-50,-4),Vector2(-56,-4),Vector2(-62,-6),Vector2(-68,-7)],
	[Vector2(50,-10),Vector2(57,-11),Vector2(62,-10),Vector2(68,-9)],
	[Vector2(-47,1),Vector2(-48,6),Vector2(-51,10.5),Vector2(-55,12.5)],
	[Vector2(-34,-37),Vector2(-39,-38),Vector2(-47,-43),Vector2(-53,-43)],
	[Vector2(36,-58),Vector2(36,-65),Vector2(36.3,-72),Vector2(33,-76)],
]
const LINKS := [Rect2(-31,-3.65,7,5.3),Rect2(24,-7.65,6,5.3),Rect2(-2.65,-21,5.3,7),Rect2(5.35,-46,5.3,4),Rect2(-41.55,-29,5.1,6),Rect2(41.45,-32,5.1,8)]
const TIERS := [1,2,3,4,3,4]
static var contours: Array[PackedVector2Array] = []
static var bounds: Array[Rect2] = []

static func contour(i: int) -> PackedVector2Array:
	if contours.is_empty():
		for outline in SHAPES:
			var poly := PackedVector2Array()
			for p in outline:
				poly.append(Vector2(p[0],p[1]))
			contours.append(poly)
			var box := Rect2(poly[0],Vector2.ZERO)
			for p in poly:
				box = box.expand(p)
			bounds.append(box.grow(.01))
	return contours[i]

static func region(p: Vector2) -> int:
	if contours.is_empty():
		contour(0)
	for i in bounds.size():
		if bounds[i].has_point(p) and Geometry2D.is_point_in_polygon(p,contours[i]):
			return i
	for i in LINKS.size():
		if LINKS[i].grow(.01).has_point(p):
			return TIERS[i]
	return -1

static func open(p: Vector2, tier: int) -> bool:
	var area := region(p)
	return area>=0 and area<=tier

static func reserved(p: Vector2) -> bool:
	for line in ROUTES:
		for i in range(1,line.size()):
			var a: Vector2 = line[i-1]
			var b: Vector2 = line[i]
			if p.y>maxf(a.y,b.y)+CLEARANCE or p.y<minf(a.y,b.y)-CLEARANCE:
				continue
			if Geometry2D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)<CLEARANCE*CLEARANCE:
				return true
	return false

static func anchor(original: Vector2,tier: int,index: int) -> Vector2:
	match tier:
		0:
			if index>=24:
				return Vector2(original.x*1.35,original.y-8.)
		1: return Vector2(-46+original.x*.83,-5.+(original.y+1.5)*2.42)
		2: return Vector2(46+original.x*.92,-6.+(original.y+11.)*2.7)
		3:
			if index>=60 and index%2==0:
				return Vector2(-30+original.x,-37.+(original.y+30.)*.48)
			return Vector2(original.x,clampf(original.y,-39.,-25.))
	return original
