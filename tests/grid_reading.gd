extends "res://tests/siding_touch.gd"

func press_grid(slot:int) -> void:
	var point := screen(w.siding_room.knobs[slot].global_position)
	check(game._object_at(point)=="siding_%d"%slot,"Distribution control %d remains tappable"%slot)
	tap(point)
	await settle()
	await frames(24)

func exercise():
	await start()
	y.position=S.DOORS[S.GRID]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.GRID))
	await frames(4)
	check(y.in_siding and y.station==S.GRID,"Enter Distribution")
	var room:Node3D=w.siding_room
	for label:Label3D in room.find_children("*","Label3D",true,false):
		check(not label.is_visible_in_tree() or label.text.is_empty(),"Distribution gives cues without visible copy: "+label.text)
	var blade:=room.knobs[0].get_node_or_null("GridBlade") as Node3D
	var fuse_a:=room.knobs[1].get_node_or_null("GridFuse") as Node3D
	var fuse_b:=room.knobs[2].get_node_or_null("GridFuse") as Node3D
	check(blade!=null and fuse_a!=null and fuse_b!=null,"The controls have a hinged blade and two physical fuses")
	await press_grid(1)
	check(y.circuits[S.GRID]==0,"Live fuses remain untouched")
	await press_grid(0)
	check(y.circuits[S.GRID]==100,"Breaker isolates the distribution cabinet")
	if blade and fuse_a and fuse_b:
		check(absf(blade.rotation.x)>.35,"The isolated knife is raised visibly")
		await press_grid(1)
		check(fuse_a.position.y+.12 < fuse_b.position.y,"A fitted fuse visibly seats while the other remains raised")
	else:
		await press_grid(1)
	await press_grid(2)
	check(y.circuits[S.GRID]==111 and not y.station_open(S.GRID),"Fuses alone do not open the outside gate")
	await press_grid(0)
	check(y.station_open(S.GRID),"Closing the knife restores power and opens the outside gate")
	if blade:
		check(absf(blade.rotation.x)<.12,"The closed blade visibly bridges the contacts again")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[S.GRID])<.6,"Safe Distribution exit")
	game.queue_free()
	await frames(2)
	print("Distribution reading ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
