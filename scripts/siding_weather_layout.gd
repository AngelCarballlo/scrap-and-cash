extends RefCounted

# The scaled cutaway keeps the orange cabin in front and the original right
# roof hatch above it. The operator can only reach the roof via its steps.
const FLOOR := Rect2(-2.8,-1.80,5.6,5.8)
const ROOF_Y := 1.68
const TREADS := 10
const FOOT := 2.92
const TOP := .24
const LEFT := 1.68
const RIGHT := 2.8
const CONTROLS := [Vector2(-1.85,1.42),Vector2(-.15,1.58),Vector2(2.22,-1.53)]
const OBSTACLES := [
	Rect2(-2.81,-1.83,4.49,2.38), # west cabin wall and instrument bases
	Rect2(1.48,.55,.20,2.37), # left staircase stringer/guard
	Rect2(-2.51,.49,1.32,.68), # vane desk with grounded frame
	Rect2(-.81,.49,1.32,.82), # calibration desk
]

static func height(at:Vector2) -> float:
	if at.x>=LEFT:
		return ROOF_Y*clampf(inverse_lerp(FOOT,TOP,at.y),0.,1.)
	return 0.

# Follow the actual raised tread for the contact shadow. Navigation stays
# continuous so footsteps and touch projection do not snap.
static func contact_height(at:Vector2) -> float:
	if at.x>=LEFT and at.y<=TOP:
		return ROOF_Y+.037
	if at.x>=LEFT and at.y<FOOT:
		var step:=clampi(floori(inverse_lerp(FOOT,TOP,at.y)*TREADS),0,TREADS-1)
		return ROOF_Y*(step+.5)/TREADS+.032
	return .037

static func ray_floor(origin:Vector3,direction:Vector3) -> Vector2:
	var slope:=ROOF_Y/(FOOT-TOP)
	var planes:=[Plane(Vector3.UP,ROOF_Y),
		Plane(Vector3(0.,1.,slope).normalized(),Vector3(0.,0.,FOOT)),
		Plane(Vector3.UP,0.)]
	for i in planes.size():
		var hit:Variant=planes[i].intersects_ray(origin,direction)
		if hit==null:
			continue
		var point:=Vector2(hit.x,hit.z)
		if i==0 and point.x>=LEFT and point.x<=RIGHT and point.y>=FLOOR.position.y and point.y<=TOP:
			return point
		if i==1 and point.x>=LEFT and point.x<=RIGHT and point.y>=TOP and point.y<=FOOT:
			return point
		if i==2:
			return point
	return Vector2.INF
