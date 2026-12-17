extends "res://tests/southern_workshop_cues.gd"

var folder:=""
var format:=""
var native:=false

func photo(stage:String):
	if not native:
		return
	w.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	await frames(5)
	await RenderingServer.frame_post_draw
	var filename:="%s/acequia-%s-%s.jpg"%[folder,format,stage]
	var picture:=root.get_texture().get_image()
	check(picture!=null and picture.save_jpg(filename,.92)==OK,"Save "+filename)
	print("%s %s: %d draws, %d primitives"%[format,stage,
		w.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		w.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func exercise():
	var flags:=OS.get_cmdline_user_args()
	format=flags[0]
	folder=flags[1]
	native=DisplayServer.get_name()!="headless"
	await start()
	y.energy=100
	y.reduced=true
	y.position=S.DOORS[S.REED]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(8)
	await photo("exterior")
	tap(target("workshop_%d"%S.REED))
	await frames(7)
	check(y.in_siding and y.station==S.REED,"Enter the actual exterior door")
	await photo("entry")
	await push(2)
	if part("ReedServiceBridge")!=null:
		var mid:=Vector2(-1.42,.70)
		tap(screen(S.ORIGIN+Vector3(mid.x,0.,mid.y)))
		await settle()
		check(y.room_position.distance_to(mid)<.32,"The real touch route stands on the timber bridge over water")
		await photo("crossing")
	await push(0)
	await photo("grate-cleared")
	await push(1)
	check(y.station_open(S.REED),"Capture uses actual sluice completion")
	await photo("running")
	await expect_open_and_exit(S.REED)
	game.queue_free()
	await frames(2)
	print("Acequia capture route ",format," ",("render" if native else "headless")," ","FAIL" if failed else "PASS")
	quit(int(failed))
