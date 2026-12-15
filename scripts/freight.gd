extends RefCounted

const STATIONS := [Vector2(-42.5,-9.6),Vector2(41.3,-7.2),Vector2(-9,-35.4),Vector2(26.5,-62)]
const COSTS := [320,650,1100,1800]
const TRAVEL_SECONDS := [8.,10.,12.,14.]
const BUILD_SECONDS := 5.
const PRESS_UPGRADE_COST := 650

var open_mask := 0
var building := -1
var build_left := 0.
var jobs: Array[Dictionary] = []
var press_upgraded := false
var waiting: Dictionary = {}
var active_origin := -1

func repaired(index: int) -> bool:
	return index>=0 and index<STATIONS.size() and (open_mask & (1<<index))!=0

func station_busy(index: int) -> bool:
	return jobs.any(func(job): return job.station==index)

func start_repair(index: int) -> void:
	building = index
	build_left = BUILD_SECONDS

func dispatch(index: int,mass: int,value: int) -> void:
	jobs.append({"station":index,"remaining":TRAVEL_SECONDS[index],"mass":mass,"value":value})

func tick(y,dt: float,press_just_finished: bool) -> void:
	for job in jobs:
		job.remaining = maxf(0.,float(job.remaining)-dt)
	if y.mass_pending==0 and y.shovel.dump_left<=0. and not press_just_finished:
		if not jobs.is_empty() and jobs[0].remaining<=0.:
			var job: Dictionary = jobs.pop_front()
			y._begin_feed(y.Port.MAIN,job.mass,job.value,false,false)
			active_origin = job.station
		elif not waiting.is_empty():
			y._begin_feed(y.Port.MAIN,waiting.mass,waiting.value,false,false)
			waiting.clear()
	if building>=0:
		build_left = maxf(0.,build_left-dt)
		if build_left<=0.:
			var done := building
			var first := int(open_mask==0)
			open_mask |= 1<<done
			building = -1
			# Last event of this tick so the start of another press load cannot hide the tutorial.
			y._emit("freight_repaired",done,first)

func pack() -> Dictionary:
	return {
		"open":open_mask,"building":building,"left":build_left,"jobs":jobs.duplicate(true),
		"upgraded":press_upgraded,"waiting":waiting.duplicate(),"active":active_origin
	}

func unpack(y,data: Variant,tier: int,ongoing: bool) -> bool:
	if not data is Dictionary:
		return false
	var mask: Variant = data.get("open")
	var site: Variant = data.get("building")
	var left: Variant = data.get("left")
	var row: Variant = data.get("jobs")
	var upgraded: Variant = data.get("upgraded")
	var pending: Variant = data.get("waiting")
	var origin: Variant = data.get("active")
	if not y._int(mask,0,(1<<tier)-1) or not y._int(site,-1,tier-1) or not y._finite(left) or left<0. or left>BUILD_SECONDS:
		return false
	if (site<0)!=(left==0.) or (site>=0 and (int(mask)&(1<<int(site)))!=0):
		return false
	if not upgraded is bool or (upgraded and tier<1) or not pending is Dictionary or (not pending.is_empty() and (not upgraded or not _valid_load(y,pending,38))):
		return false
	if not y._int(origin,-1,tier-1) or (origin>=0 and (not ongoing or (int(mask)&(1<<int(origin)))==0)):
		return false
	if not row is Array or row.size()>tier:
		return false
	var seen := 0
	for job in row:
		if not job is Dictionary or not y._int(job.get("station"),0,tier-1) or not _valid_load(y,job,60):
			return false
		var idx := int(job.station)
		var flag := 1<<idx
		if (int(mask)&flag)==0 or (seen&flag)!=0 or not y._finite(job.get("remaining")) or job.remaining<0. or job.remaining>TRAVEL_SECONDS[idx]:
			return false
		seen |= flag
	open_mask = int(mask)
	building = int(site)
	build_left = float(left)
	press_upgraded = upgraded
	active_origin = int(origin)
	if not pending.is_empty():
		waiting = {"mass":int(pending.mass),"value":int(pending.value)}
	for job in row:
		jobs.append({"station":int(job.station),"remaining":float(job.remaining),"mass":int(job.mass),"value":int(job.value)})
	return true

func _valid_load(y,load_: Dictionary,max_mass: int) -> bool:
	return y._int(load_.get("mass"),1,max_mass) and y._int(load_.get("value"),1,10000)
