extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const S := Yard.Siding

func _initialize() -> void:
	var y := Yard.new()
	y.phase="day"
	y.in_siding=true
	y.indoors=true
	y.station=S.LOFT
	y.room_position=Vector2(-1.9,2.30)
	y.walk_inside(Vector2.RIGHT,.44)
	if y.circuits[S.LOFT]!=0:
		push_error("An unhooked load must not move.")
		quit(1)
		return
	y.room_position=S.controls(S.LOFT)[0]
	if not y.operate_station(0):
		push_error("The hook should be reachable in the rail lane.")
		quit(1)
		return
	y.room_position=Vector2(-1.9,2.30)
	y.walk_inside(Vector2.RIGHT,.52)
	if S.digit(y.circuits[S.LOFT],1)<1:
		push_error("Walking with the rope should pull the load along the rail.")
		quit(1)
		return
	var before:int=y.circuits[S.LOFT]
	y.walk_inside(Vector2.LEFT,.32)
	if y.circuits[S.LOFT]!=before:
		push_error("The ratchet must keep the load in place on the way back.")
		quit(1)
		return
	y.walk_inside(Vector2.RIGHT,1.3)
	if not y.station_open(S.LOFT):
		push_error("Pulling the load to the far end should unlock the exterior.")
		quit(1)
		return
	var detour:=Yard.new()
	detour.in_siding=true
	detour.indoors=true
	detour.station=S.LOFT
	detour.room_position=S.LOFT_HOOK
	if not detour.operate_station(0):
		push_error("Detour fixture could not attach the rope.")
		quit(1)
		return
	detour.walk_inside(Vector2.DOWN,.38)
	detour.walk_inside(Vector2.RIGHT,(1.84-S.LOFT_HOOK.x)/3.15)
	detour.walk_inside(Vector2.UP,.26)
	detour.walk_inside(Vector2.RIGHT,.02/3.15)
	if detour.station_open(S.LOFT) or detour.loft_pull>.01:
		push_error("A route outside the pull lane must not move the load to the far end.")
		quit(1)
		return
	detour.walk_inside(Vector2.LEFT,(1.86-S.LOFT_HOOK.x)/3.15)
	var stalled:=detour.loft_pull
	detour.walk_inside(Vector2.ZERO,.25)
	if not is_equal_approx(detour.loft_pull,stalled) or detour.station_open(S.LOFT):
		push_error("Returning or stopping must not pull the load.")
		quit(1)
		return
	detour.walk_inside(Vector2.RIGHT,(S.LOFT_STOP-S.LOFT_HOOK.x)/3.15)
	if not detour.station_open(S.LOFT) or detour.operate_station(0):
		push_error("One complete pull should latch once at the rail end.")
		quit(1)
		return
	y.zone=3
	y.position=S.DOORS[S.LOFT]+Vector2.DOWN*.48
	for version in [1,2]:
		for code in [110,131,S.COMPLETE]:
			var data:=y.snapshot()
			data.installations.version=version
			data.installations.circuits[S.LOFT]=code
			var restored:=Yard.new()
			if not restored.restore(data):
				push_error("Loft save should restore.")
				quit(1)
				return
			var expected:int=code if version==2 or code==S.COMPLETE else 0
			if restored.circuits[S.LOFT]!=expected or restored.station_open(S.LOFT)!=(code==S.COMPLETE) or restored.indoors:
				push_error("Loft save version incorrectly changed its progress.")
				quit(1)
				return
			if code!=S.COMPLETE and version==2:
				if not restored.enter_siding(S.LOFT) or restored.loft_pull<=0. or restored.loft_pull>=1.:
					push_error("A saved pull should return to a partial rail position, not flip the latch.")
					quit(1)
					return
				restored.room_position=S.LOFT_HOOK
				restored.walk_inside(Vector2.RIGHT,1.30)
				if not restored.station_open(S.LOFT):
					push_error("A loaded partial state should still finish by pulling.")
					quit(1)
					return
	print("Loft pull and v1/v2 saves PASS")
	quit()
