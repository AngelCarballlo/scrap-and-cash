extends RefCounted

const Yard := preload("res://scripts/yard.gd")
var STEP := .20
var path := PackedVector2Array()
var cursor := 0
var last := Vector2.INF
var stalled := 0.0
var barge_edge_retry_used := false

func cancel() -> void:
	path.clear()
	cursor = 0
	stalled = 0.
	barge_edge_retry_used = false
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
	var quarry_mounted := mounted and y.digger.occupied
	var start := from if helper else (y.room_position if inside else y.position)
	var island := -1 if inside or mounted else Yard.Arch.island_at(start)
	STEP = .20 if inside else (.65 if mounted and y.boat.occupied else .4)
	grid.cell_size = Vector2.ONE*STEP
	grid.region = Rect2i(-13,-11,27,25) if inside else Rect2i(-193,-206,386,267)
	if inside and (y.in_pump or y.in_siding):
		var floor_rect := Yard.Siding.room_floor(y.station) if y.in_siding else Yard.Pump.FLOOR
		grid.region = Rect2i(Vector2i((floor_rect.position/STEP).round()),Vector2i((floor_rect.size/STEP).round())+Vector2i.ONE)
	elif mounted and y.boat.occupied:
		var sea := Yard.Arch.SEA
		var first := Vector2i((sea.position/STEP).ceil())
		var end := Vector2i((sea.end/STEP).floor())
		grid.region = Rect2i(first,end-first)
	elif quarry_mounted:
		var quarry := Yard.Recovery.QUARRY
		var first := Vector2i(((quarry.position-Vector2.ONE*.001)/STEP).ceil())
		var end := Vector2i(((quarry.end+Vector2.ONE*.001)/STEP).floor())
		grid.region = Rect2i(first,end-first+Vector2i.ONE)
		destination = destination.clamp(quarry.position,quarry.end)
	elif island>=0:
		# A disembarked walk stays on its island. Two southern landings lie
		# beyond the mainland grid, which need not grow with the archipelago.
		var bounds := Yard.Arch.island_bounds(island).grow(1.)
		grid.region = Rect2i(Vector2i((bounds.position/STEP).floor()),Vector2i((bounds.size/STEP).ceil())+Vector2i.ONE)
	grid.update()
	if inside and y.in_pump:
		for rect:Rect2 in Yard.Pump.OBSTACLES:
			_wall(grid,rect)
	elif inside:
		if y.in_siding:
			for rect in Yard.Siding.room_obstacles(y.station):
				_wall(grid,rect)
		else:
			for rect: Rect2 in [Yard.Cabin.BED,Yard.Cabin.DESK,Yard.Cabin.STOVE]:
				_wall(grid,rect)
			if destination.y>2.65 and absf(destination.x)<.85:
				destination = Vector2(0,2.8)
	elif mounted and y.boat.occupied:
		for i in 5:
			_close_shore(grid,Yard.Road.contour(i))
		for i in Yard.Road.BLUFFS.size():
			_close_shore(grid,Yard.Road.bluff(i))
		for i in Yard.Arch.CENTERS.size():
			_close_shore(grid,Yard.Arch.island_polygon(i))
		for link: Rect2 in Yard.Road.LINKS:
			_wall(grid,link.grow(.54))
		for obstacle:Rect2 in Yard.Arch.OBSTACLES:
			_wall(grid,obstacle.grow(.8))
		if y.barge_state>0:
			_wall(grid,Yard.Arch.BARGE.grow(.90))
		# Rasterise just the few cells around each oriented jetty. Give the
		# steering tolerance room to round the corners without grazing a post.
		for i in Yard.Arch.PORTS.size():
			var port: Array = Yard.Arch.PORTS[i]
			var bounds := Rect2i(_cell(port[1]),Vector2i.ZERO).expand(_cell(port[2])).grow(4)
			for x in range(bounds.position.x,bounds.end.x+1):
				for z in range(bounds.position.y,bounds.end.y+1):
					var cell := Vector2i(x,z)
					if Yard.Arch.pier_blocks(i,Vector2(cell)*STEP,.22):
						grid.set_point_solid(cell)
		destination = Yard.Arch.berth_target(destination,y)
	else:
		# Fill horizontal spans instead of testing every cell against every coastline.
		grid.fill_solid_region(grid.region,true)
		if island>=0:
			_open_polygon(grid,Yard.Arch.island_polygon(island))
		elif quarry_mounted:
			for z in range(grid.region.position.y,grid.region.end.y):
				for x in range(grid.region.position.x,grid.region.end.x):
					var cell := Vector2i(x,z)
					if y.quarry_contains(Vector2(cell)*STEP):
						grid.set_point_solid(cell,false)
		else:
			var tier := 4 if y.ridge_open else y.zone
			for i in tier+1:
				_open_polygon(grid,Yard.Road.contour(i))
			for i in Yard.Road.LINKS.size():
				if Yard.Road.TIERS[i]<=tier:
					_open_rect(grid,Yard.Road.LINKS[i])
			if y.barge_state>0 and not mounted:
				_open_rect(grid,Rect2(-4.,Yard.COAST.BARGE_END,1.8,4.2))
		for id in Yard.Siding.CACHES.size():
			if not y.station_open(id):
				_wall(grid,Yard.Siding.sealed_area(y,id))
		if y.pump_stage<2 and island<0:
			_wall(grid,Yard.Pump.CROSS)
			_wall(grid,Yard.Pump.SPUR)
		for i in y.solids.size():
			if y.solid_active(i):
				_wall(grid,y.solids[i].grow(.42) if mounted else y.solids[i])
		for wall in y.fence_walls(true):
			_wall(grid,wall.grow(.35) if mounted else wall)
		for i in Yard.Wrecks.CENTERS.size():
			if y.blocked(i):
				_wall(grid,Yard.Wrecks.bounds(i).grow(.58 if mounted else .18))
		for bounds in y.parked_bounds(helper or quarry_mounted,quarry_mounted):
			_wall(grid,bounds)
	var source := _nearest(grid,start)
	var goal := _nearest(grid,destination)
	# Step onto the mooring before turning along the beach. The edge cell
	# alone can be reached within steering tolerance while still over water.
	var leave_deck := not helper and not inside and not mounted and y.barge_state>0 \
			and not y.land(start,false) and y.land(start) and not Yard.COAST.barge_lane(destination.x)
	if leave_deck:
		var mooring := _cell(Yard.COAST.BARGE_MOOR)
		if not grid.is_point_solid(mooring):
			var ramp := grid.get_point_path(source,mooring,true)
			var beach := grid.get_point_path(mooring,goal,true)
			if not ramp.is_empty() and not beach.is_empty():
				path = ramp
				path.append_array(beach.slice(1))
	if path.is_empty():
		path = grid.get_point_path(source,goal,true)
		if leave_deck:
			# If a parked bike covers the mooring, hug the dry side of the lip.
			for i in path.size():
				if not y.land(path[i],false):
					continue
				if y.land(path[i]+Vector2.UP*.1,false):
					break
				path[i].y += .1
	if not inside and not path.is_empty() and path[-1].distance_to(destination)<.29:
		var reachable: bool
		if mounted and y.boat.occupied:
			reachable = Yard.Arch.navigable(destination,y.barge_state>0)
		elif quarry_mounted:
			reachable = y.quarry_contains(destination) and y.sweep_quarry(path[-1],destination).is_equal_approx(destination)
		else:
			reachable = y.land(destination,not mounted)
		if reachable:
			path.append(destination)
	if inside and not y.in_pump and not y.in_siding and destination.y>=2.8 and absf(destination.x)<.85:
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
	var move := ((path[cursor]-here)/maxf(step,.001)).limit_length()
	# A lateral tap route onto the barge can stall on a shared shoreline
	# edge: both axis sweeps reject a near-boundary step. Step inland
	# once, then keep the original waypoints and ordinary solid checks.
	if not barge_edge_retry_used and stalled>.05 and not y.indoors and y.barge_state>0 \
			and absf(path[cursor].y-here.y)<.064 and move.y<=0. and not is_zero_approx(move.x) \
			and y.land(path[-1]) and not y.land(path[-1],false) and y.land(here,false) \
			and not y.land(here+Vector2(move.x*step,0.)) and y.land(here+Vector2.DOWN*step,false):
		barge_edge_retry_used = true
		return Vector2.DOWN
	return move

func _open_rect(grid: AStarGrid2D,rect: Rect2):
	var start := Vector2i((rect.position/STEP).ceil())
	var end := Vector2i((rect.end/STEP).floor())
	grid.fill_solid_region(Rect2i(start,end-start+Vector2i.ONE),false)

func _close_shore(grid: AStarGrid2D,poly: PackedVector2Array) -> void:
	for offset in Geometry2D.offset_polygon(poly,.55,Geometry2D.JOIN_ROUND):
		_open_polygon(grid,offset,true)

func _open_polygon(grid: AStarGrid2D,poly: PackedVector2Array,closed := false):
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
				var trimmed := Rect2i(first,row,last-first+1,1).intersection(grid.region)
				if trimmed.has_area():
					grid.fill_solid_region(trimmed,closed)
