extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

# Original eligibility and distance scan are independent of the optimized helpers.
func reference(y: Yard, radius: float, last_on_tie: bool) -> int:
	var found := -1
	var distance := radius*radius
	for i in y.sites.size():
		if (y.driving and not y.on_bike()) or y.phase!="day" or y.energy<=0 or y.stock[i]<=0:
			continue
		var d: Dictionary = y.sites[i]
		var item: Array = Yard.PARTS[d.part]
		if d.zone>y.zone or item[3]>y.tool or item[1]+y.kg()>y.capacity():
			continue
		var candidate := y.position.distance_squared_to(y.piece_at(i))
		if candidate<distance or (last_on_tie and candidate==distance):
			found = i
			distance = candidate
	return found

func exercise() -> void:
	var y := Yard.new()
	for zone in 5:
		y.zone = zone
		for point in [Yard.HOME,Vector2(-47,1),Vector2(50,-10),Vector2(-28,-37),Vector2(36,-58)]:
			y.position = point
			check(y.nearest_site()==reference(y,y.pickup_radius(),true),"Pickup scan at "+str(point))
			check(y.nearest_work_site()==reference(y,INF,false),"Guide scan at "+str(point))
	y.energy = 0
	check(y.nearest_site()==-1 and y.nearest_work_site()==-1,"Exhaustion blocks both scans")
	y.energy = 100
	y.phase = "night"
	check(y.nearest_site()==-1 and y.best_site()==-1,"Night does not scan scrap")
	print("Work scan regression: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
