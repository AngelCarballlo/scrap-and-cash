extends "res://tools/test_input.gd"

const DT := 1./60.
const LANE := Vector2(-25.68,-46.17)
const HULL := Vector2(-20,-38.68)
const OLD := Vector2(-20,-40)
const NEW := Vector2(-25.68,-47.)
const PALLET := 4
const SEED := 61374

func insist(ok: bool,label: String) -> bool:
	if not ok:
		check(false,label)
		quit(1)
	return ok

func pack2(v: Vector2) -> Array:
	return [v.x,v.y]

func pack3(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func rgb(c: Color) -> Array:
	return [c.r,c.g,c.b]

func pixel(p: Vector3) -> Vector2:
	return game.world.global_position+game.world.cam.unproject_position(p)*game.world.size/Vector2(game.world.viewport.size)

func place(y: Yard,at: Vector2) -> void:
	y.position=at
	game.world.snap_camera_next=true
	game.world.update_yard(y,DT,-1,Vector2.ZERO)
	game.world.set_interaction_highlights(game._available_objects())
	await frames(2)

func frame_at(id: String,out: String,draw: bool,at: Vector2,model: Node3D,event_frames: int,fixed: String) -> bool:
	var w=game.world
	var y: Yard=game.state
	var cam: Camera3D=w.cam
	var pose: Transform3D=cam.global_transform
	var fov := cam.fov
	var dims := root.size
	var target := Vector3((OLD if id.ends_with("old") else NEW).x,.7,(OLD if id.ends_with("old") else NEW).y)
	var screen := pixel(target)*Vector2(dims)/game.size
	if not insist(Rect2(Vector2.ZERO,Vector2(dims)).has_point(screen),"Declared target in native frame"):
		return false
	var digest := ""
	if draw:
		w.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not insist(cam.global_transform.is_equal_approx(pose) and is_equal_approx(cam.fov,fov),"Shutter preserves the camera"):
			return false
		var shot := root.get_texture().get_image()
		if not insist(shot!=null and not shot.is_empty() and shot.get_size()==dims,"Exact root framebuffer without resize or crop"):
			return false
		var file := out.path_join(id+".png")
		if not insist(not FileAccess.file_exists(file) and shot.save_png(file)==OK,"Native PNG writes once"):
			return false
		digest=FileAccess.get_sha256(file)
	var receipt := {
		"schema":1,"id":id,"mode":"native-post-draw" if draw else "state-only",
		"window":[dims.x,dims.y],"seed":y.field.seed_value,"day":y.day,"day_clock":y.day_clock,"phase":y.phase,"motion_reduced":y.reduced,
		"actor":pack2(y.position),"camera":{"basis":[pack3(pose.basis.x),pack3(pose.basis.y),pack3(pose.basis.z)],"origin":pack3(pose.origin),"fov":fov,"projection":cam.projection},
		"light":{"sun":w.sun.light_energy,"ambient":w.env.ambient_light_energy,"sun_rgb":rgb(w.sun.light_color),"fill_rgb":rgb(w.env.ambient_light_color),"fog":w.env.fog_enabled},
		"pallet":{"position":pack2(Vector2(model.global_position.x,model.global_position.z)),"visible":model.is_visible_in_tree(),"cleared":y.cleared,"event_frames":event_frames,"target_px":pack2(screen)},
		"world_sha256":fixed,"png_sha256":digest,
	}
	if not insist(y.position.distance_to(at)<.001 and y.day==6 and y.phase=="day" and y.day_clock==0.,"Shutter does not advance the day or the player"):
		return false
	var path := out.path_join(id+".json")
	if not insist(not FileAccess.file_exists(path),"New receipt only"):
		return false
	var stream := FileAccess.open(path,FileAccess.WRITE)
	if not insist(stream!=null,"Can open bounded receipt"):
		return false
	stream.store_string(JSON.stringify(receipt)+"
")
	stream.close()
	return true

func exercise():
	var args := OS.get_cmdline_user_args()
	if not insist(args.size()==4 and args[1] in ["wide","compact"] and args[2] in ["A","B"] and args[3] in ["native-post-draw","state-only"],"Policed fixture arguments"):
		return
	var arm := args[2]
	var wide := args[1]=="wide"
	var draw := args[3]=="native-post-draw"
	if not insist(wide or arm=="B","Only three approved fixture groups"):
		return
	var out := args[0]
	root.size=Vector2i(1056,594) if wide else Vector2i(320,568)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://pallet-native-proof.json"
	game.state.field.seed_value=SEED
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y: Yard=game.state
	y.muted=true
	y.intro_step=Yard.Intro.DONE
	y.day=6
	y.day_clock=0.
	y.zone=3
	y.arms_port_day=2
	y.energy=100
	y.maul=1
	y.cleared=0
	y.reduced=false
	game._hud()
	var model: Node3D=game.world.wrecks[PALLET]
	var gate_contents: Array[Vector2]=[]
	for index in y.Wrecks.CENTERS.size():
		if index!=PALLET:
			gate_contents.append(y.Wrecks.bounds(index).position)
			gate_contents.append(y.Wrecks.bounds(index).size)
	var fixed := str([y.solids,y.solid_unlocks,gate_contents,y.stock,y.field.masks]).sha256_text()
	if wide:
		await place(y,HULL)
		if not await frame_at("h-"+arm+"-old",out,draw,HULL,model,0,fixed):
			return
	if arm=="B":
		await place(y,LANE)
		var view := pixel(model.global_position+Vector3.UP*.60)
		if not insist(Rect2(Vector2.ZERO,game.size).has_point(view) and game._object_at(view)=="wreck","Real N1 touch within the regular game camera"):
			return
		var tag := "h" if wide else "v"
		if not await frame_at(tag+"-B-intact",out,draw,LANE,model,0,fixed):
			return
		touch(view,4,true)
		await frames(1)
		touch(view,4,false)
		await frames(38)
		if not insist(y.cleared==(1<<PALLET) and y.event_part==PALLET and y.state_event=="cleared" and not model.is_visible_in_tree(),"Actual N1 blow finishes and only clears the target"):
			return
		if not await frame_at(tag+"-B-open",out,draw,LANE,model,38,fixed):
			return
	game.queue_free()
	await frames(2)
	print("PALLET_QA_OK ",arm," ",args[1]," ",args[3])
	quit(0)
