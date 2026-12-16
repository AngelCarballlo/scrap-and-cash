extends RefCounted

# World X/Z, sharing the same terrain texture as the native main roads.
const OFFSET := Vector2(80.,86.)
const PIXELS_PER_UNIT := 8.
const DISTANCE_RANGE := 2.2

# Short arcs at each bend avoid right-angle strips in the yard. The west and
# north stubs start on existing tracks; the south end overlaps the ramp lip.
const ROUTES := [
	[1.10,[Vector2(-20.1,-.82),Vector2(-20.14,.4),Vector2(-20.22,2.1),Vector2(-20.17,3.8),Vector2(-19.9,5.1),Vector2(-19.31,5.91),Vector2(-18.3,6.35),Vector2(-17.2,6.54),Vector2(-16.32,7.05),Vector2(-15.53,7.54),Vector2(-14.65,7.72),Vector2(-11.25,7.73),Vector2(-8.66,7.54),Vector2(-5.4,7.18),Vector2(-3.13,7.13),Vector2(0.,7.25)]],
	[1.48,[Vector2(0.,-1.),Vector2(0.,-.15),Vector2(0.,1.43),Vector2(.16,2.49),Vector2(.54,3.07),Vector2(1.33,3.42),Vector2(3.1,3.53),Vector2(6.6,3.48),Vector2(9.43,3.47),Vector2(12.88,3.51)]],
	[1.37,[Vector2(9.35,3.47),Vector2(10.03,4.0),Vector2(10.39,4.84),Vector2(10.49,6.2),Vector2(10.39,8.35),Vector2(10.14,10.09),Vector2(9.53,12.12),Vector2(9.23,13.43),Vector2(9.2,15.25),Vector2(9.2,17.04),Vector2(9.2,19.82)]],
]

# Workshop aprons stay open, as do the extended roads and the outside ramp queue.
static func reserved(p: Vector2) -> bool:
	if Rect2(2.9,-.08,11.0,5.94).has_point(p):
		return true
	for entry: Array in ROUTES:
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
					var wear := 1.-smoothstep(.48,.84,d)
					if d>=original.r and wear<=original.b:
						continue
					# R/G still drive the native profile and center paint;
					# B marks the new compacted-aggregate path only in the pilot.
					image.set_pixel(x,z,Color(minf(d,original.r),0. if d<original.r else original.g,maxf(wear,original.b),1.))
	# Keep the texture object: the terrain ShaderMaterials already reference it.
	mask.update(image)
