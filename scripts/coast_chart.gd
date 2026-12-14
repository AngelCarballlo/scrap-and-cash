extends Control
const Shore := preload("res://scripts/coast.gd")
const Feed := preload("res://assets/ui/feed.svg")
const Crane := preload("res://assets/ui/crane.svg")
const Crate := preload("res://assets/ui/jobs.svg")
const Paper := Color("#d0c7a6")
const Dark := Color("#314944")
const Rust := Color("#a95e38")
var yard
var focus_part := -1

func xy(at: Vector2) -> Vector2:
	var extended: bool = is_instance_valid(yard) and yard.zone==3
	return Vector2(size.x*.5+at.x*7.7,18+(at.y+57)*6.3 if extended else 18+(at.y+43)*7.9)

func pile_points() -> Array[Vector2]:
	var found: Array[Vector2] = []
	if not yard or focus_part<0:
		return found
	for i in range(yard.sites.size()):
		var site: Dictionary = yard.sites[i]
		if site.part==focus_part and yard.stock[i]>0 and site.zone<=yard.zone and yard.PARTS[focus_part][3]<=yard.tool:
			found.append(yard.piece_at(i))
	return found

func closest_pile() -> Vector2:
	var closest := Vector2.INF
	var distance := INF
	for where in pile_points():
		var candidate: float = yard.position.distance_squared_to(where)
		if candidate<distance:
			distance = candidate
			closest = where
	return closest

func shows_dispatch() -> bool:
	return is_instance_valid(yard) and yard.zone==3 and yard.projects["dispatch"]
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
	if yard.zone==3:
		draw_rect(Rect2(xy(Shore.RIDGE.position),xy(Shore.RIDGE.end)-xy(Shore.RIDGE.position)),Paper if yard.ridge_open else Rust)
		draw_circle(xy(yard.Recovery.ISLAND),8.,Paper)
		draw_circle(xy(yard.boat.at),4.,Dark)
	if yard.barge_state>0:
		var near_edge := xy(Vector2(Shore.BARGE_MOOR.x-Shore.BARGE_HALF_WIDTH,Shore.BARGE_END))
		var far_edge := xy(Vector2(Shore.BARGE_MOOR.x+Shore.BARGE_HALF_WIDTH,-41.65))
		var deck := Rect2(near_edge,far_edge-near_edge)
		draw_rect(deck,Paper)
		draw_rect(deck,Dark,false,1.5)

	var rail := PackedVector2Array([xy(Vector2(0,12)),xy(Vector2(0,3)),xy(Vector2(.8,-9)),xy(Vector2(-.35,-25)),xy(Shore.CRANE)])
	draw_polyline(rail,Dark,3.0,true)
	for i in yard.Wrecks.CENTERS.size():
		var at: Vector2 = yard.Wrecks.CENTERS[i]
		if yard.blocked(i) and yard.area_at(at)<=yard.zone:
			var center := xy(at)
			draw_rect(Rect2(center-Vector2(13,3),Vector2(26,6)),Dark)
			draw_line(center-Vector2(11,0),center+Vector2(11,0),Color(yard.Wrecks.COLORS[yard.Wrecks.LEVEL[i]]),3.)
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
	if shows_dispatch():
		var siding := xy(Shore.DISPATCH)
		draw_rect(Rect2(siding-Vector2(10,10),Vector2(20,20)),Color("#4c6469"))
		draw_texture_rect(Crate,Rect2(siding-Vector2(7,7),Vector2(14,14)),false)
	if focus_part>=0:
		var part_icon: Texture2D = load("res://assets/parts/thumbs/%02d.png" % focus_part)
		var nearest := closest_pile()
		for point in pile_points():
			var pin := xy(point)
			var radius := 15.0 if point==nearest else 12.0
			if point==nearest:
				draw_circle(pin,radius+2.7,Color("#f8dda0"))
			draw_circle(pin,radius,Dark)
			draw_arc(pin,radius,0,TAU,32,Paper,1.35,true)
			draw_texture_rect(part_icon,Rect2(pin-Vector2(9,9),Vector2(18,18)),false)
	var goal := xy(Shore.CRANE)
	draw_circle(goal,16,Dark if yard.crane else Rust)
	draw_texture_rect(Crane,Rect2(goal-Vector2(12,12),Vector2(24,24)),false)
	for i in yard.Raids.PORTS.size():
		var pin := xy(yard.Raids.PORTS[i])
		draw_circle(pin,7,Dark if yard.watch.panels[i] else Rust)
		draw_string(ThemeDB.fallback_font,pin+Vector2(-3,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
	var you := xy(yard.position)
	draw_circle(you,6,Color("#fcf4d7"))
	draw_circle(you,3,Dark)
