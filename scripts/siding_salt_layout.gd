extends RefCounted

# Island windmill's original work apron with a side throat to the receiving
# deck. The existing southwest hatch and stable save coordinates stay fixed.
const FLOOR := Rect2(-2.8,.8,8.0,3.2)
const NORTH_RAIL := 1.43
const SOUTH_RAIL := 3.94
# The .27 m approach allowance follows the rail center; it is not a
# second, invisible border. The deeper offset matches the clutch housing.
const DECK_SOLIDS := [
	Rect2(2.81,.8,2.50,NORTH_RAIL+.27-.8),
	Rect2(3.42,NORTH_RAIL+.26,1.94,.69),
	Rect2(2.81,SOUTH_RAIL-.26,2.50,.42),
]
const CLUTCH := Vector2(4.39,2.46)
const CAMERA_WIDTH := 9.68
const CAMERA_FOCUS := Vector2(1.02,-.02)
