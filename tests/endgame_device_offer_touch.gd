extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var foam:=not OS.get_cmdline_user_args().has("turret")
	var combined:=OS.get_cmdline_user_args().has("combined")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://device-offer-proof-%s-%s.json" % [foam,combined]
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Late empty defense yard, ready to close. Both purchase prices are funded.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.boots=1
	y.cash=3200
	y.day_mass=41
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Pelea"))
	var foam_info:Label
	var turret_info:Label
	for label:Label in game.overlay.find_children("*","Label",true,false):
		if label.text.contains("no exige trampa"):
			foam_info=label
		if label.text.contains("suma con espuma"):
			turret_info=label
	check(foam_info!=null and foam_info.text.contains("2 PV antes") and foam_info.get_global_rect().size.x<=309.0 and root.get_visible_rect().encloses(foam_info.get_global_rect()),"Foam correctly advertises 2 damage earlier and no trap, inside compact screen")
	check(turret_info!=null and turret_info.text.contains("2 PV al final") and turret_info.get_global_rect().size.x<=309.0 and root.get_visible_rect().encloses(turret_info.get_global_rect()),"Turret correctly advertises later damage and stacking, inside compact screen")
	await _touch_button(_find_button("Comprar  $780" if foam else "Comprar  $1.450"))
	if combined:
		await _touch_button(_find_button("Comprar  $1.450"))
	check(y.cash==(970 if combined else 2420 if foam else 1750) and y.foam==foam and y.turret==(combined or not foam) and not y.trap,"Physical purchases use original prices without a trap")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the two-target raid")
	var applied:=[false,false,false]
	for i in range(600):
		if y.phase!="night":
			break
		var wave:int=y.wave_cursor
		if wave<3 and not applied[wave] and (y.defense_spent & (2 if foam else 4))!=0:
			applied[wave]=true
			check(y.raid_hp==y.raid_max_hp()-2,"Device alone delivers two damage independently of any trap")
		await process_frame
	check(y.day==9 and applied.all(func(used):return used),"Both targets activate purchased devices on a real night")
	check(y.last_shift.repelled==(3 if combined else 0) and y.last_shift.stolen==(0 if combined else 564),"Purchasing both stacks existing damage; either by itself leaves intruders for the player")
	print("OFFER foam=",foam," combined=",combined," cash=",y.cash," receipt=",y.last_shift)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
