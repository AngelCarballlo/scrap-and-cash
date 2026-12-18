extends Control
const PartArt := preload("res://scripts/part_art.gd")
const Road = preload("res://scripts/road.gd")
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
	return Vector2(size.x*.5,161)+(at+Vector2(0,27))*1.81

func pile_points() -> Array[Vector2]:
	return supplies(yard,focus_part)

static func supplies(y,part: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	if not y or part<0 or y.PARTS[part][3]>y.tool:
		return found
	for i in y.sites.size():
		var site: Dictionary = y.sites[i]
		if site.part==part and y.stock[i]>0 and site.zone<=y.zone:
			found.append(y.piece_at(i))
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
	var sea := Color("#163d4b")
	var tier := 4 if yard.ridge_open else int(yard.zone)
	var palette := ["#e4b770","#96bd75","#87bdcc","#da8560","#be7361"]
	draw_rect(Rect2(Vector2.ZERO,size),sea)
	for i in 9:
		draw_line(Vector2(0,12+i*32),Vector2(size.x,12+i*32),Color("#214956"))
		draw_line(Vector2(5+i*40,0),Vector2(5+i*40,285),Color("#214956"))
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(15,28),"N",0,-1,14,Paper)
	draw_colored_polygon(PackedVector2Array([Vector2(20,33),Vector2(13,54),Vector2(20,49),Vector2(27,54)]),Paper)
	for id in Road.BLUFFS.size():
		var ridge := PackedVector2Array()
		for p in Road.bluff(id):
			ridge.append(xy(p))
		draw_colored_polygon(ridge,Color("#507c59"))
	for id in 5:
		var coast := PackedVector2Array()
		for p in Road.contour(id):
			coast.append(xy(p))
		coast.append(coast[0])
		draw_polyline(coast,Color("#296171"),10.,true)
		draw_polyline(coast,Color("#68a9ac"),4.,true)
		coast.remove_at(coast.size()-1)
		draw_colored_polygon(coast,Color(palette[id]) if tier>=id else Color("#517175"))
	var routes: Array = Road.ROUTES
	if yard.civic.has("expansion"):
		# Crop only the old starter-yard branches. Neighbouring road sections
		# and the new Southern fork meet at the same bridge endpoints.
		routes = [Road.SPINE.slice(5),Road.WEST.slice(4),Road.EAST.slice(4),Road.PIER,Road.COVE]
		routes.append_array(Road.ROUTES.slice(8))
		for entry: Array in preload("res://scripts/civic_roads.gd").ROUTES:
			routes.append(entry[1])
	for route in routes:
		var points := PackedVector2Array()
		for p in route:
			points.append(xy(p))
		draw_polyline(points,Dark,3.8,true)
		draw_polyline(points,Paper,1.45,true)
	for i in Road.LINKS.size():
		var rect: Rect2 = Road.LINKS[i]
		var offset := Vector2.RIGHT*rect.size.x*.5 if i<2 else Vector2.DOWN*rect.size.y*.5
		var point := rect.get_center()
		draw_line(xy(point-offset),xy(point+offset),Paper if Road.TIERS[i]<=tier else sea,4.)
		if i==tier and i<Road.GATES.size():
			draw_circle(xy(point),8.,Color("#ffb735"))
			draw_string(font,xy(point)+Vector2(-2,5),"!",0,-1,14,Dark)
	var port := xy(Road.PORT)
	draw_circle(port,6.,sea)
	draw_circle(port,3.8,Color("#ffbc50"))
	if yard.zone==3:
		for i in yard.Arch.CENTERS.size():
			var ring := PackedVector2Array()
			for p in yard.Arch.island_polygon(i):
				ring.append(xy(p))
			var tint: Color = Color(["#dfbb7d","#bc8254","#95b361","#b7cfda","#efa6a2","#70ab83"][i])
			draw_colored_polygon(ring,tint)
			ring.append(ring[0])
			draw_polyline(ring,Paper,1.,true)
		for i in yard.Arch.PORTS.size():
			if yard.Arch.available(i,yard):
				var berth := xy(yard.Arch.PORTS[i][2])
				draw_circle(berth,4.,sea)
				draw_circle(berth,2.6,Color("#8de2dc"))
		draw_circle(xy(yard.boat.at),4.,Color("#f2c469"))
	if yard.barge_state>0:
		draw_line(xy(Shore.BARGE_MOOR),xy(Shore.BARGE_LOCKER),Paper,3.)
	for i in 5:
		var center := Vector2(22,308+i*37)
		var pin := xy([Vector2(-15,8),Vector2(-51,-14),Vector2(56,0),Vector2(-25,-46),Vector2(30,-45)][i])
		var ink := Color(palette[i]) if i<=tier else Color("#89a4a8")
		for pt in [center,pin]:
			draw_circle(pt,10.,sea)
			draw_arc(pt,9.,0,TAU,24,ink,1.5,true)
			draw_string(font,pt+Vector2(-4,5),str(i+1),0,-1,13,ink)
		draw_string(font,center+Vector2(20,5),Road.NAMES[i],0,-1,15,ink)
		var status := "Abierto" if i<=tier else ("Siguiente" if i==tier+1 else "Cerrado")
		draw_string(font,center+Vector2(214,5),status,HORIZONTAL_ALIGNMENT_RIGHT,78,13,Color("#ffbc50") if i==tier+1 else ink)
	for i in range(Shore.CACHES.size()):
		# The chart marks a district, not the exact spot for optional side discoveries.
		if i >= 4 and not yard.salvage & (1 << i):
			continue
		var point: Vector2 = Shore.CACHES[i][0]
		var found := bool(yard.salvage & (1 << i))
		var pos := xy(point)
		draw_circle(pos,5,Dark if found else Paper)
		draw_arc(pos,5,0,TAU,28,Dark,1.8,true)
		var rhomb := PackedVector2Array([pos+Vector2(0,-3),pos+Vector2(3,0),pos+Vector2(0,3),pos+Vector2(-3,0)])
		draw_colored_polygon(rhomb,Color("#92c9a7") if found else Rust)
	if focus_part>=0:
		var part_icon := PartArt.icon(focus_part)
		var nearest := closest_pile()
		for point in pile_points():
			var pin := xy(point)
			var radius := 15.0 if point==nearest else 12.0
			if point==nearest:
				draw_circle(pin,radius+2.7,Color("#f8dda0"))
			draw_circle(pin,radius,Dark)
			draw_arc(pin,radius,0,TAU,32,Paper,1.35,true)
			var inset := Vector2.ONE*(radius-1.5)
			draw_texture_rect(part_icon,Rect2(pin-inset,inset*2.),false)
	if yard.zone==3 and focus_part<0:
		draw_texture_rect(Crane,Rect2(xy(Shore.CRANE)-Vector2(7,7),Vector2(14,14)),false)
		if shows_dispatch():
			draw_texture_rect(Crate,Rect2(xy(Shore.DISPATCH)-Vector2(7,7),Vector2(14,14)),false)
	if focus_part<0:
		for id in yard.Siding.DOORS.size():
			var door:Vector2 = yard.Siding.DOORS[id]
			if id>=3 and not yard.boat.repaired:
				continue
			if id<3 and (yard.zone<mini(id+2,3) or (id==2 and not yard.ridge_open)):
				continue
			var pin := xy(door)
			var color := Color("#6feab3") if yard.station_open(id) else Color("#ffb44c")
			draw_rect(Rect2(pin-Vector2(4,4),Vector2(8,8)),Dark)
			draw_rect(Rect2(pin-Vector2(2,2),Vector2(4,4)),color)
			var cache := xy(Shore.CACHES[yard.Siding.CACHES[id]][0])
			if not yard.station_open(id):
				draw_dashed_line(pin,cache,color,1.,3.)
			else:
				# A repaired installation reveals its service plot on the chart.
				draw_line(pin,cache,color,1.5,true)
				draw_arc(cache,6.,0.,TAU,20,color,1.6,true)
	var you := xy(yard.position)
	draw_circle(you,6,Color("#fcf4d7"))
	draw_circle(you,4,Color("#f04d28"))
