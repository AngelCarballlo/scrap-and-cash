extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var args:=OS.get_cmdline_user_args()
	var no_reward:=args.has("ignore")
	var safe:=args.has("safe")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://recover-parcel-chart.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Dársena save, quota paid, a full prior sack and both routes still not played.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.pack=2
	y.boots=1
	y.cash=2900
	y.day_mass=41
	y.mass_total=485
	y.baton=true
	y.trap=true
	y.bag[0]=y.capacity()
	await read_chart(Vector2.INF)
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the standard late raid")
	if not no_reward:
		if safe:
			await go(Vector2(-.9,9.25))
			await go(Vector2(-4.05,9.25))
		else:
			await go(Vector2(4.02,8.56))
		var wave:=0 if safe else 1
		for i in range(500):
			if y.wave_cursor==wave and y.deterred:
				break
			if y.wave_cursor==wave and y.can_strike():
				await strike()
			else:
				await process_frame
		check(y.deterred and y.wave_cursor==wave,"Only one chosen attack is repelled by touch")
	await go(Vector2(1,9.25))
	await wait_for_dawn()
	var expected:Vector2=Vector2.INF if no_reward else (Yard.DAWN_SALVAGE if safe else Yard.TILL_SALVAGE)
	check(y.day==9 and y.raid_salvage==not no_reward and y.kg()==y.capacity(),"Actual dawn keeps the preexisting sack; only active success creates a parcel")
	await frames(210)
	check(not game.intro_pointer.visible and game.shift_notice_time==0.0,"Ordinary transient dawn guidance has expired")
	var marked:Vector2=await read_chart(expected)
	if no_reward:
		game.queue_free()
		await frames(3)
		quit(1 if failed else 0)
		return
	if marked==Vector2.INF:
		marked=expected # Continue the comparison even when the baseline chart cannot supply the spot.
	check(marked==expected,"Map uses the exact place of the chosen real defence")
	await go(Vector2(marked.x,9.25))
	await go(marked)
	check(y.raid_salvage and y.kg()==y.capacity() and y.bag[1]==0 and game.status_label.text.contains("Haz hueco"),"A visible map pin never gives its five kilos to a full sack")
	await read_chart(expected)
	var cash:int=y.cash
	if safe:
		await go(Vector2(-4.2,9.35))
	else:
		await go(Vector2(1.0,8.7))
	await go(Vector2(-.9,8.35))
	if safe:
		await go(Vector2(.2,5.15))
		await go(Yard.STASH)
		await open_action("jobs")
		var store:=_find_button("Guardar lo que llevas")
		if store:
			await _touch_button(store)
		check(y.kg()==0 and y.warehouse[0]==y.capacity() and y.cash==cash,"Storage clears the sack without selling or losing the old pieces")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
	else:
		await go(Yard.SCALE)
		for i in range(1100):
			if y.mass_pending==0:
				break
			await process_frame
		check(y.kg()==0 and y.cash==cash+4*y.capacity(),"Selling the old sack clears room and pays its exact old value")
	var earned:int=y.cash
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
	check(not game.intro_pointer.visible and y.raid_salvage,"Ordinary reload restores parcel but doesn't start a new transient HUD hint")
	var recalled:Vector2=await read_chart(expected)
	if recalled==Vector2.INF:
		recalled=expected
	if safe:
		await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(Vector2(-.9,9.35))
	var pre_cable:int=y.bag[1]
	var pre_tube:int=y.bag[2]
	var before_kg:int=y.kg()
	await go(Vector2(recalled.x,9.35))
	await go(recalled)
	check(not y.raid_salvage and y.bag[1]==pre_cable+1 and y.bag[2]==pre_tube+1 and y.kg()==before_kg+5 and y.cash==earned,"Following the map receives exactly one cable and tube, no cash or remote teleport")
	await read_chart(Vector2.INF)
	await go(recalled)
	check(y.bag[1]==pre_cable+1 and y.bag[2]==pre_tube+1,"Revisiting after the chart clears cannot pay a second packet")
	print("RECOVER expected=",expected," storage=",safe," cash=",y.cash," kg=",y.kg()," raid=",y.last_shift)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func read_chart(expected:Vector2) -> Vector2:
	await _touch_button(game.top.get_node("CoastChartButton"))
	check(game.overlay_name=="chart","The actual chart button opens the coast sheet")
	var chart=game.overlay.get_node("Card/CoastChart")
	var reported:Vector2=chart.recovery_point() if chart.has_method("recovery_point") else Vector2.INF
	var caption:=game.overlay.get_node_or_null("Card/RecoveryLegend") as Label
	check(reported==expected and (caption!=null)==(expected!=Vector2.INF),"Map tracks only a pending real parcel, at its actual position")
	if caption:
		var width:=caption.get_theme_font("font").get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,caption.get_theme_font_size("font_size")).x
		check(caption.text.contains("5 kg") and caption.text.contains("Caja" if expected==Yard.DAWN_SALVAGE else "Tienda") and width<=caption.size.x and root.get_visible_rect().encloses(caption.get_global_rect()),"Existing map shows literal location and carried weight in compact view")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	print("MAP expected=",expected," plotted=",reported)
	return reported
