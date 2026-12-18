extends "res://tools/test_input.gd"

const Save := preload("res://scripts/local_save.gd")
var max_step := 0.
var route_distance := 0.

func native_point(point: Vector3) -> Vector2:
	var w = game.world
	var p: Vector2 = w.cam.unproject_position(point)
	var logical: Vector2 = p*w.size/Vector2(w.viewport.size)+w.global_position
	return root.get_stretch_transform()*logical

func aim_at(at: Vector2) -> Vector2:
	var w = game.world
	var p: Vector2 = w.cam.unproject_position(Vector3(at.x,0.,at.y))
	return p*w.size/Vector2(w.viewport.size)+w.global_position

func walk_to(goal: Vector2, title: String) -> void:
	var y: Yard = game.state
	var at := aim_at(goal)
	var start := y.position
	check(game.get_viewport_rect().grow(-4.).has_point(at),title+" real screen aim")
	touch(at,6,true)
	touch(at,6,false)
	await frames(1)
	check(not game.route.path.is_empty(),title+" entered a real route")
	for i in 180:
		var before := y.position
		await process_frame
		var step := before.distance_to(y.position)
		max_step = maxf(max_step,step)
		route_distance += step
		if game.route.path.is_empty():
			break
	check(y.position.distance_to(goal)<.34 and y.position.distance_to(start)>.30,title+" traversed naturally")

func find_tread_corners(slab: Node3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for piece in slab.get_children():
		var model := piece as MeshInstance3D
		if not model or not model.mesh:
			continue
		for s in model.mesh.get_surface_count():
			var verts: PackedVector3Array = model.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v in verts:
				var local: Vector3 = model.transform*v
				# Independently identify deck top vertices in built geometry,
				# including baked SurfaceTool batches; ignore legs and railings.
				if absf(absf(local.x)-2.3)<.002 and absf(local.y-.0435)<.002 and absf(absf(local.z)-.47)<.002:
					if not result.has(local):
						result.append(local)
	return result

func waterline(w) -> float:
	for n in w.stage.get_children():
		var mesh := n as MeshInstance3D
		if mesh and mesh.material_override==w.water:
			return mesh.to_global(Vector3(0.,mesh.get_aabb().end.y,0.)).y
	return -INF

func sample_span(crossing: Node3D, slab: Node3D, corners: PackedVector3Array, sea: float) -> Dictionary:
	var native := Rect2(Vector2.ZERO,Vector2(root.size)).grow(-6.)
	var clear := 0
	var framed := 0
	var margin := INF
	for local in corners:
		var actual := slab.to_global(local)
		margin = minf(margin,actual.y-sea)
		clear += int(actual.y>sea and slab.is_visible_in_tree() and crossing.is_visible_in_tree())
		var pixel := native_point(actual)
		framed += int(native.has_point(pixel) and not game.world.cam.is_position_behind(actual))
	var skip: Rect2 = game.gate_skip.get_global_rect()
	var stretch := root.get_stretch_transform()
	var physical := Rect2(stretch*skip.position,stretch*skip.end-stretch*skip.position)
	return {"corners_clear":clear,"corners_framed":framed,"above_water_m":snappedf(margin,.001),
		"skip":game.gate_skip.is_visible_in_tree() and native.encloses(physical)}

func case_(gate: int, skip_finish: bool) -> void:
	var start := Yard.new()
	var entry: Vector2 = Yard.Road.GATES[gate]
	var axis: Vector2 = Yard.Road.OUT[gate]
	start.intro_step = Yard.Intro.DONE
	start.arms_port_day = 2
	start.day = 4
	start.zone = gate
	start.tool = 3
	start.mass_total = 600
	start.position = entry-axis*3.2
	start.cash = start.price("zone")+10
	var filename := "user://outer-cut-%d-%d.json"%[gate,Time.get_ticks_usec()]
	check(Save.write(filename,start),"write only the starting save")
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=filename
	game.play_cutscenes=false
	root.add_child(game)
	await frames(7)
	var y: Yard=game.state
	var w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	check(y.zone==gate and y.position.distance_to(start.position)<.005 and y.land(y.position),"valid seeded approach, no progress edits in scene")
	await walk_to(entry-axis*1.04,"Gate %d approach"%gate)
	await frames(8)
	var yaw: Vector2 = w.ground_direction(Vector2.RIGHT)
	check(y.at_gate() and game.gate_card.visible,"the normal gate purchase is in reach")
	var tap: Vector2 = game.gate_card.get_global_rect().get_center()
	touch(tap,7,true)
	touch(tap,7,false)
	await frames(1)
	check(y.construction>0. and y.zone==gate and y.cash==10,"normal tap pays exactly once")
	var crossing: Node3D = w.island.links[gate-2]
	var slab: Node3D = crossing.get_child(0)
	var corners := find_tread_corners(slab)
	var sea := waterline(w)
	check(corners.size()==4 and absf(sea+.58)<.002,"actual full deck mesh and actual sea top")
	if corners.size()!=4 or not is_finite(sea) or y.construction<=0.:
		return
	var first := {}
	var invalid := 0
	var observed := 0
	var closed := true
	for step in 186:
		await process_frame
		if y.construction<=0.:
			break
		closed = closed and not y.land(Yard.Road.LINKS[gate+2].get_center())
		if not w.showing_outer or observed>=12:
			continue
		var row := sample_span(crossing,slab,corners,sea)
		row["elapsed_s"] = snappedf(Yard.BUILD_SECONDS-y.construction,.001)
		if observed==0:
			first = row
		invalid += int(row.corners_clear<4 or row.corners_framed<4 or not row.skip)
		check(w.ground_direction(Vector2.RIGHT).dot(yaw)>.999,"Steering yaw remains the ordinary view")
		observed += 1
		if skip_finish and observed==12:
			await _touch_button(game.gate_skip)
			break
	print("OUTER_CUT ",JSON.stringify({"window":str(root.size),"gate":gate,"frames":observed,
		"unsafe_frames":invalid,"first":first,"closed_until_finish":closed,"cash":y.cash}))
	check(observed==12 and invalid==0,"EARLY_OUTER_CUT gate %d: first twelve frames must show fully emerged tread and framed Skip"%gate)
	check(closed and y.construction<=0. and y.cash==10 and (y.zone==3 if gate==2 else y.ridge_open),
		"Real finish or Skip keeps construction gate, one debit and outcome")
	check(y.land(Yard.Road.LINKS[gate+2].get_center()),"The completed remote crossing opens")
	await frames(44)
	check(w.bridge_camera==-1 and not w.showing_outer and game.route.path.is_empty(),"View returns and Skip never starts walking")
	if gate==2:
		for progress in [1.6,4.2,6.8,8.]:
			await walk_to(entry+axis*progress,"Main span %.1f"%progress)
		check(y.position.distance_to(entry+axis*8.)<.34 and max_step<.18 and route_distance>10.,
			"Real move completes crossing with no snap or extra cost")
	game.queue_free()
	await frames(3)

func exercise() -> void:
	if "wide" in OS.get_cmdline_user_args():
		root.size=Vector2i(1056,594)
	elif "compact" in OS.get_cmdline_user_args():
		root.size=Vector2i(320,568)
	else:
		root.size=Vector2i(390,844)
	await case_(2,false)
	await case_(3,true)
	print("Outer cut obstruction and traversal: ","FAIL" if failed else "PASS")
	quit(int(failed))
