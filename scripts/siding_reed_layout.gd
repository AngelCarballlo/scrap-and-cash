extends RefCounted

# Like the exterior: access from the east deck, paddlewheel to its left.
# The shallow channel runs out beneath the front (south) cutaway.
const FLOOR := Rect2(-3.20,-2.60,6.34,6.60)
const ENTRY := Vector2(1.43,3.36)
const EXIT := Vector2(1.43,4.)
const CAMERA_WIDTH := 8.00
const CAMERA_FOCUS := Vector2(0.,-.23)
const CONTROLS := [Vector2(-2.70,-.34), Vector2(.88,-1.92), Vector2(1.64,2.36)]
const CHANNEL_X := -1.42
const BRIDGE := Rect2(-2.49,.18,2.17,1.13)
const OBSTACLES := [
	Rect2(-2.31,-2.69,1.78,2.87),
	Rect2(-2.31,1.31,1.78,2.81),
	Rect2(-3.28,1.61,1.03,2.50),
]
