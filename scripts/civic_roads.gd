extends RefCounted

# World X/Z, sharing the same terrain texture as the native main roads.
const OFFSET := Vector2(80.,86.)
const PIXELS_PER_UNIT := 8.
const DISTANCE_RANGE := 2.2

# Keep the original reservation footprints for all existing seed/slot pairs.
# Paint inside the available space, not through the chests and new fences.
const RESERVES := [
	[1.10,[Vector2(-20.1,-.82),Vector2(-20.14,.4),Vector2(-20.22,2.1),Vector2(-20.17,3.8),Vector2(-19.9,5.1),Vector2(-19.31,5.91),Vector2(-18.3,6.35),Vector2(-17.2,6.54),Vector2(-16.32,7.05),Vector2(-15.53,7.54),Vector2(-14.65,7.72),Vector2(-11.25,7.73),Vector2(-8.66,7.54),Vector2(-5.4,7.18),Vector2(-3.13,7.13),Vector2(0.,7.25)]],
	[1.48,[Vector2(0.,-1.),Vector2(0.,-.15),Vector2(0.,1.43),Vector2(.16,2.49),Vector2(.54,3.07),Vector2(1.33,3.42),Vector2(3.1,3.53),Vector2(6.6,3.48),Vector2(9.43,3.47),Vector2(12.88,3.51)]],
	[1.37,[Vector2(9.35,3.47),Vector2(10.03,4.0),Vector2(10.39,4.84),Vector2(10.49,6.2),Vector2(10.39,8.35),Vector2(10.14,10.09),Vector2(9.53,12.12),Vector2(9.23,13.43),Vector2(9.2,15.25),Vector2(9.2,17.04),Vector2(9.2,19.82)]],
]

# The enlarged plot replaces the original circulation, not the simulation.
# Width compression, then centre line. Each end either meets a threshold or
# merges into another track. Both the chart and the ground use these curves.
const Road := preload("res://scripts/road.gd")
const ROUTES := [
	# West service gate into the existing paved forecourt, north of cache 0.
	[1.23,[Vector2(-20.1,-1.34),Vector2(-20.2,.1),Vector2(-20.28,2.1),Vector2(-20.18,4.7),
		Vector2(-19.89,5.51),Vector2(-19.31,6.12),Vector2(-18.3,6.35),Vector2(-16.65,6.35),
		Vector2(-14.65,6.24),Vector2(-10.2,6.24),Vector2(-6.3,6.36),Vector2(-3.13,6.51),Vector2(0.,6.97)]],
	# Turn from the house gate to the three machine shops.
	RESERVES[1],
	# S bend around the servomotor and oil drums. The access itself stays straight.
	[1.47,[Vector2(9.35,3.47),Vector2(10.03,4.0),Vector2(10.39,4.84),Vector2(10.49,6.2),
		Vector2(10.33,7.1),Vector2(10.03,7.53),Vector2(9.43,7.91),Vector2(9.05,8.29),
		Vector2(8.99,9.25),Vector2(9.08,11.38),Vector2(9.19,13.43),Vector2(9.2,15.25),
		Vector2(9.2,16.9),Vector2(9.2,19.82)]],
	# A wider coast road outside the new sea wall; neither fork is a dead end.
	[1.11,[Vector2(-18.,17.),Vector2(-7.,17.),Vector2(.0,16.78),Vector2(5.,16.8),
		Vector2(9.2,16.9),Vector2(14.5,16.85),Vector2(18.47,16.61),Vector2(20.,16.3)]],
	[1.32,[Vector2(20.,16.3),Vector2(20.8,16.88),Vector2(21.54,17.97),Vector2(22.,19.)]],
	[1.32,[Vector2(20.,16.3),Vector2(19.65,17.6),Road.PORT]],
	# North of the fence: thread the gap under the old container.
	[1.12,[Vector2(-24.,-1.),Vector2(-20.1,-1.34),Vector2(-16.,-1.42),Vector2(-14.,-1.5),
		Vector2(-10.,-2.33),Vector2(-6.,-2.58),Vector2(-2.2,-2.81),Vector2(.3,-3.)]],
	[1.,[Vector2(0.,6.97),Vector2(0.,3.),Vector2(0.,-1.),Vector2(.6,-5.),Vector2(0.,-10.),Vector2(0.,-14.)]],
	[1.,[Vector2(.6,-5.),Vector2(6.,-6.),Vector2(13.,-4.),Vector2(18.,-5.),Vector2(24.,-5.)]],
]

# Foundations, workshop doors and the slip are present before the new roads.
static func worksite(p: Vector2) -> bool:
	return Rect2(2.9,-.08,11.0,5.94).has_point(p) or Rect2(7.6,18.3,3.2,2.7).has_point(p)

static func reserved(p: Vector2) -> bool:
	if worksite(p):
		return true
	for entry: Array in RESERVES:
		var route: Array = entry[1]
		var width: float = DISTANCE_RANGE*.88/entry[0]
		for index in range(1,route.size()):
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,route[index-1],route[index]))<width*width:
				return true
	return false

static func paint(world) -> void:
	paint_texture(world.island.road_mask)

static func paint_texture(mask: ImageTexture) -> void:
	if mask == null:
		return
	var image := mask.get_image()
	if image == null or image.is_empty():
		return
	var dims := image.get_size()
	# Only the Desguace surface ever sees this copy. Start clean so a closed
	# fence cannot inherit the old track underneath the current one.
	image.fill_rect(Rect2i(Vector2i((OFFSET-Vector2(27,15))*PIXELS_PER_UNIT),
		Vector2i(Vector2(54,38)*PIXELS_PER_UNIT)),Color(1,0,0,0))
	for entry: Array in ROUTES:
		var compression: float = entry[0]
		var route: Array = entry[1]
		var margin := Vector2.ONE*(DISTANCE_RANGE/compression)
		for index in range(1,route.size()):
			var a: Vector2 = route[index-1]
			var b: Vector2 = route[index]
			var delta := b-a
			var span := delta.length_squared()
			if span<=.0001:
				continue
			var lo := (Vector2(minf(a.x,b.x),minf(a.y,b.y))+OFFSET-margin)*PIXELS_PER_UNIT
			var hi := (Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+OFFSET+margin)*PIXELS_PER_UNIT
			for z in range(maxi(0,floori(lo.y)),mini(dims.y,ceili(hi.y))):
				for x in range(maxi(0,floori(lo.x)),mini(dims.x,ceili(hi.x))):
					var p := Vector2(x,z)/PIXELS_PER_UNIT-OFFSET
					var t := clampf((p-a).dot(delta)/span,0.,1.)
					var d := p.distance_to(a+delta*t)*compression/DISTANCE_RANGE
					var original := image.get_pixel(x,z)
					if d<original.r:
						image.set_pixel(x,z,Color(d,0.,0.,1.))
	mask.update(image)
