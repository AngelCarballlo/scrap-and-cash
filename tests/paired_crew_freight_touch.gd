extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var second:=not OS.get_cmdline_user_args().has("first")
	var repair:=OS.get_cmdline_user_args().has("repair")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://paired-crew-freight-%s.json" % str(second)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Existing Dársena save: both workers paid and dispatch built earlier; real roles and orders below.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.pack=2
	y.boots=1
	y.cash=2800
	y.energy=6
	y.integrity=49
	y.day_mass=41
	y.mass_total=485
	y.workers=2
	y.projects["dispatch"]=true
	y.warehouse[2]=1
	y.warehouse[8]=4
	y.warehouse[9]=1
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Patio"))
	await _touch_button(_find_button("Tubos"))
	await _touch_button(game.overlay.find_child("SecondWorkerKit",true,false) as Button)
	check(y.worker_focus==2 and y.second_focus==Yard.WORKER_KIT,"Real roles Tubos and Kit are assigned from existing controls")
	await _touch_button(_find_button("Obras"))
	await _touch_button(game.overlay.get_node("Card/ProjectMap_sorter_09"))
	var first:=game.overlay.get_node_or_null("Card/FreightFirst") as Button
	var alternate:=game.overlay.get_node_or_null("Card/FreightSecond") as Button
	check(first!=null and alternate!=null and first.text.contains("Tubos") and alternate.text.contains("Kit") and
		not first.get_global_rect().intersects(alternate.get_global_rect()),"Both explicit interruption choices show their existing jobs without overlapping")
	var sheet_close:=game.overlay.get_node("Card/CloseModal") as Button
	var ratio:=minf(float(root.size.x)/game.size.x,float(root.size.y)/game.size.y)
	if first and alternate:
		check(first.get_global_rect().size.y*ratio>=44.0 and alternate.get_global_rect().size.y*ratio>=44.0 and
			not first.get_global_rect().intersects(sheet_close.get_global_rect()) and not alternate.get_global_rect().intersects(sheet_close.get_global_rect()),
			"Both compact freight controls are at least 44 screen pixels high and separate from close")
		print("FREIGHT 320px controls=",first.get_global_rect().size*ratio,", ",alternate.get_global_rect().size*ratio)
	var send:=alternate if second else first
	check(send!=null and not send.disabled and root.get_visible_rect().encloses(send.get_global_rect()),"The same targeted trip can be assigned to an explicit member from the existing map")
	if not send:
		print("FREIGHT no second option: ",game.overlay_name," y.roles=",y.worker_focus,",",y.second_focus)
		quit(1)
		return
	await _touch_button(send)
	check(y.worker_freight==9 and y.worker_freight_site==18 and y.worker_freight_second==second and y.warehouse[9]==1,"Real trip reserves no phantom part and targets the normal west pile")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	var t0:float=y.elapsed
	await go(Vector2(1.0,8.7))
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	for n in range(950):
		if y.elapsed-t0>=14.55:
			break
		await process_frame
	var designated:=1 if second else 0
	var rack:Node3D=game.world.staff_loads[designated]
	var other_rack:Node3D=game.world.staff_loads[1-designated]
	check(rack.visible and rack.get_meta("part_kind")==9 and
		(not other_rack.visible or other_rack.get_meta("part_kind",-1)!=9),"Only the chosen real worker visually carries the selected heavy piece")
	if second:
		var clock:float=y.second_clock
		var stock:int=y.stock[18]
		var path:String=game.save_path
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game.queue_free()
		await frames(3)
		game=(load("res://main.tscn") as PackedScene).instantiate()
		game.save_path=path
		root.add_child(game)
		await frames(4)
		game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		y=game.state
		check(y.worker_freight_second and y.worker_site(true)==18 and y.second_clock>=clock and y.second_clock-clock<.10 and y.stock[18]==stock,
			"Resume the same second worker, clock beyond 14s, pinned source and still uncredited stock from disk")
	for n in range(1600):
		if y.worker_freight<0:
			break
		await process_frame
	var duration:float=y.elapsed-t0
	check(y.warehouse[9]==2 and y.warehouse[1]==int(not second) and y.warehouse[2]==(2 if second else 1),"Same shipment, but the other real helper continues their own original job")
	check(y.energy==6 and y.cash==2800 and y.kg()==0,"No newly injected player work or money")
	print("FREIGHT delivered second=",second," t=",duration," stock=",y.warehouse," energy=",y.energy," cash=",y.cash)
	await open_action("machine")
	var full:Button
	if game.overlay:
		var rate:Label=game.overlay.find_child("RepairRateService",true,false)
		if rate:
			for item:Node in rate.get_parent().get_children():
				if item is Button and not item.disabled:
					full=item
	check((full!=null)==not second,"Physical service has the kit only if the spare worker gathered cable")
	if repair and full:
		await _touch_button(full)
		check(y.integrity==87 and y.cash==2800 and y.warehouse[1]==0 and y.warehouse[2]==0,
			"Player can actually use the retained full review as the competing outcome")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		print("FREIGHT actual service integrity=",y.integrity," cash=",y.cash," t=",duration)
		game.queue_free()
		await frames(3)
		quit(1 if failed else 0)
		return
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	var install:=_find_button("Instalar $2.450")
	check(install!=null and install.disabled==not second,"Immediately after delivery, only route preserving Tubos makes the real project ready")
	if second and install and not install.disabled:
		await _touch_button(install)
		check(y.projects["sorter"] and y.cash==350 and y.warehouse[2]==0 and y.warehouse[9]==0,"The original gate consumes the same parts and cash")
	else:
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		for n in range(950):
			if y.warehouse[2]>=2:
				break
			await process_frame
		check(y.warehouse[2]>=2,"Ordinary first worker resumes Tubos with no permanent lockout")
		await open_action("shop")
		await _touch_button(_find_button("Obras"))
		install=_find_button("Instalar $2.450")
		if install and not install.disabled:
			await _touch_button(install)
		check(y.projects["sorter"] and y.cash==350,"Ordinary route eventually installs at the same price")
	print("FREIGHT final second=",second," t=",y.elapsed-t0," installed=",y.projects["sorter"]," integrity=",y.integrity," stock=",y.warehouse)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
