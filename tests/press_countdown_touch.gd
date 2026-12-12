extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://worn-relay-countdown-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Muelle pocket and a ready load; input, processing and cash are all real.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=2
	y.tool=3
	y.pack=2
	y.day=7
	y.integrity=52
	y.cash=100
	y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	y.position=Vector2(-.15,-9.6)
	y.bag[1]=6
	y.bag[9]=1
	await frames(2)
	check(y.cash==100 and y.kg()==22 and y.mass_pending==0,"Walking past the relay leaves an authored 22kg load untouched")
	await go(Yard.COAST.RELAY)
	var initial: float=y.process_left
	var copy: Label=game.status_label
	var expected := "·  %d s" % ceili(initial)
	print("PENDING initial=",initial," label=",copy.text," expected=",expected," visible=",game.status_panel.visible," phase=",y.phase," note=",game.shift_notice_time)
	check(initial>9.0 and game.status_panel.visible and copy.text.ends_with(expected),"The slow 22kg invoice shows the exact rounded-up remaining seconds, not just cash")
	var text_width:=copy.get_theme_font("font").get_string_size(copy.text,HORIZONTAL_ALIGNMENT_LEFT,-1,copy.get_theme_font_size("font_size")).x
	check(text_width<=copy.size.x and root.get_visible_rect().encloses(copy.get_global_rect()),"The existing invoice slot still fits on the short touchscreen")
	await frames(130)
	var second: float=y.process_left
	print("PENDING second=",second," label=",copy.text," note=",game.shift_notice_time)
	check(ceili(second)<ceili(initial) and copy.text.ends_with("·  %d s" % ceili(second)),"The same kg and price show advancing processing in the yard")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(90)
	check(y.process_left==second and y.cash==100,"The clock and money stay frozen while the application is paused")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	for frame in range(1200):
		if y.mass_pending==0:
			break
		await process_frame
	await frames(4)
	check(y.cash==273 and y.kg()==0 and y.mass_pending==0 and y.day_mass==22,"Timing is display only; the true batch pays exactly once")
	check(not copy.text.ends_with(" s") and not game.status_panel.visible,"The completed invoice leaves no stale countdown")
	game.queue_free()
	await frames(3)
	print("Worn press countdown through an intentional relay walk: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
