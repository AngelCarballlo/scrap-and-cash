extends RefCounted

# X/Z floor plan of the keeper's wing and the adjoining lantern tower. Only
# the east stair links the two walkable levels; the rails match these solids.
const FLOOR := Rect2(-2.8,-3.96,5.6,7.96)
const STAIR_START := 3.14
const STAIR_TOP := -1.72
const LANDING_Y := 3.78
const STAIR_LEFT := 1.84
const STAIR_RIGHT := 2.8
const TREADS := 18
const SIGHT_FACE := Vector3(0.,1.02,.715)
const SIGNAL_FACE := Vector3(0.,1.67,.711)
const OBSTACLES := [
	Rect2(-2.87,.76,1.74,.88), # keeper's supplies
	Rect2(-2.86,-1.72,4.52,2.52), # lower rear wall and enclosed tower structure
	Rect2(1.65,-1.72,.19,4.86), # inner stair rail
	Rect2(-.76,-3.96,1.52,1.53), # guarded lantern base
]

static func height(at:Vector2) -> float:
	if at.y<=STAIR_TOP:
		return LANDING_Y
	if at.x>=STAIR_LEFT:
		return LANDING_Y*clampf(inverse_lerp(STAIR_START,STAIR_TOP,at.y),0.,1.)
	return 0.

# Contacts follow the real wooden deck/tread, while walking uses its
# smooth equivalent for stable animation and view projection.
static func contact_height(at:Vector2) -> float:
	if at.y<=STAIR_TOP:
		return LANDING_Y+.038
	if at.x>=STAIR_LEFT and at.y<STAIR_START:
		var step:=clampi(floori(inverse_lerp(STAIR_START,STAIR_TOP,at.y)*TREADS),0,TREADS-1)
		return LANDING_Y*(step+.5)/TREADS+.03
	return .043

static func ray_floor(origin:Vector3,direction:Vector3) -> Vector2:
	# An orthographic ray may pass through both levels. Prefer the actual
	# upper tread/landing, not the invisible Y=0 continuation behind it.
	var slope:=LANDING_Y/(STAIR_START-STAIR_TOP)
	var planes:=[Plane(Vector3.UP,LANDING_Y),
		Plane(Vector3(0.,1.,slope).normalized(),Vector3(0.,0.,STAIR_START)),
		Plane(Vector3.UP,0.)]
	for i in planes.size():
		var hit:Variant=planes[i].intersects_ray(origin,direction)
		if hit==null:
			continue
		var at:=Vector2(hit.x,hit.z)
		if i==0 and at.y<=STAIR_TOP and at.y>=FLOOR.position.y and absf(at.x)<=FLOOR.end.x:
			return at
		if i==1 and at.x>=STAIR_LEFT and at.x<=STAIR_RIGHT and at.y<=STAIR_START and at.y>=STAIR_TOP:
			return at
		if i==2:
			return at
	return Vector2.INF
