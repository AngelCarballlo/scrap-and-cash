extends RefCounted

# Like OreMill outside: drive house west, shutter and press in the middle,
# cupola east. Local +Z leads back through the same loading shutter.
const FLOOR := Rect2(-4.2,.6,8.4,3.4)
const CONTROLS := [Vector2(-2.78,1.56),Vector2(0.,1.60),Vector2(2.78,1.56)]
const DIVIDERS := [
	Rect2(-1.65,.55,.26,.88),Rect2(1.39,.55,.26,.88),
	Rect2(-1.65,2.77,.26,1.33),Rect2(1.39,2.77,.26,1.33),
]
# Bases of the two adjustment stands and the guarded central clutch.
const STANDS := [
	Rect2(-3.59,.52,1.62,.76),Rect2(-.82,.52,1.64,.78),
	Rect2(1.97,.52,1.62,.76),
]
# Machinery sits beyond the walkable slab. Four rails close the gaps
# between the three solid stands; the front has a single shutter gap.
const REAR_GUARDS := [
	Rect2(-4.28,.42,.69,.18),Rect2(-1.97,.42,1.15,.18),
	Rect2(.82,.42,1.15,.18),Rect2(3.59,.42,.69,.18),
]
const FRONT_GUARDS := [Rect2(-4.28,4.,3.31,.16),Rect2(.97,4.,3.31,.16)]
const CAMERA_WIDTH := 9.18
const CAMERA_HEIGHT := 9.72
const CAMERA_FOCUS := Vector2(0.,-.03)
