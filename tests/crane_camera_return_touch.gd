extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://crane-follow-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Existing restored crane; motion and menus after this fixture are real input.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=3
	y.tool=3
	y.day=7
	y.crane=true
	y.salvage=15
	y.position=Vector2(-4.3,-37.4)
	await frames(45)
	await open_action("crane_return")
	await _touch_button(_find_button("Volver al Muelle"))
	var center: Vector3=game.world.cam.position-Vector3(3.7,11.25,12.7)
	print("CUT shortest camera-z delta=",absf(center.z-(y.position.y-3.68))," worker=",y.position," camera-focus=",center)
	check(y.position.distance_to(Yard.COAST.CRANE_RETURN)<.05 and game.overlay_name=="","Explicit return lands at the known rail threshold")
	check(absf(center.z-(y.position.y-3.68))<1.0,"First frames after the rail jump already frame the correct district")
	check(y.position.distance_to(Yard.COAST.RELAY)>.92 and y.mass_pending==0,"Landing is not on the automatic sale pad")
	var start: float=y.position.y
	await go(y.position+Vector2(0,-2.0))
	check(y.position.y<start-1.6,"Character can immediately walk along the central rail after the return")
	game.queue_free()
	await frames(3)
	print("Crane return instantly frames its landing: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
