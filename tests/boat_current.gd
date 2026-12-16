extends SceneTree
const Yard := preload("res://scripts/yard.gd")
const Route := preload("res://scripts/route.gd")
const Arch := Yard.Arch
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func ship(p: Vector2) -> Yard:
	var y := Yard.new()
	y.zone = 3
	y.driving = true
	y.boat.repaired = true
	y.boat.occupied = true
	y.boat.at = p
	y.position = p
	return y

func cross_channel(src: int,dst: int,hz: int,cargo: int) -> void:
	var y := ship(Arch.PORTS[src][2])
	var outward: Vector2 = y.position-Arch.PORTS[src][1]
	y.boat.heading = atan2(outward.x,outward.y)
	y.boat.cargo = cargo
	y.boat.extracted = (1<<cargo)-1
	var route := Route.new()
	route.plan(y,Arch.PORTS[dst][2])
	var saved := false
	var distance := 0.
	for i in 6*hz:
		if route.path.is_empty():
			break
		var prev := y.position
		y.walk(route.steer(y,1./hz),1./hz)
		distance += prev.distance_to(y.position)
		if not saved and Yard.Recovery.CHANNEL.has_point(y.position):
			var copy := Yard.new()
			saved = copy.restore(JSON.parse_string(JSON.stringify(y.snapshot())))
			check(saved and copy.position.is_equal_approx(y.position) and copy.boat.cargo==cargo,"Save crossing")
	check(saved and route.path.is_empty() and y.boat.dock_index(y)==dst and distance<12.5,
		"Channel %d to %d at %d Hz, cargo %d: %s after %.2f m" % [src,dst,hz,cargo,y.position,distance])

func _initialize() -> void:
	for hz in [30,60,120]:
		var y := ship(Vector2(-11.,-48.5))
		y.boat.velocity = Vector2.UP*5.
		for i in int(hz*.4):
			y.walk(Vector2.UP,1./hz)
		check(y.position.distance_to(Vector2(-11.+.44*.4,-50.5))<.001 and y.boat.velocity.distance_to(Vector2.UP*5.)<.001,
			"Current adds .44 m/s east, not engine acceleration at %d Hz: %s" % [hz,y.position])
		for cargo in [0,2]:
			cross_channel(Arch.BASE,Arch.OLD_ISLAND,hz,cargo)
			cross_channel(Arch.OLD_ISLAND,Arch.BASE,hz,cargo)
	quit(int(failures>0))
