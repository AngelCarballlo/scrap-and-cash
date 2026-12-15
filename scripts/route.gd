extends RefCounted

const Yard := preload("res://scripts/yard.gd")
var STEP := .20
var path := PackedVector2Array()
var cursor := 0
var last := Vector2.INF
var stalled := 0.0

func cancel() -> void:
	path.clear()
	cursor = 0
	stalled = 0.
	last = Vector2.INF

func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at/STEP).round())

func _wall(grid: AStarGrid2D, rect: Rect2) -> void:
	var start := Vector2i(((rect.position-Vector2.ONE*.04)/STEP).ceil())
	var end := Vector2i(((rect.end+Vector2.ONE*.04)/STEP).floor())
	var cover := Rect2i(start,end-start+Vector2i.ONE).intersection(grid.region)
	if cover.has_area():
		grid.fill_solid_region(cover,true)

func _nearest(grid: AStarGrid2D, at: Vector2) -> Vector2i:
	var cell := _cell(at).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	if not grid.is_point_solid(cell):
		return cell
	var best := cell
	var distance := INF
	for r in range(1,21):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r:
					continue
				var p := cell+Vector2i(x,y)
				if grid.region.has_point(p) and not grid.is_point_solid(p):
					var d := at.distance_squared_to(Vector2(p)*STEP)
					if d<distance:
						best = p
						distance = d
		if distance<r*r*STEP*STEP:
			break
	return best

func plan(y: Yard, destination: Vector2,from := Vector2.INF) -> void:
	cancel()
	var grid := AStarGrid2D.new()
	grid.cell_size = Vector2.ONE*STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	var helper := from!=Vector2.INF
	var inside := y.indoors and not helper
	var mounted := y.driving and not helper
	var start := from if helper else (y.room_position if inside else y.position)
	STEP = .20 if inside else .4
	grid.cell_size = Vector2.ONE*STEP
	grid.region = Rect2i(-13,-11,27,25) if inside else Rect2i(-165,-180,331,224)
	grid.update()
	if inside:
		for rect: Rect2 in [Yard.Cabin.BED,Yard.Cabin.DESK,Yard.Cabin.STOVE]:
			_wall(grid,rect)
		if destination.y>2.65 and absf(destination.x)<.85:
			destination = Vector2(0,2.8)
	elif mounted and y.boat.occupied:
		grid.fill_solid_region(grid.region,true)
		_open_rect(grid,Yard.Recovery.WATER)
		_wall(grid,Rect2(Yard.Recovery.ISLAND-Vector2.ONE*1.3,Vector2.ONE*2.6))
		destination=destination.clamp(Yard.Recovery.WATER.position,Yard.Recovery.WATER.end)
	else:
		# Fill horizontal spans instead of testing every cell against every coastline.
		grid.fill_solid_region(grid.region,true)
		var tier := 4 if y.ridge_open else y.zone
		for i in tier+1:
			_open_polygon(grid,Yard.Road.contour(i))
		for i in Yard.Road.LINKS.size():
			if Yard.Road.TIERS[i]<=tier:
				_open_rect(grid,Yard.Road.LINKS[i])
		if y.barge_state>0 and not mounted:
			_open_rect(grid,Rect2(-4.,Yard.COAST.BARGE_END,1.8,4.2))
		for i in y.solids.size():
			var key := y.solid_unlocks[i]
			if key.is_empty() or y.get(key):
				_wall(grid,y.solids[i].grow(.42) if mounted else y.solids[i])
		for wall in y.fence_walls(true):
			_wall(grid,wall.grow(.35) if mounted else wall)
		for i in Yard.Wrecks.CENTERS.size():
			if y.blocked(i):
				_wall(grid,Yard.Wrecks.bounds(i).grow(.58 if mounted else .18))
		for bounds in y.parked_bounds(helper):
			_wall(grid,bounds)
		if mounted and y.digger.occupied:
			var quarry := Yard.Recovery.QUARRY
			destination=destination.clamp(quarry.position,quarry.end)
			_wall(grid,Rect2(-66.,quarry.end.y+.15,132.,65.))
			_wall(grid,Rect2(-66.,-72.,quarry.position.x+66.,90.))
	var source := _nearest(grid,start)
	var goal := _nearest(grid,destination)
	path = grid.get_point_path(source,goal,true)
	if not inside and not path.is_empty() and path[-1].distance_to(destination)<.29 and y.land(destination,not mounted):
		path.append(destination)
	if inside and destination.y>=2.8 and absf(destination.x)<.85:
		path.append(Vector2(0,2.75))

func steer(y: Yard, dt: float) -> Vector2:
	var here := y.room_position if y.indoors else y.position
	var tolerance := .24 if y.driving else .064
	while cursor<path.size() and here.distance_to(path[cursor])<tolerance:
		cursor += 1
	if cursor==path.size():
		cancel()
		return Vector2.ZERO
	stalled = stalled+dt if here.distance_squared_to(last)<.000001 else 0.
	last = here
	if stalled>.35:
		cancel()
		return Vector2.ZERO
	if y.driving:
		var look := cursor
		return ((path[look]-here)/.68).limit_length()
	var step := (3.15 if y.indoors else y.speed())*dt
	return ((path[cursor]-here)/maxf(step,.001)).limit_length()

func _open_rect(grid: AStarGrid2D,rect: Rect2):
	var start := Vector2i((rect.position/STEP).ceil())
	var end := Vector2i((rect.end/STEP).floor())
	grid.fill_solid_region(Rect2i(start,end-start+Vector2i.ONE),false)

func _open_polygon(grid: AStarGrid2D,poly: PackedVector2Array):
	for row in range(grid.region.position.y,grid.region.end.y):
		var z := row*STEP
		var cuts := PackedFloat32Array()
		for j in poly.size():
			var a := poly[j-1]
			var b := poly[j]
			if (a.y>z)!=(b.y>z):
				cuts.append(lerpf(a.x,b.x,(z-a.y)/(b.y-a.y)))
		cuts.sort()
		for j in range(0,cuts.size(),2):
			var first := ceili(cuts[j]/STEP)
			var last := floori(cuts[j+1]/STEP)
			if last>=first:
				grid.fill_solid_region(Rect2i(first,row,last-first+1,1),false)
