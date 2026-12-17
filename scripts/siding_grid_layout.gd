extends RefCounted

# The existing exterior hatch aligns with the western 2.9-unit bay.
# Local +Z faces the entrance apron, as on the visible south elevation.
const WEST := -2.90
const EAST := 2.90
const FLOOR := Rect2(-4.0,.8,8.0,3.2)
const ENTRY := Vector2(WEST,3.31)
const EXIT := Vector2(WEST,4.)
const CAMERA_WIDTH := 9.06
const CAMERA_MIN_HEIGHT := 9.16
const CAMERA_FOCUS := Vector2(0.,.04)
const CONTROLS := [Vector2(0.,1.16),Vector2(WEST,1.14),Vector2(EAST,1.78)]
# Structural pilasters separate service rooms. Keep a wide open threshold
# mid-aisle and cut the front half low for the existing isometric camera.
const DIVIDERS := [
	Rect2(-1.64,.72,.44,.69), Rect2(-1.64,2.95,.44,1.18),
	Rect2(1.20,.72,.44,.73), Rect2(1.20,2.95,.44,1.18),
]
const OBSTACLES := [
	DIVIDERS[0],DIVIDERS[1],DIVIDERS[2],DIVIDERS[3],
	Rect2(1.53,3.50,2.60,.63), # low cooling-room end wall; never a false exit
]
