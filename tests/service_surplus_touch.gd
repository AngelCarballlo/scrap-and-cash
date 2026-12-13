extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var shape:=OS.get_cmdline_user_args()
	var direct:=shape.has("direct")
	var stash:=shape.has("stash")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://service-surplus-%s-%s.json" % [direct,stash]
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Taller and partial quota, with no free carried or stored material.
	y.intro_step=Yard.Intro.DONE
	y.zone=1
	y.tool=2
	y.pack=2
	y.boots=1
	y.day=4
	y.cash=350
	y.integrity=64
	y.day_mass=18
	y.mass_total=18
	await go(Vector2(.2,5.15))
	await go(Vector2(4.4,6.0))
	await frames(150)
	await go(Vector2(.2,5.15))
	var gross:int=y.kg()
	var priced:=0
	for part in range(y.bag.size()):
		priced+=int(Yard.PARTS[part][2])*y.bag[part]
	check(gross>10 and y.bag[1]>0 and y.bag[2]>0 and y.stored()==0,"Actual mixed load includes a cable and tube that can be held for repair")
	var start:float=y.elapsed
	if stash:
		await go(y.STASH)
		await open_action("jobs")
		for item in ["WarehousePart01","WarehousePart02"]:
			var tile:=game.overlay.find_child(item,true,false) as Button
			check(tile!=null and not tile.disabled,"Warehouse route exposes real individual transfer")
			if tile:
				await _touch_button(tile)
		check(y.warehouse[1]==1 and y.warehouse[2]==1,"Physical warehouse route reserves the same two pieces")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	var expected_mass:int=y.kg()-(5 if not direct and not stash else 0)
	var expected_credit:=0
	for part in range(y.bag.size()):
		expected_credit+=int(Yard.PARTS[part][2])*y.bag[part]
	expected_credit-=27 if not direct and not stash else 0
	if direct or stash:
		await go(y.SCALE)
	else:
		await go(y.SERVICE)
		await open_action("machine")
		var spare:=game.overlay.find_child("ServiceSellSurplus",true,false) as Button
		check(spare!=null and not spare.disabled and root.get_visible_rect().encloses(spare.get_global_rect()),"Service has a separate compact decision to keep the carried repair kit")
		if spare==null:
			print("RED service gross=",gross," value=",priced," cash=",y.cash," position=",y.position)
			quit(1)
			return
		check(spare.text.contains(str(gross-5)+" kg") and spare.text.contains("$"+str(priced-27)),"Same item tells exact portion and cash before sale")
		check(y.cash==350 and y.kg()==gross and y.mass_pending==0,"Reading an offer never starts a sale")
		await _touch_button(spare)
	var lot:int=y.mass_pending
	var credit:int=y.money_pending
	var route_time:float=y.elapsed-start
	check(lot==expected_mass and credit==expected_credit,"Normal and selective sale charge exactly their own physical load without repricing parts")
	if not direct and not stash:
		check(y.feed_service_surplus()==0 and y.mass_pending==lot and y.kg()==5,"An exact carried kit is not a second batch while Main is busy")
		var resumed:=Yard.new()
		check(resumed.restore(y.snapshot()) and resumed.mass_pending==lot and resumed.bag[1]==1 and resumed.bag[2]==1 and resumed.cash==350,"Normal saves already handle an in-flight batch and a retained kit without a new flag")
	for i in range(1200):
		if y.mass_pending==0:
			break
		await process_frame
	check(y.cash==350+credit and y.day_mass==18+lot and y.mass_total==18+lot and y.mass_pending==0 and y.can_close(),"Only actually processed surplus counts towards quota and cash")
	check(y.integrity==63 and y.wear_kg==lot%18,"The queue uses original actual mass when wearing the press")
	if direct or stash:
		await go(Vector2(-.9,8.35))
		await go(y.SERVICE)
	var retained:int=y.kg()+y.stored()
	check(retained==(0 if direct else 5),"Nothing teleports after settlement; exact retained stock survives wherever it was deliberately left")
	await open_action("machine")
	check(game.overlay.find_child("ServiceSellSurplus",true,false)==null and y.service_surplus_quote().is_empty(),"Exact two pieces or warehouse-only kit never offers a sale")
	var full:Button
	for b:Button in game.overlay.find_children("*","Button",true,false):
		if b.text=="Reparar" and not b.disabled:
			full=b
	check((full==null)==direct,"Selling everything sacrifices the free later repair; two keep routes preserve it")
	if full:
		var old:int=y.integrity
		await _touch_button(full)
		check(y.integrity==mini(old+38,100) and y.kg()==0 and y.stored()==0 and y.cash==350+credit,"Actual later maintenance uses exact preserved pieces and does not undo sale")
	print("RESERVE direct=",direct," stash=",stash," path_seconds=",route_time," original=",gross," sold=",lot," quote=",credit," kept=",retained," condition=",y.integrity)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
