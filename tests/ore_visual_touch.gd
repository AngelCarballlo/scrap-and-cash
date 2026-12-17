extends "res://tests/siding_touch.gd"

func ore_tap(slot:int):
	var at:=screen(w.siding_room.knobs[slot].global_position)
	check(game._object_at(at)=="siding_%d"%slot,"Ore control stays tappable: %d"%slot)
	tap(at)
	await settle()

func exercise():
	await start()
	y.position=S.DOORS[S.ORE]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	tap(target("workshop_%d"%S.ORE))
	await frames(4)
	check(y.in_siding and y.station==S.ORE,"Enter Trituración from the exterior")
	if y.station!=S.ORE:
		quit(1)
		return

	var room=w.siding_room
	check(not room.notice.visible,"Trituración does not show tutorial text")
	for label in room.action_labels:
		check(not label.visible,"Trituración does not show control labels")

	var left:=room.device.get_node_or_null("OreRollLeft") as Node3D
	var right:=room.device.get_node_or_null("OreRollRight") as Node3D
	var latch:=room.device.get_node_or_null("OreClutchBolt") as Node3D
	var feed:=room.device.get_node_or_null("OreFeed") as Node3D
	var output:=room.device.get_node_or_null("OreOutput") as Node3D
	check(left!=null and right!=null and latch!=null and feed!=null and output!=null,"Two visible rollers, a clutch block and the ore flow replace labels")
	if left==null or right==null or latch==null or feed==null or output==null:
		quit(1)
		return

	var left_start:=left.position.y
	var right_start:=right.position.y
	var bolt_start:=latch.position.x
	check(left_start<right_start and feed.visible and not output.visible,"Can see uneven shafts and unprocessed rock on entry")
	await ore_tap(1)
	check(not y.station_open(S.ORE) and is_equal_approx(latch.position.x,bolt_start),"Early clutch attempt remains blocked")
	await ore_tap(0)
	check(left.position.y>left_start+.1 and is_equal_approx(right.position.y,right_start),"Left handwheel moves only its physical roller")
	await ore_tap(0)
	check(is_equal_approx(latch.position.x,bolt_start),"One aligned roller is not enough")
	await ore_tap(2)
	await ore_tap(2)
	check(is_equal_approx(left.position.y,right.position.y) and latch.position.x>bolt_start+.2,"Both shafts line up and visibly release the clutch")
	check(not y.station_open(S.ORE) and not output.visible,"Alignment alone cannot reveal the reward")
	await ore_tap(1)
	check(y.station_open(S.ORE) and not feed.visible and output.visible,"Engaging the released clutch produces broken ore and restores the plant")
	var first:=left.rotation.z
	await frames(8)
	check(not is_equal_approx(left.rotation.z,first),"Restored rollers turn visibly")
	y.reduced=true
	await frames(3)
	check(is_zero_approx(left.rotation.z) and output.visible,"Reduced motion keeps the result legible with static rollers")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[S.ORE])<.6,"Safe exit to the original exterior")
	game.queue_free()
	await frames(2)
	print("Text-free Trituración ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
