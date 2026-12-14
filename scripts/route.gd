extends RefCounted

const Yard := preload("res://scripts/yard.gd")
const STEP := .20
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
	var north := y.gate_z()+.35
	var top := ceili((Yard.COAST.BARGE_END if y.barge_state>0 else north)/STEP)
	if y.ridge_open:
		top = ceili(Yard.COAST.RIDGE.position.y/STEP)
	grid.region = Rect2i(-13,-11,27,25) if inside else Rect2i(-71,top,143,62-top)
	grid.update()
	if inside:
		for rect: Rect2 in [Yard.Cabin.BED,Yard.Cabin.DESK,Yard.Cabin.STOVE]:
			_wall(grid,rect)
		if destination.y>2.65 and absf(destination.x)<.85:
			destination = Vector2(0,2.8)
	else:
		if y.barge_state>0 or y.ridge_open:
			for row in range(top,ceili(north/STEP)):
				for x in range(-71,72):
					var deck := y.barge_state>0 and row*STEP>=Yard.COAST.BARGE_END and Yard.COAST.barge_lane(x*STEP)
					if not deck and not (y.ridge_open and Yard.COAST.RIDGE.has_point(Vector2(x,row)*STEP)):
						grid.set_point_solid(Vector2i(x,row))
		for i in y.solids.size():
			var key := y.solid_unlocks[i]
			if key.is_empty() or y.get(key):
				_wall(grid,y.solids[i].grow(.42) if mounted else y.solids[i])
		for i in Yard.Wrecks.CENTERS.size():
			if y.blocked(i):
				_wall(grid,Yard.Wrecks.bounds(i).grow(.58 if mounted else .18))
		if not mounted or y.shovel.occupied:
			_wall(grid,y.car_bounds().grow(.18))
	var source := _nearest(grid,start)
	var goal := _nearest(grid,destination)
	path = grid.get_point_path(source,goal,true)
	if inside and destination.y>=2.8 and absf(destination.x)<.85:
		path.append(Vector2(0,2.75))

func steer(y: Yard, dt: float) -> Vector2:
	var here := y.room_position if y.indoors else y.position
	while cursor<path.size() and here.distance_to(path[cursor])<.064:
		cursor += 1
	if cursor==path.size():
		cancel()
		return Vector2.ZERO
	stalled = stalled+dt if here.distance_squared_to(last)<.000001 else 0.
	last = here
	if stalled>.35:
		cancel()
		return Vector2.ZERO
	var step := (3.15 if y.indoors else y.speed())*dt
	return ((path[cursor]-here)/maxf(step,.001)).limit_length()
