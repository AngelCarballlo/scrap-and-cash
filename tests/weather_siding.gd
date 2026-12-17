extends "res://tests/siding_touch.gd"

var output := ""

func photo(label:String) -> void:
	if output.is_empty():
		return
	w.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	await frames(9)
	await RenderingServer.frame_post_draw
	var pic:Image=root.get_texture().get_image()
	check(pic!=null and pic.save_jpg(output+"-"+label+".jpg",.88)==OK,"Save "+label)

func hit(index:int) -> void:
	var pixel:=screen(w.siding_room.knobs[index].global_position)
	check(game._object_at(pixel)=="siding_%d"%index,"Weather control remains reachable: %s"%index)
	tap(pixel)
	await settle()

func exercise():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("photo="):
			output=arg.trim_prefix("photo=")
	await start()
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if output.is_empty() else SubViewport.UPDATE_ALWAYS
	y.energy=100
	var id:=S.WEATHER
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(4)
	check(S.at_door(y,id),"Weather doorway is reachable")
	tap(target("workshop_%d"%id))
	await frames(4)
	check(y.in_siding and y.station==id,"Enter the weather room")
	var baseline := "baseline" in OS.get_cmdline_user_args()
	var room=w.siding_room
	# Read the actual machine, not a duplicated presentation-state function.
	var visual=room.get("weather") if not baseline else null
	var before_angle:=0.
	if not baseline:
		check(room.notice==null or not room.notice.visible,"No instruction label above the weather minigame")
		check(room.action_labels.is_empty(),"No text on the weather controls")
		var arrow:Node3D=room.find_child("WindDirection",true,false)
		check(arrow!=null and game.get_global_rect().has_point(screen(arrow.global_position)),"Weather direction is a visible physical arrow")
		if arrow:
			var wing_left:Node3D=arrow.get_child(1)
			var wing_right:Node3D=arrow.get_child(2)
			var tips:=Vector3(0,0,.42*.48*.5)
			check(absf(wing_left.to_global(tips).x-wing_right.to_global(tips).x)<.04,"Wind arrow wings converge in the indicated direction")
		if visual:
			before_angle=visual.needle.rotation.y
			check(room.status[0].material_override.albedo_color==Color(S.GOLD),"First control on the vane has a ready marker")
	await photo("entrada")

	await hit(2)
	check(y.circuits[id]==0,"Do not receive signal before calibration")
	await hit(0)
	check(y.circuits[id]==100,"Vane rotates one notch")
	await hit(0)
	check(y.circuits[id]==200,"Vane points downwind")
	if visual:
		check(room.status[1].material_override.albedo_color==Color(S.GOLD),"Aligned vane transfers the ready marker to calibration")
	await photo("veleta")
	await hit(1)
	check(y.circuits[id]==210,"Calibrate after aligning vane")
	if visual:
		check(visual.needle.rotation.y>before_angle and room.status[2].material_override.albedo_color==Color(S.GOLD),"Calibrating moves the needle and cues the receiver")
	await hit(2)
	check(y.circuits[id]==211,"Dish receives its first notch")
	if visual:
		check(visual.bars[0].material_override!=visual.bars[1].material_override,"Only the first bar lights on the first antenna notch")
	await photo("senal1")

	y.reduced=true
	await frames(4)
	var still:float=room.device.rotation.y
	await frames(15)
	check(is_equal_approx(room.device.rotation.y,still),"Reduced motion freezes cups")
	await hit(2)
	check(y.station_open(id),"Second signal notch completes the weather room")
	check(room.notice==null or not room.notice.visible or baseline,"Completion doesn't use a text banner")
	if visual:
		check(visual.bars[0].material_override==visual.bars[1].material_override and visual.bars[1].material_override.albedo_color==Color(visual.ON),"Both bars light when the station connects")
	await photo("conectado")
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.distance_to(S.DOORS[id])<.6,"Safe departure after the weather puzzle")
	game.queue_free()
	await frames(2)
	print("Weather tactile ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
