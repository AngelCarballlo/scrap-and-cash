extends Control
## Sol y luna sobre un disco con 24 avances discretos hasta el cierre.

const TICKS := 24
const LAST_TICKS := 4
const JOLT_TIME := .12
const FACE_RADIUS := 16.
const DAY_SKY := Color("#a95a39")
const NIGHT_SKY := Color("#1b3559")
const SHADOW := Color("#111c2a")
const FRAME := Color("#213745")
const FRAME_EDGE := Color("#98aeaf")
const GOLD := Color("#ffde77")
const MOONLIGHT := Color("#e5f1ff")

var _tick := -1
var _jolt_left := 0.
var _warning := false
var _day_half := PackedVector2Array()
var _night_half := PackedVector2Array()

func _init() -> void:
	custom_minimum_size = Vector2(44,44)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 33:
		var rim := Vector2.from_angle(PI*i/32.)*FACE_RADIUS
		_day_half.append(Vector2(rim.x,-rim.y))
		_night_half.append(rim)

func set_cycle(is_night: bool, progress: float, reduced: bool, dt: float) -> void:
	var safe_progress := clampf(progress,0.,1.) if is_finite(progress) else 0.
	var next_tick := TICKS if is_night else floori(safe_progress*TICKS+.00001)
	var was_shaking := _jolt_left>0.
	if is_night or reduced or next_tick<_tick:
		_jolt_left = 0.
	elif _tick>=0 and next_tick>_tick and next_tick>TICKS-LAST_TICKS:
		_jolt_left = JOLT_TIME
	elif is_finite(dt) and dt>0.:
		_jolt_left = maxf(0.,_jolt_left-dt)
	var warning := not is_night and next_tick>TICKS-LAST_TICKS
	if next_tick!=_tick or warning!=_warning or was_shaking or _jolt_left>0.:
		_tick = next_tick
		_warning = warning
		queue_redraw()

func _draw() -> void:
	var center := size*.5
	var shake := _jolt_left/JOLT_TIME
	var nudge := Vector2(cos(shake*TAU*2.35)*.8,sin(shake*TAU*1.65)*.34)*shake
	center += nudge
	draw_circle(center+Vector2(0,1.3),21.25,SHADOW,true,-1.,true)
	draw_circle(center,20.15,FRAME,true,-1.,true)
	draw_circle(center,20.,GOLD if _warning else FRAME_EDGE,false,2. if _warning else 1.,true)

	# Everything inside the rim moves together; the pointer stays at twelve.
	var angle := PI*maxi(0,_tick)/TICKS
	draw_set_transform(center,angle)
	draw_colored_polygon(_day_half,DAY_SKY)
	draw_colored_polygon(_night_half,NIGHT_SKY)
	draw_line(Vector2(-15.9,0),Vector2(15.9,0),Color("#677285"),.8,true)
	var sun := Vector2(0,-8.)
	for i in 8:
		var ray := Vector2.from_angle(TAU*i/8.)
		draw_line(sun+ray*4.8,sun+ray*6.4,GOLD,1.15,true)
	draw_circle(sun,3.8,GOLD,true,-1.,true)
	draw_circle(sun-Vector2(.6,.65),2.3,Color("#fff0b0"),true,-1.,true)

	# The glyph rotates with the disk, so the hollow points upper-right at night.
	var moon := Vector2(0,8.2)
	draw_circle(moon,4.85,MOONLIGHT,true,-1.,true)
	draw_circle(moon+Vector2(-1.85,1.4),4.15,NIGHT_SKY,true,-1.,true)
	for star in [Vector2(-8.1,7.5),Vector2(7.7,6.1),Vector2(-7.3,3.3),Vector2(5.9,11.3)]:
		draw_circle(star,.65,Color("#b2cced"),true,-1.,true)

	draw_set_transform(center)
	draw_circle(Vector2.ZERO,16.2,SHADOW,false,1.2,true)
	for i in 12:
		var mark := Vector2.from_angle(TAU*i/12.-PI*.5)
		draw_line(mark*17.55,mark*18.65,FRAME_EDGE,.8,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-2.2,-19.5),Vector2(2.2,-19.5),Vector2(0,-16.3)]),GOLD)
