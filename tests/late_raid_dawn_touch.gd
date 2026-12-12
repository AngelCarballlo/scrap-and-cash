extends "res://tests/dawn_salvage_touch.gd"

const TILL_PARCEL := Vector2(3.2,9.42)

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://till-morning-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Dársena save, no recovered parcel yet, hence no legacy relocation.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.boots=1
	y.cash=2900
	y.integrity=65
	y.day_mass=41
	y.mass_total=485
	y.baton=true
	y.trap=true
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the advanced raid")
	await go(Vector2(4.02,8.56))
	# Deliberately hold only the east lane. Ignore both safe attacks.
	for i in range(310):
		if y.wave_cursor==1 and y.can_strike():
			await strike()
		elif y.wave_cursor>1 or (y.wave_cursor==1 and y.deterred):
			break
		else:
			await process_frame
	check(y.deterred and y.wave_cursor==1,"Touch only stops the runner at the shop")
	await go(Vector2(1,9.25))
	await wait_for_dawn()
	var report: Dictionary=y.last_shift
	check(y.day==9 and y.raid_salvage and report.waves==[188,-1,188] and y.cash==2524,"Morning debits both safe attacks and admits one recovered parcel")
	var notice:Label=game.status_label
	var readable:=notice.get_theme_font("font").get_string_size(notice.text,HORIZONTAL_ALIGNMENT_LEFT,-1,notice.get_theme_font_size("font_size")).x<=notice.size.x
	check(game.intro_pointer.visible and readable and notice.text.contains("Piezas en tienda") and notice.text.contains("376"),"The same morning notice briefly points at the parcel and retains the raid loss")
	print("DAWN lanes=",report," cash=",y.cash," notice=",notice.text)
	var mesh:=game.world.dawn_salvage as Node3D
	check(mesh.visible and Vector2(mesh.position.x,mesh.position.z).distance_to(TILL_PARCEL)<.1,"Shop interception leaves its one visible parcel physically by the shop")
	await frames(78) # Ordinary autosave at dawn.
	var path: String=game.save_path
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=path
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	y=game.state
	mesh=game.world.dawn_salvage
	check(y.last_shift==report and mesh.visible and Vector2(mesh.position.x,mesh.position.z).distance_to(TILL_PARCEL)<.1,"Periodic disk reload restores both the lane-specific receipt and physical parcel")
	await go(Vector2(-4.2,9.35))
	await go(Vector2(-4.2,8.89))
	check(y.kg()==0 and y.raid_salvage,"Walking where the safe's parcel usually appears doesn't credit or duplicate this one")
	await open_action("vault")
	if game.overlay_name=="vault":
		var lane_receipt: Array[String]=[]
		for label: Label in game.overlay.find_children("*","Label",true,false):
			if label.text in ["Caja","Tienda"]:
				lane_receipt.append(label.text)
				check(root.get_visible_rect().encloses(label.get_global_rect()),"Each real lane line fits the existing compact receipt")
		check(lane_receipt==["Caja","Tienda","Caja"],"The real printed rows say what physical place the player saved")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(-4.2,9.35))
	await go(TILL_PARCEL)
	check(not y.raid_salvage and y.bag[1]==1 and y.bag[2]==1 and not mesh.visible,"Walking over the shop parcel collects exactly the old cable and tube")
	await go(Vector2(.1,9.35))
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	await open_action("machine")
	var full: Button
	if game.overlay:
		for b: Button in game.overlay.find_children("*","Button",true,false):
			if b.text=="Reparar" and not b.disabled and b.get_parent().has_node("RepairRateService"):
				full=b
	check(full!=null,"The actual morning pickup immediately opens full maintenance")
	if full:
		await _touch_button(full)
	check(y.integrity==100 and y.kg()==0 and y.cash==2524,"The same existing materials pay for the repair with no new reward")
	print("AFTER physical pickup and repair: cash=",y.cash," kg=",y.kg()," integrity=",y.integrity)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
