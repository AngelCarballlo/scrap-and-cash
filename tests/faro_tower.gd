extends "res://tools/test_input.gd"

const S := Yard.Siding

func press(p:Vector2):
	touch(p,7,true)
	await frames(1)
	touch(p,7,false)

func drag(at:Vector2,direction:Vector2,duration:int):
	touch(at,8,true)
	await frames(1)
	var event:=InputEventScreenDrag.new()
	event.position=at+direction*56.
	event.relative=direction*56.
	event.index=8
	root.push_input(event,true)
	await frames(duration)
	touch(event.position,8,false)
	await frames(2)

func pixel(p:Vector3) -> Vector2:
	var w=game.world
	return w.cam.unproject_position(S.ORIGIN+p)*w.size/Vector2(w.viewport.size)+w.global_position

# Test actual opaque world triangles, not simply the actor origin or its AABB.
# The hidden front of the cutaway may not cover the face or forearms.
func sight(target:Vector3,w,ignore_lamp:=false) -> bool:
	var angle:Vector2=w.cam.unproject_position(target)
	var from:Vector3=w.cam.project_ray_origin(angle)
	for body in w.siding_room.assembly.find_children("*","MeshInstance3D",true,false):
		var shape:=body as MeshInstance3D
		if not shape.is_visible_in_tree() or shape.mesh==null or shape.name=="FresnelBeam" or shape.get_parent().name=="LampMotes" or (ignore_lamp and shape.name=="FresnelLantern"):
			continue
		var to_local:=shape.global_transform.affine_inverse()
		var src:=to_local*from
		var dst:=to_local*target
		if shape.get_aabb().intersects_segment(src,dst)==null:
			continue
		var faces:=shape.mesh.get_faces()
		for i in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(src,dst,faces[i],faces[i+1],faces[i+2])!=null:
				return false
	return true

func player_readable(w,tag:String):
	var head:Vector3=w.worker.global_position+Vector3.UP*.68
	var chest:Vector3=head-Vector3.UP*.22
	var clear_rays:=0
	for p in [head,head+Vector3.LEFT*.14,head+Vector3.RIGHT*.14,chest,chest+Vector3.LEFT*.18,chest+Vector3.RIGHT*.18]:
		clear_rays+=int(sight(p,w))
	check(clear_rays>=4,tag+" has <4/6 unobstructed actor rays: %d"%clear_rays)

func capture(tag:String):
	var flags:=OS.get_cmdline_user_args()
	if not ("capture" in flags):
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	var filename:=flags[flags.find("capture")+1].path_join(tag+".jpg")
	check(root.get_texture().get_image().save_jpg(filename,.92)==OK,"Save "+filename)

