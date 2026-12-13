extends "res://tests/barge_boundary_touch.gd"

var ground_north := Vector2.ZERO
var shore_up := Vector2.ZERO
var shore_right := Vector2.ZERO
var pitch_samples: Array[float] = []

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://barge-camera-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established moored but unclaimed barge, no on-board state made after walking starts.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=9
	y.tool=3
	y.pack=1
	y.boots=1
	y.cash=440
	y.energy=10
	y.salvage=15
	y.crane=true
	y.barge_state=1
	y.position=MOOR
	await frames(40)
	var world=game.world
	shore_up=world.ground_direction(Vector2.UP)
	shore_right=world.ground_direction(Vector2.RIGHT)
	var camera:=world.cam as Camera3D
	var shore_pitch:=camera.global_transform.basis.z.y
	var stick_at:Rect2=game.stick_track.get_global_rect()
	var chart_at:Rect2=game.top.get_node("CoastChartButton").get_global_rect()
	ground_north=Vector2(-shore_right.y,shore_up.y).normalized()
	await hold_direction(ground_north,-43.04)
	await frames(30)
	var aboard_pitch:=camera.global_transform.basis.z.y
	var max_step:=0.0
	for i in range(1,pitch_samples.size()):
		max_step=maxf(max_step,absf(pitch_samples[i]-pitch_samples[i-1]))
	check(y.position.y<-42.9 and absf(y.position.x-MOOR.x)<.12 and y.barge_state==1,"Fixed screen gesture walks across the original lane without early pickup")
	check(aboard_pitch>shore_pitch+.15 and max_step<.065,"Deck viewpoint rises gradually while the original shore angle is flat")
	check(near_yaw(), "The identical fixed joystick direction keeps the same world direction aboard")
	check(game.stick_track.get_global_rect()==stick_at and game.top.get_node("CoastChartButton").get_global_rect()==chart_at,"Local pitch does not move HUD controls")
	var torso:=Vector3(y.position.x,.91,y.position.y)
	var crate_lid:=Vector3(LOCKER.x,.65,LOCKER.y)
	var hides_player:=beam_hides(camera,torso)
	var hides_crate:=beam_hides(camera,crate_lid)
	print("BARGE CAMERA shore=",shore_pitch," deck=",aboard_pitch," step=",max_step," player_occluded=",hides_player," crate_occluded=",hides_crate," y=",y.position)
	check(not hides_player and not hides_crate,"At mid-deck, neither player's torso nor original cache lid are behind the crane beam")
	check(root.get_visible_rect().has_point(camera.unproject_position(torso)) and root.get_visible_rect().has_point(camera.unproject_position(crate_lid)),"Both subjects remain in the compact viewport")
	await hold_direction(ground_north,-44.3)
	check(y.barge_state==2 and y.kg()==15 and y.energy==10 and y.cash==440,"The same held direction takes the original 15kg exactly once")
	await reload_yard()
	y=game.state
	camera=game.world.cam
	await frames(32)
	check(y.barge_state==2 and y.kg()==15 and camera.global_transform.basis.z.y>shore_pitch+.15 and near_yaw(),"Reload on deck preserves state, pitch and joystick basis")
	await hold_direction(-ground_north,-40.65)
	await frames(32)
	check(y.position.y>-40.8 and absf(y.position.x-MOOR.x)<.12 and absf(camera.global_transform.basis.z.y-shore_pitch)<.001 and near_yaw(),"Reverse of the same gesture returns to the original land viewpoint")
	check(y.barge_state==2 and y.kg()==15 and game.stick_track.get_global_rect()==stick_at,"Return neither recollects nor changes the HUD or carry")
	# Compare a second valid snapshot at the ordinary extreme edge, far from the deck.
	var off_lane:=Yard.new()
	check(off_lane.restore(y.snapshot()),"Use the already verified real mooring state in a separate shore save")
	off_lane.position=Vector2(12,-42.0)
	var off_slot:="user://barge-shore-view.json"
	check(preload("res://scripts/local_save.gd").write(off_slot,off_lane),"Write a valid off-lane coast save")
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=off_slot
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	await frames(30)
	var edge_pitch:float=game.world.cam.global_transform.basis.z.y
	check(game.state.position.distance_to(off_lane.position)<.01 and near_yaw(),"Off-lane resume remains at the fixed mainland edge")
	check(absf(edge_pitch-shore_pitch)<.001,"A moored barge doesn't tilt the camera on the ordinary far quay")
	print("BARGE camera off lane=",edge_pitch," shore=",shore_pitch)
	await finish()

func near_yaw() -> bool:
	return shore_up.distance_to(game.world.ground_direction(Vector2.UP))<.001 and shore_right.distance_to(game.world.ground_direction(Vector2.RIGHT))<.001

func hold_direction(screen:Vector2,until_z:float) -> void:
	var thumb:Vector2=game.stick_track.get_global_rect().get_center()
	touch(thumb,4,true)
	for j in range(120):
		if absf(game.state.position.y-until_z)<.105:
			break
		var drag:=InputEventScreenDrag.new()
		drag.index=4
		drag.position=thumb+48*screen
		root.push_input(drag,true)
		await process_frame
		pitch_samples.append(game.world.cam.global_transform.basis.z.y)
	touch(thumb,4,false)
	await frames(1)

func beam_hides(camera:Camera3D,point:Vector3) -> bool:
	var start:=camera.project_ray_origin(camera.unproject_position(point))
	if AABB(Vector3(-7.575,4.035,-39.48),Vector3(6.55,.51,.72)).intersects_segment(start,point)!=null:
		return true
	return AABB(Vector3(-7.72,4.52,-39.525),Vector3(6.84,.12,.81)).intersects_segment(start,point)!=null

func finish() -> void:
	game.queue_free()
	await frames(3)
	print("Barge visibility, touch direction and saved cargo: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
