extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var invest:=OS.get_cmdline_user_args().has("invest")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://reinforce-v-sale.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Dársena save: close-quota previously met, bought boots/tool/sack earlier,
	# and the four light parts from prior shifts already in storage.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.pack=3
	y.boots=1
	y.cash=2900
	y.integrity=89
	y.warehouse[4]=2
	y.warehouse[5]=2
	y.day_mass=41
	y.mass_total=485
	y.position=Vector2(.1,-17.2)
	await go(Vector2(4.4,-17.2))
	await frames(255)
	check(y.bag[10]==3,"Player actually collects 3 block units by touch")
	await go(Vector2(-.15,-17.2))
	await go(Vector2(-.15,5.15))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	var install:=_find_button("Instalar $2.250")
	check(install!=null and not install.disabled and root.get_visible_rect().encloses(install.get_global_rect()),"The recipe accepts held blocks plus stored parts and fits a compact viewport")
	var benefit: Label
	for label: Label in game.overlay.find_children("*","Label",true,false):
		if label.text.begins_with("Reduce el robo de caja"):
			benefit=label
	print("BENEFIT ",benefit.text if benefit else null," rect=",benefit.get_global_rect() if benefit else null," root=",root.get_visible_rect())
	check(benefit!=null and benefit.text.contains("Cada reparación recupera 5 puntos más.") and root.get_visible_rect().encloses(benefit.get_global_rect()),"The actual compact purchase card promises vault protection, not fictitious reduction in press damage")
	print("QUOTE eligible=",install!=null and not install.disabled," integrity=",y.integrity," cash=",y.cash," kg=",y.kg())
	if invest and install:
		await _touch_button(install)
		check(y.projects["reinforce"] and y.kg()==2 and y.bag[1]==1 and y.stored()==0 and y.cash==650,"Actual project consumes exact recipe. No sale, no doubled credit.")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.7))
	if not invest:
		await go(Vector2(-.9,8.35))
		await go(y.SCALE)
		for f in range(1100):
			if y.mass_pending==0:
				break
			await process_frame
		check(y.cash==3304 and y.day_mass==79 and y.stored()==20,"Actual sale returns $404, extra 38 kg toward quota and holds light materials")
		await go(Vector2(-.9,8.35))
		await go(Vector2(1.0,8.7))
	var before: int=y.integrity
	var available: int=y.cash
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the later raid")
	await wait_for_dawn()
	check(y.day==9 and y.phase=="day","Raid resolves after no player intervention")
	check(y.projects["reinforce"]==invest and y.last_shift.stolen==available-y.cash,"Decision survives the real night and receipt accounts for cash.")
	check(available==(650 if invest else 3304) and y.cash==(264 if invest else 2740) and y.integrity==before,"Later raid affects vault cash, not press integrity, in both branches")
	print("DAWN mode=",invest," cash=",y.cash," stolen=",y.last_shift.stolen," wear-start=",before," wear-end=",y.integrity," damage=",before-y.integrity," stored=",y.stored())
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
