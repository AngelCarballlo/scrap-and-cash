extends "res://tools/test_input.gd"

func exercise():
	root.size=Vector2i(528,1060)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://guard-slip-%s.json"%Time.get_ticks_usec()
	game.state.field.seed_value=161226
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y:Yard=game.state
	var w=game.world
	y.day=3
	y.zone=1
	y.jump_boots=1
	y.intro_step=Yard.Intro.DONE
	y.central_awake=true
	y.arms_port_day=2
	y.energy=78.
	y.civic._built=15
	y._register_civic_solids()
	y.field.clear_civic_paths(y)
	y.position=Yard.Civic.RAMP
	y.bag[2]=2
	y.bag[11]=2
	w.snap_camera_next=true
	w.update_yard(y,.05,-1,Vector2.ZERO)
	await frames(1)
	var civic=w.civic_view
	check(civic.sites.ramp.visible and not civic.additions.ramp.visible,"The site precedes construction")
	var original:=hash([y.solids,y.field.points,y.field.masks])
	var pixel:Vector2=w.cam.unproject_position(Vector3(y.position.x,.78,y.position.y))
	var at:Vector2=pixel*w.size/Vector2(w.viewport.size)
	check(w.interaction_at(pixel,game._available_objects())=="civic_ramp","Only the build sign needs a target")
	touch(at,1,true)
	touch(at,1,false)
	await frames(2)
	var button:Button=game.overlay.find_child("CivicBuild_ramp",true,false)
	check(button!=null and not button.disabled,"The sign opens the recipe on a phone-sized viewport")
	if button:
		button.pressed.emit()
	w.update_yard(y,.05,-1,Vector2.ZERO)
	await frames(2)
	check(y.civic.has("ramp") and y.bag[2]==0 and y.bag[11]==0 and not y.civic.can_build(y,"ramp"),"Build and charge once")
	check(game.overlay_name.is_empty(),"No dead sheet left after building")
	if not game.overlay_name.is_empty():
		game._close()
	check(not civic.sites.ramp.visible and civic.additions.ramp.visible,"Installed ramp replaces the sign")
	check("civic_ramp" not in game._available_objects(),"No inactive dock highlight")
	var deckpixel:Vector2=w.cam.unproject_position(Vector3(9.2,.12,20.0))
	check(w.interaction_at(deckpixel,game._available_objects())=="","Do not intercept a floor tap")
	var slip:=civic.additions.ramp as MeshInstance3D
	check(slip!=null,"Slipway is baked, not independent boards")
	if slip:
		var low=0
		var landings=0
		for point:Vector3 in slip.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p:=slip.to_global(point)
			if p.z>22.35 and p.z<23.3 and p.y<-.58:
				low+=1
			if p.z>21.5 and p.z<23.3 and p.y>-.15:
				landings+=1
		check(low>0 and landings==0,"The runners descend beneath the water instead of offering false walking space")
	check(hash([y.solids,y.field.points,y.field.masks])==original,"No new collider or resource change")
	var save:=y.snapshot()
	var loaded:=Yard.new()
	check(loaded.restore(save) and loaded.civic.has("ramp"),"Keep the existing construction bit")
	for bike in [false,true]:
		y.position=y.Civic.RAMP
		y.driving=false
		y.car_position=Yard.CAR_HOME
		if bike:
			y.car_position=y.position
			y.car_repaired=true
			check(y.board_car(),"Mount before shore")
		for j in 100:
			y.walk(Vector2.DOWN,1./60)
		check(y.position.y>19.90 and y.position.y<20.01,"Unchanged land limit")
		for j in 35:
			y.walk(Vector2.UP,1./60)
		check(y.position.y<18.5,"Clear approach and retreat")
	print("Harbor slipway: ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(2)
	quit(int(failed))
