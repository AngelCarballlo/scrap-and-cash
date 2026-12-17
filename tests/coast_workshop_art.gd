extends "res://tests/siding_touch.gd"

var output := ""
var reference := false

func photo(label:String):
	if output.is_empty():
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	var pic:Image=root.get_texture().get_image()
	check(pic!=null and pic.save_jpg(output+"-"+label+".jpg",.86)==OK,"Save "+label)

func enter_art_room(id:int):
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	check(y.enter_siding(id),"Enter coastal art fixture")
	await frames(4)

func exit_art_room():
	y.room_position=S.EXIT
	y.leave_siding()
	check(not y.indoors,"Exit coastal art fixture")
	await frames(4)

func exercise():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("photo="):
			output=arg.trim_prefix("photo=")
		if arg=="reference":
			reference=true
	await start()
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if output.is_empty() else SubViewport.UPDATE_ALWAYS
	y.energy=100
	await enter_art_room(S.LIGHT)
	var room=w.siding_room
	var beam:Node3D=room.find_child("FresnelBeam",true,false)
	var motes:Node3D=room.find_child("LampMotes",true,false)
	if not reference:
		check(room.find_child("FresnelLantern",true,false)!=null,"Lighthouse has a Fresnel lantern")
		check(beam!=null and not beam.is_visible_in_tree() and motes!=null and not motes.is_visible_in_tree(),"Unlit lens emits no beam or motes")
	await photo("faro-apagado")
	for i in 18:
		y.walk_inside(Vector2.UP,1./60.)
	await frames(4)
	check(y.station_open(S.LIGHT),"Walk to the original marks to power the lens")
	if not reference:
		check(beam!=null and beam.is_visible_in_tree() and motes!=null and motes.is_visible_in_tree(),"The powered lens emits restrained light")
	await photo("faro-encendido")
	y.reduced=true
	await frames(4)
	if not reference:
		check(beam!=null and beam.is_visible_in_tree() and motes!=null and not motes.is_visible_in_tree(),"Reduced motion keeps steady beam without motes")
	await exit_art_room()

	y.reduced=false
	await enter_art_room(S.LOFT)
	var shock:Node3D=room.find_child("SpringCatch",true,false)
	var dust:Node3D=room.find_child("RailDust",true,false)
	var cargo:Node3D=room.find_child("SuspendedCradle",true,false)
	var rest:float=shock.position.x if shock!=null else 0.
	if not reference:
		check(room.find_child("GantryAndRails",true,false)!=null and cargo!=null,"Loft has a gantry and visibly suspended cradle")
		check(dust!=null and not dust.is_visible_in_tree(),"Stationary cargo emits no dust")
	await photo("aparejos-entrada")
	y.room_position=S.LOFT_HOOK
	y.operate_station(0)
	for i in 15:
		y.walk_inside(Vector2.RIGHT,1./60.)
	await frames(2)
	check(room.haul_rope.is_visible_in_tree() and not y.station_open(S.LOFT),"Hook stays attached during the original pull")
	if not reference:
		check(dust!=null and dust.is_visible_in_tree(),"Only actual pull stirs dust")
	await photo("aparejos-traccion")
	y.reduced=true
	await frames(4)
	if not reference:
		check(dust!=null and not dust.is_visible_in_tree() and cargo!=null and is_zero_approx(cargo.rotation.z),"Reduced motion suppresses dust and wobble")
	y.reduced=false
	for i in 85:
		y.walk_inside(Vector2.RIGHT,1./60.)
	await frames(4)
	check(y.station_open(S.LOFT) and not room.haul_rope.is_visible_in_tree(),"Completion stays at the original rail stop")
	if not reference:
		check(shock!=null and absf(shock.position.x-rest)>.065,"The rail-end catch compresses without changing load placement")
	await photo("aparejos-retencion")
	await exit_art_room()
	game.queue_free()
	await frames(2)
	print("Coastal room art ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
