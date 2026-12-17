extends "res://tests/grid_reading.gd"

func exercise():
	await start()
	y.position=S.DOORS[S.GRID]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.GRID))
	await frames(4)
	check(y.in_siding and y.station==S.GRID,"Enter the original substation")
	var circuit:=w.siding_room.assembly.get_node_or_null("GridCircuit") as Node3D
	check(circuit!=null and circuit.get_child_count()==6,"Substation has two current tracers and only four brief contact particles")
	if circuit==null or circuit.get_child_count()!=6:
		quit(1)
		return
	check(not circuit.get_node("CurrentLeft").visible and not circuit.get_node("Contact0").visible,"An unpowered plant shows neither current nor contact particles")
	await press_grid(0)
	await press_grid(1)
	await press_grid(2)
	check(not circuit.get_node("CurrentLeft").visible,"A prepared circuit still has no current")
	# Let the original interaction complete once. Do not wait past the
	# contact effect's short life before checking it.
	var click:=screen(w.siding_room.knobs[0].global_position)
	tap(click)
	for i in 180:
		if y.station_open(S.GRID):
			break
		await frames(1)
	await frames(2)
	check(y.station_open(S.GRID),"Original close operation and reward remain")
	check(circuit.get_node("Contact0").visible,"Only reconnection shows the brief local contact particles")
	await frames(50)
	var left:Node3D=circuit.get_node("CurrentLeft")
	var first:=left.position
	await frames(6)
	check(left.visible and first.distance_to(left.position)>.02 and not circuit.get_node("Contact0").visible,"Current travels after reconnecting but contact particles end")
	y.reduced=true
	await frames(2)
	check(not left.visible and not circuit.get_node("Contact0").visible,"Reduced motion keeps the original static wires and no animated effects")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[S.GRID])<.6,"Safe exit to the original exterior")
	await frames(140)
	y.zone=3
	y.ridge_open=true
	y.position=S.DOORS[S.ORE]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.ORE))
	await frames(4)
	check(y.in_siding and y.station==S.ORE and w.siding_room.assembly.get_node_or_null("GridCircuit")==null,"Grid art never appears in another room")
	game.queue_free()
	await frames(2)
	print("Substation art ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
