extends SceneTree

const Yard = preload("res://scripts/yard.gd")
const Save = preload("res://scripts/local_save.gd")
const Display = preload("res://scripts/night_loot_display.gd")
var failures := 0

func check(ok: bool, label_: String) -> void:
	print(("PASS " if ok else "FAIL "),label_)
	if not ok:
		failures += 1

func item(at: Vector2, kind := 3) -> Dictionary:
	return {"kind":kind,"cash":75 if kind==3 else 400+100*kind,"x":at.x,"z":at.y}

func _initialize() -> void:
	var y := Yard.new()
	y.day = 901
	var cluster := Vector2(-9.75,10.)
	for i in 400:
		y.night_loot.append(item(cluster))
	y.night_loot.append(item(cluster,1))
	# Positions scattered across the court. No malformed rewards or synthetic unlimited stacks.
	for i in 1200:
		y.night_loot.append(item(Vector2(-12.5+float(i%90)*.25,4.25+floorf(float(i)/90.)*.5)))
	var stored := Save._encode_browser_snapshot(y)
	check(not stored.is_empty() and stored.to_utf8_buffer().size()<Save.MAX_BYTES,"Large legitimate grouped/dispersed backlog still fits the save envelope")
	var reloaded := Yard.new()
	check(Save._read_browser_payload(stored,reloaded)==Save.BrowserRead.OK and reloaded.night_loot.size()==1601,"Reopen all 1,601 grouped/dispersed rewards")
	if reloaded.night_loot.size()!=1601:
		quit(1)
		return

	var display := Display.new()
	var picked_budget := 0
	var seen := {}
	var visits := [Vector2(-12.5,4.25),Vector2(-9.5,6.25),Vector2(-6.,8.75),Vector2(4.,8.75),cluster]
	for origin: Vector2 in visits:
		display.refresh(reloaded,origin)
		check(display.points.size()<=Display.VISIBLE_LIMIT,"Bound draw-list at "+str(origin))
		check(not display.refresh(reloaded,origin),"Idle frame does not resort or resync")
		for at in display.points:
			seen[at] = true
		for i: Dictionary in reloaded.night_loot:
			var at := Vector2(i.x,i.z)
			if origin.distance_to(at)<=Yard.NIGHT_LOOT_REACH:
				picked_budget += int(i.cash)
				var found := false
				for p in display.points:
					if Display.cell(p)==Display.cell(at) and origin.distance_to(p)<=Yard.NIGHT_LOOT_REACH:
						found = true
						break
				if not found:
					check(false,"Reachable occupied cell uses a reachable real representative: "+str(at))
		reloaded.position = origin
		reloaded.collect_night_loot()

	check(seen.size()>Display.VISIBLE_LIMIT,"Moving reveals a different part of a backlog larger than the pool")
	var allowed_points := {}
	for i: Dictionary in reloaded.night_loot:
		allowed_points[Vector2(i.x,i.z)] = true
	display.refresh(reloaded,cluster)
	var draws_only_live := true
	for visible in display.points:
		draws_only_live = draws_only_live and allowed_points.has(visible)
	check(draws_only_live,"Pickup invalidates stale scene markers")
	check(reloaded.night_loot.size()>0 and reloaded.night_loot.size()<1200 and reloaded.watch_modules[1]==1,"Partial route takes the stacked boss module and leaves distant rewards")
	check(reloaded.cash+reloaded.cash_claim==picked_budget,"Every in-range drop pays exactly once, including overflow")
	var second := Yard.new()
	check(Save._read_browser_payload(Save._encode_browser_snapshot(reloaded),second)==Save.BrowserRead.OK,"Partially picked backlog saves and reopens")
	second.position = cluster
	second.collect_night_loot()
	check(second.cash+second.cash_claim==picked_budget and second.watch_modules[1]==1 and second.night_loot.size()==reloaded.night_loot.size(),"Load and revisit cannot duplicate the group")
	check(second.night_loot==reloaded.night_loot,"Exact residual order and coordinates survive")

	var edge := Yard.new()
	edge.night_loot.assign([item(Vector2(1.74,5.)),item(Vector2(1.21,5.))])
	var edge_display := Display.new()
	edge_display.refresh(edge,Vector2(0.,5.))
	check(edge_display.points==PackedVector2Array([Vector2(1.21,5.)]),"Cluster icon uses a real in-range point instead of an unreachable point within the same tile")
	edge_display.refresh(edge,Vector2(.58,5.))
	check(edge_display.points.size()==1,"Sub-cell movement preserves one icon at the reachable crate group")
	var fixture := edge.snapshot()
	fixture.night_loot[0].x = -2.
	fixture.night_loot[1].x = -2.
	check(edge.restore(JSON.parse_string(JSON.stringify(fixture))),"Accept valid replacement snapshot with same count")
	edge_display.refresh(edge,Vector2(.58,5.))
	check(edge_display.points==PackedVector2Array([Vector2(-2,5.)]),"Same-size restore uses current real coordinates, not cached markers")

	print("Night reward display: ","FAIL" if failures>0 else "PASS")
	quit(1 if failures>0 else 0)
