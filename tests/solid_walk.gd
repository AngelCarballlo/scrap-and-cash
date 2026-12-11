extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	if not y.has_method("add_solid"):
		check(false,"Walk has no footprint registration")
	else:
		y.call("add_solid",Rect2(Vector2(0,7),Vector2(.16,2)))
		y.position = Vector2(-1,8)
		y.boots = 2
		for i in range(4):
			y.walk(Vector2.RIGHT,.25)
		check(y.position.x<0,"Boots and long steps cannot tunnel across thin rails")
		var before := y.position
		y.walk(Vector2(1,1),.2)
		check(y.position.x<=before.x+.17 and y.position.y>before.y+.1,"Diagonal motion slides down the solid edge")
		y.position = Vector2(.08,8)
		y.walk(Vector2.RIGHT,.25)
		check(y.position.x>.34,"A saved position inside new geometry can exit")
		y.position = Vector2(-.8,10)
		y.walk(Vector2.RIGHT,.25)
		check(y.position.x>0,"Open ground beside the same wall stays passable")
	print("Solid walk: ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