func exercise():
	var flags := OS.get_cmdline_user_args()
	root.size=Vector2i(320,568) if "small" in flags else Vector2i(390,844) if "portrait" in flags else Vector2i(1056,594)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.state.field.seed_value=61374
	game.save_path="user://faro-layout-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	var y:Yard=game.state
	var w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if "capture" in flags else SubViewport.UPDATE_DISABLED
	y.zone=3
	y.ridge_open=true
	y.boat.repaired=true
	y.day=6
	y.day_clock=Yard.DAY_LIMIT*.3
	y.arms_port_day=2
	y.central_awake=true
	y.intro_step=Yard.Intro.DONE
	y.tool=3
	y.energy=100
	y.reduced="reduced" in flags
	y.position=S.DOORS[S.LIGHT]+Vector2.DOWN*.48
	await frames(3)
	var home:=y.position
	await capture("exterior")
	check(y.enter_siding(S.LIGHT),"Enter with the real island approach")
	await frames(4)
	check(not y.station_open(S.LIGHT),"Lamp starts off")
	await capture("keeper")
	if "baseline" in flags:
		game.free()
		quit(int(failed))
		return
	var room=w.siding_room
	var shaft:=room.find_child("FaroTowerShaft",true,false) as MeshInstance3D
	check(shaft!=null and shaft.get_aabb().position.y<.10 and shaft.get_aabb().end.y>3.64,"Tapered lighthouse support connects footing to glass gallery")
	var receiver:=room.find_child("FaroOpticalReceiver",true,false) as MeshInstance3D
	check(receiver!=null and receiver.get_aabb().position.y<.06 and receiver.get_aabb().end.y>1.8,"Lower alignment instrument is bolted to the annex floor and wall")

	var contacts=room.find_child("FaroAmbientContacts",true,false) as MeshInstance3D
	check(contacts!=null and contacts.mesh!=null,"Faro has grounded contact shading")
	if contacts!=null and contacts.mesh!=null:
		var hues:PackedColorArray=contacts.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var dark:=false
		var fade:=false
		for c in hues:
			dark=dark or (c.a>.26 and c.r<.10)
			fade=fade or is_zero_approx(c.a)
		check(dark and fade,"Contact shading graduates from a dark foot to clear surround")
		check(contacts.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"No additional dynamic shadow")
	check(room.find_child("LanternGallery",true,false)!=null,"Lantern has glazing framed from the same deck")

	check(room.find_child("TowerStair",true,false)!=null,"Stair actually exists in the visible room")
	check(room.find_child("LanternGallery",true,false)!=null,"Gallery exists in the visible room")
	for node in room.assembly.find_children("*","Label3D",true,false):
		check(not node.is_visible_in_tree() or node.text.is_empty(),"Wordless optic and climb")
	player_readable(w,"Keeper entrance")
	var start_height:float=w.worker.position.y
	await press(pixel(Vector3(2.2,0.,3.42)))
	await frames(65)
	check(y.room_position.distance_to(Vector2(2.2,3.4))<.32,"Physical tap routes to foot of stair")
	player_readable(w,"Stair foot")
	var gesture:Vector2=w.size*Vector2(.37,.58)
	await drag(gesture,Vector2.UP,18)
	check(w.worker.position.y>start_height+.32,"Climb lifts the actual robot from the base")
	check(absf(w.boot_shadow.position.y-w.worker.position.y)<.22,"Boot shadow follows the stair treads")
	check(w.worker.position.y<start_height+1.50,"Partway climb is continuous, not a hop to gallery")
	check(not y.station_open(S.LIGHT),"Stair does not implicitly solve the original puzzle")
	player_readable(w,"Lower stair after the first steps")
	var mid_z:=y.room_position.y
	await drag(gesture,Vector2.LEFT,35)
	check(y.room_position.x>1.8 and absf(y.room_position.y-mid_z)<.01,"Guardrail stops falling to keeper room")
	player_readable(w,"Stair alongside inner rail")
	await capture("stair")
	# Same touch entry point as the game; it must project onto the upper floor.
	var summit:=Vector3(-1.6,3.78,-2.62)
	await press(pixel(summit))
	await frames(59)
	player_readable(w,"Upper stair while moving")
	await frames(135)
	check(y.room_position.distance_to(Vector2(summit.x,summit.z))<.36,"One real tap reaches the top gallery")
	check(w.worker.position.y>start_height+3.69,"Robot stands at lantern level")
	check(absf(w.boot_shadow.position.y-w.worker.position.y)<.06,"Boot shadow lands on the gallery boards, not the shaft void")
	check(room.find_child("FresnelLantern",true,false).global_position.y>w.worker.position.y-.15,"Actual Fresnel at the same upper floor")
	player_readable(w,"Lantern gallery")
	var lantern:Vector3=room.find_child("FresnelLantern",true,false).global_position+Vector3.UP*1.24
	check(sight(lantern,w,true),"Fresnel has a clear opening toward the camera")
	var surface:=pixel(summit)
	check(Rect2(w.global_position,w.size).grow(-4.).has_point(surface),"Upper floor hit is on-screen")
	await capture("gallery")
	var exit:=room.find_child("Exit",true,false) as Node3D
	var exit_tap:=pixel(exit.position+Vector3.UP*.1)
	print("COMPOSITION root ",root.size," view ",w.size," at ",w.global_position," cam ",w.cam.size," entry ",exit.position," exitTap ",exit_tap," summit ",surface)
	check(Rect2(w.global_position,w.size).grow(-4.).has_point(exit_tap),"Visible exit from the upper gallery")
	await press(exit_tap)
	await frames(43)
	player_readable(w,"Return corner to stair")
	await frames(77)
	check(y.in_siding and w.worker.position.y>.38 and w.worker.position.y<3.63,"Descent crosses the same physical stair")
	check(absf(w.boot_shadow.position.y-w.worker.position.y)<.22,"Boot shadow follows the visible descent")
	player_readable(w,"Mid-stair descent")
	await capture("descent")
	await frames(140)
	check(not y.indoors and y.position.distance_to(home)<.01,"Tap exit walks downstairs and returns safely to the hatch")
	check(not y.station_open(S.LIGHT),"Exploring does not replace the walking alignment")
	check(y.enter_siding(S.LIGHT),"Reenter the same real hatch")
	for i in 18:
		y.walk_inside(Vector2.UP,1./60.)
	await frames(3)
	check(y.station_open(S.LIGHT),"Aligning the old floor marks unlocks the route")
	check(room.find_child("FresnelBeam",true,false).visible,"Power reaches the elevated lamp")
	if receiver!=null:
		var signal_node:=room.find_child("LensLive",true,false) as Node3D
		check(signal_node.visible and signal_node.get_child(0).position.z>=receiver.get_aabb().end.z-.20,"Completion lamp is fixed onto the same receiver face")
	await press(pixel(summit))
	await frames(256)
	check(w.worker.position.y>3.74,"Single touch connects annex to summit after alignment as well")
	var blob:Dictionary=y.snapshot()
	var restored:=Yard.new()
	var legacy:=blob.duplicate(true)
	legacy.installations.version=1
	var old:=Yard.new()
	check(old.restore(legacy) and old.station_open(S.LIGHT),"Historical completed beacon remains completed")
	check(restored.restore(blob),"Read current save")
	check(not restored.indoors and restored.position.distance_to(home)<.01 and restored.station_open(S.LIGHT),"Save while visiting restores safely outside and preserves optics")
	game.free()
	print("FARO " + str(failed))
	quit(int(failed))
