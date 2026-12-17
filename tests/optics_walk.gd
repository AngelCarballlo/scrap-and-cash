extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const S := Yard.Siding

func _initialize() -> void:
	var y := Yard.new()
	y.phase = "day"
	y.in_siding = true
	y.indoors = true
	y.station = S.LIGHT
	y.room_position = Vector2(0.65, 2.75)
	y.walk_inside(Vector2.UP, 0.14)
	if y.station_open(S.LIGHT):
		push_error("A parallel pass must not align the lens.")
		quit(1)
		return
	y.room_position = Vector2(0., 2.75)
	y.walk_inside(Vector2.UP, 0.14)
	if not y.station_open(S.LIGHT):
		push_error("Walking into the marked sightline should align the lens.")
		quit(1)
		return
	var copy := Yard.new()
	if not copy.restore(y.snapshot()) or not copy.station_open(S.LIGHT) or copy.in_siding:
		push_error("Alignment must survive reload while leaving the player outside.")
		quit(1)
		return
	print("Optics walk PASS")
	quit()
