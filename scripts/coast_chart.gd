extends Control
const Shore := preload("res://scripts/coast.gd")
const Feed := preload("res://assets/ui/feed.svg")
const Crane := preload("res://assets/ui/crane.svg")
const Paper := Color("#d0c7a6")
const Dark := Color("#314944")
const Rust := Color("#a95e38")
var yard

func xy(at: Vector2) -> Vector2:
	return Vector2(size.x*.5+at.x*7.7,18+(at.y+43)*7.9)

func _draw() -> void:
	if not yard:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#496965"))
	for i in range(12):
		var y := 16+i*39.0
		draw_line(Vector2(0,y),Vector2(size.x,y),Color("#5e7c73"),1.0,true)
	var land := PackedVector2Array()
	for p: Vector2 in [Vector2(-13,-42),Vector2(12,-42),Vector2(15,-35),Vector2(14,-22),Vector2(14,-10),Vector2(15,2),Vector2(14,12),Vector2(-14,12),Vector2(-15,4),Vector2(-13,-9),Vector2(-15,-16),Vector2(-14,-29)]:
		land.append(xy(p))
	draw_colored_polygon(land,Paper)
	land.append(land[0])
	draw_polyline(land,Dark,2.0,true)
	var rail := PackedVector2Array([xy(Vector2(0,12)),xy(Vector2(0,3)),xy(Vector2(.8,-9)),xy(Vector2(-.35,-25)),xy(Shore.CRANE)])
	draw_polyline(rail,Dark,3.0,true)
	for j in range(3):
		var z := 3.0-j*9.5
		draw_dashed_line(xy(Vector2(-13.8,z)),xy(Vector2(13.8,z)),Rust if yard.zone<=j else Color("#76867b"),2.0,7.0)
	for i in range(Shore.CACHES.size()):
		# The chart marks a district, not the exact spot for optional side discoveries.
		if i >= 4 and not yard.salvage & (1 << i):
			continue
		var point: Vector2 = Shore.CACHES[i][0]
		var found := bool(yard.salvage & (1 << i))
		var pos := xy(point)
		draw_circle(pos,9,Dark if found else Paper)
		draw_arc(pos,9,0,TAU,28,Dark,1.8,true)
		var rhomb := PackedVector2Array([pos+Vector2(0,-5),pos+Vector2(5,0),pos+Vector2(0,5),pos+Vector2(-5,0)])
		draw_colored_polygon(rhomb,Color("#92c9a7") if found else Rust)
	var relay := xy(Shore.RELAY)
	draw_rect(Rect2(relay-Vector2(11,11),Vector2(22,22)),Dark if yard.relay_open() else Rust)
	draw_texture_rect(Feed,Rect2(relay-Vector2(8,8),Vector2(16,16)),false)
	var goal := xy(Shore.CRANE)
	draw_circle(goal,16,Dark if yard.crane else Rust)
	draw_texture_rect(Crane,Rect2(goal-Vector2(12,12),Vector2(24,24)),false)
	var you := xy(yard.position)
	draw_circle(you,6,Color("#fcf4d7"))
	draw_circle(you,3,Dark)
