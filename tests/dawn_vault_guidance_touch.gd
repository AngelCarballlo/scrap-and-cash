extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://dawn-vault-guidance.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Workshop day 3: previous gear and partial production from an established save.
	y.intro_step=Yard.Intro.DONE
	y.zone=1
	y.day=3
	y.tool=2
	y.pack=2
	y.boots=1
	y.cash=420
	y.baton=true
	y.integrity=49
	y.day_mass=15
	y.mass_total=69
	await go(Vector2(.2,5.15))
	await go(Vector2(4.4,6.0))
	await frames(115)
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(y.SCALE)
	var lot:int=y.mass_pending
	for i in range(1200):
		if y.mass_pending==0:
			break
		await process_frame
	check(lot>10 and y.can_close(),"Physical collection and sale complete the ordinary Workshop quota")
	var before:int=y.cash
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the standard workshop night")
	await go(Vector2(1.0,8.55))
	var landed:=0
	for i in range(450):
		if y.phase!="night" or y.wave_cursor>0 or y.deterred:
			break
		if y.can_strike() and game._context()=="hit":
			var hp:int=y.raid_hp
			await strike()
			if y.raid_hp<hp:
				landed+=1
		else:
			await process_frame
	check(landed==2 and y.deterred,"Two actual touches repel the eastern runner while player stays east of the vault")
	await wait_for_dawn()
	check(y.day==4 and y.raid_salvage and not y.raid_salvage_till and y.last_shift.repelled==1 and y.last_shift.stolen>0 and before-y.cash==y.last_shift.stolen,"A real mixed outcome both loses cash and leaves a physical vault recovery")
	var text_now:String=game.status_label.text
	var pointed:bool=game.intro_pointer.visible
	check(text_now.contains("Piezas junto a caja") and text_now.contains("−$"),"Wake notice must show both the cash loss and where the prize really landed")
	check(pointed and not game.intro_card.visible,"The existing direction marker should also guide an established player to the real vault parcel")
	var font:Font=game.status_label.get_theme_font("font")
	var font_size:int=game.status_label.get_theme_font_size("font_size")
	check(font.get_string_size(text_now,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=184.0,"Mixed outcome notice remains inside the compact HUD status slot")
	if pointed:
		var goal:Vector2=y.dawn_parcel_at()
		var mapped:Vector2=game.world.cam.unproject_position(Vector3(goal.x,.3,goal.y))
		var bounded:=Vector2(clampf(mapped.x,22.0,game.size.x-24.0),clampf(mapped.y,game.top.position.y+157.0*game.top.scale.y,game.size.y-135.0))
		check(game.intro_pointer.position.distance_to(bounded-Vector2(13,25))<1.0,"Direction marker points to the actual spawned parcel, not the bed or till")
	print("DAWN text=",text_now," arrow=",pointed," receipt=",y.last_shift," position=",y.position)
	if OS.get_cmdline_user_args().has("expire"):
		await frames(205)
		check(not game.intro_pointer.visible and y.raid_salvage,"The temporary prompt expires without deleting the actual parcel")
	await go(Vector2(-.9,9.35))
	await go(Yard.DAWN_SALVAGE)
	check(y.bag[1]==1 and y.bag[2]==1 and not y.raid_salvage and not game.intro_pointer.visible,"Physical pickup clears guidance and yields only its original parts")
	await go(Vector2(-.9,9.35))
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	await open_action("machine")
	var full:Button
	var rate:=game.overlay.find_child("RepairRateService",true,false) as Label
	if rate:
		for item:Node in rate.get_parent().get_children():
			if item is Button and not item.disabled:
				full=item
	var worn:int=y.integrity
	check(full!=null,"The recovered route actually funds maintenance after a mixed night")
	if full:
		await _touch_button(full)
	check(y.integrity==mini(worn+38,100) and y.kg()==0,"No duplicated prize or change to maintenance economy")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
